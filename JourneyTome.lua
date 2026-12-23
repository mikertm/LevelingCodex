-- JourneyTome.lua: what makes the Story a storybook (J.tome, To; after JourneyAlmanac.lua).
--   pictures   every chapter gets a woodcut of the weightiest thing that happened in it (To.SCENE: moment
--              kind -> a plate of Art.lua's A.PLATES, tools/uitales.py) with a caption in the narrator's
--              voice (To.CAPTIONS; To.NAMED when the moment names somebody); To.sceneOf(l, events) ->
--              scene, moment, the runner-up. A chapter passes over the picture its neighbour already shows.
--   borders    To.border(U, C, land, y, w): the band that suits a land's climate (A.SHEETS.borders)
--   the parts  the book is in six parts of ten levels (J.BANDS): To.PARTS names them (one name of several,
--              by character), To.EMBLEM is each part's emblem. A prologue (key 0.5: your people and your
--              calling) opens the book, and an interlude stands before every later part (key 9.5, 19.5 ...:
--              To.entries weaves them into the chapter list): the ten levels behind you told in one breath,
--              their picture and their greatest moments.
-- JourneyBook.lua draws the pages through these. ASCII, our own wording; without the art (external UI, a
-- missing file) the pictures are left out and the words stay.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local To = {}
J.tome = To

local function plain(s) return Q.plain(tostring(s or "")) end
local function n0(v) return tonumber(v) or 0 end
local function capital(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
local function say(n) return J.lore and J.lore.say and J.lore.say(n) or tostring(n) end
local function count(n, one, many) return say(n) .. " " .. (n == 1 and one or many or (one .. "s")) end
local function hash(s) return J.voice.hashOf(s) end
local function voiced(lines, seed, vars) return J.voice.voiced(lines, seed, vars) end
-- "The Deadmines" inside a sentence
local function mid(s) return (plain(s):gsub("^The ", "the ")) end
local function nameText(s) return J.companions and J.companions.nameText and J.companions.nameText(s) or plain(s) end

----------------------------------------------------------------------------
-- A chapter's picture
----------------------------------------------------------------------------
To.SCENE = {
  boss = "boss", elite = "boss", rare = "boss", giant = "boss", stand = "boss", atlast = "boss", beast = "boss",
  death = "fallen", wipe = "fallen", ghostwalk = "fallen", rez = "fallen",
  dungeon = "descent", run = "descent", deeper = "descent", spotless = "descent", regular = "descent", clutch = "descent", record = "descent",
  flight = "flight", mount = "ride", stride = "ride",
  craft = "forge", skill = "forge", cap = "forge", repair = "forge", broken = "forge",
  fish = "angler", breath = "angler", duel = "duel", pvp = "duel", streak = "duel", revenge = "duel", close = "duel",
  auction = "market", sold = "market", gold = "market", trade = "market",
  first = "treasure", loot = "treasure", upgrade = "treasure", roll = "treasure",
  milestone = "summit", title = "summit", talent = "summit", unbroken = "summit", standing = "summit", jubilee = "summit",
  bg = "battle", rampage = "battle", reading = "library", learned = "library", knack = "library", letter = "library", signed = "library",
  crossing = "ship", mine = "lode", home = "hearthlight", rest = "hearthlight", homecoming = "hearthlight", vigil = "hearthlight",
  camp = "camp", nap = "camp", pal = "company", joined = "company", party = "company", fellowship = "company", bond = "company",
  reunion = "company", raised = "company", guild = "company",
  emote = "tavern", toast = "tavern", thanks = "tavern", holiday = "tavern", mirth = "tavern", cheer = "tavern",
  chain = "desk", quest = "signpost",
}
-- What the highlights don't weigh; a small thing done all chapter long can still be its picture.
local WEIGHT = { flight = 2, craft = 3, skill = 3, fish = 2.5, mine = 2.5, auction = 2, sold = 2, gold = 2, trade = 2, camp = 2.5, nap = 2,
  rest = 2, pal = 4, joined = 3, fellowship = 7, bond = 5, reunion = 5, emote = 1.5, quest = 1, chain = 4.5, upgrade = 3, talent = 5,
  revenge = 6, streak = 5, rampage = 7, letter = 4, knack = 3, signed = 5, toast = 3, thanks = 3, jubilee = 5, roll = 2, breath = 4,
  repair = 1.5, broken = 2, spotless = 7, deeper = 7, regular = 4, atlast = 9, beast = 1.5 }

-- (kept while the list is the same one and as long: the contents ask twice for every chapter, and
-- JourneyBook.lua hands out the same lists until a moment is written)
local rankedOf = setmetatable({}, { __mode = "k" })
local function rank(events)
  local best, order = {}, {}
  for i, e in ipairs(type(events) == "table" and events or {}) do
    local scene = To.SCENE[e.k]
    if scene then
      local w = WEIGHT[e.k] or (J.HIGHLIGHT and tonumber(J.HIGHLIGHT[e.k])) or 1
      local b = best[scene]
      if not b then b = { scene = scene, w = w, n = 0, e = e, i = i }; best[scene] = b; order[#order + 1] = b end
      b.n = b.n + 1
      if w > b.w or (w == b.w and not b.e.who and e.who) then b.w, b.e = w, e end
    end
  end
  for _, b in ipairs(order) do b.score = b.w + math.min(2.5, (b.n - 1) * 0.35) end
  table.sort(order, function(a, b)
    if a.score ~= b.score then return a.score > b.score end
    return a.scene < b.scene
  end)
  return order
end
local function ranked(events)
  if type(events) ~= "table" then return {} end
  local kept = rankedOf[events]
  if not kept or kept.n ~= #events then
    kept = { n = #events, order = rank(events) }
    rankedOf[events] = kept
  end
  return kept.order
end
-- A scene's own pictures: a foe is drawn in its shape, a wonder as itself, and the everyday scenes have two
-- or three woodcuts each. A dungeon always shows the same door; the rest turn with the level, so two
-- chapters in a row don't share one.
To.TURNS = { descent = { "descent", "chasm", "doors" }, company = { "company", "marchers" }, signpost = { "signpost", "bridge" },
  desk = { "desk", "maptable" }, market = { "market", "gavel" }, flight = { "flight", "eyrie" }, fallen = { "fallen", "healer" } }
To.FOES = { dragonkin = "wyrm", undead = "lich", beast = "packlord", bear = "packlord", boar = "packlord", gnoll = "packlord",
  spider = "weaver", elemental = "colossus", giant = "colossus", mechanical = "colossus", demon = "fiend", humanoid = "captain" }
-- Names whose shape the bestiary can't tell (dungeon masters), and humanoids better drawn at their spells.
To.FOE_NAMES = {
  { "vancleef", "captain" }, { "greenskin", "captain" }, { "smite", "captain" }, { "thredd", "captain" }, { "herod", "captain" },
  { "mograine", "captain" }, { "rend blackhand", "captain" }, { "angerforge", "captain" }, { "dagran", "captain" }, { "ukorz", "captain" },
  { "hogger", "packlord" }, { "halycon", "packlord" }, { "loksey", "packlord" }, { "gizrul", "packlord" },
  { "arugal", "sorcerer" }, { "kelris", "sorcerer" }, { "whitemane", "sorcerer" }, { "doan", "sorcerer" }, { "razorflank", "sorcerer" },
  { "anacondra", "sorcerer" }, { "serpentis", "sorcerer" }, { "galgann", "sorcerer" }, { "jammal", "sorcerer" }, { "argelmach", "sorcerer" },
  { "gandling", "sorcerer" }, { "tortheldrin", "sorcerer" }, { "amnennar", "lich" }, { "rivendare", "lich" }, { "thalnos", "lich" },
  { "ras frostwhisper", "lich" }, { "tuten", "weaver" }, { "smolderweb", "weaver" }, { "archaedas", "colossus" }, { "ironaya", "colossus" },
  { "theradras", "colossus" }, { "flamelash", "colossus" }, { "magmus", "colossus" }, { "gordok", "colossus" }, { "omokk", "colossus" },
  { "thermaplugg", "colossus" }, { "electrocutioner", "colossus" }, { "sneed", "colossus" }, { "landslide", "colossus" },
  { "eranikus", "wyrm" }, { "drakkisath", "wyrm" }, { "wyrmthalak", "wyrm" }, { "emberseer", "colossus" }, { "gahz", "wyrm" },
  { "balnazzar", "fiend" }, { "immol", "fiend" }, { "alzzin", "fiend" }, { "xavius", "fiend" },
  { "sorcer", "sorcerer" }, { "wizard", "sorcerer" }, { "warlock", "sorcerer" }, { "conjur", "sorcerer" }, { "necromancer", "sorcerer" },
  { "magus", "sorcerer" }, { "mage", "sorcerer" }, { "witch", "sorcerer" }, { "seer", "sorcerer" }, { "shaman", "sorcerer" }, { "priest", "sorcerer" },
}
function To.foeScene(e)
  if type(e.who) ~= "string" then return "boss" end
  local low = " " .. e.who:lower()
  for _, f in ipairs(To.FOE_NAMES) do if low:find("[^%a]" .. f[1]) then return f[2] end end
  local kind = J.bestiary and J.bestiary.shapeOf and J.bestiary.shapeOf(e.who)
  return kind and To.FOES[kind] or "boss"
end
function To.drawn(scene, e)
  if scene == nil or type(e) ~= "table" then return scene end
  if type(e.pl) == "string" and ns.art.PLATES[e.pl] then return e.pl end
  if scene == "boss" then return To.foeScene(e) end
  if e.k == "rez" then return "healer" end
  local t = To.TURNS[scene]
  if not t then return scene end
  if scene == "descent" and type(e.who) == "string" and (e.k == "dungeon" or e.k == "run") then return t[hash("door" .. e.who) % #t + 1] end
  return t[(n0(e.l) + hash("turn" .. scene)) % #t + 1]
end
-- The picture for a chapter: scene, its moment, the runner-up { scene, e }. before = the chapter ahead of it.
function To.sceneOf(events, before)
  local r = ranked(events)
  if #r == 0 then return nil end
  local at = 1
  if r[2] and before then
    local p = ranked(before)[1]
    if p and p.scene == r[1].scene and r[1].score - r[2].score < 4 then at = 2 end
  end
  local other = r[at == 1 and 2 or 1]
  if other then other = { scene = To.drawn(other.scene, other.e), e = other.e } end
  return To.drawn(r[at].scene, r[at].e), r[at].e, other
end

To.CAPTIONS = {
  boss = {
    chronicle = { "The hour the great foe turned, and %name% did not.", "%name% before a thing far larger, as those who were there describe it.",
      "Here the artist has made the monster smaller than it was.", "The meeting that gave this chapter its scars." },
    fireside = { "Yes, it really was that big. Ask anyone.", "This is the bit where you should have run, and didn't.",
      "You, about to do something very brave or very silly.", "I've drawn it the way you tell it. Slightly bigger every time." },
    bard = { "Small stood the hero, and tall stood the dread.", "One blade, one breath, and the dark thing rearing.",
      "Sing it low: the beast was great, and it fell.", "Here the drums stop, and only steel is heard." } },
  fallen = {
    chronicle = { "Where %name% fell, and from where %name% rose again.", "A quiet picture for an unquiet hour.",
      "The record does not look away from this page.", "Few chapters are won without one of these." },
    fireside = { "Not your finest hour. We've all had a few.", "And that's you, flat on your back again.", "I'd have left this picture out, but you'd have noticed.",
      "The long walk back starts about here." },
    bard = { "Down went the hero, and the song held its breath.", "Even here the road was only waiting.", "Stone and silence, and then a stirring.",
      "The verse of falling, which makes the rising sweet." } },
  descent = {
    chronicle = { "The stair down, as %name% first saw it.", "Below this door the maps are of little use.", "The way in. The way out was longer.",
      "By torchlight the company went under the hill." },
    fireside = { "Down there. In the dark. Your idea, as I recall.", "Everybody always asks who has the torch.", "It smelled about as good as it looks.",
      "One more stair, you said. There were a hundred." },
    bard = { "Down, down, where the old doors keep their own counsel.", "A torch, a stair, and the dark drawing back a step.",
      "Under the hill the echo knew their names.", "Into the deep they went, singing to be brave." } },
  flight = {
    chronicle = { "%name% crosses in an hour what once took days.", "The land from above, where all quarrels look small.", "By wing, and by a flight master's leave.",
      "The roads below, seen at last as one road." },
    fireside = { "Best seat in Azeroth, if you don't look down.", "Hold on to the harness. No, the harness.", "All that walking, and it turns out there were wings for hire.",
      "Your stomach caught up somewhere past the river." },
    bard = { "Wings, and the wide world turning beneath.", "Up from the dust, and over the hills of yesterday.", "The wind took the reins, and the hero let it.",
      "High over field and ford the feathers bore them." } },
  ride = {
    chronicle = { "%name% in the saddle, with the road running under.", "The miles grew shorter from this page on.", "A rider now, and seen as one.",
      "At a gallop, as the best chapters are." },
    fireside = { "Look at you go. You didn't stop for anything.", "The horse did most of the work, but we won't say so.", "Somebody was in a hurry.",
      "And to think you used to walk." },
    bard = { "Hoof and heart in one quick time.", "Ride, said the road, and the hero rode.", "Dust behind and all the world before.",
      "A drumming on the road, and a cloak flying." } },
  forge = {
    chronicle = { "%name% at the anvil, where patience is also a weapon.", "Work of the hands, set down beside the work of the sword.",
      "Not every victory of this chapter was won in the field.", "The craft, which asks as much as any master." },
    fireside = { "Your eyebrows grew back, mostly.", "Bang, bang, bang. The whole street knew you were busy.", "It came out a bit crooked, and you loved it anyway.",
      "Honest work. You smelled of it for a week." },
    bard = { "Ring, hammer, ring, and the sparks went up.", "From fire and stubbornness, a thing well made.", "The anvil kept the beat of this verse.",
      "Gold is found, but good work is made." } },
  angler = {
    chronicle = { "%name% at the water's edge, in no hurry at all.", "An hour by the water, which the record grants gladly.", "The still water, and what it kept.",
      "Here the chapter slows, as rivers do." },
    fireside = { "Nothing's biting. That was never the point.", "You said you'd be five minutes.", "The big one got away. It always does.",
      "The most dangerous thing you faced here was a nap." },
    bard = { "The line lay still, and so did the heart.", "Water, whisper, wait: the oldest song.", "A ripple, and the quiet closing after.",
      "Here the verse sits down and dangles its feet." } },
  duel = {
    chronicle = { "Blade to blade, with a breath between them.", "%name% and another, and room for only one to win.", "The closest quarrel of the chapter.",
      "Steel has a grammar of its own, and here it is spoken." },
    fireside = { "One of you was about to have a bad day.", "You were grinning. I saw you.", "It was a lot closer than you let on.",
      "This is what happens when two stubborn people meet." },
    bard = { "Two blades crossed, and the world stood round to watch.", "Steel asked the question, and steel gave the reply.",
      "Step and turn, the oldest dance.", "A spark between them, and then the storm." } },
  market = {
    chronicle = { "The market, where %name% fought with purse and patience.", "Bought, sold and argued over: the trade of this chapter.",
      "A field of battle with better lighting.", "Coin changed hands, and not always wisely." },
    fireside = { "You only went in for one thing.", "Somewhere in this picture is a very smug auctioneer.", "Yes, you haggled. No, it didn't help.",
      "Your purse went in heavy and came out thoughtful." },
    bard = { "Coin and clamour, silk and lies.", "A song of scales, and thumbs upon them.", "Gold went dancing from hand to hand.",
      "All the world's a stall, and the hero browsing." } },
  treasure = {
    chronicle = { "What the lid had been hiding.", "The find of the chapter, set down with some satisfaction.", "%name% opens what was long shut.",
      "Reward, for once arriving on time." },
    fireside = { "Your face when the lid came up. Priceless.", "Finders keepers. That's the law of the road.", "You counted it twice. I saw.",
      "And nobody else wanted it? Nobody at all?" },
    bard = { "Up went the lid, and out came the light.", "Gold sleeps lightly, and the hero had quiet hands.", "A gleam in the dark, and the dark was the poorer.",
      "What the deep kept, the hero carried home." } },
  summit = {
    chronicle = { "%name%, higher up the road than ever before.", "From here the earlier chapters look small and dear.", "A height reached. The record notes the view.",
      "A place to stand a moment before the next climb." },
    fireside = { "Go on, take it in. You climbed all of it.", "You planted a flag. Of course you did.", "It looked easier from the bottom, didn't it?",
      "Bask a little. You've earned the breeze." },
    bard = { "Up, where the wind knows the names of the bold.", "Below lay the road, and it was a long one, and theirs.", "One more height, and the song climbs with it.",
      "The hero stood, and the whole world lay unrolled." } },
  battle = {
    chronicle = { "The field, as the horns were sounding.", "%name% was one among many here, and stood with them.", "The banners of the day, before the mud had them.",
      "War, which writes in a large and careless hand." },
    fireside = { "You're the one near the front. Obviously.", "Everybody charge! And everybody did, in about nine directions.", "It was loud. I remember it being very loud.",
      "Somewhere in there, somebody is guarding the flag. We hope." },
    bard = { "Horn and banner, and the ground itself shaking.", "Shoulder to shoulder the verse goes marching.", "They came like weather, and were met like stone.",
      "Sing the many, and the hero in their midst." } },
  library = {
    chronicle = { "%name% among the books, learning what swords cannot teach.", "Older hands than ours wrote these, and %name% read them.",
      "A chapter within a chapter: the hour of reading.", "What was learned here will be needed later." },
    fireside = { "You, reading. On purpose.", "You moved your lips. It's fine, everybody does.", "Careful with that one, it's older than your grandmother.",
      "Knowledge! And quite a lot of dust." },
    bard = { "Hush, for the old words are waking.", "Candle and page, and a voice long gone still speaking.", "Not all roads are walked; some are read.",
      "The ink remembered, and the hero listened." } },
  ship = {
    chronicle = { "The crossing, with one shore behind and another promised.", "%name% leaves a whole land astern.", "By water, to where the maps begin again.",
      "Between two shores a traveller belongs to neither." },
    fireside = { "You said you don't get seasick. You were wrong.", "Goodbye, dry land. Hello, slightly different dry land.", "The captain says it's perfectly safe. The captain says that every time.",
      "All aboard. Mind the crates." },
    bard = { "Sail and salt, and the old shore sinking.", "Over the deep, where the song has no road to follow.", "The tide took them up like a word on the tongue.",
      "Farewell the harbour, and hail the unknown strand." } },
  lode = {
    chronicle = { "Under the hill, where the good ore keeps itself hidden.", "%name% with pick and lantern, earning it by weight.",
      "The patient trade of stone.", "Some of this chapter was dug, not written." },
    fireside = { "Your back will remember this one.", "Shiny! You always were easy to please.", "Clink, clink, clink, ow, clink.", "There's dust in this page. Actual dust." },
    bard = { "Deep in the hill the bright veins sleep.", "Strike, and the old stone sings.", "Lantern and iron, and a glimmer that answered.",
      "What the mountain hid, the hero asked for twice." } },
  hearthlight = {
    chronicle = { "A door, a fire, and the road left outside for a night.", "Here %name% rested, and the book rests with them.",
      "The shortest pages are often the warmest.", "Between two hard roads, a chair." },
    fireside = { "Boots off. That's the best bit of any chapter.", "The soup was good. You talk about that soup.", "There's always one more story before bed.",
      "Home, or near enough for tonight." },
    bard = { "A lamp in the window, and the long road ended.", "Warm the hands, and warm the tale.", "Even the song sits down by the fire.",
      "Here is the hush between two verses." } },
  camp = {
    chronicle = { "The fire %name% kept that night.", "A camp by the road, much like the ones before it, and missed all the same.", "Ashes and good company, or good company in oneself.",
      "The road stopped here until morning." },
    fireside = { "Somebody burnt supper. I name no names.", "Best seat in the wilds, if you mind the smoke.", "You told that story again. It was still good.",
      "One more log. Then bed. Then one more log." },
    bard = { "A ring of light in the wide dark.", "The fire told its story, and the hero listened.", "Embers, and the road asleep beside them.",
      "Lay on wood, and sing the small song." } },
  company = {
    chronicle = { "The company %name% kept.", "No road in this chapter was walked entirely alone.", "Those who stood beside %name% when it mattered.",
      "The names change. The company does not." },
    fireside = { "What a crew. I'd have crossed the street.", "You lot. Trouble, every one of you.", "They laughed at your jokes. That's friendship.",
      "Better together, even when you got lost together." },
    bard = { "Side by side on the one long road.", "Many voices make the song a strong one.", "Sing them all, for none walked alone.",
      "Friends, and the miles made short by them." } },
  tavern = {
    chronicle = { "An evening the record sets down with a smile.", "Good cheer, which also belongs in a history.", "Not all that matters happens on the road.",
      "The chapter pauses here to laugh." },
    fireside = { "I'm fairly sure that's you on the table.", "Somebody started singing. It may have been me.", "The first round was yours. So was the last.",
      "You had to be there. You were, and you still can't explain it." },
    bard = { "Fill the cup and lift the roof!", "Laughter, that lightest of all the hero's burdens.", "The tune turns merry, and the feet find it.",
      "Here the bard was paid in ale, and content." } },
  desk = {
    chronicle = { "The end of a long tale within this one.", "The papers of the matter, now closed.", "Many small errands, and at last the shape of them.",
      "One story finished. The ink is barely dry." },
    fireside = { "And that's how that one ended. Finally.", "It took forever, and you'd do it again.", "All those errands were going somewhere after all.",
      "Case closed. You looked very pleased." },
    bard = { "The last knot tied, and the thread drawn through.", "So ends a tale the hero carried far.", "Every promise in it kept, and the page turned.",
      "A tale inside the tale comes home." } },
  signpost = {
    chronicle = { "One errand led to the next, as errands will.", "The crossroads, where %name% chose, and chose again.", "Small tasks, honestly done, make most of a life.",
      "The road, and all that was asked along it." },
    fireside = { "Left, right, or whatever that farmer wanted.", "You can never walk past somebody with a problem, can you?", "So many people, and all of them needed something by supper.",
      "The sign says one thing. You went the other way." },
    bard = { "Every road had a voice, and every voice a favour.", "This way, that way, and a kindness at each turning.", "The arrows pointed, and the hero followed them all.",
      "A crossroads is a song with many endings." } },
}
-- When the moment names somebody (a boss, a rare, the foe or the friend).
To.NAMED = {
  boss = {
    chronicle = { "%Who%, as %name% faced it.", "%name% against %who%. The ending is told in this chapter.", "The likeness of %who%, made from a safe distance." },
    fireside = { "%Who%. Bigger in person, wasn't it?", "That's %who%, about a minute before it all went wrong for them.", "You and %who%. Only one of you is still telling the story." },
    bard = { "Sing of %who%, and of the one who came.", "%Who% rose up, and the hero did not step back.", "Dread was the name of %who%, until this page." } },
  fallen = {
    chronicle = { "The work of %who%. %name% rose from it.", "%Who% had the better of this hour." },
    fireside = { "Courtesy of %who%. You've not forgotten it.", "%Who% says hello." },
    bard = { "By %who% laid low, but not for long.", "%Who% struck, and the verse fell silent a while." } },
  duel = {
    chronicle = { "%name% and %who%, and nothing between them but steel.", "%Who%, remembered here as a worthy opponent." },
    fireside = { "%Who% on one side, you on the other.", "You still talk about the one with %who%." },
    bard = { "%Who% drew, and the hero answered.", "Blade to blade with %who% the verse was fought." } },
  descent = {
    chronicle = { "The way down into %who%.", "%name% at the threshold of %who%." },
    fireside = { "%Who%. It looked worse inside.", "Welcome to %who%. Mind the everything." },
    bard = { "Into %who%, where the old dark waits.", "The stairs of %who% remember their tread." } },
  company = {
    chronicle = { "%name% and %who%, on the same road at last.", "%Who%, who walks in these pages too." },
    fireside = { "You and %who%. What could go wrong?", "%Who%! Every story needs one." },
    bard = { "%Who% beside them, and the road the brighter.", "Two on the road: the hero, and %who%." } },
}

-- A picture without named captions of its own borrows its family's (JourneyFables.lua has their other lines).
To.FAMILY = { wyrm = "boss", lich = "boss", packlord = "boss", weaver = "boss", colossus = "boss", captain = "boss", sorcerer = "boss",
  fiend = "boss", chasm = "descent", doors = "descent", healer = "fallen", marchers = "company" }
function To.caption(scene, e, l)
  local seed = "tale" .. scene .. tostring(l)
  local who = e and type(e.who) == "string" and e.who ~= "" and e.who or nil
  local own = To.NAMED[scene] and scene or To.FAMILY[scene]
  if who and To.NAMED[own] and hash(seed .. "named") % 3 > 0 then
    who = own == "company" and nameText(who) or mid(who)
    if #who <= 40 and who ~= "" then
      return J.voice.tell(To.NAMED[own], "named" .. scene, l, { who = who, Who = capital(who) })
    end
  end
  return To.CAPTIONS[scene] and J.voice.tell(To.CAPTIONS[scene], "tale" .. scene, l, {}) or nil
end

-- The picture and its caption at y across a sheet w wide; returns the height (0 without the art).
function To.picture(V, scene, e, l, y, wide)
  local U, C, W = V.U, V.C, V.W
  if not scene or not C.book then return 0 end
  local pw = math.min(W, wide or W)
  local px, ph = math.floor((W - pw) / 2), math.floor(pw / 2)
  local ink = C.ink
  if not ns.art.book.plate(U, scene, px, y, pw, { ink[1], ink[2], ink[3], 0.86 }) then return 0 end
  local text = To.caption(scene, e, l)
  local h = ph + 4
  if text then h = h + U.T(text, 20, y + h, W - 40, "small", C.inkSoft, "CENTER") end
  return h + 12
end

----------------------------------------------------------------------------
-- Borders
----------------------------------------------------------------------------
local BORDER = { Snow = "snow", Forest = "forest", Dark = "gloom", Plains = "plains", Desert = "desert", Swamp = "swamp",
  Jungle = "jungle", Fire = "fire", Blight = "blight", Hills = "road", Coast = "coast", City = "city" }
-- The band for a land (or by its own name: "laurel", "stars", "ink", "chain") at y; the height, 0 without the art.
function To.border(U, C, land, y, w, name)
  if not C.book then return 0 end
  local climate = J.story and J.story.CLIMATE and land and J.story.CLIMATE[land]
  name = name or (climate and BORDER[climate]) or "ink"
  local h = math.floor(w / 16)
  local c = C.gold
  if not ns.art.book.cell(U, "borders", name, 0, y, w, h, { c[1], c[2], c[3], 0.85 }) then return 0 end
  return h
end
function To.crest(U, C, name, x, y, size, alpha)
  if not C.book then return nil end
  local c = C.ink
  return ns.art.book.cell(U, "crests", name, x, y, size, size, { c[1], c[2], c[3], alpha or 0.9 })
end

----------------------------------------------------------------------------
-- The parts of the book
----------------------------------------------------------------------------
To.ORDINAL = { "THE FIRST", "THE SECOND", "THE THIRD", "THE FOURTH", "THE FIFTH", "THE LAST" }
To.EMBLEM = { "lantern", "compass", "sword", "tower", "wyrm", "crown" }
To.PARTS = {
  { "First Steps", "The Lantern Lit", "A Name Nobody Knew" },
  { "The Open Road", "Past the Last Fence", "The World Widens" },
  { "Steel and Company", "A Blade Worth the Name", "Deeper Water" },
  { "The Long Middle", "Harder Country", "The Tower on the Hill" },
  { "Fire and Far Places", "The Edges of the Map", "Where Dragons Are" },
  { "The Road to Glory", "The Last Heights", "What the Songs Are For" },
}
function To.partOf(l)
  for i, b in ipairs(J.BANDS) do if l <= b[2] then return i end end
  return #J.BANDS
end
function To.partTitle(p)
  local list = To.PARTS[p] or To.PARTS[#To.PARTS]
  return list[hash("part" .. p) % #list + 1]
end
-- A key is a chapter (its level) or stands half a level before the part it opens.
function To.isEntry(k) return type(k) == "number" and k % 1 ~= 0 end
function To.entryPart(k) return To.partOf(k + 0.5) end
function To.entryName(k)
  if k < 1 then return "Prologue" end
  return "Part " .. J.draw.roman(To.entryPart(k))
end
-- The chapters (oldest first) with the prologue and the interludes in their places.
function To.entries(chapters)
  local out = {}
  local last
  for i, l in ipairs(chapters) do
    local p = To.partOf(l)
    if i == 1 then out[1] = 0.5
    elseif p ~= last then out[#out + 1] = J.BANDS[p][1] - 0.5 end
    last = p
    out[#out + 1] = l
  end
  return out
end

----------------------------------------------------------------------------
-- The prologue: your people and your calling
----------------------------------------------------------------------------
To.RACE = {
  Human = {
    chronicle = "The people of Stormwind rebuilt their city from its own ashes, and they teach their children two things early: to mend what is broken, and to stand where they are put. %name% was one of those children.",
    fireside = "You're from Stormwind country. Good bread, bad roads, and somebody always rebuilding a wall. People there don't talk about being brave. They just get up and go.",
    bard = "Of white walls raised from ashes sing, and of the child who watched them rise and wondered what lay beyond the gate." },
  Dwarf = {
    chronicle = "Beneath the mountain, where the forges have not been cold in living memory, a dwarf learns patience from stone and stubbornness from kin. %name% had plenty of both.",
    fireside = "You grew up inside a mountain. That explains the shoulders, the appetite, and why you never ask for directions.",
    bard = "Under the mountain the great fires glow, and out of the glow, with frost in the beard and a song in the boots, the hero came." },
  NightElf = {
    chronicle = "The kaldorei count the years as others count the leaves, and are in no hurry over either. That %name% set out at all was, among them, thought a little sudden.",
    fireside = "Your people think a century is a good long weekend. And you, you couldn't sit still. I like that about you.",
    bard = "Older than roads are the boughs of Teldrassil, and from their silver hush a quiet foot stepped down into the world." },
  Gnome = {
    chronicle = "The gnomes lost their city to their own cleverness, and have been clever about it ever since. %name% carried away from Gnomeregan a set of small tools and a very large grievance.",
    fireside = "Small, loud, and usually on fire. I say that with love. Your lot lost a whole city and came out with blueprints for a better one.",
    bard = "Sing of a bright mind in a wide world, of cogs and courage, and a small shadow that fell very long." },
  Orc = {
    chronicle = "The orcs of Durotar broke their chains within living memory and have not let the iron rust. %name% was raised on the sound of the war drum, and on the rule that honor is a thing you do.",
    fireside = "Red dust, hot wind, and an elder shouting at you to stand up straight. That's Durotar. It makes them tough, and it made you.",
    bard = "From the red land beats the drum, and to its beat a warrior walks unchained, with a whole people's pride for a banner." },
  Troll = {
    chronicle = "The Darkspear lost their islands and kept their stories, which is the harder thing to do. %name% knew the old tales by heart before ever picking up a weapon.",
    fireside = "Darkspear, eh? Your people have been chased out of better places than this, and came away laughing. Mostly laughing.",
    bard = "Salt on the wind and bones on the string: from the Echo Isles the hero came, with luck in one hand and the old ways in the other." },
  Tauren = {
    chronicle = "The tauren walked the plains for generations before they raised their city on the bluffs, and they still think better on their feet. %name% took leave of the elders, and began to walk.",
    fireside = "Mulgore. Now that's a place to be from. Nobody there raises their voice, because nobody there needs to.",
    bard = "Broad is the grass and slow is the drum, and gently, as mountains might, the hero rose and followed the horizon." },
  Scourge = {
    chronicle = "Of the first life of %name% little is recorded. The second began in Deathknell, in the dark, with the lid moving. The Forsaken do not ask one another what was lost. They ask what comes next.",
    fireside = "So, you died. Most stories end there. Yours sat up, looked round, and asked where the exit was.",
    bard = "Twice born, once buried: out of the cold ground a hand, and out of the hand a tale the grave could not keep." },
  Skyborne = {
    chronicle = "On Zephras Isle the wind is the first teacher and the last. %name% learned to listen to it early, and one day it spoke of other shores.",
    fireside = "You come from an island where people learn flying the way the rest of us learn stairs. Coming down here to walk must have been a shock.",
    bard = "Where the island leans upon the wind, there the hero first heard it: come down, come down, the world is wide." },
}
To.CLASS = {
  WARRIOR = {
    chronicle = "The calling was the plainest of them all: a weapon, a shield arm, and the habit of standing in front.",
    fireside = "And you picked warrior. No tricks, no pets, no plan B. Just you, walking up to things.",
    bard = "Iron was the oath the hero took, and iron does not whisper." },
  PALADIN = {
    chronicle = "The vows were spoken before a small congregation, and the hammer was heavier than it looked. The Light, it was said, would see to the rest.",
    fireside = "A paladin, no less. Heavy armour, heavier conscience, and a hammer for the difficult conversations.",
    bard = "A vow was spoken, and a light came into the hammer that has not gone out." },
  HUNTER = {
    chronicle = "The hunter's calling needs few words: a bow, a good eye, and sooner or later a beast that decides to stay.",
    fireside = "Hunter, then. You always did get on better with animals. They don't talk during the important bits.",
    bard = "Soft was the step and long the sight, and something wild came to walk alongside." },
  ROGUE = {
    chronicle = "Of the training of a rogue there is no official record, which is rather the point of it.",
    fireside = "Rogue. Of course. Nobody saw you sign up, and somebody's purse went missing the same day.",
    bard = "No trumpet marked the choosing: only a shadow, one shade darker than before." },
  PRIEST = {
    chronicle = "It fell to the priest to carry what others could not lift: their wounds, their fears, and now and then their blame.",
    fireside = "A priest. So you're the one everybody shouts for. Don't worry, they'll thank you. Eventually.",
    bard = "Gentle hands were given a hard road, and a candle to hold against the whole of the dark." },
  SHAMAN = {
    chronicle = "The elements do not serve. They consider, and sometimes they agree. With %name% they agreed more often than not.",
    fireside = "Shaman. You talk to fire, and the strange part is that it answers.",
    bard = "Earth said stand, and fire said dance, and wind and water quarrelled over who should have the hero first." },
  MAGE = {
    chronicle = "The study of the arcane begins with many years of reading and one small accident. %name% survived both.",
    fireside = "A mage! Lovely robes. Shame about the ceiling. They did get the scorch marks out in the end.",
    bard = "One word was read aloud that should have slept, and frost and flame came running like hounds." },
  WARLOCK = {
    chronicle = "The bargain is described differently by everyone who has made one. %name% declined to describe it at all.",
    fireside = "Warlock. Your mother must be thrilled. And no, the imp can't sleep in the house.",
    bard = "A name was spoken below the stair, and something small and burning answered: yes?" },
  DRUID = {
    chronicle = "The druid's first lesson is to be still, the second to be a bear. %name% was impatient for the second.",
    fireside = "A druid. Which means I'm never sure who I'm talking to, or whether I should be scratching its ears.",
    bard = "Leaf and claw, root and wing: the wild opened like a door, and the hero had four shapes to walk through it." },
}
To.START = {
  chronicle = { "What follows is the record of the road from there. It begins, as such records do, with very small things.",
    "No herald marked the day. The road simply had one more traveller on it, and this book had its first line.",
    "The rest is set down in the order it happened, and as truly as the ink allows." },
  fireside = { "Anyway. That's you before all this. Pull your chair in, because it gets better from here.",
    "You had a borrowed weapon, a badly packed bag, and no idea at all. Perfect. Turn the page.",
    "Nobody waved you off. I'd have waved, if I'd known. Now, where were we? The beginning." },
  bard = { "So tune the string and trim the lamp. The first step is the softest, and it sounds like this.",
    "No crown, no banner, no name yet worth the rhyme. All of it is waiting on the road. Turn, and hear.",
    "Here the song begins, on one low note, and does not yet know how high it means to climb." },
}
local function raceKey()
  local name, token = try(UnitRace, "player")
  if type(token) == "string" and To.RACE[token] then return token end
  if type(name) == "string" and name:lower():find("skyborne", 1, true) or type(token) == "string" and token:lower():find("skyborne", 1, true) then return "Skyborne" end
end
local function own(set, key)
  local t = key and set[key]
  return t and J.fill(t[J.voice.style()] or t.fireside, { name = (J.voice.names()) }) or nil
end
function To.prologue()
  local _, class = try(UnitClass, "player")
  local out = {}
  out[#out + 1] = own(To.RACE, raceKey())
  out[#out + 1] = own(To.CLASS, class)
  return table.concat(out, " "), voiced(To.START, "prologue")
end

----------------------------------------------------------------------------
-- The interludes: ten levels told in one breath
----------------------------------------------------------------------------
To.OPEN = { -- before part 2, 3, 4, 5, 6
  [2] = {
    chronicle = { "The first ten levels are the ones most travellers forget. This book was opened so that %name% would not.",
      "So ended the beginning. The lantern had been lit, and it had stayed lit, which is not a small thing.",
      "Let it be noted here that %name% had by now learned the use of a weapon, a map and an apology." },
    fireside = { "Remember when a wolf was a problem? Good times. Let's catch our breath before the next bit.",
      "That's the little stuff done. You got lost, you got bitten, you got up again. Now it opens out.",
      "Top up your cup. You're not new any more, and I'll tell you how you got here." },
    bard = { "The first verse is sung, the small one, the dear one, the one the hero will hum when old.",
      "A lantern was lit and the wind did not have it. Rest the string a moment, and look back.",
      "Ten steps up the stair, and the door already far below." } },
  [3] = {
    chronicle = { "By the twentieth level a traveller has a reputation, whether or not it was asked for.",
      "The roads had grown longer, and %name% had grown to fit them. The record pauses to take stock.",
      "Here the second part closes. It was the part in which strangers began to learn the name." },
    fireside = { "Twenty levels. You had a proper pair of boots by now, and opinions about inns.",
      "This is where it stopped being an accident. You were an adventurer. Somebody should have warned your family.",
      "Let me put a log on. The middle of a story is where the good friends turn up." },
    bard = { "Twice ten the milestones, and the tune has found its feet.",
      "The road went wide, and the hero with it. Breathe here, and count the names gathered.",
      "Past the last fence and the last known hill, the second verse lays down its pack." } },
  [4] = {
    chronicle = { "Half the road lay behind %name% at this page, and the harder half ahead.",
      "The third part closes on a traveller who no longer looks round when somebody calls for help. %name% was already going.",
      "At the thirtieth level the record grows heavier in the hand, and not only from the paper." },
    fireside = { "Halfway, near enough. You're not allowed to give up now, I've already told people how it ends.",
      "Thirty. That's a lot of road for somebody who once got lost finding the inn.",
      "Have a stretch. The next part's a long one, and the things in it have more teeth." },
    bard = { "Thirty rungs, and the arms grown strong with climbing.",
      "Hush the drum. Here the song looks both ways, back at the green and on to the stone.",
      "Steel has learned the hand, and the hand the steel. So the third verse ends." } },
  [5] = {
    chronicle = { "It is in the fourth part that most books of this kind are abandoned. This one was not.",
      "The long middle was walked to its end. %name% did it as it is always done, one ordinary day after another.",
      "Forty levels. The places ahead are marked on few maps, and those disagree." },
    fireside = { "The long middle. You did it. Nobody writes songs about that part, but they should.",
      "Forty! There are people who tell stories about you now. Some of them are even true.",
      "Right. From here on it's fire, sand and things with wings. Finish your drink." },
    bard = { "The long verse is sung, the one with no chorus, and the voice is stronger for it.",
      "Forty and unbowed. The tower is climbed, and from its top the far fires show.",
      "Slow was that music, and it was the truest. Now let the strings be tightened." } },
  [6] = {
    chronicle = { "One part remains. The names met from here on are names the world already knows, and %name% will be among them.",
      "The fifth part closes at the edges of the map, with every edge visited.",
      "Fifty levels are set down in this book. Whoever reads it should turn the next page with some care." },
    fireside = { "Last stretch. Look at you. I knew you when you were afraid of boars.",
      "Fifty. You could stop here and drink free on it for years. You won't, though, will you?",
      "This is the part everybody asks for. Sit closer." },
    bard = { "One verse more. All that was sung was for the singing of this.",
      "Through fire and far places the hero came, and now the high road runs to the end of the song.",
      "Tune it once again, and well. The crown of the song is near." } },
}
To.WORK = {
  chronicle = { "In that part of the road there were %q% finished and %k% brought down, over %t%.", "The tally of those levels: %q%, %k%, and %t% on the road.",
    "%T% it took, with %q% seen through and %k% met in the field." },
  fireside = { "You got through %q% and %k% in %t%. No wonder you were tired.", "That's %q%, %k%, and %t% of your life. Worth it.",
    "Let me count. %Q%, %k%, and %t% of telling yourself just one more." },
  bard = { "%Q% were answered, %k% met the blade, and %t% ran by like water.", "Count them softly: %q%, and %k%, and %t% of road.",
    "%T% the drum kept on, through %q% and %k%." },
}
To.FALLS = {
  chronicle = { "%name% fell %d% in that time, and the record holds each of them to have been useful.", "%D% the road won, and %d% it had to do it over again.",
    "There were falls: %f%. There were exactly as many risings." },
  fireside = { "You died %d%. I'm not counting. I mean, I am, but kindly.", "%D% you went down, and every time you came back crosser.",
    "Falls: %f%. Lessons learned: some." },
  bard = { "%D% to the ground, and %d% from it.", "Low lay the hero %d%, and the grass there grows well.", "The road struck %d%, and could not make it stick." },
}
To.CLEAN = {
  chronicle = { "Not once in all those levels did %name% fall. The record has checked.", "It is written without a single fall, which few such parts are." },
  fireside = { "And you didn't die once. Not once! I had money on it.", "No falls at all. Don't tell people, they'll only hate you." },
  bard = { "And not one fall in all that music.", "Nothing on that whole road could lay the hero down." },
}
To.LANDS = {
  chronicle = { "Its lands were %lands%.", "The road ran through %lands%.", "It was written in %lands%." },
  fireside = { "You saw %lands%. Your boots saw all of it twice.", "There was %lands%. I could go on.", "Mostly it was %lands%, and the bits in between." },
  bard = { "Through %lands% the music went.", "Sing the lands of it: %lands%.", "%Lands% lent the verse their colours." },
}
To.PALS = {
  chronicle = { "%Who% walked a good part of it beside %name%.", "Of the companions of those days, %who% is named most often." },
  fireside = { "And %who% was there for a lot of it. That's the bit you'll remember.", "Don't forget %who%. I wouldn't let you." },
  bard = { "And who was beside them? %Who%, and the song is glad of it.", "One voice joined the hero's more than any: %who%." },
}
To.GREAT = {
  chronicle = { "If one hour of it must stand for the rest, let it be this one: %what%.", "Asked for the finest moment of that part, the record offers: %what%." },
  fireside = { "Best bit? Easy: %what%.", "If you only tell people one thing from back then, tell them this: %what%." },
  bard = { "And high above the rest one note still rings: %what%.", "One line of it the taverns kept: %what%." },
}
To.TURN = {
  [2] = { chronicle = { "Now the fences end." }, fireside = { "Off we go, then. Past the last fence." }, bard = { "Now, the open road." } },
  [3] = { chronicle = { "What comes next is seldom done alone." }, fireside = { "Next part, you'll want friends." }, bard = { "Now, steel, and the ones who stand beside it." } },
  [4] = { chronicle = { "The country ahead is harder, and asks more of whoever crosses it." }, fireside = { "Uphill from here. Mind your step." }, bard = { "Now, the high and stony way." } },
  [5] = { chronicle = { "Beyond this page there is sand, and fire, and the edge of the map." }, fireside = { "Pack water. Actually, pack all the water." }, bard = { "Now, the fire, and the far shores." } },
  [6] = { chronicle = { "The last part begins here, and is %name%'s to finish." }, fireside = { "Go on. Finish it. I'll be right here." }, bard = { "Now, the last road, and the glory at its end." } },
}

-- The figures and the moments of a part's levels.
function To.span(p, byLevel)
  local b = J.BANDS[p]
  local o = { quests = 0, kills = 0, deaths = 0, seconds = 0, lands = {}, events = {}, from = b[1], to = b[2] }
  local seen, landCount = {}, {}
  for l = b[1], b[2] do
    local rec = ns.stats and ns.stats.levelRecord(l)
    if rec then
      o.quests, o.kills = o.quests + n0(rec.quests), o.kills + n0(rec.kills)
      o.deaths, o.seconds = o.deaths + n0(rec.deaths), o.seconds + n0(rec.seconds)
    end
    local list = byLevel[l] or {}
    local told = 0
    for i = #list, 1, -1 do -- chapters are kept newest first
      local e = list[i]
      o.events[#o.events + 1] = e
      if e.k == "quest" or e.k == "chain" or e.k == "elite" then told = told + 1 end
      if e.k == "death" and not rec then o.deaths = o.deaths + 1 end
      local land = e.m and J.landOf(e.m)
      if land then
        if not seen[land] then seen[land] = true; o.lands[#o.lands + 1] = land end
        landCount[land] = (landCount[land] or 0) + 1
      end
    end
    if not rec then o.quests = o.quests + told end
  end
  table.sort(o.lands, function(a, c) if landCount[a] ~= landCount[c] then return landCount[a] > landCount[c] end return a < c end)
  return o
end
local function join(list)
  if #list < 2 then return list[1] or "" end
  return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
end
-- The best moment of the span, as a clause.
local function greatest(o)
  local best, w = nil, 0
  for _, e in ipairs(o.events) do
    local v = J.HIGHLIGHT and n0(J.HIGHLIGHT[e.k]) or 0
    if v > w and type(e.s) == "string" and #e.s < 130 then best, w = e, v end
  end
  return best
end
local function times(n) return n == 1 and "once" or n == 2 and "twice" or (say(n) .. " times") end
function To.interlude(p, byLevel)
  local o = To.span(p - 1, byLevel)
  local seed = "interlude" .. p
  local out = { voiced(To.OPEN[p], seed) }
  if #o.lands > 0 then
    local names = {}
    for i = 1, math.min(3, #o.lands) do names[i] = mid(o.lands[i]) end
    local s = join(names)
    out[#out + 1] = voiced(To.LANDS, seed .. "l", { lands = s, Lands = capital(s) })
  end
  if o.quests > 1 and o.kills > 1 and o.seconds >= 3600 then
    local q, k, t = count(o.quests, "quest"), count(o.kills, "foe"), J.voice.span and J.voice.span(o.seconds) or J.draw.duration(o.seconds)
    out[#out + 1] = voiced(To.WORK, seed .. "w", { q = q, k = k, t = t, Q = capital(q), T = capital(t) })
  end
  if o.deaths > 0 then
    local d = times(o.deaths)
    out[#out + 1] = voiced(To.FALLS, seed .. "f", { d = d, D = capital(d), f = say(o.deaths) })
  elseif o.kills >= 100 then out[#out + 1] = voiced(To.CLEAN, seed .. "c") end
  local pals = {}
  for _, e in ipairs(o.events) do if e.k == "pal" and type(e.who) == "string" then pals[#pals + 1] = e.who end end
  if #pals > 0 then
    local all, most, who = J.data().pals, -1, nil
    for _, n in ipairs(pals) do
      local s = type(all[n]) == "table" and n0(all[n].seconds) or 0
      if s > most then most, who = s, n end
    end
    who = nameText(who)
    out[#out + 1] = voiced(To.PALS, seed .. "p", { who = who, Who = capital(who) })
  end
  local g = greatest(o)
  if g then
    local what = plain(g.s):gsub("%.$", "")
    out[#out + 1] = voiced(To.GREAT, seed .. "g", { what = "\"" .. what .. "\"" }):gsub("\"%.", ".\"")
  end
  return table.concat(out, " "), voiced(To.TURN[p], seed .. "t"), o
end

----------------------------------------------------------------------------
-- Drawing a prologue or an interlude across the spread
----------------------------------------------------------------------------
-- The six parts with their emblems; the ones ahead have no name yet.
local function parts(X, V, y)
  y = y + X.U.sectionTitle("THE PARTS OF THIS BOOK", y)
  local reached = To.partOf(V.lvl)
  for i = 1, #J.BANDS do
    local open = i <= reached
    local c = J.bandColor(J.BANDS[i][1])
    local x = 12
    if To.crest(X.U, X.C, To.EMBLEM[i], 4, y, 40, open and 0.9 or 0.3) then x = 54
    else X.U.rect(0, y + 6, 3, 28, { c[1], c[2], c[3], open and 0.9 or 0.3 }, "border", 3) end
    X.U.T(open and To.partTitle(i) or "Not yet written", x, y + 5, X.W - x - 90, "body", open and X.C.ink or X.C.inkSoft)
    X.U.T("Levels " .. J.BANDS[i][1] .. " to " .. J.BANDS[i][2], x, y + 22, X.W - x - 90, "small", X.C.inkSoft)
    if i == reached then X.U.T("you are here", X.W - 90, y + 12, 90, "small", X.C.gold, "RIGHT") end
    y = y + 46
  end
  return y
end
function To.page(V, y, key, byLevel, chapters)
  local L, R, D = V.L, V.R, J.draw
  local LU, LC, j = L.U, L.C, V.j
  local first = key < 1
  local p = first and To.partOf(chapters[1] or 1) or To.entryPart(key)
  local band = J.bandColor(J.BANDS[p][1])
  local ly = y + 6
  -- the emblem, the part and its name
  local _, class = try(UnitClass, "player")
  if To.crest(LU, LC, first and class or To.EMBLEM[p], math.floor((L.W - 168) / 2), ly, 168) then ly = ly + 172 end
  LU.T(first and "PROLOGUE" or ("PART " .. To.ORDINAL[p]), 0, ly, L.W, "label", LC.inkSoft, "CENTER")
  ly = ly + 18
  ly = ly + LU.T(first and "Before the First Page" or To.partTitle(p), 0, ly, L.W, "title", LC.gold, "CENTER") + 6
  if first then
    local who = (V.race ~= "" and (V.race .. " ") or "") .. V.className
    ly = ly + LU.T("Being the tale of " .. V.name .. (who ~= "" and (", " .. who) or ""), 10, ly, L.W - 20, "body", LC.inkSoft, "CENTER") + 6
  else
    ly = ly + LU.T("Levels " .. J.BANDS[p][1] .. " to " .. J.BANDS[p][2], 0, ly, L.W, "body", LC.inkSoft, "CENTER") + 6
  end
  local bh = To.border(LU, LC, nil, ly + 2, L.W, first and "laurel" or (p % 2 == 0 and "road" or "chain"))
  if bh == 0 then
    LU.rect(40, ly + 8, L.W - 80, 1, { band[1], band[2], band[3], 0.6 }, "border", 3)
    bh = 12
  end
  ly = ly + bh + 14
  local prose, turn, o
  if first then prose, turn = To.prologue() else prose, turn, o = To.interlude(p, byLevel) end
  if prose and prose ~= "" then ly = ly + D.initialed(LU, LC, prose, 0, ly, L.W, "body", LC.ink) + 12 end
  if turn then ly = ly + LU.T(turn, 16, ly, L.W - 32, "body", LC.inkSoft, "CENTER") + 14 end
  if not first then ly = parts(L, V, ly + 4) end
  -- the right sheet: the part's picture, then the moments that made it (the prologue: where it began)
  local ry = y
  if first then
    local start = j.events[1]
    local land
    for _, e in ipairs(j.events) do land = e.m and J.landOf(e.m); if land then break end end
    local ink = R.C.ink
    if land and R.C.book and ns.art.book.plate(R.U, J.landPlate(land), 0, ry, R.W, { ink[1], ink[2], ink[3], 0.8 }) then ry = ry + math.floor(R.W / 2) + 6 end
    ry = ry + R.U.sectionTitle("WHERE IT BEGAN", ry, land)
    local lore = land and J.lore and J.lore.zoneLine and J.lore.zoneLine(land)
    if lore then ry = ry + R.U.T(lore, 10, ry, R.W - 20, "body", R.C.ink, "CENTER") + 14 end
    if start then
      ry = ry + R.U.T("The first line of the journal reads:", 10, ry, R.W - 20, "small", R.C.inkSoft, "CENTER") + 6
      ry = ry + R.U.T('"' .. start.s .. '"', 24, ry, R.W - 48, "head", R.C.ink, "CENTER") + 8
      ry = ry + R.U.T("Level " .. (start.l or 1) .. ", day " .. D.dayOf(j, start.t), 10, ry, R.W - 20, "small", R.C.inkSoft, "CENTER") + 16
    end
    ry = parts(R, V, ry)
  else
    local newest = {}
    for i = #o.events, 1, -1 do newest[#newest + 1] = o.events[i] end
    local scene, e = To.sceneOf(newest)
    ry = ry + To.picture(R, scene, e, key, ry)
    ry = D.highlightCards(R, o.events, ry, "THE MOMENTS THAT MADE PART " .. D.roman(p - 1), 5)
    local function cell(n, one, many) return { ns.thousands(n), n == 1 and one or many } end
    local cells = { cell(o.quests, "quest", "quests"), cell(o.kills, "foe", "foes"), cell(o.deaths, "fall", "falls"),
      cell(#o.lands, "land", "lands") }
    local cw = math.floor((R.W - 18) / 4)
    for i, c in ipairs(cells) do
      local cx = (i - 1) * (cw + 6)
      R.U.box(cx, ry, cw, 44, R.C.panel)
      R.U.T(c[1], cx, ry + 7, cw, "head", R.C.ink, "CENTER")
      R.U.T(c[2], cx, ry + 27, cw, "small", R.C.inkSoft, "CENTER")
    end
    ry = ry + 56
  end
  return ly, ry
end
