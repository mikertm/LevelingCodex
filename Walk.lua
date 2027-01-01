-- The walking map (ns.walk, W): the way on foot from where you stand to a spot, round mountains,
-- through doors, caves and over bridges. WalkData<map>.lua holds what a player can walk on, made
-- from the game client's own terrain (tools/walkmap): per 533 yd tile a base sheet of 512 x 512
-- cells (0 = no way, 1 ground, 2 road, 3 water, +8 indoors, +16 a seam leaves here) plus smaller
-- sheets for other storeys, seams between sheets, and a graph of gates between 133 yd blocks.
-- All searching runs in one coroutine, W.SLICE_MS a frame. Without the data, or without the
-- client's decompressor, every call answers nil and the arrow keeps its older ways.
local _, ns = ...

local W = {}
ns.walk = W
W.SLICE_MS = 2.5    -- search time a frame
W.TILES = 14        -- unpacked tiles kept
W.OFF_PATH = 9      -- yards from the line before a new way is looked for
W.REPLAN = 1.5      -- seconds between two new searches for the same goal
W.stats = { jobs = 0, done = 0, failed = 0, ms = 0, slices = 0, worst = 0 }

local byte, floor, abs, sqrt, min, max = string.byte, math.floor, math.abs, math.sqrt, math.min, math.max
local CELL = 1600 / 3 / 512
local ORIGIN = 51200 / 3
local HUGE = 1e9
local R15, R30 = 32768, 1073741824
local STEPX, STEPY = { [0] = 1, 0, -1, 0 }, { [0] = 0, 1, 0, -1 }
local BASE = { 10, 8, 16, 10, 10, 10, 10 }
local TIGHT = { 15, 12, 24, 15, 15, 15, 15 }

----------------------------------------------------------------------------
-- The data
----------------------------------------------------------------------------

local function inflate(text)
  local U = C_EncodingUtil
  if type(U) ~= "table" or type(U.DecompressString) ~= "function" then return end
  local method = Enum and Enum.CompressionMethod and Enum.CompressionMethod.Zlib
  local ok, out = pcall(U.DecompressString, text, method or 1)
  return ok and type(out) == "string" and out or nil
end

local clock = 0
local loaded, nLoaded = {}, 0 -- key -> tile

local function dropOldest()
  local oldest, key
  for k, t in pairs(loaded) do if not oldest or t.used < oldest then oldest, key = t.used, k end end
  if key then loaded[key] = nil; nLoaded = nLoaded - 1 end
end

local function u16(s, p) local a, b = byte(s, p, p + 1); return a * 256 + b end
local function u24(s, p) local a, b, c = byte(s, p, p + 2); return (a * 256 + b) * 256 + c end

local function tile(world, tx, ty)
  local key = world * 4096 + ty * 64 + tx
  local t = loaded[key]
  clock = clock + 1
  if t then t.used = clock; return t end
  local m = ns.walkMaps and ns.walkMaps[world]
  local packed = m and m.tiles[ty * 64 + tx]
  local s = packed and inflate(packed)
  if not s then return end
  while nLoaded >= W.TILES do dropOldest() end
  W.stats.tiles = (W.stats.tiles or 0) + 1
  t = { s = s, used = clock, off = { [0] = 1 }, x0 = { [0] = 0 }, y0 = { [0] = 0 }, w = { [0] = 512 }, h = { [0] = 512 } }
  local n, p = u16(s, 262145), 262147
  for r = 1, n do
    t.x0[r], t.y0[r], t.w[r], t.h[r] = u16(s, p), u16(s, p + 2), u16(s, p + 4), u16(s, p + 6)
    t.off[r] = p + 8
    p = p + 8 + t.w[r] * t.h[r]
  end
  t.sheets, t.seams, t.rec = n, u24(s, p), p + 3
  loaded[key] = t
  nLoaded = nLoaded + 1
  return t
end

-- A cell's byte on sheet r (x, y 0-511 inside the tile); 0 = no way.
local function cellOf(t, r, x, y)
  if r == 0 then return byte(t.s, y * 512 + x + 1) end
  local x0, y0, w = t.x0[r], t.y0[r], t.w[r]
  if not x0 or x < x0 or y < y0 or x >= x0 + w or y >= y0 + t.h[r] then return 0 end
  return byte(t.s, t.off[r] + (y - y0) * w + x - x0)
end

-- The seam from a cell in direction k: the sheet it leads to, false = closed, nil = none written.
local function seam(t, r, c, k)
  local s, rec = t.s, t.rec
  local lo, hi = 0, t.seams - 1
  local want = (r * 262144 + c) * 4 + k
  while lo <= hi do
    local mid = floor((lo + hi) / 2)
    local p = rec + mid * 8
    local a, b, c1, c2, c3, d, e, f = byte(s, p, p + 7)
    local v = ((a * 256 + b) * 262144 + (c1 * 256 + c2) * 256 + c3) * 4 + d
    if v == want then
      local to = e * 256 + f
      return to ~= 65535 and to
    elseif v < want then lo = mid + 1 else hi = mid - 1 end
  end
end

-- One step from a cell (whole-map cell numbers): the sheet you arrive on, or nil.
local function step(world, gx, gy, r, k)
  local t = tile(world, floor(gx / 512), floor(gy / 512))
  if not t then return end
  local x, y = gx % 512, gy % 512
  local c = cellOf(t, r, x, y)
  if c == 0 then return end
  local X, Y = x + STEPX[k], y + STEPY[k]
  if c >= 16 then
    local to = seam(t, r, y * 512 + x, k)
    if to ~= nil then return to or nil end
  end
  if X >= 0 and Y >= 0 and X < 512 and Y < 512 then
    return cellOf(t, r, X, Y) ~= 0 and r or nil
  end
  local u = tile(world, floor((gx + STEPX[k]) / 512), floor((gy + STEPY[k]) / 512))
  return u and byte(u.s, (Y % 512) * 512 + X % 512 + 1) ~= 0 and 0 or nil
end

local graphs = {}
local function graph(world)
  local g = graphs[world]
  if g ~= nil then return g end
  local m = ns.walkMaps and ns.walkMaps[world]
  local s = m and inflate(m.graph)
  if not s then graphs[world] = false; return false end
  local n = u24(s, 1)
  g = { s = s, n = n, idx = 4 + n * 9, base = 4 + n * 9 + 65536 * 3, link = {} }
  for _, l in ipairs(m.links) do
    g.link[l[1]] = { to = l[2], cost = l[3] / CELL * 10, kind = l[4], label = l[5] }
    g.link[l[2]] = { to = l[1], cost = l[3] / CELL * 10, kind = l[4], label = l[5] }
  end
  graphs[world] = g
  return g
end

-- Is there a walking map for this continent (0 Eastern Kingdoms, 1 Kalimdor, 2991 Zephras Isle)?
function W.ready(world)
  if W.off or ns.db().noWalkMap or type(debugprofilestop) ~= "function" then return false end
  return graph(world) and true or false
end

----------------------------------------------------------------------------
-- The budget: every search runs inside one coroutine and stops when this frame's share is used.
----------------------------------------------------------------------------

local sliceEnd
local function breathe()
  if sliceEnd and debugprofilestop() >= sliceEnd then coroutine.yield() end
end

----------------------------------------------------------------------------
-- Inside one block of 128 x 128 cells
----------------------------------------------------------------------------

-- Scratch arrays, kept between searches (a fresh table each time was garbage by the megabyte).
-- An index is sheet * 16384 + row * 128 + column; `mark` says which search wrote it.
local dist, from, mark, closed, stamp = {}, {}, {}, {}, 0
local head, entry, nextOf, costOf = {}, {}, {}, {}

-- From one cell to `goal` (an index), or with `wanted` (index -> true) to all of those. Costs are
-- tenths of a cell, as in tools/walkmap. Returns the cost to `goal` (nil = no way).
local function block(t, bx, by, src, goal, wanted, nWanted)
  stamp = stamp + 1
  local s, me = t.s, stamp
  local gr, gy, gx
  if goal then gr = floor(goal / 16384); local c = goal % 16384; gy = floor(c / 128); gx = c % 128 end
  local nE, low, high = 1, 0, 0
  for i = 0, 1 do head[i] = nil end
  dist[src], mark[src], from[src] = 0, me, false
  entry[1], nextOf[1], costOf[1] = src, false, 0
  head[0] = 1
  local top, left = 0, nWanted or 0
  local pops = 0
  local cur = 0
  while cur <= top do
    local e = head[cur]
    if not e then
      cur = cur + 1
    else
      head[cur] = nextOf[e]
      local i, g = entry[e], costOf[e]
      if closed[i] ~= me and dist[i] == g then
        closed[i] = me
        if i == goal then
          for q = cur, top do head[q] = nil end
          return g
        end
        if wanted and wanted[i] then
          left = left - 1
          if left <= 0 then
            for q = cur, top do head[q] = nil end
            return g
          end
        end
        pops = pops + 1
        if pops % 48 == 0 then breathe() end
        local r = floor(i / 16384)
        local c = i - r * 16384
        local row = floor(c / 128)
        local col = c - row * 128
        local x, y = bx + col, by + row
        local b = cellOf(t, r, x, y)
        local seams = b >= 16
        -- the four straight steps: which sheet each leads to (nil = closed)
        local e0, e1, e2, e3
        if r == 0 then
          local p = y * 512 + x + 1
          e0 = x == 511 or byte(s, p + 1) ~= 0
          e1 = y == 511 or byte(s, p + 512) ~= 0
          e2 = x == 0 or byte(s, p - 1) ~= 0
          e3 = y == 0 or byte(s, p - 512) ~= 0
        else
          e0 = cellOf(t, r, x + 1, y) ~= 0
          e1 = cellOf(t, r, x, y + 1) ~= 0
          e2 = cellOf(t, r, x - 1, y) ~= 0
          e3 = cellOf(t, r, x, y - 1) ~= 0
        end
        local r0, r1, r2, r3
        if seams then
          local cell = y * 512 + x
          if not e0 or x == 511 then r0 = seam(t, r, cell, 0) end
          if not e1 or y == 511 then r1 = seam(t, r, cell, 1) end
          if not e2 or x == 0 then r2 = seam(t, r, cell, 2) end
          if not e3 or y == 0 then r3 = seam(t, r, cell, 3) end
        end
        local open = ((e0 or r0) and 1 or 0) + ((e1 or r1) and 1 or 0) + ((e2 or r2) and 1 or 0) + ((e3 or r3) and 1 or 0)
        b = b % 8
        local m = open < 4 and TIGHT[b] or BASE[b]
        for k = 0, 7 do
          local nx, ny, ok, to, len = col, row, false, r, 1
          if k == 0 then ok, nx, to = e0 or r0, col + 1, r0 or r
          elseif k == 1 then ok, ny, to = e1 or r1, row + 1, r1 or r
          elseif k == 2 then ok, nx, to = e2 or r2, col - 1, r2 or r
          elseif k == 3 then ok, ny, to = e3 or r3, row - 1, r3 or r
          else
            len = 1.4
            if k == 4 then ok, nx, ny = e0 and e1, col + 1, row + 1
            elseif k == 5 then ok, nx, ny = e0 and e3, col + 1, row - 1
            elseif k == 6 then ok, nx, ny = e2 and e1, col - 1, row + 1
            else ok, nx, ny = e2 and e3, col - 1, row - 1 end
            if ok and nx >= 0 and ny >= 0 and nx < 128 and ny < 128 then
              ok = cellOf(t, r, bx + nx, by + ny) ~= 0
            end
          end
          if ok and nx >= 0 and ny >= 0 and nx < 128 and ny < 128 then
            local j = to * 16384 + ny * 128 + nx
            local ng = g + floor(len * m)
            if mark[j] ~= me or ng < dist[j] then
              mark[j], dist[j], from[j] = me, ng, i
              local f = ng
              if goal then
                local dx, dy = abs(nx - gx), abs(ny - gy)
                f = ng + floor(dx > dy and 8 * dx + 3.2 * dy or 8 * dy + 3.2 * dx)
                if f < cur then f = cur end
              end
              if f > top then
                for q = top + 1, f do head[q] = nil end
                top = f
              end
              nE = nE + 1
              entry[nE], nextOf[nE], costOf[nE] = j, head[f] or false, ng
              head[f] = nE
            end
          end
        end
      end
    end
  end
end

----------------------------------------------------------------------------
-- The gates
----------------------------------------------------------------------------

local function gate(g, id)
  local a, b, c, d, k, e, f, h, i = byte(g.s, 4 + id * 9, 12 + id * 9)
  return a * 256 + b, c * 256 + d, k % 4, e * 256 + f, h * 256 + i, floor(k / 4) -- column, row, kind, sheet before, sheet after, piece
end

local function blockID(gx, gy) return floor(gy / 128) * 256 + floor(gx / 128) end

-- A gate's cell on the side of block c: column, row, sheet.
local function side(g, id, c)
  local gx, gy, k, a, b = gate(g, id)
  if k >= 2 or blockID(gx, gy) == c then return gx, gy, a end
  return gx + (k == 0 and 1 or 0), gy + (k == 1 and 1 or 0), b
end

local function blockGates(g, c) -- count, position of the IDs, position of the costs
  local off = u24(g.s, g.idx + c * 3)
  if off == 0 then return 0 end
  local p = g.base + off - 1
  local n = u16(g.s, p)
  return n, p + 2, p + 2 + n * 3
end

local function octile(ax, ay, bx, by)
  local dx, dy = abs(ax - bx), abs(ay - by)
  return dx > dy and 10 * dx + 4 * dy or 10 * dy + 4 * dx
end

local score, came, seen, shut, pass = {}, {}, {}, {}, 0
local heapF, heapN, heapSize = {}, {}, 0
local function push(f, n)
  heapSize = heapSize + 1
  local i = heapSize
  while i > 1 do
    local p = floor(i / 2)
    if heapF[p] <= f then break end
    heapF[i], heapN[i] = heapF[p], heapN[p]
    i = p
  end
  heapF[i], heapN[i] = f, n
end
local function pop()
  local f, n = heapF[1], heapN[1]
  local lf, ln = heapF[heapSize], heapN[heapSize]
  heapSize = heapSize - 1
  local i = 1
  while true do
    local c = i * 2
    if c > heapSize then break end
    if c < heapSize and heapF[c + 1] < heapF[c] then c = c + 1 end
    if heapF[c] >= lf then break end
    heapF[i], heapN[i] = heapF[c], heapN[c]
    i = c
  end
  heapF[i], heapN[i] = lf, ln
  return f, n
end

-- starts / goals: gate -> cost to or from it. Returns the gates in order and the cost.
local function across(g, starts, goals, tx, ty, direct)
  pass = pass + 1
  local me, best, bestN = pass, direct or HUGE, nil
  heapSize = 0
  local s = g.s
  local function reach(n, cost, prev)
    if seen[n] == me and score[n] <= cost then return end
    seen[n], score[n], came[n] = me, cost, prev
    local gx, gy = gate(g, n)
    push(cost + octile(gx, gy, tx, ty) * 0.8, n)
  end
  for n, cost in pairs(starts) do reach(n, cost, false) end
  local pops = 0
  while heapSize > 0 do
    local f, n = pop()
    if f >= best then break end
    if shut[n] ~= me then
      shut[n] = me
      local cost = score[n]
      if goals[n] and cost + goals[n] < best then best, bestN = cost + goals[n], n end
      pops = pops + 1
      if pops % 12 == 0 then breathe() end
      local gx, gy, k = gate(g, n)
      local first = blockID(gx, gy)
      local second = k == 0 and blockID(gx + 1, gy) or k == 1 and blockID(gx, gy + 1) or nil
      for turn = 1, second and 2 or 1 do
        local c = turn == 1 and first or second
        local count, ids, costs = blockGates(g, c)
        local me2
        for i = 0, count - 1 do if u24(s, ids + i * 3) == n then me2 = i; break end end
        if me2 then
          local ax, ay = gx, gy
          if turn == 2 then ax, ay = gx + (k == 0 and 1 or 0), gy + (k == 1 and 1 or 0) end
          for i = 0, count - 1 do
            if i ~= me2 then
              local a, b = min(i, me2), max(i, me2)
              local v = byte(s, costs + a * (2 * count - a - 1) / 2 + b - a - 1)
              if v < 255 then
                local o = u24(s, ids + i * 3)
                if shut[o] ~= me then
                  local bx, by = side(g, o, c)
                  reach(o, cost + octile(ax, ay, bx, by) * 0.8 + v * 20 + 10, n)
                end
              end
            end
          end
        end
      end
      local l = g.link[n]
      if l and shut[l.to] ~= me then reach(l.to, cost + l.cost, n) end
    end
  end
  W.stats.gates = pops
  if best >= HUGE then return end
  local list = {}
  while bestN do table.insert(list, 1, bestN); bestN = came[bestN] end
  return list, best
end

----------------------------------------------------------------------------
-- Straight lines
----------------------------------------------------------------------------

local function weight(world, gx, gy, r)
  local t = tile(world, floor(gx / 512), floor(gy / 512))
  local x, y = gx % 512, gy % 512
  local b = t and cellOf(t, r, x, y) or 0
  if b == 0 then return end
  local m = BASE[b % 8]
  if x > 0 and y > 0 and x < 511 and y < 511 and b < 16 and (cellOf(t, r, x + 1, y) == 0 or cellOf(t, r, x - 1, y) == 0
      or cellOf(t, r, x, y + 1) == 0 or cellOf(t, r, x, y - 1) == 0) then m = TIGHT[b % 8] end
  return m
end

-- Walk straight from one cell to another: the sheet you end on and what it costs, or nil.
local function straight(world, ax, ay, r, bx, by, limit)
  local dx, dy = abs(bx - ax), abs(by - ay)
  local n = dx + dy
  if n == 0 then return r, 0 end
  local len = sqrt(dx * dx + dy * dy)
  local per = len / n
  local kx, ky = bx >= ax and 0 or 2, by >= ay and 1 or 3
  local x, y, cost = ax, ay, 0
  local ix, iy = 0, 0
  for _ = 1, n do
    local m = weight(world, x, y, r)
    if not m then return end
    cost = cost + m * per
    if limit and cost > limit then return end
    local k
    if (1 + 2 * ix) * dy < (1 + 2 * iy) * dx then k = kx; ix = ix + 1 else k = ky; iy = iy + 1 end
    r = step(world, x, y, r, k)
    if not r then return end
    x, y = x + STEPX[k], y + STEPY[k]
  end
  return r, cost
end

----------------------------------------------------------------------------
-- Spots and storeys
----------------------------------------------------------------------------

local function toCell(north, west) return floor((ORIGIN - west) / CELL), floor((ORIGIN - north) / CELL) end
local function toWorld(gx, gy) return ORIGIN - (gy + 0.5) * CELL, ORIGIN - (gx + 0.5) * CELL end
W.toCell, W.toWorld = toCell, toWorld

-- Which storey a spot is on when several lie over each other. The data lists the places near which
-- someone stands on another sheet than the lowest-numbered one (m.floors, per 32 x 32 cells: four
-- bytes each, column, row, sheet): the closest within HINT cells decides.
local HINT = 10
local function hinted(world, gx, gy)
  local m = ns.walkMaps and ns.walkMaps[world]
  local f = m and m.floors
  if not f then return end
  local best, bx, by, br = HINT + 1, nil, nil, nil
  for cy = floor((gy - HINT) / 32), floor((gy + HINT) / 32) do
    for cx = floor((gx - HINT) / 32), floor((gx + HINT) / 32) do
      local list = f[cy * 1024 + cx]
      for i = 1, list and #list or 0, 4 do
        local a, b, c, d = byte(list, i, i + 3)
        local x, y = cx * 32 + a - 65, cy * 32 + b - 65
        local away = max(abs(x - gx), abs(y - gy))
        if away < best then best, bx, by, br = away, x, y, (c - 65) * 64 + d - 65 end
      end
    end
  end
  return bx, by, br
end

-- Cells to try for a spot, best guess first: { x, y, sheet } in a row. `inside` true / false / nil
-- (unknown) is whether the spot is under a roof, `sheet` the one you were on a moment ago.
local SPOTS = 6
local function spots(world, gx, gy, reach, inside, sheet, goal)
  local list, n, seenSheet = {}, 0, {}
  local function add(x, y, q)
    local key = q + floor(x / 512) * 1e5 + floor(y / 512) * 1e7
    if n >= SPOTS or seenSheet[key] then return end
    seenSheet[key] = true
    n = n + 1
    list[n] = { x, y, q }
  end
  local function at(x, y, want)
    local t = tile(world, floor(x / 512), floor(y / 512))
    if not t then return end
    for q = 0, t.sheets do
      local b = cellOf(t, q, x % 512, y % 512)
      if b ~= 0 and (want == nil or (b % 16 >= 8) == want) then add(x, y, q) end
    end
  end
  local t = tile(world, floor(gx / 512), floor(gy / 512))
  if sheet and t and cellOf(t, sheet, gx % 512, gy % 512) ~= 0 then add(gx, gy, sheet) end
  if goal or n == 0 then
    local hx, hy, hr = hinted(world, gx, gy)
    local u = hr and tile(world, floor(hx / 512), floor(hy / 512))
    local c = u and cellOf(u, hr, hx % 512, hy % 512) or 0
    if c ~= 0 then
      if goal then
        add(hx, hy, hr)
      elseif inside == nil or (c % 16 >= 8) == inside then
        -- you: the storey someone stands on beside you, from your own cell if it reaches there
        local d = cellOf(t or u, hr, gx % 512, gy % 512)
        if t == u and d ~= 0 then add(gx, gy, hr) else add(hx, hy, hr) end
      end
    end
  end
  if inside ~= nil then at(gx, gy, inside) end
  at(gx, gy)
  local found
  for d = 1, reach do
    if n > 0 and d > 12 or found and d > found + 6 then break end
    for o = -d, d do
      at(gx + o, gy - d); at(gx + o, gy + d)
      if o > -d and o < d then at(gx - d, gy + o); at(gx + d, gy + o) end
    end
    if n > 0 and not found then found = d end
    if n >= SPOTS then break end
    breathe()
  end
  return list
end

----------------------------------------------------------------------------
-- One search
----------------------------------------------------------------------------

local function indexIn(bx, by, gx, gy, r) return r * 16384 + (gy % 512 - by) * 128 + gx % 512 - bx end

-- What it costs from a cell to each gate of its block (and to `also`, an index in the same block).
local function toGates(g, world, gx, gy, r, also)
  local c = blockID(gx, gy)
  local t = tile(world, floor(gx / 512), floor(gy / 512))
  local bx, by = floor(gx % 512 / 128) * 128, floor(gy % 512 / 128) * 128
  local n, ids = blockGates(g, c)
  local wanted, list, count = {}, {}, 0
  for i = 0, n - 1 do
    local id = u24(g.s, ids + i * 3)
    local x, y, sheet = side(g, id, c)
    local j = indexIn(bx, by, x, y, sheet)
    list[id] = j
    if not wanted[j] then wanted[j] = true; count = count + 1 end
  end
  if also and not wanted[also] then wanted[also] = true; count = count + 1 end
  local out = {}
  if count == 0 then return out end
  block(t, bx, by, indexIn(bx, by, gx, gy, r), nil, wanted, count)
  for id, j in pairs(list) do if mark[j] == stamp and closed[j] == stamp then out[id] = dist[j] end end
  return out, also and closed[also] == stamp and dist[also] or nil
end

-- The cells from one to the other inside a block, appended to `path` (x, y, sheet, cost so far).
local function trace(world, path, ax, ay, ar, bx, by, br)
  local t = tile(world, floor(ax / 512), floor(ay / 512))
  local ox, oy = floor(ax % 512 / 128) * 128, floor(ay % 512 / 128) * 128
  local goal = indexIn(ox, oy, bx, by, br)
  local cost = block(t, ox, oy, indexIn(ox, oy, ax, ay, ar), goal)
  local n = path.n
  local X, Y = floor(ax / 512) * 512 + ox, floor(ay / 512) * 512 + oy
  if not cost then -- not on the same side after all: draw it straight
    for i, v in ipairs({ { ax, ay, ar }, { bx, by, br } }) do
      n = n + 1
      path.x[n], path.y[n], path.r[n] = v[1], v[2], v[3]
      path.c[n] = (path.c[n - 1] or 0) + (i == 2 and octile(ax, ay, bx, by) or 0)
    end
    path.n = n
    return false
  end
  local count, i = 0, goal
  while i do count = count + 1; i = from[i] end
  local base = path.c[n] or 0
  i = goal
  for k = n + count, n + 1, -1 do
    local r = floor(i / 16384)
    local c = i - r * 16384
    path.x[k], path.y[k], path.r[k], path.c[k] = X + c % 128, Y + floor(c / 128), r, base + dist[i]
    i = from[i]
  end
  path.n = n + count
  return true
end

-- Pull the cells from `first` to `last` tight: corners appended to `out` (x, y, sheet).
local function tighten(world, path, first, last, out)
  local a = first
  local px, py, pr, pc = path.x, path.y, path.r, path.c
  while a < last do
    local good, hop = a + 1, 4
    local lo, hi
    while true do
      local b = min(last, a + hop)
      local r = straight(world, px[a], py[a], pr[a], px[b], py[b], (pc[b] - pc[a]) * 1.03 + 6)
      breathe()
      if r == pr[b] then
        good = b
        if b == last then break end
        hop = hop * 2
      else hi = b; break end
    end
    if hi then
      lo = good
      while hi - lo > 2 do
        local b = floor((lo + hi) / 2)
        local r = straight(world, px[a], py[a], pr[a], px[b], py[b], (pc[b] - pc[a]) * 1.03 + 6)
        breathe()
        if r == pr[b] then lo = b else hi = b end
      end
      good = max(good, lo)
    end
    a = good
    out.n = out.n + 1
    out.x[out.n], out.y[out.n], out.r[out.n] = px[a], py[a], pr[a]
  end
end

local function corners(x, y, r) return { n = 1, x = { x }, y = { y }, r = { r }, link = {} } end

-- Corners to a line in world yards: { n, north[], west[], left[] (yards still to go from there),
-- link[i] = { kind, label } (the piece from i to i + 1 is a lift or a portal) }.
local function finish(out, world, rough)
  local line = { n = out.n, world = world, north = {}, west = {}, left = {}, link = out.link, sheet = out.r, rough = rough }
  for i = 1, out.n do line.north[i], line.west[i] = toWorld(out.x[i], out.y[i]) end
  local left = 0
  line.left[out.n] = 0
  for i = out.n - 1, 1, -1 do
    local a, b = line.north[i] - line.north[i + 1], line.west[i] - line.west[i + 1]
    left = left + (out.link[i] and out.link[i].yards or sqrt(a * a + b * b))
    line.left[i] = left
  end
  return line
end

-- The way from a cell to a cell. publish(line) may be called early with a rougher line.
local find

-- No spot of the two lists hangs together: one of them stands on a ledge, a platform or a tower floor
-- the map has no way onto. Lead to (or from) the closest ground beside it that the other can reach.
local RINGS = { 2, 4, 7, 10, 14, 18, 22 }
local RING_X = { [0] = 1, 1, 0, -1, -1, -1, 0, 1 }
local RING_Y = { [0] = 0, 1, 1, 1, 0, -1, -1, -1 }
local function aside(g, world, from, to, publish)
  local function joins(list)
    local have = {}
    for _, a in ipairs(list) do
      for id in pairs(toGates(g, world, a[1], a[2], a[3])) do
        local p = select(6, gate(g, id))
        if p < 63 and not have[p] then have[p] = a end -- 63 = the small ones, all in one number
      end
    end
    return have
  end
  local function beside(list, have)
    local c = list[1]
    for _, d in ipairs(RINGS) do
      for k = 0, 7 do
        local x, y = c[1] + RING_X[k] * d, c[2] + RING_Y[k] * d
        local t = tile(world, floor(x / 512), floor(y / 512))
        for q = 0, t and t.sheets or -1 do
          if cellOf(t, q, x % 512, y % 512) ~= 0 then
            for id in pairs(toGates(g, world, x, y, q)) do
              local other = have[select(6, gate(g, id))]
              if other then return { x, y, q }, other end
            end
            breathe()
          end
        end
      end
    end
  end
  local b, a = beside(to, joins(from))
  if not b then a, b = beside(from, joins(to)) end
  if not b then return nil, "no way" end
  W.stats.aside = (W.stats.aside or 0) + 1
  return find(world, a[1], a[2], a[3], b[1], b[2], b[3], publish)
end

function find(world, ax, ay, ar, bx, by, br, publish)
  local g = graph(world)
  if not g then return nil, "no map" end
  if type(ax) == "table" then -- lists of cells to try: the first pair the ground joins
    local from, to = ax, ay
    publish = ar
    local pieces, goals = {}, {}
    for _, a in ipairs(from) do
      for j, b in ipairs(to) do
        if abs(a[1] - b[1]) + abs(a[2] - b[2]) < 60 and straight(world, a[1], a[2], a[3], b[1], b[2]) == b[3] then
          return find(world, a[1], a[2], a[3], b[1], b[2], b[3], publish)
        end
        goals[j] = goals[j] or toGates(g, world, b[1], b[2], b[3])
      end
      local starts = toGates(g, world, a[1], a[2], a[3])
      for id in pairs(starts) do pieces[select(6, gate(g, id))] = true end
      for j, b in ipairs(to) do
        local joined = false
        for id in pairs(goals[j]) do if pieces[select(6, gate(g, id))] then joined = true end end
        if joined or (next(starts) == nil and blockID(a[1], a[2]) == blockID(b[1], b[2])) then
          local line, why = find(world, a[1], a[2], a[3], b[1], b[2], b[3], publish)
          if line then return line end
          W.stats.retries = (W.stats.retries or 0) + 1
        end
      end
      for k in pairs(pieces) do pieces[k] = nil end
    end
    return aside(g, world, from, to, publish)
  end
  -- in plain sight
  if abs(ax - bx) + abs(ay - by) < 220 then
    local r, cost = straight(world, ax, ay, ar, bx, by)
    if r == br and cost <= octile(ax, ay, bx, by) * 1.1 + 6 then
      local out = corners(ax, ay, ar)
      out.n = 2
      out.x[2], out.y[2], out.r[2] = bx, by, br
      return finish(out, world)
    end
  end
  local same = blockID(ax, ay) == blockID(bx, by)
  local ox, oy = floor(ax % 512 / 128) * 128, floor(ay % 512 / 128) * 128
  local starts, direct = toGates(g, world, ax, ay, ar, same and indexIn(ox, oy, bx, by, br) or nil)
  local goals = toGates(g, world, bx, by, br)
  local gates, cost = across(g, starts, goals, bx, by, direct)
  if not gates then return nil, "no way" end

  -- the legs: from cell to cell inside one block each
  local legs, cx, cy, cr = {}, ax, ay, ar
  local c = blockID(ax, ay)
  for _, id in ipairs(gates) do
    local gx, gy, k = gate(g, id)
    local last = legs[#legs]
    if last and last.linkFrom == id then
      -- already there: the other end of a lift
    else
      local x, y, r = side(g, id, c)
      legs[#legs + 1] = { cx, cy, cr, x, y, r }
      if k < 2 then
        local home = blockID(gx, gy)
        c = home ~= c and home or blockID(gx + (k == 0 and 1 or 0), gy + (k == 1 and 1 or 0))
        cx, cy, cr = side(g, id, c)
      else
        cx, cy, cr = x, y, r
      end
    end
    local l = g.link[id]
    local nextGate = gates[_ + 1]
    if l and nextGate == l.to then
      local x, y, _, r = gate(g, l.to)
      legs[#legs + 1] = { cx, cy, cr, x, y, r, link = l, linkFrom = l.to }
      cx, cy, cr, c = x, y, r, blockID(x, y)
    end
  end
  legs[#legs + 1] = { cx, cy, cr, bx, by, br }

  -- a first rough line through the gates, for a long way
  if publish and #legs > 6 then
    local out = corners(ax, ay, ar)
    for _, l in ipairs(legs) do
      out.n = out.n + 1
      out.x[out.n], out.y[out.n], out.r[out.n] = l[4], l[5], l[6]
      if l.link then out.link[out.n - 1] = { kind = l.link.kind, label = l.link.label, yards = l.link.cost * CELL / 10 } end
    end
    publish(finish(out, world, true))
  end

  -- cell by cell, pulled tight as it goes: the last corner is pulled again with the next legs
  local out = corners(ax, ay, ar)
  local path = { n = 0, x = {}, y = {}, r = {}, c = {} }
  local function flush()
    if path.n > 1 then tighten(world, path, 1, path.n, out) end
    path = { n = 0, x = {}, y = {}, r = {}, c = {} }
  end
  for i, l in ipairs(legs) do
    if l.link then
      flush()
      out.n = out.n + 1
      out.x[out.n], out.y[out.n], out.r[out.n] = l[4], l[5], l[6]
      if l.link.kind ~= "gap" then
        out.link[out.n - 1] = { kind = l.link.kind, label = l.link.label, yards = l.link.cost * CELL / 10 }
      end
    elseif l[1] ~= l[4] or l[2] ~= l[5] or l[3] ~= l[6] then
      trace(world, path, l[1], l[2], l[3], l[4], l[5], l[6])
    end
    if publish and i == 6 and #legs > 14 then
      -- the first stretch in full while the rest is still rough
      local early = { n = out.n, x = {}, y = {}, r = {}, link = {} }
      for q = 1, out.n do early.x[q], early.y[q], early.r[q], early.link[q] = out.x[q], out.y[q], out.r[q], out.link[q] end
      if path.n > 1 then tighten(world, path, 1, path.n, early) end
      for q = 7, #legs do
        local m = legs[q]
        early.n = early.n + 1
        early.x[early.n], early.y[early.n], early.r[early.n] = m[4], m[5], m[6]
        if m.link then early.link[early.n - 1] = { kind = m.link.kind, label = m.link.label, yards = m.link.cost * CELL / 10 } end
      end
      publish(finish(early, world, true))
    end
  end
  flush()
  local line = finish(out, world)
  line.cost = cost
  return line
end
W.find = find -- for the tests: call it outside a slice and it runs to its end

-- From one world spot to another, all at once (tests and tools only).
function W.findWorld(world, n1, w1, n2, w2, fromInside, toInside)
  local gx, gy = toCell(n1, w1)
  local a = spots(world, gx, gy, 48, fromInside)
  gx, gy = toCell(n2, w2)
  local b = spots(world, gx, gy, 48, toInside, nil, true)
  if not (a[1] and b[1]) then return nil, "off the map" end
  return find(world, a, b)
end

----------------------------------------------------------------------------
-- The search, a slice a frame
----------------------------------------------------------------------------

local driver, thread, job
local FAIL_KEEP = 60    -- seconds a goal without a way is left to the older navigation
local HALF_SECOND = 0.5

local function stop()
  thread, job = nil, nil
  if driver then driver:Hide() end
end
W.cancel = stop

local function slice()
  if not thread then return stop() end
  local t0 = debugprofilestop()
  sliceEnd = t0 + W.SLICE_MS
  local mine = job
  local ok, line, why = coroutine.resume(thread)
  sliceEnd = nil
  local S, ms = W.stats, debugprofilestop() - t0
  S.slices, S.ms, S.worst = S.slices + 1, S.ms + ms, max(S.worst, ms)
  if job ~= mine then return end
  if not ok then
    S.error = tostring(line)
    stop()
    mine.done(nil, "error")
  elseif coroutine.status(thread) == "dead" then
    stop()
    if line then S.done = S.done + 1 else S.failed = S.failed + 1 end
    mine.done(line, why)
  end
end

-- Look for the way between two world spots: done(line, why) when it's found, early(line) with a
-- rougher one on the way there. A newer call takes the place of the one running.
local function search(world, from, to, done, early)
  W.stats.jobs = W.stats.jobs + 1
  job = { done = done }
  thread = coroutine.create(function()
    local gx, gy = toCell(from.north, from.west)
    local a = spots(world, gx, gy, 24, from.inside, from.sheet)
    gx, gy = toCell(to.north, to.west)
    local b = spots(world, gx, gy, 48, to.inside, nil, true)
    if not (a[1] and b[1]) then return nil, "off the map" end
    return find(world, a, b, early)
  end)
  if not driver then
    driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", function()
      if ns.perfRun then ns.perfRun("Walk.lua search", slice) else slice() end
    end)
  end
  driver:Show()
end

----------------------------------------------------------------------------
-- Following a line
----------------------------------------------------------------------------

local cur         -- the goal being followed: { world, north, west, inside, line, i, asked, ... }
local failed = {} -- "world:north:west" -> when its search found no way
local me = {}     -- your last known cell and sheet

local function goalKey(world, north, west) return world .. ":" .. floor(north / 8) .. ":" .. floor(west / 8) end

local function underRoof()
  if type(IsIndoors) ~= "function" then return end
  local ok, yes = pcall(IsIndoors)
  if ok and not (issecretvalue and issecretvalue(yes)) then return yes and true or false end
end

-- The storey you stand on: walked on from the last cell it was known at, else the line's own.
local function onFoot(world, north, west)
  local gx, gy = toCell(north, west)
  if me.world == world and me.gx == gx and me.gy == gy then return me.r end
  local r
  if me.world == world and me.r and abs(gx - me.gx) + abs(gy - me.gy) <= 40 then
    r = straight(world, me.gx, me.gy, me.r, gx, gy)
  end
  me.world, me.gx, me.gy, me.r = world, gx, gy, r
  return r
end

-- Yards from a spot to the piece of the line from corner i to i + 1, and how far along it that is.
local function piece(line, i, north, west)
  local an, aw = line.north[i], line.west[i]
  local dn, dw = line.north[i + 1] - an, line.west[i + 1] - aw
  local len2 = dn * dn + dw * dw
  local u = len2 > 0 and ((north - an) * dn + (west - aw) * dw) / len2 or 0
  u = max(0, min(1, u))
  local a, b = an + dn * u - north, aw + dw * u - west
  return sqrt(a * a + b * b), u
end

local function yardsTo(line, i, north, west)
  local a, b = line.north[i] - north, line.west[i] - west
  return sqrt(a * a + b * b)
end

-- Where on the line you are: the piece you walk on (never back along it while that fits nearly as
-- well), and how far beside it.
local AHEAD, JUMP, TURN = 4, 6, 4
local function locate(line, at, north, west)
  local best, off
  for i = 1, line.n - 1 do
    local d = piece(line, i, north, west)
    if i < at or i > at + AHEAD then d = d + JUMP end
    if not off or d < off - 0.01 or (d < off + 1 and i > best and i <= at + AHEAD) then best, off = i, d end
  end
  if best and (best < at or best > at + AHEAD) then off = off - JUMP end
  return best or 1, off or 0
end

-- A map the client knows whose percents reach over the whole continent: corners are kept as spots
-- on it, so everything that places a spot can place a corner.
local frames = {}
local function frameOf(world)
  if frames[world] == nil then
    local best, size = false, 0
    for id, w in pairs(ns.questWorld or {}) do
      if w[1] == world and w[4] > size then best, size = id, w[4] end
    end
    frames[world] = best
  end
  return frames[world]
end

local function asSpots(line)
  local map = frameOf(line.world)
  local w = map and ns.questWorld[map]
  if not w then return end
  line.spots = {}
  for i = 1, line.n do
    line.spots[i] = { map = map, x = (w[3] - line.west[i]) / w[5] * 100, y = (w[2] - line.north[i]) / w[4] * 100, leg = true, corner = true }
  end
  return line
end

-- Called with your spot and the goal's as often as the arrow looks (world yards). Returns the line
-- once there is one: aim = the corner to walk to (a spot), yards = what's left along it, and
-- `link` when the next thing is a lift or a portal close by. Nil while the first search runs, when
-- there is no way, or no map for this continent: point straight at the goal then.
local result = {}
function W.follow(world, north, west, toNorth, toWest, inside)
  if not W.ready(world) then cur = nil; return end
  local now = GetTime()
  local key = goalKey(world, toNorth, toWest)
  if not cur or cur.key ~= key then
    stop()
    if failed[key] and now - failed[key] < FAIL_KEEP then cur = nil; return end
    cur = { key = key, world = world, i = 1, asked = -HUGE }
  end
  local c = cur
  c.north, c.west, c.inside = toNorth, toWest, inside
  local sheet = onFoot(world, north, west)
  local line = c.line
  local off = 0
  if line then
    c.i, off = locate(line, c.i, north, west)
    if off > 150 then line, c.line = nil, nil end -- a hearth, a summons, a flight
  end
  local lost = not line or off > W.OFF_PATH
  -- beside the line with a corner ahead in plain sight: walk on from here, no new search
  if lost and line and off < 40 and sheet and not thread then
    local gx, gy = toCell(north, west)
    for k = min(c.i + 3, line.n), c.i + 1, -1 do
      local clear = k == c.i + 1 or not (line.link[c.i] or line.link[c.i + 1] or line.link[c.i + 2])
      local x, y = toCell(line.north[k], line.west[k])
      if clear and abs(x - gx) + abs(y - gy) < 160 and not line.link[k - 1] then
        local r, cost = straight(world, gx, gy, sheet, x, y)
        if r == line.sheet[k] and cost <= octile(gx, gy, x, y) * 1.15 + 10 then
          line.north[k - 1], line.west[k - 1], line.sheet[k - 1] = north, west, sheet
          line.left[k - 1] = yardsTo(line, k, north, west) + line.left[k]
          asSpots(line)
          c.i, c.off, off, lost = k - 1, nil, 0, false
          W.stats.joined = (W.stats.joined or 0) + 1
          break
        end
      end
    end
  end
  if line and off <= 3 and not me.r then me.r = line.sheet[c.i]; sheet = me.r end
  -- not for a wobble round a tree: half a second beside the line first
  if not lost then c.off = nil elseif not c.off then c.off = now end
  if lost and not thread and now - c.asked >= W.REPLAN and (not line or now - c.off >= HALF_SECOND) then
    c.asked = now
    local roof = underRoof()
    search(world, { north = north, west = west, sheet = sheet, inside = roof }, c, function(found, why)
      if cur ~= c then return end
      c.why = why
      if found then
        c.line, c.i, c.off = asSpots(found), 1, nil
      else
        failed[key] = GetTime()
        c.line = nil
      end
    end, function(rough)
      if cur == c and not c.line then c.line, c.i = asSpots(rough), 1 end
    end)
  end
  if not line then return end

  local i = c.i
  -- close to a corner the arrow already turns to the next one
  while i + 1 < line.n and not line.link[i] and yardsTo(line, i + 1, north, west) <= TURN do i = i + 1 end
  result.link = nil
  for k = i, min(i + 3, line.n - 1) do
    local l = line.link[k]
    if l and line.left[i] - line.left[k] + yardsTo(line, min(i + 1, k), north, west) < 90 then result.link = l; break end
  end
  result.line, result.i, result.aim = line, i + 1, line.spots[i + 1]
  result.yards = yardsTo(line, i + 1, north, west) + line.left[i + 1]
  result.off, result.rough = off, line.rough
  return result
end

-- False when this goal is known to have no way on foot (the older roads and passes lead there).
function W.canReach(world, north, west)
  local at = failed[goalKey(world, north, west)]
  return not (at and GetTime() - at < FAIL_KEEP)
end

function W.forget() -- a setting changed, or you chose to look again
  stop()
  cur, failed = nil, {}
end

function W.busy() return thread ~= nil end

function ns.walkDebugLines()
  local S = W.stats
  local have = {}
  for id in pairs(ns.walkMaps or {}) do have[#have + 1] = id end
  table.sort(have)
  local able = type(C_EncodingUtil) == "table" and type(C_EncodingUtil.DecompressString) == "function"
  return { "walking map: " .. (ns.db().noWalkMap and "off" or not able and "no decompressor in this client" or #have == 0 and "no data" or "on")
      .. ", continents " .. table.concat(have, " ") .. ", tiles open " .. nLoaded .. " (read " .. (S.tiles or 0) .. ")",
    "walking searches: " .. S.jobs .. ", found " .. S.done .. ", no way " .. S.failed .. ", " .. floor(S.ms) .. " ms in "
      .. S.slices .. " slices, longest " .. string.format("%.1f", S.worst) .. " ms" .. (S.error and (", error " .. S.error) or ""),
    "walking line: " .. (cur and cur.line and (cur.line.n .. " corners, at " .. cur.i .. ", " .. floor(cur.line.left[1]) .. " yd"
      .. (cur.line.rough and " (rough)" or "")) or cur and (thread and "searching" or "none, " .. tostring(cur.why)) or "none")
      .. ", storey " .. tostring(me.r) }
end
