-- JourneyBestiary.lua: the creatures of your road (J.bestiary, Be; after JourneyTrials.lua), a page of the
-- Journey: a portrait gallery that fills in as you meet things and beat them.
--   journey.bestiary = { kinds[kind] = { n, t, l, z, first, last, names[name] = beaten, big, bigL } }
-- A kill is the client's own experience line (ns.killName); its kind is Be.kindOf: the peoples with a page
-- of their own by name (murloc, kobold, gnoll, ooze), then the creature family and type read off your target
-- (English words, Be.TYPES / Be.FAMILIES; kept by name), then the words in the name (Be.WORDS). A foe no
-- rule knows isn't counted. A kind's first kill and every mark in Be.MARKS is a moment of kind `beast`.
-- Lore in the three narrator voices, ASCII, our own words. Portraits: media/beasts.tga (tools/uitales.py);
-- without it (external UI, a missing file) the page draws icons.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Be = {}
J.bestiary = Be

J.ICON.beast = "INV_Misc_Head_Dragon_01"
J.KEEP.beast = true

Be.MARKS = { 100, 500, 1000, 2500, 5000 }
Be.NAMES_KEPT = 40 -- names per kind; the least beaten goes first

local function plain(s) return Q.plain(tostring(s or "")) end
local function n0(v) return tonumber(v) or 0 end
local function capital(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
local function say(n) return J.lore and J.lore.say and J.lore.say(n) or tostring(n) end
local function secret(v) return issecretvalue and issecretvalue(v) end
local function yes(v) return not secret(v) and (v == true or v == 1) end
local function kinds()
  local j = J.data()
  if type(j.bestiary) ~= "table" then j.bestiary = {} end
  if type(j.bestiary.kinds) ~= "table" then j.bestiary.kinds = {} end
  return j.bestiary.kinds
end

----------------------------------------------------------------------------
-- The sixteen kinds. many: "the murlocs"; lore: two or three passages a voice; first: a kind's first kill
----------------------------------------------------------------------------
Be.ORDER = { "beast", "boar", "bear", "bird", "spider", "ooze", "kobold", "murloc", "gnoll", "humanoid", "undead", "elemental", "giant",
  "mechanical", "demon", "dragonkin" }
Be.KINDS = {
  beast = { name = "Beasts", many = "beasts", icon = "Ability_Hunter_Pet_Wolf",
    first = { "Brought down a first wild beast in %zone%: %who%, all teeth and bad temper", "%Who% of %zone% wanted supper and picked the wrong traveler",
      "Learned in %zone% that %who% does not listen to reason",
      "%Who% sprang first in %zone%, and landed second",
      "Shared a path in %zone% with %who%, until only one of them was using it" },
    lore = { chronicle = { "Wolves, cats, crocolisks and all that hunt for a living. They bear no grudge and keep no treaties, and a traveler with food in the pack is, to them, simply food with a pack.",
        "The wild creatures of Azeroth were here before the kingdoms and expect to be here after. They hunt the edges of every road, and the edge is closer than it looks." },
      fireside = { "Teeth at one end, tail at the other, and trouble all the way along. Don't run. They like it when you run.",
        "Everybody's got a story about the wolf that got away. Yours are mostly about the ones that didn't, which I prefer." },
      bard = { "Yellow the eyes at the rim of the firelight, soft the feet that circle there.", "They own no crown, no coin, no wall, and still the wood is theirs.",
        "Hush, when the birds go quiet of a sudden; something has smelled your supper." } } },
  boar = { name = "Boars", many = "boars", icon = "Ability_Hunter_Pet_Boar",
    first = { "Met a boar in %zone%, head on, which is the only way they meet anyone", "%Who% charged in %zone%. Supper was provided",
      "Won a first argument with a boar in %zone%, and had it with onions",
      "%Who% lowered its head in %zone%, and that was the end of the discussion",
      "Held firm against a first boar in %zone%, more or less on purpose" },
    lore = { chronicle = { "Few careers of any length have begun without them. The boar is stubborn, plentiful and excellent with apples, and has taught more recruits to stand their ground than any sergeant.",
        "Boars are found wherever there are roots to dig and heroes to begin. Their livers are in constant demand, for reasons no record explains." },
      fireside = { "Everyone starts with boars. Kings started with boars. Don't let anyone tell you different.",
        "I once knew a fellow who got to level sixty on boars alone, or said so. Terrible conversation. Wonderful sausages." },
      bard = { "Sing low the tusk, the bristled back, the charge that never learned to turn.", "Humble the foe where the song begins, and humble the pot it ends in.",
        "Sing it with onions, sing it with ale, and sing it with thanks to the boar." } } },
  bear = { name = "Bears", many = "bears", icon = "Ability_Hunter_Pet_Bear",
    first = { "Stood up to a bear in %zone%. It stood up too, and was taller", "%Who% of %zone% was woken early and took it badly",
      "Beat a first bear in %zone% and walked a little wider afterwards",
      "Disagreed with %who% in %zone% over who had found the berries first",
      "Took a first swipe from a bear in %zone%, and gave a better one back" },
    lore = { chronicle = { "The bear asks only to be left alone with its fish. It is seldom granted this, and its opinion on the matter is delivered with both paws.",
        "Druids honor the bear, furriers prize it, and everyone else would do well to notice it first." },
      fireside = { "Big, brown and surprisingly quick. If you can smell the honey, you're already too close.",
        "A bear won't start a fight, they say. The people who say it have never met one." },
      bard = { "Slow the shoulder, deep the voice, and wide the arms that close.", "Mountain that walks, and sleeps, and wakes in anger.",
        "Walk wide of the cave where the breathing is slow, and leave it the end of the winter." } } },
  bird = { name = "Birds of prey", many = "birds of prey", icon = "Ability_Hunter_Pet_Vulture",
    first = { "Brought down %who% over %zone%. It had been circling for a while", "Ducked, swung, and beat a first bird of prey in %zone%",
      "Won a first fight against something with wings, in %zone%",
      "%Who% stooped on a hat in %zone%, and found the owner under it",
      "Settled with %who% in %zone%. The other birds moved along" },
    lore = { chronicle = { "Vultures, owls and hawks see the traveler long before the traveler sees them. The vulture in particular is an optimist, and follows adventurers as a matter of policy.",
        "Every battlefield has its birds. They have no side, and they are never disappointed." },
      fireside = { "When a buzzard starts following you, it knows something. Prove it wrong.",
        "They go for the eyes. And the lunch. Mostly the lunch, if you hold it up." },
      bard = { "Wide the wing and patient the shadow that slides across the stones.", "They write their rings upon the air, and wait to see who falls.",
        "Feather by feather the evening comes down, and somebody's evening is over." } } },
  spider = { name = "Spiders", many = "spiders", icon = "Ability_Hunter_Pet_Spider",
    first = { "Beat a first spider in %zone%, and checked both boots afterwards", "%Who% dropped in from above in %zone%. It did not go back up",
      "Cut a way out of a web in %zone% and thanked its owner properly",
      "Walked into a web in %zone%, and then into %who%",
      "Beat %who% in %zone%, all eight legs of it, one at a time" },
    lore = { chronicle = { "The great spiders favor caves, thick woods and the place directly above one's head. Their silk is bought by tailors who do not ask how it was come by.",
        "It is not known why the spiders of this world grew so large. It is known that they have not finished." },
      fireside = { "No. I'm not telling this one with the lamp out.", "Eight legs, eight eyes, and not one bit of manners. Shake your blanket before you get in it." },
      bard = { "Thread upon thread in the hush of the hollow, and somebody plucking the strings.", "Eight are the feet on the silver stair, and silent, all eight.",
        "Leave her the corner, leave her the dark, and carry your candle past quickly." } } },
  ooze = { name = "Oozes", many = "oozes", icon = "INV_Misc_Slime_01",
    first = { "Fought a puddle in %zone%, and won, and needed a wash", "%Who% of %zone% has been stirred, struck and scattered",
      "Got the better of a first ooze in %zone%. Most of it came off",
      "%Who% tried to eat a boot in %zone%. The foot was still in it",
      "Met something in %zone% that had to be beaten and then mopped" },
    lore = { chronicle = { "Scholars disagree on whether an ooze is one creature, several, or a leak. It dissolves the scholars' instruments, which has slowed the debate.",
        "Things are often found inside an ooze: coins, buckles, a boot. The record prefers not to dwell on the boot." },
      fireside = { "You can't stab it in the heart, it hasn't got one. You just sort of keep going until it stops being a problem.",
        "Never sit down in a damp cave. That's all I'll say. Never sit down." },
      bard = { "No bone, no blade, no name has it, and still it comes, and comes.", "It keeps the shape of all it ate, and none of them for long.",
        "Poured from the dark like a thought gone wrong, it goes where the floor is lowest." } } },
  kobold = { name = "Kobolds", many = "kobolds", icon = "INV_Misc_Candle_02",
    first = { "Did not take the candle. Took everything else, in %zone%", "Beat a first kobold in %zone%, by the light of its own hat",
      "%Who% shouted about a candle in %zone% until it could not",
      "Explained to %who% in %zone% that nobody wanted the candle. It was not convinced",
      "%Who% squeaked, swung a pick, and lost an argument in %zone%" },
    lore = { chronicle = { "Small, many and convinced that everyone they meet has come for the candle. Kobolds dig wherever there is ore, and dwell in what they dig until somebody with a sword reopens the mine.",
        "The kobold's whole philosophy may be written on a candle stub. Its chief teaching is that the reader may not have the candle." },
      fireside = { "Nobody wants your candle! I've told them. I've told them so many times.",
        "They're brave little beasts, I'll give them that. You'd be brave too, if it was that dark down there and you only had the one wick." },
      bard = { "Down in the dark is a small bright flame, and a small voice daring the world to take it.", "O keepers of wax in the roots of the hill, your night was longer than the light.",
        "Snuff not the wick of the small and afraid, unless you have need of the mine." } } },
  murloc = { name = "Murlocs", many = "murlocs", icon = "INV_Misc_Head_Murloc_01",
    first = { "Heard it, turned round, and beat a first murloc on the shores of %zone%", "%Who% of %zone% gurgled its last. Its friends had opinions",
      "Learned in %zone% that there is no such thing as one murloc",
      "%Who% ran at %zone% shouting. It was joined by everyone it had ever met",
      "Beat a first murloc in %zone%, and has heard that noise in dreams ever since" },
    lore = { chronicle = { "They build their huts at the water's edge and post no sentries, since every murloc is one. The cry goes up, and the whole village answers it at a run.",
        "No tongue known to scholars has a word for the sound they make. Every traveler in Azeroth can imitate it." },
      fireside = { "You know the noise. Don't make me do the noise. Everyone in the inn will reach for a sword.",
        "One's a nuisance, two's a fight, and there's never been just two. Fight them near the grass, not near the huts." },
      bard = { "From reed and ripple rises the cry, and all the shore runs to it.", "Glad are the drowned, for the drowned are deaf to the gurgle that comes with the dusk.",
        "Sleep not too near where the reeds are bent, for the reeds were not bent by the wind." } } },
  gnoll = { name = "Gnolls", many = "gnolls", icon = "INV_Misc_Head_Gnoll_01",
    first = { "Broke up a gnoll camp in %zone%, starting with %who%", "Beat a first gnoll in %zone%. It laughed until it didn't",
      "%Who% of %zone% swung something with a chain on it, once",
      "Followed the laughing in %zone% to %who%, and put a stop to it",
      "%Who% claimed to be in charge of %zone%. It was a short reign" },
    lore = { chronicle = { "Gnolls live by raiding, by bones and by the rule that the loudest leads. A pack that agreed with itself for a week might take a kingdom, and no pack ever has.",
        "Their camps may be known by the smell, the bones and the shouting, generally in that order." },
      fireside = { "Hyenas on their hind legs, with flails. Whoever thought of that wants a word from me.",
        "Every gnoll thinks it's in charge. That's why you can take the camp one tent at a time." },
      bard = { "Loud is the laughter round the bone fire, and louder who laughs last.", "Mangy the banner and matted the mane, and hungry, forever, the pack.",
        "Give them a bone and they fight for the bone; give them a banner, they'll chew it." } } },
  humanoid = { name = "Outlaws and raiders", many = "outlaws and raiders", icon = "INV_Misc_Bandana_03",
    first = { "Crossed blades with %who% in %zone%, the first foe with a name for you too", "%Who% of %zone% asked for the purse and got the other hand",
      "Beat a first outlaw in %zone%, and went through the pockets for the sake of justice",
      "%Who% stepped out from behind a tree in %zone%, and should have stayed there",
      "Was told to stand and deliver by %who% in %zone%, and did stand" },
    lore = { chronicle = { "Bandits, cultists, war bands and pirates: folk who chose their side, and stood on it with a weapon. They are the only foes in this book who might have written one.",
        "They mask their faces, share out the takings and post a guard on the road. In another life half of them would have been good company." },
      fireside = { "They've got mothers, you know. Mothers who'd be ashamed of them. So don't feel too bad.",
        "The trouble with fighting people is that they talk. The good thing about it is the pockets." },
      bard = { "Red the scarf and quick the knife, and short the road they chose.", "They too had songs, and sang them low, and posted a watch at the ford.",
        "Somebody's brother, somebody's son; the road has a great many turnings." } } },
  undead = { name = "The undead", many = "undead", icon = "Spell_Shadow_RaiseDead",
    first = { "Sent %who% back to a grave in %zone%, more firmly this time", "Beat something in %zone% that had already died once",
      "Laid a first restless soul to rest in %zone%, none too gently",
      "Gave %who% of %zone% the rest it had been missing",
      "%Who% rose in %zone%, and was asked firmly to lie down again" },
    lore = { chronicle = { "Skeletons, ghouls and the grieving dead. Some were raised by a will not their own and some merely never stopped. The kindest thing that can be done for either is done with an edge.",
        "They do not eat, sleep or bargain, and they do not forget the road to the village. That is the worst of it: once, they lived there." },
      fireside = { "You'd think being dead would slow them down. It does the opposite. Nothing left to be tired with.",
        "I always say sorry, after. You never know who it used to be." },
      bard = { "Rise, said a voice, and they rose without waking. Rest, says the blade, and they rest.", "Hollow the helm, and hollow the hand, and hollow the bell that calls them.",
        "Soft on the grave, and speak their names, if any are left who know them." } } },
  elemental = { name = "Elementals", many = "elementals", icon = "Spell_Fire_Elemental_Totem",
    first = { "Fought a piece of the world itself in %zone%, and it was the piece that broke", "%Who% of %zone% has returned to the stuff it was made of",
      "Beat a first elemental in %zone%. The ground there is still grumbling",
      "%Who% rose up out of %zone%, and was put back",
      "Learned in %zone% that the scenery can hit back" },
    lore = { chronicle = { "Fire, stone, water and wind, given a temper and arms to show it with. The shamans say they were not always angry, and that it would be polite to ask why.",
        "An elemental cannot be killed, strictly speaking. It is persuaded to go back to being weather, gravel or steam." },
      fireside = { "You can't reason with a rock. I've tried. You can break it, though, which is more than it can say of you.",
        "Fire ones, hit with a long stick. Water ones, wear the bad boots. That's all the wisdom I've got." },
      bard = { "Stone took a breath, and flame took a stride, and the hill came down to the road.", "Older than names is the rage in the deep, and it wakes with a sound like doors.",
        "Speak to the storm as you would to a king, and stand where a king cannot reach you." } } },
  giant = { name = "Giants and ogres", many = "giants and ogres", icon = "INV_Misc_Head_Dwarf_01",
    first = { "Brought down %who% in %zone%, and stood well clear of where it landed", "Beat a first giant of a foe in %zone%, mostly around the knees",
      "%Who% of %zone% looked down on you, briefly",
      "Won against %who% in %zone%, after a good deal of running between its feet",
      "%Who% swung at %zone% in general, and missed the one thing it was aiming at" },
    lore = { chronicle = { "Ogres by the hall and giants by the shore: large, strong and rarely in a hurry. An ogre with two heads is held by other ogres to be a genius, since it can count to both.",
        "They leave deep tracks and wide gaps in fences. It is advised to follow neither without company." },
      fireside = { "Aim for the knees. Then aim for wherever the knees used to be.",
        "They're not stupid, they're just in no rush. When you're that big, the world waits for you." },
      bard = { "Hill upon hill went walking that day, and the small one went between.", "Great was the club and greater the arm, and greatest of all was the fall.",
        "Ask of the hill if it slept last night, and mind that the hill does not answer." } } },
  mechanical = { name = "Machines", many = "machines", icon = "INV_Gizmo_02",
    first = { "Took %who% apart in %zone%, and had three pieces left over", "Beat a first machine in %zone%. It was still ticking, but only out of habit",
      "Argued with clockwork in %zone% and won on points",
      "%Who% was only following instructions in %zone%. So was the hammer",
      "Found the loose bolt on %who% in %zone%, with a sword" },
    lore = { chronicle = { "Harvest golems, alarm-bots and other inventions whose makers have since moved some distance away. They do precisely what they were told, and that is the whole of the difficulty.",
        "A machine bears no malice. This is no comfort at all to anyone standing in front of the blades." },
      fireside = { "Some gnome made that. Some gnome is very sorry, or ought to be.",
        "The trick is to find the bit that spins and stop it spinning. With your sword, not your hand. I said NOT your hand." },
      bard = { "Tick went the heart that was never a heart, and round went the hands with the knives.", "Wound by a hand that has gone from the bench, it walks the rows it was given.",
        "Who was it wound you, and where have they gone, and why do you still keep the hours?" } } },
  demon = { name = "Demons", many = "demons", icon = "Spell_Shadow_SummonFelGuard",
    first = { "Sent a first demon back where it came from, by way of %zone%", "%Who% of %zone% offered a bargain. The answer was no",
      "Beat %who% in %zone%, and the air smelled of struck matches till evening",
      "%Who% knew every weakness in %zone% but its own",
      "Answered %who% in %zone% with steel, which it had not been expecting" },
    lore = { chronicle = { "Every one of them came through a door that somebody opened. The satyrs were elves once, the imps were never anything better, and none of them were invited twice.",
        "The Legion has been driven from this world, and has left a remarkable number of its people behind." },
      fireside = { "Rule one: don't shake hands. Rule two: don't sign anything. There's no rule three, you'll be busy.",
        "They always promise you something. Funny how it's never lunch." },
      bard = { "Green burned the door, and laughing they came, and laughing one was closed.", "Sweet is the bargain and small the hand that writes your name in the ash.",
        "Lock the door and blot out the ring, and count what was promised, and burn it." } } },
  dragonkin = { name = "Dragonkin", many = "dragonkin", icon = "INV_Misc_Head_Dragon_01",
    first = { "Beat a first dragonkin in %zone%, and kept both eyebrows", "%Who% of %zone% breathed in. That was as far as it got",
      "Faced down %who% in %zone%, and the scales still shine in the telling",
      "%Who% was small for a dragon, in %zone%, and large for a surprise",
      "Stood where the fire wasn't, in %zone%, and beat %who%" },
    lore = { chronicle = { "Whelps, drakes and those that serve the old flights. The smallest of them is a fire hazard. The largest have watched empires come and go, and could not tell you which was yours.",
        "To write of dragons is an honor, and to write of them afterwards is a greater one." },
      fireside = { "Even the little ones breathe fire. ESPECIALLY the little ones. They've just learned how, and they're proud of it.",
        "If it's asleep, let it sleep. If it's awake, it's already decided about you." },
      bard = { "Gold in the eye and night on the wing, and the sky itself steps aside.", "First were their names in the making of songs, and last shall they be to be sung.",
        "Tread very light on the warm black stone, for the floor may be somebody sleeping." } } },
}
-- what a sharp eye learns: a line each at 5, 25 and 100 beaten (Be.NOTE_AT); seek: a hint while it is unmet
Be.NOTE_AT = { 5, 25, 100 }
for kind, more in pairs({
  beast = { seek = "The wilds of any land, just off the road.",
    notes = { "They seldom hunt alone. Where there is one wolf, look behind you for the other.",
      "Many of them flee when badly hurt, and come back with cousins.",
      "Hides, fangs and claws all have a buyer. The meat has a cook." } },
  boar = { seek = "Farm country and gentle hills, wherever somebody is just starting out.",
    notes = { "It charges in a straight line. Be somewhere else at the end of it.",
      "The snout is good, the ribs are better, and the liver is always wanted by somebody.",
      "The old grey ones have won more fights than most guards." } },
  bear = { seek = "Deep woods and quiet hills, near water with fish in it.",
    notes = { "It stands up to look bigger. It did not need to.",
      "The swipe is slow to start and very quick to finish.",
      "Never step between a bear and a smaller bear." } },
  bird = { seek = "Open country, bare trees and the edges of old battlefields.",
    notes = { "Watch the shadow on the ground. It turns before the bird does.",
      "A circling vulture marks something dead. It may also mark something hopeful.",
      "The feathers fletch arrows, stuff pillows and end up in everything else." } },
  spider = { seek = "Caves, thick woods and any mine left empty for a year.",
    notes = { "Their poison goes on working after the spider has stopped.",
      "If the web is fresh, so is the appetite.",
      "Good silk does not burn and seldom breaks. Tailors pay well and look away." } },
  ooze = { seek = "Damp caves, old sewers and places where something was spilled.",
    notes = { "It has no front. Do not wait for it to turn round.",
      "The green ones sting. So do the others. Do not taste any of them.",
      "Whatever it swallowed last is still in there, and may be yours to keep." } },
  kobold = { seek = "Mines, or anything that was a mine before they got in.",
    notes = { "Follow the candles. They are always brightest near the best ore.",
      "One squeak brings the whole tunnel. Fight them near the way out.",
      "They hoard wax, tallow and string, and will trade gold to get more." } },
  murloc = { seek = "Any shore, lake or river. Listen first.",
    notes = { "They run when hurt, straight to the nearest friends. Do not follow.",
      "The huts mark the middle of the village. Start from the edges.",
      "The eyes are never quite closed, and the fins are worth a few coppers." } },
  gnoll = { seek = "Rough camps on the edges of farm country, within smell of the road.",
    notes = { "The biggest one is in charge. The next biggest is waiting for an accident.",
      "They throw what they are holding, and are always holding something.",
      "A paw fetches a reward in more than one town." } },
  humanoid = { seek = "Camps, ruined towers and any road with a good hiding place beside it.",
    notes = { "Drop the healer first. They would do the same to you.",
      "They run for help when it goes badly. Be quick, or be ready.",
      "Cloth, coin and letters: nobody else in this book carries all three." } },
  undead = { seek = "Old graveyards, lost towns and the lands the plague went through.",
    notes = { "Poison and fear do little to the dead. An edge or a prayer does more.",
      "They do not run away, and they do not get tired. You will have to do both.",
      "If the crows have left a village, ask why before you go in." } },
  elemental = { seek = "Wherever the land itself seems angry: burned ground, wild water, broken hills.",
    notes = { "Do not fight fire with fire. It has been tried, and the fire liked it.",
      "What is left behind when they fall is wanted by every good smith and alchemist.",
      "A calm one may be spoken to. Shamans know how. The rest of us should bow and back away." } },
  giant = { seek = "Ogre mounds, lonely shores and high places with very large footprints.",
    notes = { "The club comes down slowly. That is no help if you are standing still.",
      "Two heads on an ogre means magic from one of them. Watch the lips.",
      "They will count you before they fight you. It takes them a while. Use it." } },
  mechanical = { seek = "Fields gone wild around Westfall, and anywhere a gnome has left in a hurry.",
    notes = { "It does not bleed, sleep or fear. It does rust.",
      "When the ticking gets faster, stand further away.",
      "Good for gears, bolts and scrap. Engineers cry a little when you bring them in pieces." } },
  demon = { seek = "Corrupted woods, broken circles and the towers of warlocks who got it wrong.",
    notes = { "They cast as readily as they claw. Break the word off in the middle.",
      "A small one near a circle means a larger one was meant to come.",
      "They always seem to know your name. Do not ask them how." } },
  dragonkin = { seek = "Swamps, burned hills and mountains where the snow has melted for no reason.",
    notes = { "Fight from the side. The front has fire, and the back has a tail.",
      "Where there are whelps there are eggs, and where there are eggs there is a mother.",
      "Black for spite, red for life, green for dreams, blue for magic, bronze for time. Learn the colors early." } },
}) do Be.KINDS[kind].seek, Be.KINDS[kind].notes = more.seek, more.notes end
Be.MARK_LINES = { "%N% %many% beaten now. Word gets about, even among %many%", "The %nth% of the %many% fell in %zone%. The rest have begun to take it personally",
  "%N% %many%, by this book's count. There were a few it did not see", "Mothers among the %many% use your name at bedtime now: %n% beaten",
  "%N% %many% have met you, and the meetings were short", "Closed the tally in %zone% at %n% %many%, and opened a fresh page for more",
  "The %many% of %zone% have started posting a lookout. It has not helped: %n% beaten", "%N% %many% beaten, and the drawing of them is getting rather good",
  "Beat the %nth% of the %many% in %zone%, and could draw one from memory", "There were %n% more %many% in the world when this book was begun" }
-- How well a kind is known, by the number beaten.
Be.STUDY = { { 1000, "Their legend, and not a kind one" }, { 500, "The dread of their kind" }, { 100, "Known to them by sight" }, { 25, "Well studied" },
  { 5, "Known to you" }, { 1, "Barely met" } }
function Be.study(n)
  for _, s in ipairs(Be.STUDY) do if n >= s[1] then return s[2] end end
  return "Not yet met"
end
-- The rank after this one: how many beaten it takes, its words; nil at the top.
function Be.nextStudy(n)
  for i = #Be.STUDY, 1, -1 do if n < Be.STUDY[i][1] then return Be.STUDY[i][1], Be.STUDY[i][2], Be.STUDY[i + 1] and Be.STUDY[i + 1][1] or 0 end end
end

----------------------------------------------------------------------------
-- What kind is it?
----------------------------------------------------------------------------
Be.OWN = { { "murloc", "murloc" }, { "kobold", "kobold" }, { "gnoll", "gnoll" }, { "ooze", "ooze" }, { "slime", "ooze" }, { "jelly", "ooze" } }
Be.FAMILIES = { spider = "spider", boar = "boar", bear = "bear", owl = "bird", ["carrion bird"] = "bird", ["bird of prey"] = "bird" }
Be.TYPES = { beast = "beast", dragonkin = "dragonkin", demon = "demon", elemental = "elemental", giant = "giant", undead = "undead",
  humanoid = "humanoid", mechanical = "mechanical" }
Be.WORDS = {
  { "ogre", "giant" }, { "giant", "giant" }, { "ettin", "giant" },
  { "golem", "mechanical" }, { "harvest watcher", "mechanical" }, { "harvest reaper", "mechanical" }, { "shredder", "mechanical" },
  { "skelet", "undead" }, { "zombie", "undead" }, { "ghoul", "undead" }, { "wraith", "undead" }, { "scourge", "undead" }, { "undead", "undead" },
  { "whelp", "dragonkin" }, { "drake", "dragonkin" }, { "dragon", "dragonkin" }, { "wyrm", "dragonkin" },
  { "elemental", "elemental" }, { "satyr", "demon" }, { "felguard", "demon" }, { "voidwalker", "demon" }, { "succubus", "demon" },
  { "quilboar", "humanoid" }, { "bristleback", "humanoid" }, { "razorfen", "humanoid" }, { "defias", "humanoid" }, { "kolkar", "humanoid" },
  { "centaur", "humanoid" }, { "naga", "humanoid" }, { "harpy", "humanoid" }, { "trogg", "humanoid" }, { "bandit", "humanoid" },
  { "pirate", "humanoid" }, { "troll", "humanoid" }, { "thug", "humanoid" }, { "bloodsail", "humanoid" }, { "blackrock", "humanoid" },
  { "spider", "spider" }, { "tarantula", "spider" }, { "widow", "spider" },
  { "boar", "boar" }, { "bear", "bear" }, { "grizzly", "bear" },
  { "vulture", "bird" }, { "buzzard", "bird" }, { "owl", "bird" }, { "hawk", "bird" }, { "condor", "bird" }, { "swoop", "bird" },
  { "wolf", "beast" }, { "worg", "beast" }, { "coyote", "beast" }, { "raptor", "beast" }, { "crocolisk", "beast" }, { "tiger", "beast" },
  { "panther", "beast" }, { "lion", "beast" }, { "prowler", "beast" }, { "scorpid", "beast" }, { "basilisk", "beast" }, { "kodo", "beast" },
  { "hyena", "beast" }, { "plainstrider", "beast" }, { "gorilla", "beast" }, { "crawler", "beast" }, { "turtle", "beast" }, { "bat", "beast" },
}
-- a word at the start of a word: "Owlbeast" is an owl, "Bowl" isn't
local function has(low, word) return (" " .. low):find("[^%a]" .. word) ~= nil end
local seen, seenN = {}, 0
function Be.kindOf(name, kind, family)
  local low = tostring(name or ""):lower()
  for _, o in ipairs(Be.OWN) do if has(low, o[1]) then return o[2] end end
  local f = type(family) == "string" and not secret(family) and Be.FAMILIES[family:lower()]
  if f then return f end
  local t = type(kind) == "string" and not secret(kind) and Be.TYPES[kind:lower()]
  if not t or t == "beast" then
    for _, w in ipairs(Be.WORDS) do
      if has(low, w[1]) and (not t or w[2] == "spider" or w[2] == "boar" or w[2] == "bear" or w[2] == "bird") then return w[2] end
    end
  elseif t == "humanoid" and has(low, "ogre") then return "giant" end
  return t or nil
end
-- The kind of a foe by name alone: one you met this session, else one the words tell, else one filed before.
function Be.shapeOf(name)
  local s = seen[name]
  return s and s.kind or Be.kindOf(name)
end
local function keep(name, kind, level)
  if not seen[name] then
    seenN = seenN + 1
    if seenN > 200 then seen, seenN = {}, 1 end
  end
  seen[name] = { kind = kind, level = level }
end
function Be.readTarget()
  local ok, attack = pcall(UnitCanAttack, "player", "target")
  if not ok or not yes(attack) or yes(try(UnitIsPlayer, "target")) then return end
  local name = try(ns.unitName, "target")
  if type(name) ~= "string" or secret(name) then return end
  local level = try(UnitLevel, "target")
  level = not secret(level) and tonumber(level) or nil
  keep(name, Be.kindOf(name, UnitCreatureType and try(ns.creatureType, "target"), UnitCreatureFamily and try(ns.creatureFamily, "target")), level)
end

----------------------------------------------------------------------------
-- A kill
----------------------------------------------------------------------------
local function nth(n)
  local r = n % 100
  local tail = (r > 10 and r < 14) and "th" or ({ "st", "nd", "rd" })[n % 10] or "th"
  return ns.thousands(n) .. tail
end
function Be.killed(name)
  local s = seen[name]
  local kind = s and s.kind or Be.kindOf(name)
  local K = kind and Be.KINDS[kind]
  if not K then return end
  local all = kinds()
  local r = all[kind]
  local _, land = J.here()
  land = land and plain(land) or nil
  local who = plain(name)
  if who == "" then who = K.many end
  local fresh = type(r) ~= "table"
  if fresh then
    r = { n = 0, t = J.now(), l = J.level(), z = land, first = who, names = {} }
    all[kind] = r
  end
  if type(r.names) ~= "table" then r.names = {} end
  r.n = n0(r.n) + 1
  r.last = who
  if not r.names[who] then
    local count, least = 0, nil
    for n, c in pairs(r.names) do
      count = count + 1
      if not least or c < r.names[least] or (c == r.names[least] and n < least) then least = n end
    end
    if count >= Be.NAMES_KEPT and least then r.names[least] = nil end
  end
  r.names[who] = n0(r.names[who]) + 1
  local lv = s and s.level
  if lv and lv > n0(r.bigL) then r.bigL, r.big = lv, who end
  local vars = { zone = land or "the wilds", who = (who:gsub("^The ", "the ")), many = K.many, n = ns.thousands(r.n), N = ns.thousands(r.n), nth = nth(r.n) }
  vars.Who = capital(vars.who)
  if fresh then
    J.add("beast", J.fresh(K.first, "beast" .. kind, "beast", vars), "New in your bestiary: " .. K.name, { who = who, n = 1 })
    ns.refreshTab("journey")
  else
    for _, m in ipairs(Be.MARKS) do
      if r.n == m then
        J.add("beast", J.fresh(Be.MARK_LINES, kind .. m, "beast", vars), K.name .. ": " .. ns.thousands(m) .. " beaten", { who = who, n = m })
        ns.refreshTab("journey")
      end
    end
  end
end
function Be.known()
  local n, total = 0, 0
  for _, k in ipairs(Be.ORDER) do
    local r = kinds()[k]
    if type(r) == "table" and n0(r.n) > 0 then n, total = n + 1, total + r.n end
  end
  return n, total
end

----------------------------------------------------------------------------
-- The page
----------------------------------------------------------------------------
local picked -- the kind you clicked; else the one you have beaten most
local function portrait(U, C, kind, x, y, size, alpha, met)
  local ink = C.ink
  local t = ns.art.book.cell and ns.art.book.cell(U, "beasts", kind, x, y, size, size, { ink[1], ink[2], ink[3], alpha })
  if not t and met then U.icon(Be.KINDS[kind].icon, x + size / 4, y + size / 4, size / 2) end
  return t
end
local function rows(U, C, W, y, list)
  for _, r in ipairs(list) do
    U.T(r[1], 6, y, 120, "small", C.inkSoft)
    local h = U.T(r[2], 126, y, W - 132, "small", C.ink, "RIGHT") -- a long name takes a second line
    y = y + math.max(12, tonumber(h) or 0) + 5
  end
  return y
end
function Be.page(V, y)
  local all = kinds()
  local L, R = V.L, V.R
  local known, total = Be.known()
  local chosen = picked and all[picked] and picked or nil
  if not chosen then
    local most = 0
    for _, k in ipairs(Be.ORDER) do if type(all[k]) == "table" and n0(all[k].n) > most then chosen, most = k, all[k].n end end
  end
  -- the left sheet: the chosen creature's own page
  local U, C, W = L.U, L.C, L.W
  local ly = y
  local r = chosen and all[chosen]
  if r then
    local K = Be.KINDS[chosen]
    local n = n0(r.n)
    local size = math.min(168, W - 60)
    if portrait(U, C, chosen, (W - size) / 2, ly, size, 0.92, false) then ly = ly + size + 4
    else U.icon(K.icon, W / 2 - 24, ly + 4, 48); ly = ly + 62 end
    ly = ly + U.T(K.name:upper(), 0, ly, W, "title", C.ink, "CENTER") + 2
    ly = ly + U.T(Be.study(n), 0, ly, W, "small", C.gold, "CENTER") + 5
    -- how far to the next rank
    local goal, rank, from = Be.nextStudy(n)
    if goal then
      local bw = math.min(200, W - 40)
      U.meter((W - bw) / 2, ly, bw, 5, (n - from) / (goal - from), C.gold)
      ly = ly + 9
      ly = ly + U.T(ns.thousands(goal - n) .. " more to beat until \"" .. rank .. "\"", 0, ly, W, "small", C.inkSoft, "CENTER") + 5
    end
    ly = ly + J.draw.ornament(U, C, 0, ly, W) + 6
    ly = ly + J.draw.initialed(U, C, table.concat(K.lore[J.voice.style()] or K.lore.chronicle, " "), 6, ly, W - 12) + 12
    local names = 0
    for _ in pairs(r.names or {}) do names = names + 1 end
    ly = ly + U.sectionTitle("YOUR RECORD", ly)
    ly = rows(U, C, W, ly, {
      { "Beaten so far", ns.thousands(n) },
      { "First one beaten", r.first or "?" },
      { "When and where", "Day " .. J.draw.dayOf(J.data(), r.t) .. ", in " .. (r.z or "the wilds") .. ", when you were level " .. n0(r.l) },
      { "Different names beaten", ns.thousands(names) .. (names >= Be.NAMES_KEPT and " or more" or "") },
      r.big and { "Highest level beaten", r.big .. " (level " .. r.bigL .. ")" } or nil,
    }) + 8
    ly = ly + U.sectionTitle("FIELD NOTES", ly)
    for i, note in ipairs(K.notes) do
      local at = Be.NOTE_AT[i]
      local open = n >= at
      U.T(open and "*" or "?", 6, ly, 12, "small", open and C.gold or C.inkSoft, "CENTER")
      ly = ly + U.T(open and note or ("Beat " .. at .. " of them and this note is written."), 24, ly, W - 30, "body", open and C.ink or C.inkSoft) + 6
    end
    ly = ly + 6
    local top = {}
    for n, c in pairs(r.names or {}) do top[#top + 1] = { n, n0(c) } end
    table.sort(top, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    ly = ly + U.sectionTitle("MOST OFTEN BEATEN", ly)
    for i = 1, math.min(6, #top) do
      local w = math.max(3, (W - 12) * top[i][2] / top[1][2])
      U.rect(6, ly, w, 18, { C.gold[1], C.gold[2], C.gold[3], 0.14 }, "border", 1)
      U.T(top[i][1], 12, ly + 3, W - 90, "small", C.ink)
      U.T(ns.thousands(top[i][2]), W - 76, ly + 3, 66, "small", C.ink, "RIGHT")
      ly = ly + 22
    end
  else
    if J.tome and J.tome.crest(U, C, "quill", (W - 120) / 2, ly + 30, 120, 0.7) then ly = ly + 164 end
    ly = ly + U.T("THE PAGES ARE EMPTY", 0, ly, W, "title", C.ink, "CENTER") + 8
    ly = ly + U.T("Every kind of creature you beat is drawn here, with what is known of it and what you have added. The first is out there somewhere, minding its own business.",
      24, ly, W - 48, "body", C.inkSoft, "CENTER") + 8
  end
  -- the right sheet: the gallery
  U, C, W = R.U, R.C, R.W
  local ry = y
  ry = ry + U.sectionTitle("THE BESTIARY", ry, known .. " of " .. #Be.ORDER .. " kinds beaten, " .. ns.thousands(total) .. " creatures in all")
  local cw = math.floor(W / 4)
  local size = cw - 14
  for i, k in ipairs(Be.ORDER) do
    local x, cy = ((i - 1) % 4) * cw, ry + math.floor((i - 1) / 4) * (size + 40)
    local rec, K = all[k], Be.KINDS[k]
    local met = type(rec) == "table"
    if k == chosen then
      local g = C.gold
      U.rect(x + 1, cy - 3, cw - 2, size + 36, { g[1], g[2], g[3], 0.16 }, "border", 1)
      U.rect(x + 1, cy + size + 32, cw - 2, 1, { g[1], g[2], g[3], 0.8 }, "border", 2)
    end
    portrait(U, C, k, x + 7, cy, size, met and 0.9 or 0.1, met)
    if not met then U.T("?", x, cy + size / 2 - 12, cw, "title", C.inkSoft, "CENTER") end
    U.T(met and K.name or "Unmet", x, cy + size + 2, cw, "small", met and C.ink or C.inkSoft, "CENTER")
    if met then U.T(ns.thousands(n0(rec.n)), x, cy + size + 16, cw, "small", C.gold, "CENTER") end
    U.hit(x, cy - 3, cw, size + 36, met and K.name or "Not yet met",
      met and (Be.study(n0(rec.n)) .. ". Click to read its page.") or ("Beat one, and it is drawn here. Where to look: " .. K.seek),
      met and function() picked = k; ns.refreshTab("journey") end or nil, "Beast " .. k)
  end
  ry = ry + 4 * (size + 40) + 4
  return ly, ry
end
J.addPage("Bestiary", "Every kind of creature you have beaten, drawn from life, with what is known of it.", Be.page, "Map")

----------------------------------------------------------------------------
-- Filters, layers, cards, chapters, start
----------------------------------------------------------------------------
do
  local F = J.FILTER_KINDS
  if type(F) == "table" and F[3] then F[3].beast = true end
  for _, lay in ipairs(type(J.LAYERS) == "table" and J.LAYERS or {}) do if lay.key == "battles" and lay.kinds then lay.kinds.beast = true end end
  if J.lore and J.lore.CARD_KINDS then J.lore.CARD_KINDS.beast = "New in your bestiary" end
  if J.HIGHLIGHT then J.HIGHLIGHT.beast = 3 end
  local Vo = J.voice
  if Vo and Vo.M and Vo.noticers then
    Vo.M.beBeast = {
      chronicle = { "The bestiary gained an entry in this chapter: %kinds%.", "Newly drawn in the bestiary, and still wet: %kinds%.", "Creatures met and beaten here for the first time: %kinds%." },
      fireside = { "You met something new, too: %kinds%. You drew them very badly at first.", "First time against %kinds%, this one. You've had practice since.",
        "New in the creature book: %kinds%. I'd not have got close enough to draw them." },
      bard = { "New to the song came %kinds%, and the hero beat them.", "For the first time the hero fought %kinds%, and lived to describe them.", "A new page was drawn in the bestiary for %kinds%." } }
    Vo.noticers[#Vo.noticers + 1] = function(c)
      local list = {}
      for _, e in ipairs(c.events) do
        local name = e.k == "beast" and type(e.d) == "string" and e.d:match("^New in your bestiary: (.+)$")
        if name and #list < 3 then
          for _, K in pairs(Be.KINDS) do if K.name == name then list[#list + 1] = K.many end end
        end
      end
      if #list > 0 then
        local text = #list == 1 and list[1] or (table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list])
        c.add(4, 4, "beBeast", { kinds = text })
      end
    end
  end
end

local frame
function ns.startJourneyBestiary()
  if frame then return end
  kinds()
  frame = CreateFrame("Frame")
  pcall(frame.RegisterEvent, frame, "PLAYER_TARGET_CHANGED")
  pcall(frame.RegisterEvent, frame, "CHAT_MSG_COMBAT_XP_GAIN")
  if ns.perfWatch then ns.perfWatch(frame, "JourneyBestiary.lua") end
  frame:SetScript("OnEvent", function(_, event, text)
    local ok, err = pcall(function()
      if event == "PLAYER_TARGET_CHANGED" then return Be.readTarget() end
      local name = ns.killName and ns.killName(text)
      if name then Be.killed(name) end
    end)
    if not ok and not Be.errored then Be.errored = true; ns.sayAs("journey", "journey bestiary error: " .. plain(err)) end
  end)
end

function ns.journeyBestiaryDebugLines()
  local known, total = Be.known()
  return { "journey bestiary: " .. known .. " kinds, " .. total .. " beaten; creature type API " .. (UnitCreatureType and "yes" or "no")
    .. (Be.errored and " (an error was reported)" or "") }
end
