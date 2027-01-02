# The walking map

`WalkData0.lua` (Eastern Kingdoms), `WalkData1.lua` (Kalimdor) and `WalkData2991.lua` (Zephras Isle) are
generated from the game client's own terrain, buildings and doodads. `Walk.lua` finds the way on them.
Redo them after a patch that changes the land (a new build's map files), not for every hotfix.

None of this comes from another add-on.

## Steps

Run everything in an empty work folder with the scripts copied in, never inside the repo.

1. On a PC with the game (`CASC` = its `Data` folder, read only): `ext.py a 0..3`, `ext.py w 0..3`, `ext.py m`
   (terrain, buildings, models; each call stops after 160 s and prints "more" when there is more to do),
   then `slim.py 0..3` (drops the textures, keeps which cells are road). `lq.py` prints the liquid types
   behind `liq.json`. Put the `slim` folder and `out/m2` in the work folder as `geo/`.
2. `spawn.npy` (entry, id, map, north, west, height of every creature) and `go.pkl` (`go.py`: the objects) come
   from a Classic server database dump. Only heights are used: which storey someone stands on, and which
   enclosed floors matter.
3. Build the libraries: `mkdir so; for f in vox voxf rescue conn nav; do g++ -O3 -march=native -fopenmp -shared -fPIC $f.cpp -o so/$f.so; done`
4. `prep.py` (every place you can stand, `vx/`), then per map `conn.py M` (floors joined, `rootsM.npy`), `fine.py M`
   (doors and stairs a one yard grid closes, on half a yard, `vy/`), `conn.py M fixed`.
5. `mk.py M` (about 3 minutes and 8 GB: one map at a time), then `emit.py OUT 0 1 2991` and copy the files here.

`ugap.py M` lists closed-off pieces with somebody in them and the nearest way out, `un.py M` the joins in a map.

`HAND` in `mk.py` holds the lifts and portals (north, west, height of both ends). `prep.py` takes the steepness,
step height and headroom; costs are in `nav.cpp` and must equal `BASE` / `TIGHT`
in Walk.lua: road 0.8, ground 1, water 3, the water's edge 16 (each way in or out: you lose your mount), beside an
obstacle x 1.5 (not the edge). `gates` gives a bank its own gate beside the water's, and keeps dry ones first.
`mk.py` needs about 8 GB for itself: nothing else beside it.

## The format (big-endian)

Cells are 1600 / 3 / 512 yd. Column = (17066.67 - west) / cell, row = (17066.67 - north) / cell, a tile is 512 x 512.

- Tile: 262,144 bytes of cells (sheet 0), the number of extra sheets (other storeys) and each one's x, y, width,
  height (two bytes each) and cells, then the seams between sheets. A cell's byte: 0 = no way, bits 0-2 the kind
  of ground, bit 3 under a roof, the upper four the ways out.
- Graph: gates on the borders of 128-cell blocks (position, kind and piece, sheets on both sides), an index per
  block, and the walking cost between every two gates of a block.
- `floors`: where someone stands on another storey than the lowest-numbered sheet.
- `links`: lifts, portals and small gaps.

The files hold raw bytes inside Lua strings: `.gitattributes` keeps git from touching line ends.
Bytes 0, 1, 10, 13, 26 and 127 are written as escapes: the release packager passes every `.lua` file through bash,
which drops them (v0.38.37 nearly shipped a broken map; the harness checks).
