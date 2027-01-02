# Leveling Codex

## v0.38.39

### Step guide

- **Skip quests your reputation isn't high enough for.** When an NPC won't take or offer a quest at your standing (Kernda in Timbermaw Hold and the Deadwood Ritual Totem, for example), the step now says which standing it needs, where you are and how much is missing, with a **Skip until Neutral** button. The step comes back when you have the reputation and are near the NPC again.
    - It also covers the Winterfall Ritual Totem, the Gelkis centaur quests in Desolace, Young Crocolisk Skins in the Wetlands and two Blackmaw Hold quests.
    - Meilosh's Runecloth quest in Timbermaw Hold only shows once you're Friendly.

## v0.38.38

### The Codex on clients in other languages

- **Playing in French, German, Spanish, Russian or any other language** now works far better. The Codex looked for the game's English names, so on other clients many features stayed empty or didn't react. It now goes by the game's own IDs. The Codex's own text is still in English.
    - **Professions** are recognized: your skill, the next step, the crafting window guide, recipes you know, trainers and vendor shopping lists.
    - **Macros** are written with your client's spell names, and macros an earlier version wrote in English are replaced the next time your macros refresh.
    - **Talents**: the next talent is found in your talent window, and the talents you already have are read correctly.
    - **Auction house**: searches use the names your auction house knows. Prices, shopping lists and craft profits match your items.
    - **Flight paths** you have are recognized, so the arrow plans flights and the right flight master is marked.
    - **Step guide**: target buttons, bind and hearth steps, gold farms and dungeon guides recognize the places and creatures around you.
    - **Gear advice** reads weapon types, armor and item effects in your language.
    - **The Journey** tells battlegrounds, duels, honor, loot and crafting from your client's messages.

## v0.38.37

### An arrow that knows the ground

- **The arrow follows the ground.** It now knows where you can walk in the Eastern Kingdoms, Kalimdor and Zephras Isle: round mountains and lakes, over bridges, through doors, tunnels and caves, and down the lifts. It points along the way up to 22 yards ahead instead of straight through the mountain, and the distance is what's left to walk.
- **It keeps you on your mount.** The way takes bridges, walkways and banks, and only swims when going round would take much longer.
- **The gold line shows that way too**, on the minimap and on the world map, all the way to the step. Leave the line and it finds a new way from where you are. At a portal the line stops, and goes on at the other end.
- **Right up to the one you look for.** With floors over each other, the line ends at the NPC or mob itself, not on the floor above or some yards beside them. In narrow gaps, doorways and winding stairs the arrow keeps you on the way through.
- **Lifts have a name.** Going to the Undercity or Thunder Bluff, the arrow says which lift to take.
- **Your corpse too.** As a ghost the arrow and the gold line follow the walk back, also when the graveyard lies in the next zone.
- **Flights are weighed against the real walk.** When the way on foot is a long one round, the arrow sends you to the flight master sooner.
- **The locked gate to the Searing Gorge** is only used when you can open it: with its key, as a rogue from level 45, or as a ghost. Everyone else is led round.
- **Archmage Xylem's tower** can't be walked to, so the arrow leads to Sanath Lim-yo, who sends you up.
- **The way there** lists the walk ahead of you with its real length and time.
- **Going back to straight lines:** turn off Follow walking paths in Settings > Questing.

### Loot and gear upgrades

- **New: Best upgrades.** Open Loot and click Show my best upgrades to see the biggest upgrade you can go and get for every slot, all on one page. Pick what to look at: anything, quest rewards, dungeons, raids, vendors and crafting, lucky drops, or what's listed at the auction house.
- **By place** turns it around: which dungeon, zone or profession would do the most for your gear, and what you'd get there. Dungeons open their guide from the same page.
- **Up to 5 levels ahead** adds the gear you can wear soon, so you can start a quest chain early. Not for me hides an item you don't want to see.
- **About 500 more items and over 2,000 more places to get gear**, including new Forever quest rewards, reputation vendors and rare enemies. Stats were corrected on more than 100 items.
- **Only gear you can really get.** Quests for another class, race or faction and quests you already turned in no longer count as a way to get an item. Neither do quests far above your level, enemies your own side is friends with, or a second copy of a ring you can only have one of.
- **Reputation gear knows your standing.** It's suggested once you've reached it, and says "Reach Honored with Ratchet first" until then.
- **Quests from wanted posters, chests and items** now say where they start.
- **Profession gear** such as engineering goggles is only suggested when your skill is high enough.
- **Each stat shows what it's worth.** An item's page lists how much every stat adds to or takes from the score for your build.
- **Gear ratings checked for every spec.** All 28 talent paths were gone through from level 15 to 60, and these changed:
    - Arcane mages now get spell power before Spirit.
    - Destruction warlocks get Fire gear once they have Incinerate, and Shadow gear before that.
    - Healers value critical strikes more, Holy paladins most of all.
    - Warriors, Retribution paladins and Enhancement shamans value Stamina more while leveling.
    - Attack and casting speed on gear now counts, for what your spec really gets from it.
- **Gear advice stays with the path you follow.** A Holy priest's or Restoration shaman's path spends early points in other trees, and upgrades sometimes followed those instead. Your own talents also count from level 14 now, so a build that differs from your path is noticed sooner.
- **Blackrock Depths drops** now name the dungeon and its boss.
- **Loot pages open by themselves.** The first equipment slot you opened could stay on "Opening the catalog..." until you went back and opened it again.

### Auction house

- **Gear upgrades on the auction house.** A new Upgrades tab rates the gear listed right now against what you wear, with the same gear scores as your tooltips. It shows how much better each piece is, what it replaces, which stats change and what it costs. Filter by slot and price, or look a few levels ahead. One click checks the listing and a second buys it.
- **Upgrades for your other characters.** Pick any character of your faction on that realm at the top of the tab and shop for them from whoever you're playing. If one of them already carries the piece, or has it in the bank, the tab says so before you buy.

### All your characters

- **All your characters on one page.** Stats has a new Characters page with everyone's level, rested XP, gold, zone and professions. Click one to see their worn gear. Each character joins the page the first time you log in to them. `/codex characters` opens it.
- **Which character has it?** Type an item's name at the top of the Characters page to see which of your characters have it and where: bags, bank, mail, auctions or worn. `/codex has linen cloth` does the same. Each character's sheet now shows their bags, bank and mail too, and says when the first mail runs out. Open the bank and the mailbox once on each character so the Codex can remember them. What you mail to one of your own characters counts as theirs right away.
- **Item tooltips name your other characters.** One short line, such as "Yours: 135  Banker 52", and Shift shows where each one keeps them. Turn it off in Settings > Helpers > Bags.

### Step guides

- **Shorter steps.** About 60 leveling steps that were a wall of text now say it in a few lines, and so do all escort steps.
- **Shopping steps show what to get.** Every step that has you buy or gather items lists each one with its icon and how many you have, such as the five beast parts for the Blasted Lands bloodmages.
- **A Mithril Casing check for A-Me 01.** The level 53-55 Un'Goro chapter now starts by checking your bags for the casing A-Me 01 needs. Its icon and count stay on the steps until you have it, and the step says when yours is in the bank.
- **Escorts can be skipped when the NPC is gone.** If another player has taken Ringo, A-Me 01, Galen Goodward or any of the other escorts in the leveling guides, the step now offers a Skip button, and the guide carries on without that escort. Back brings it back.
- **Pickups no longer vanish when you do a chapter's quests out of order.** Handing in a later part of the chapter in another zone, such as Un'Goro's Darnassus quests, made the guide pass every pickup before it. Torwa's Uncanny Crystal went missing that way. Now the guide still offers the pickups in the zone you're working in.
- **The Mighty U'cha** is now in both Un'Goro Crater chapters: take it from Torwa after The Apes of Un'Goro, and hunt U'cha on your way out of the crater.
- **The Bait for Lar'korwi** now says where the carcass comes from: using the meat from Torwa's Pouch on the flat rock lays it down, then the mixture goes on it. The item button follows along (pouch, meat, mixture), and the arrow leads to the rock itself.
- **Starfall** no longer sends you to Daryn Lightwind when you already took To Winterspring! from Ivy Leafrunner in Felwood. The game only lets you have one of the two. The same goes for about 25 other quests that several quest givers hand out, such as The New Frontier: any version you took or finished counts.
- **The Ruins of Kel'Theril** stays in your guide when you skip Starfall. Wynd Nightchaser offers it either way.
- **Azshara's grind to 54 (Alliance)** now tells you how to skip it: change guides to Un'Goro Crater, whose quests start at level 47 to 51.

## v0.38.36

- **No more anniversary pop-ups.** "A month since you met..." and the journal's own anniversaries are now only written in your Journey. Someone met both with and without their surname no longer gets the same anniversary twice.

## v0.38.35

- **The Videre Elixir** now explains where to buy Bait and how to distract Miblon Snarltooth to get the Evoroot. Even if you resume at Gregan, the arrow guides you to the temple once you have Bait and back to Gregan after you loot the root.

## v0.38.34

- **Professions window:** the crafting guide's card and the profit card no longer stay on screen, drawn over each other, when you go back to the overview tab from a profession's tab.

## v0.38.33

- **Open a flight map once on each continent.** Flight paths saved by older versions are checked again, and one look brings back every one you have.

### Finding your way

- **The arrow knows the roads between zones.** It leads you through the tunnels, bridges, gates and passes one at a time, however many zones away your step is. Before, a long trip without a flight could point straight into a mountain.
- **The way there.** For a step far away, the step window lists the whole trip under the step's text: each pass, flight and boat, with about how long it takes. It counts down as you travel. Turn it off in Settings > Questing > Show the way there, leg by leg.
- **Better choices between walking, flying and sailing.** Trips are timed along the real roads, so the arrow picks the quicker way more often. It also keeps low level characters away from zones far above their level when there's another road.
- **Caves in another zone** get directions to the zone first. The arrow used to point straight at the cave from anywhere on the continent.
- **Flight masters and docks in another zone** are reached through the right pass, and Darnassus leads you to the portal down to Rut'theran Village.
- **The road from the Eastern to the Western Plaguelands** now goes over the bridge, not to Tirion's hut.
- **The mountain path from Mulgore to Desolace.** The Horde's Desolace chapters and the arrow now use it.

### Clearer step guides

- **Every step now says where to go.** More than 5,000 pickup, hand-in and training steps only named the person. They now say where that person stands, for example "Turn in to Remy Two Times, beside the Goldshire road, south-west of the inn." This covers both factions from 1 to 60, plus the dungeon, class and special guides.
- **Long rides start with a direction.** Steps that send you across a zone say which way to go and what to look for.
- **Wrong directions fixed.** Dozens of steps named the wrong side of a camp, the wrong landmark or the wrong place.
- **Spots corrected:** the way into the Deeprun Tram in Stormwind, Karana in the Swamp of Sorrows and several objectives, plus the last two missing spots in the Blackmaw Hold guide.
- **Hunting spots moved onto their targets.** Several hunts pointed beside the camp instead of at it. They now lead you around the places where the targets stand.
- **Shorter loops.** Every chapter from 1 to 60 was checked for back-and-forth riding, and about 45 stretches are in a better order for both factions. Among the biggest: Ashenvale, Arathi, the Badlands, Stranglethorn, Tanaris, Searing Gorge and Un'Goro.
- **Steps that finish by themselves.** Some steps cover only part of a quest, such as the first of three kinds of enemy. They used to wait until the whole quest was done, so you had to press Next. They now move on when their own part is done.
- **Supplies for the Crossroads** is now picked up when Thork really offers it, after Disrupt the Attacks.

### A step guide that keeps its place

- **Short trips no longer lose your step.** After a quick visit to a city or the zone next door, the guide could stay on the other zone's chapter or jump ahead. Coming back now puts you on the step you left. If you take quests from the other zone's chapter, it stays with that one.
- **Next works on shopping steps.** On some steps that buy or collect something for a quest you carry, Next did nothing and the guide was stuck.
- **Skipped steps can be done after all.** Go back to a step you skipped with Next, even after logging in again, and choose Do this step.
- **You can see when you're looking back.** The window says when a step is already done, skipped or still ahead of you, and Back to my step takes you to where you were. It also returns by itself once you make progress.
- **Failed quests.** The step window says when a quest has failed. Once you abandon it, the guide sends you to pick it up again.
- **Behind on levels?** When you're 3 or more levels below a chapter, the window says where to find quests that fit you. Running out of quests before level 60 does the same.

### New quests in the guides

- **Your First Mount.** Every race has a short guide for the two level 40 riding quests, which end with a free mount: who teaches you, what it costs and where to choose your colour. The level 40 stops in the leveling guides link to it. Undead paladins get one for their warhorse. Find them in Quests > Guides.
- **More Forever quests on the leveling routes.** Around 20 side quests the guides rode past are now included, such as the goblins' dragonkin jobs in Dustwallow Marsh, Hate the Hatefury in Desolace, Witch Doctor Ti'ik in the Hinterlands, the Dawnbright family in the Riverglades, Thinning Their Forces in Azshara and The Old Key in Feralas.
- **New short guides for the Horde:** Highway Robbery, Ruzzgot's Shipment, Mirrorscale and Armory of Sunnyglade.
- **Alliance shamans** can follow The Tempest's Weapons, the class chain that ends with a weapon at 40.

### Your Journey

- **A clearer Journey.** Over 370 lines of the storybook are reworded: puzzling ones now say plainly what happened, and each narrator keeps to one way of speaking about you.
- **More stories.** About 400 new lines: more variety in the tales of the road, more gossip, new picture captions, chapter titles and chapter lines. Each tale now ends with the true moment behind it and the day it happened.
- **A better Bestiary.** Each creature's page has field notes that you earn by beating more of them, a bar to your next rank, and a clearer record of when and where you beat the first one. Creatures you haven't beaten yet have a hint about where to look.

### Fixes

- **Flight paths:** when the guide isn't sure which flight paths you have on a continent, The way there now says so: open a flight map there once and it uses all of them.
- **Fly steps say Fly only when you fly.** The step could say "Fly" while the arrow and The way there led you on foot. The label, the title and the text now always match the arrow, in every guide.
- **Felwood and Winterspring** no longer send you round by the Talonbranch Glade flight master when you ride. After Everlook the arrow flies you there if you have that flight path and it is quicker, else it leads straight to the Emerald Sanctuary.

## v0.38.32

- **Logging in puts you back on the step you left off on.** When the game was slow to load your quest log, the guide could move to another step or chapter, or close a class or dungeon guide. It now stays on your step until your quests have loaded.
- **A step you picked yourself in the route list** also comes back after you log in or /reload.

## v0.38.31

- **Restart the game after this update.** New files and art only load when the game starts, not with /reload.

### The first raids

- **Guides for Onyxia's Lair, the Barrow Deeps and Hyjal Summit,** for both factions. All 23 bosses have a plan, the abilities to watch for and a line each for tanks, healers and damage. They are up to date with the hotfixes of December 18.
- **The step window follows the raid.** It starts when you zone in, turns to whichever boss you pull and skips bosses your weekly lockout already has down.
- **Getting ready.** Quests > Dungeons has a Raids page, shown first at level 60. Max Level Prep has a Raids chapter with the Barrow Deeps brooch, The Watchers' reputation and the dungeon items to collect for each Tier 1 piece.
- **Raid loot.** The Loot tab has the boss drops of all three raids, rated for your spec. Every class's Tier 1 pieces show which boss drops the token and what the trade needs.
- **Endgame dungeons match the December hotfixes:** Balnazzar's change at 40% health, Ezra Grimm in Stratholme, Mason's hand-in at Alcaz Prison and who can loot the Dire Maul tribute.

### Talents and training

- **Every talent path, tree and tooltip matches the newest class changes.** Numbers in the talent and tip text were corrected for every class.
- **Druid.** Balance has a new path: Starlight Wrath first, Vengeance from 26 and Moonkin Form still at 40. Restoration follows the same change. Feral Cat gets Leader of the Pack at 30, Rend and Tear from 35 and Shifting Power at 40.
- **Warrior.** Arms takes Spearing Strike at 25, which now gives you 15 Rage.
- **Warlock.** Demonology gets Soul Link at 30 and Demonic Pact at 40, both 4 levels sooner. Affliction gets Siphon Life at 30.
- **Rogue.** Subtlety gets Ghostly Strike at 25, Hemorrhage at 30 and Death Mark at 40.
- **Hunter.** Survival takes Lightning Reflexes from 40 to 44.
- **Priest.** Discipline and Holy take Holy Specialization from 41.
- **Shaman.** Elemental takes Call of Thunder at 30.
- **Trainer lists name every rank for every class.** Druid, Priest and Shaman visits only said "train new ranks", so they never counted as trained. Ranks from books and spells from class quests are marked and no longer count as "to train".

### Macros

- **Potion.** With a healthstone and a healing potion in your bags, the first press uses the stone and the second the potion, instead of both at once. It picks what heals you most at your level.
- **Eat & drink.** Food and water are chosen by what they restore, conjured first. Food a quest needs is left alone, and bandages check your First Aid skill.
- **Druids keep their form.** Potions and healthstones work in Bear, Cat and Moonkin Form. Only sitting down to eat leaves it.
- **Feed Pet** knows which foods your pet eats and never uses food a quest needs.
- **Wand macros no longer switch themselves off** when you tap the button quickly.
- **New spell ranks work at once.** Macros that cast a series of spells used to keep the old rank until you typed /reload.
- **Bear Fight works from any form** at 40 and up.
- **New buttons for the new talents:** Spearing Strike, Hemorrhage, Ghostly Strike, Premeditation, Death Mark, Shifting Power and Primal Bite. Power Infusion goes to the friend you hover or target.

### Gear and loot

- **Gear ratings rebuilt for every class and spec.** Stats count for what they are worth at your level, and your talents count by the points you have spent. A low-level character is no longer told to trade Strength or Stamina for 1% crit.
- **Weapons are rated for the hand they go in.** Tanks keep their shield, two-handers are compared with the best pair you own, and Cat and Bear Form count your weapon's damage as Forever does.
- **Trinkets and "chance on hit" weapons** now count their effects. Hit past the cap no longer makes an item look better.
- **PvP gear is Forever's own,** with the vendor, price and rank for each piece. The old rank gear nobody sells is gone.
- **Only gear you can get.** Items from raids and world bosses that aren't in the game yet, and from the other faction's vendors, are no longer suggested.
- **Hundreds of missing drops added** from Forever's dungeon bosses and rares, along with mana regeneration, health regeneration and block value on many items.

### The arrow and travel

- **The Deeprun Tram, the Zephras Isle skyboats and the ferry between Auberdine and Teldrassil** are part of your trips now.
- **Better trips.** Ships, zeppelins and long flights count their real time, a flight to the dock is used when it's faster, and the arrow plans with your mount's speed.
- **Flight paths.** One you just learned is used right away, and one you haven't learned no longer counts as done when you walk into town.
- **Auto-fly** takes the flight to a ship's dock, and flies toward a trainer or farm while the arrow leads to one.
- **Fewer wrong turns** around Tarren Mill, Un'Goro, Tanaris and after mountain passes. The Alliance has the roads back out of eight more zones, from Alterac to Silithus.
- **The arrow's distance no longer hides behind the step window.**

### Leveling 50-60

- **Shorter loops for both factions.** The Alliance rides less in Searing Gorge, Azshara, Winterspring, the Burning Steppes and the Plaguelands. The Horde rides less in Un'Goro, Searing Gorge, Azshara, the Plaguelands and Silithus. Your quest progress isn't affected.
- **Horde:** The Bait for Lar'korwi and The Apes of Un'Goro are now part of the route.
- **Directions corrected** for quest givers and targets in Felwood, Winterspring, Azshara, Un'Goro and Silithus, and in the class quests. Quests with several targets now lead to each one in turn.
- **The Bloodmages' quests** count your bags for the full set of beast parts before you ride back.

### Professions

- **All twelve guides checked against the newest game data.** That fixed the herbs for Superior Mana Potion, the Runecloth count for Tailoring and the beasts named for Skinning. Engineering has a cheaper way from 285 to 300.
- **The nearest trainer.** The arrow leads to the closest trainer who teaches your next rank, starting zones and small towns included, and not into a zone far above your level.
- **Racial bonuses.** A Gnome's Engineering bonus no longer makes the guide skip steps.
- **Every campsite blueprint has its source,** with the boss that drops it.

### Gold farms

- **All 46 farms were checked drop by drop,** with ore, herbs and stone from recorded Forever gathers. Coin was far too high on many humanoid farms, so some farms show less gold than before.
- **Farm runs count only what you farmed.** Selling, mail, auctions, training and quest rewards no longer change the figure, and the clock starts when you reach the farm.
- **The farm arrow leads to real spawns** by the shortest loop. It survives a /reload, and comes back after a trip to a vendor.
- **Farms for your faction and your skill.** Ore and herb loops keep to zones your side can use and stay listed while your skill covers them. Mulgore, Tirisfal Glades, Teldrassil and the Barrens are new.

### Look and feel

- **Dungeon and raid guides open on their own engraving.** Bosses are a line of numbered seals, and each fight's roles and abilities read as a table with your role marked.
- **Every page polished.** Talent trees, trainer visits, macros, loot, gold, farms and the pop-up cards are easier to read, long pages fade out at their edges, and auction house figures no longer crowd each other.
- **Settings > Questing:** the button position labels can be read again.
- **Item Book:** 286 foods and drinks show the right amounts.

## v0.38.30

- **Restart the game after this update.** New art and fonts only load when the game starts, not with /reload.
- **A new look: your adventurer's journal.** The Codex is now a bound book of dyed leather with brass corners, an engraved title plaque and your portrait in a medallion. What you choose is a slip of vellum written in ink, the page's main action is polished brass, and headings have their own lettering. Every tab, the step window, the level-up banner, the pop-up cards, the loot tracker and the menus share it, in both the teal and the gold theme.
- **The auction house tabs are a proper trading desk.** Smoked glass boards on a leather desk, clearer figures, and price charts with a filled area. The figures on Crafting, Farms and Shopping no longer run into each other, and Farms shows the skill you need first.
- **Easier to read.** Progress bars are thicker and lit, chosen tabs and choices stand out, and labels on parchment are dark ink. Long quest lists draw with fewer pieces than before.
- **Your progress, always in sight.** The window's header shows the chapter you are living and how far it is to the next level, on a brass bar.
- **Engraved scenes.** Pages that end early close with a drawing: the road to the keep, a camp under the moon, the crossroads, or the company on the hill. Your journal's milestones are pressed into red wax.
- **Your journal is illustrated.** Every land has its own engraving: Westfall's windmill, Duskwood's graveyard, snow, jungle, desert, swamp, coast, fire and more. Each chapter opens with the land you lived it in, the cover shows where you are now, and the trophies, arms, companions and fellowship pages have drawings of their own.
- **The road to 60 is painted.** A lit road with a wax seal at every tenth level, and your class in a brass ring where you stand.
- **Moments, foes and friends in brass.** Icons in the Journey sit in round brass rims, coloured by quality for gear and red for a fall. Bonds fill a ladder of wax seals, and each fellowship flies a cloth banner in its own colours.
- **Your story reads like a storybook.** Every chapter has its own woodcut of the biggest thing that happened in it: the boss that loomed over you, the stairs down into the dark, the first ride, the forge, the river bank, the duel, the summit and more, each with a caption in your narrator's voice. Paragraphs open with an illuminated letter, and each chapter wears a border that suits its land.
- **A prologue and six parts.** The book now opens with a prologue about your people and your calling, and each ten levels is a part with its own name and emblem. Between the parts an interlude looks back on the road behind you. The contents page shows it all, with your class's crest at the front.
- **The Bestiary.** A new Journey page draws every kind of creature you beat, from kobolds and murlocs to demons and dragonkin, with its lore, how many you have beaten, the strongest, and the names you met most. Kinds you haven't met yet wait as shadows.
- **More moments worth writing down.** Books and plaques you read, the first step on a new continent, coming back to an old land many levels later, beating a crowd in one fight, bringing down a foe far above you, long runs without a fall, a long walk back as a ghost, long sittings and days of many levels. Trophies keeps the records in Trials of the Road and the Library.
- **A tale in every chapter.** Under each chapter's prose the narrator now tells one short tale about the biggest thing that happened: the foe that fell, the friend you met, the fish that got away, the night by the fire. Below it is what people were overheard saying about you.
- **Thirty-two more woodcuts.** A foe is drawn in its own shape: ogre, spider, wolf, dragon, lich, golem, pirate captain and more. Old pictures have second versions, and three page layouts take turns, so neighbouring chapters don't look alike.
- **Wonders of the world.** Twelve great sights for each faction, from the Dark Portal to Booty Bay, are written down and drawn the first time you stand before them. Trophies keeps the album, with the ones you haven't seen as shadows.
- **More of your life on the road.** Meeting a king or a warchief, repaying a foe that once killed you, a stranger's blessing, a proper meal, surviving a long fall, and taking up the road again after days away.
- **Pages turn softly.** Switching tabs fades the new page in. The trainer's timeline runs through brass studs, search boxes glow while you type, and tick boxes on paper are drawn in ink.
- **Lighter on the game.** The new look was measured page by page against the last version. The Story remembers what it worked out, so turning a page stays quick in a journal of sixty chapters, every tab reuses the pieces of the page before it, and the contents page loads one small picture file where it used to load nine large ones.
- **The step window's portrait fades in combat.** The 3D portrait of a glowing creature stayed at full brightness while the rest of the window faded. The step's icon now takes its place until the window is back. The panel's edge no longer shows through the title plate while it's faded, and the window's background setting works on the new leather.
- **Winter Frontier Fishery: buy, fish or skip.** Berdun Cliffbrew at Talrendis Point offers a fishing quest for 10 Raw Winter Squid that the guide never mentioned. In Ironforge, before the trip to Azshara, the guide now asks you to buy the squid at the auction house if they're cheap. If you carry them, Berdun's quest joins the route and you hand them in on your way back through the camp. If you'd rather fish, take the quest and the guide tracks your catch. Use Next to skip it.
- **50-60 audit, both factions.** Every pickup and hand-in from Felwood to Silithus was checked against spots recorded by Forever players, and every hunting spot against where the mobs spawn.
- **Mission Accomplished! finishes.** The two factions' versions of the last cauldron quest were swapped, so the guide waited for the wrong one.
- **Moontouched Wildkin: pick the feathers up.** They lie on the ground along the road to Everlook. The guide told you to kill owlbeasts for them.
- **Hunting spots fixed.** Winterfall Runners are on the road by Donova, not south of Everlook. Pterrordaxes, Tirion's three Plaguelands quests, Noggle's Last Hope, Larion and Muigin, Un-Life's Little Annoyances, the Searing Gorge towers and stolen tools, and Shroud of the Winter Wilds now lead to where each target lives.
- **More quests, Horde.** A Sampling of Putrescence and Stag Lord's Bauble in Felwood, the northern Winterspring camp's Shardtooth Pulling, Two-Headed Ravagers and Too Bad to Bear, and Torwa's Uncanny Crystal.
- **More quests, Alliance.** Troubled Spirits of Kel'Theril, on the road between Donova and Everlook.
- **Cooking quests only for cooks.** The Silithus cookbook quests show with Cooking 285 or higher.

## v0.38.29

- **Resume active quest keeps the pickups at the same camp.** At Talrendis Point with Slay the Spitelash in the log, Resume active quest jumped to the Spitelash camp and passed Home on the Range, Gettin' Buzzed and Saving a Sentinel, though all three are given at the same camp just before it. Catching up to a quest you're working on now starts where you took it, when that's on the same map and only a few steps back, so pickups from the same stop stay on the route. The Azshara side route also keeps its own Ekkal and Kim'jael pickups when you resume it.

## v0.38.28

- **Azshara audit, Horde: Betrayed follows Forever's new chain.** Forever replaced the last two Betrayed quests: the tome in Magus Rimtori's camp is now a Sin'dorei tome, sealed by three blood elf officers. The guide now takes you through Seals of the Sin'dorei, An Explosive Gambit and Revenge Exacted, and has you carry the tome to Zevrost in Orgrimmar. Before, it waited at the tome for a quest the game no longer gives.
- **More Azshara quests, Horde.** Valormok's newer quests are in: Long Walks on the Beach for Izvi, Home on the Range and Gettin' Buzzed for Kurll, and Ekkal's The Legashi Threat on the way to Kim'jael. Chemist Cuely's vials now point at the four tide pools on the Shattered Strand, and the tower teleports name the quests that take you up and down.
- **More Azshara quests, Alliance.** Saving a Sentinel (the escort out of the Haldarr camp) and The Legashi Threat are in, and with Truesong's optional quests done you can finish with The Head of the Serpent. The Azshara side route now includes all of Talrendis Point's quests and Saria Fairmoon's chain, where before it skipped straight from Loh'atu to Kim'jael.
- **A flight across the sea is a trip, not a Fly step.** In Ironforge, the Azshara chapter said "Fly - Talrendis Point" and to choose it at the flight master, while the flight map said to ride and the arrow pointed at the boat to Auberdine. When a Fly step's flight path is on the other continent, the step now reads as Travel and says to follow the arrow across first. The flight map says the same and marks the flight to the boat's dock when there is one. Once you're on that continent it's a Fly step again.

## v0.38.27

- **No more waiting at a quest giver you're too low for.** At level 45 the Feralas chapter stopped at Angelas Moonbreeze for The Sunken Temple, which she only offers from level 46 (her "!" is still grey). A pickup you aren't high enough for is now passed with the level it needs in its tooltip, and comes back once you reach that level. If you have moved on by then, it waits under Missed quests, and the Sunken Temple dungeon guide still picks it up.

## v0.38.26

- **No more "Fly to" a flight path you haven't learned.** The flight map marks flight paths you don't have as far away, and the guide took those as yours: at Aerie Peak it said to fly to Chillwind Camp before you had ever been there. Only the flight paths the map lets you fly to now count. A Fly step to one you haven't learned becomes a Ride step in every guide, keeps the guide's riding directions, and turns back into a Fly step once you have it.

## v0.38.25

- **Your call to arms counts wherever you took it.** "A Call to Arms: The Plaguelands!" is offered in Stormwind, Ironforge and Darnassus (and Orgrimmar, Undercity and Thunder Bluff for the Horde), and you can hold only one. The guide sent you to Ironforge's courier even when you already carried Stormwind's. Any version now counts: the pickup is ticked off, and the hand-in at Chillwind Camp (or the Bulwark) takes the one you hold.
- **Less to carry through the Plaguelands.** After buying the Mithril Casing for A-Me 01 in Ironforge, the guide has you put it in the bank, and take it out at the Gadgetzan bank on the way into Un'Goro. You leave Felwood's filled ooze jars in that bank too, and take them out in Ironforge just before you hand them to Laris at 56.

## v0.38.24

- **No more flights to flight paths you never learned, after an update.** Older versions of the Codex saved every flight path the game's list named, including ones you never learned, and v0.38.22 kept trusting that saved list. So the arrow could still say "Fly to Aerie Peak" when you had only ridden in from Refuge Pointe, until you opened a flight map right beside it. Flight paths saved by those older versions are now only used to tick off "learn this flight path" steps. The arrow plans flights with what a flight map has shown you since, or what you learn. Open a flight map once on each continent and it knows exactly which flight paths you have.
- **Quick Sell sees your reagent bag.** Ore, herbs, cloth and other reagents kept in the reagent bag never showed in Quick Sell, so you couldn't post them from there. Quick Sell now lists them with everything else, and your net worth, the vendor's snipe selling and bag clean-up count that bag too.

## v0.38.23

- **River Ends in the Plaguelands guides.** Both routes now pick up Forever's River Ends chain: a fallen Skyborne on the Thondroril River leads to Light's Hope, Blackwood Lake and Adon north of Northdale, for 4,800 XP along the way. Horde players can also take Adon's report to Orgrimmar at the end of the route for 6,000 more.
- **The Orphan of Nethergarde.** A new optional special guide for Alliance players from level 45: Forever's chain from Dalaran's orphanage to Nethergarde Keep, with the escort out of the Serpent's Coil mine. The Hinterlands chapter offers it on the Hillsbrad ride at 48.
- **Nethergarde directions fixed.** Nethergarde Keep has no inn: Bernie Heisten is in the north-west storeroom, Ambassador Ardalan and Watcher Mahar Ba stand at the top of the tower, and the flight master is up on the platform. The vulture gizzards for Vulture's Vigor now point at the right birds for your level.

## v0.38.22

- **The arrow only flies you along flight paths you really have.** The game's own list of your flight paths can name ones you've never learned, so the arrow said things like "Fly to Feathermoon from Thalanaar" when you had neither, and some flight path steps were ticked off before you got there. The Codex now counts a flight path as yours only once a flight map you open shows it, or you learn it at its flight master. Open any flight map once on each continent and the arrow plans flights with exactly what you have; until then it sends you on foot.

## v0.38.21

- **Holy Specialization and Lightning Reflexes are back in the talent trees.** The priest's Holy tree was missing the third talent on its top row, and the hunter's Survival tree was missing Lightning Reflexes, so a custom path couldn't take them. Both now show in the Talents tab and can be placed.
- **Auto-fly takes the flight to the boat.** When your next step is across the sea, the arrow says "Fly to Booty Bay: talk to the flight master, then take the boat", but at the flight master Auto-fly took no flight and the flight map marked none. It now marks and takes the flight the arrow planned to the dock.
- **Handing in quests early brings you back to your step.** On the Un'Goro bloodpetals, a trip through Booty Bay with Stoley's message and the robot escort ready moved the guide to those hand-ins, the last steps of the Tanaris and Un'Goro chapter. Once they were done the guide treated the chapter as finished and sent you on to the next one. After hand-ins like these it now goes back to the step you were on.
- **A chapter is only finished when all its steps are.** The guide no longer moves on to the next chapter while one of your quests still has an open step earlier in the chapter; it takes you back to that step.
- **Fury warriors get smarter macros.**
    - New **Reckless** button (34+, the button Overpower used before 30): Reckless Swings for 20 extra Rage over your next four swings, with Bloodrage on the same press when it is ready.
    - New **Rage dump** button (40+, the button Rend used before 30): queues Heroic Strike while Bloodthirst cools down, so high Rage never goes to waste.
    - **Fight** at 40+ now fires Bloodrage on the swap back to Berserker Stance, so you have the Rage for Bloodthirst right after the Charge instead of auto attacking. Your existing Fight macro updates itself.
    - The Fight tips now say what to do when you run dry or take a beating.
    - **Fury now levels in Battle Stance until 58.** Swapping to Berserker after every Charge cost Rage, and Berserker makes you take 10% more damage. Fight charges and fights from Battle, with Bloodrage fired on the Charge so you can Bloodthirst right away. Fight pack Thunder Claps in Battle (Whirlwind when you are in Berserker), Rend stays until 39 and Overpower until 33. From 58, with Improved Tactical Mastery, the Berserker stance dance and Whirlwind take over.
    - Corrected tips: Heroic Strike no longer helps the off-hand in Forever, and Tactical Mastery keeps 10 Rage (25 with Improved Tactical Mastery).
- **Set up bars: your macros on your buttons in one click.** The Macros tab has a new Set up bars button (it asks first, so a stray click changes nothing). It makes your macros and puts each one on the controller button and keyboard key the tab shows: on the controller, the L2, R2 and L2+R2 bars on page 1; on the keyboard, the action bar slot each key presses (a warrior's on every stance bar, so they stay in Defensive and Berserker too). Out of combat only.
    - **Undo bars** puts back whatever those buttons held before.
    - **Bind keys** shows up when a macro's key (Q, E, G...) presses no action bar button: it binds that key straight to the macro, and Undo bars unbinds it again.
    - **Keep my bars set up** (on once you've used Set up bars): after a level-up or a talent path switch, new macros go onto their buttons by themselves. Also `/codex bars`, `/codex bars keys` and `/codex bars undo`.
    - **Stances and forms:** with the controller, a warrior's stance (or a druid's form) swaps in a bar of its own where R2's bar was. Set up bars fills the one you're in, and each other stance or form gets its macros the first time you switch to it out of combat (after a fight, if you switch during one). After that only its empty buttons are filled, so anything you put there yourself stays.
- **Switching talent path with your bars set up is one smooth step.** The old path's Codex macros are removed (their buttons empty), the new path's are made and put on their buttons, buttons the old path used that the new one doesn't are cleared, and one chat line says what changed. A button you changed yourself after Set up bars is left alone, on the keyboard, the controller and every stance or form bar, also after a level-up. Each stance bar catches up to the new path the next time you switch to it. Switching back brings the old layout back.
- **The Codex window's title follows your talent path.** It said "Protection Warrior" (the guide's spec) even with the Fury path chosen; it now says "Fury Warrior". The guide path and a custom path keep the guide's name.

## v0.38.20

- **Opening boxes and using potions or food no longer gets blocked.** The automatic bag clean-up checked whether your bags were open in a way that, on Forever, left the bag window marked as touched by an add-on, so right-clicking a box or a consumable could bring up "Helper Codex has been blocked from an action" and ask to disable it. It now only looks at whether the bag window is showing.
- The vendor's shopping card now notices the vendor window closing on its own instead of hooking the game's vendor window.
- **Starting a new chapter no longer skips its first pickups.** Arriving in a chapter's zone (or finishing the chapter before it) with a quest from an earlier chapter in your log opened the new chapter at that quest's hand-in and passed every pickup before it. Landing in Gadgetzan with The Sunken Temple in your log, for example, skipped More Wastewander Justice, The Dunemaul Compound, the two WANTED posters and The Scrimshank Redemption. A chapter you haven't started now begins at its first open step; a chapter you've already started still picks up where your quests are.
- **Tanaris: WANTED: Caliph Scorpidsting and More Wastewander Justice now show together.** Caliph walks through the same Wastewander camps, so each step lists the other's progress and the camps step says to kill him when he comes by.
- **The arrow leads to the right pier for the Theramore ship in Menethil Harbor.** It pointed at the north pier, where the Southshore and Auberdine ship docks; the Theramore ship sails from the south pier.
- **Passing through an outleveled chapter's zone keeps you on your chapter.** Taking the ship to Theramore at 48 on the way to Tanaris switched the guide to the 40-41 Dustwallow chapter because one of its quests was still in the log. Arriving in a zone now only moves you to a chapter you haven't outleveled, while the one you follow still has work left.

## v0.38.19

- **Searing Gorge (Thorium Point, 45-50) without the back and forth.** The chapter used to send you down into the Cauldron, up to the Slag Pit, back out to the west rim, across to the east side, back to the south ramp and only then out to the south-west spiders. It now runs in one loop: the golems, spiders and fire elementals on the west and south-west plateaus together, the stolen tools on the Cauldron's south side, the flame handed in to Velarok Windblade on the way past his ledge, then the Cauldron floor and the whole Slag Pit in one visit, then the dig site, the escort and Thorium Point once at the end. The arrow now leads you onto the walkway and into the Slag Pit's cave.
- **What the Flux? is in the Searing Gorge chapter.** Pick it up from Master Smith Burninate at Thorium Point with the other jobs. Its step now says plainly to kill Overseer Maltorius, an elite, and take the plans from the table beside him, and like his bounty it asks first whether you want to take on an elite quest.
- **Velarok Windblade is called by his Forever name** in the Alliance Searing Gorge chapter (it said Kalaran), so the target button finds him.
- **The Alliance 48-55 chapters now include the Forever quests they left out, placed where you already go:**
    - Hinterlands: Fledgling Rescue (gryphon eggs just east of Aerie Peak) and Treaty Obligations (the satchel in Wildhammer Keep, beside the trolls you already clear).
    - Tanaris: Dunemaul Dues. The Dunemaul Compound is now done on the southern loop, between the Gahz'ridian ruins and the silithid tunnels, so the bangle goes back to Steamwheedle Port with the pirate quests instead of needing a second trip. Andi Lynn's ogre quest is picked up on your first Gadgetzan visit for this.
    - Un'Goro: Microcrystal Contamination (from a ravasaur's scale, handed in to Torwa with the Lar'korwi glands) and, on the second visit, Uncanny Crystal next to Torwa.
    - Blasted Lands: Deflective Surface, basilisk scales for Bernie Heisten in Nethergarde, in both Blasted Lands chapters.
    - Felwood: A Sampling of Putrescence (bears and wolves beside the Deadwood camps) and Stag Lord's Bauble (the sunken statue on the way north, handed in at Talonbranch Glade).
    - Azshara: Making Contact, Slithering Looters and Highborne Tablets for Saria Fairmoon on the Shattered Strand, done between Kim'jael's two visits. Lady Sesspira, who carries the hoard's key, is a rare, not an elite.
- **Un'Goro Crater, both Alliance chapters, with less back and forth:**
    - First visit (49): Muigin's bloodpetals now come from the Bloodpetal Flayers just east of Marshal's Refuge instead of the far side of the crater and back. Torwa now also gives you The Bait for Lar'korwi and The Apes of Un'Goro to carry to your next visit.
    - Second visit (53): the tar pits are done beside Karna before you ride east, and the gorilla pelts are taken right next to A-Me 01. From there the chapter runs south down the east side in one go (the foodstuffs crate, Lar'korwi at the Eastern Pylon, Torwa), then west along the south (the hive, the pterrordaxes, the diemetradons, the research crate) to Krakle and Fire Plume Ridge. Before, it went back and forth between Torwa and Lar'korwi and between Krakle and the south-west.
    - The New Frontier is given by Herald Moonstalker, who walks a long loop through Darnassus. The step pointed at a notice board near the bank; the arrow now leads to the nearest stretch of his path.

## v0.38.18

- **No more "Fly to" a flight path you don't have.** The game's list of your flight paths can name ones you've never learned, so a Fly step (the Searing Gorge chapter's "Fly to Thorium Point") kept saying to fly there, and the arrow offered the flight from Morgan's Vigil, while you rode there. Once you open any flight map, the Codex now trusts what it shows: a flight path it leaves out is treated as not learned, the step's tag says **Ride**, the step tells you which flight gets you closest and which way to ride, and it finishes when you reach the flight master and learn it.

## v0.38.17

- **New: help a party member with their quests.** Quests > Party now lists what each Codex player in your party still needs, quest by quest, with their goals and counts ("Kobold Vermin slain: 3/10"), kept up to date as they play. Pick **Help <name>** there, or click their name in the step window, and your step window follows the step they're on, even one your route has long passed (helping a lower-level friend), with their goals under it. Your own place in the route doesn't move: Next (now "My step") or Stop helping takes you back to it, and it ends by itself when they leave the party. Both of you need this version for the goals to show.
- **Party rows no longer stretch the step window.** Each party member now takes one line in the step window, with a long step or guide name cut short (hover the row for all of it), and at most two catch-up notes show, so a full party of Codex players keeps the window its usual size.
- **A finished chapter now says so.** A chapter could wait forever on steps for quests you never picked up (Feralas waited on Tanaris quests such as Handle With Care and Screecher Spirits when the Tanaris chapter was skipped), so it never read as done, and Start this route on it went straight on to the next chapter without a word. Those steps now pass while their pickup is behind you (they come back if you pick the quest up), a finished chapter's page says "Completed" instead of offering Start, and a part-done chapter's page shows how far you got.
- **Gear upgrade tooltips are one short line.** Instead of two lines ("Upgrade: +1.3% gear score" and "vs ... for Protection"), an item's tooltip now shows just a small green or red arrow and the change (+1.3%). Hold Shift for the rest: the item it's measured against, its rank, the talent build it was scored for and anything the score leaves out.
- **The arrow no longer spins inside dungeons.** Inside a dungeon or raid the game doesn't give a position the guide's map spots can use, so the minimap arrow could point every which way while you walked around (seen in Krol'dok Stronghold). The arrow, the minimap pins and the map pin now step aside while you're in an instance and come back when you leave.

## v0.38.16

- **Snipe and flip profit now counts only gold you actually made.** The auction house record used to add your own loot sold on the auction house to Made and Net profit, and called every sniped item resold to a vendor a "flip won". Net profit is now what the Codex's buys sold for, less what they cost (and any deposits lost on them). Snipes sold to vendors and flips sold on the auction house are counted apart; items you still hold are shown as an estimate, and your own items sold are shown on their own line, neither added to net profit. Your existing record is sorted out the same way.
- **Closing the auction house with the controller no longer locks your buttons.** With "Join the controller's window cycle (L2/R2)" on, pressing B to close the auction house could leave every controller button doing nothing until a reload. The Codex tabs under the auction house now step aside a moment later instead of in the middle of the game's own focus change, and if the controller's menu navigation is ever left holding the buttons with no window open, the Codex frees them within half a second.
- **No hitch when your party changes.** A burst of group and role changes now redraws the step window once, a moment after it settles, instead of once per event.
- **Less work while you walk.** The minimap pins and their dotted line now move when they would move on screen (about twice a second while walking) instead of twenty times a second, and your position is read once a frame instead of several times.
- **New: a hitch recorder.** Type `/codex perf`, play as usual for 10-15 minutes where the game stutters, then type `/codex perf` again. The report shows every frame that took 40 ms or more and which add-on the game's own add-on profiler says took the time (the Codex or another add-on), how often each add-on ran long, and how much memory the add-ons churn through. Copy it from the box and send it in with a bug report.
- **Much less stutter with the auction house open and after a scan.** Shared prices from other players no longer make the market and deals lists rebuild every second in one go: they update in small pieces in the background at most every few seconds, and reuse what they built before instead of throwing it away (a rebuild with 7,600 priced items made about 24 MB of garbage for the game to clean up, which shows as stutter). Sending your own prices after a scan no longer sorts the whole queue in one frame either (a 100 ms hitch every 25 s for a quarter of an hour after a scan).
- **Less stutter while browsing the auction house.** The loot upgrade check no longer re-reads every item in your bags each time the auction house loads data for some other item.
- **More stutter fixes across the add-on.**
    - Looting no longer counts every crafting material in your bags and bank 3 seconds later; the count for your other characters' shopping lists now runs at most once a minute and a little at a time.
    - The Potion and Eat & drink macros no longer look up every item in your bags again after each loot.
    - The minimap pins and their dotted line make far less garbage while you walk.
    - Hovering players and nameplates in a busy town no longer reads each player again and again for the Journey; health changes in a fight do less work too.
    - The Deals list (and the Codex page's deal count) is sorted in the background when it's long, and while the deal sniper runs the auction pages redraw every 2-3 seconds instead of every second.
    - Answering another player's price catch-up request no longer sorts all your prices in one go.
- **The loot catalog uses far less memory.** Its gear and source records stay packed until the Loot tab or a tooltip asks for them (about 55 MB down to 19 MB), so the game's memory clean-ups have much less to walk. Opening a gear slot in the Loot tab for the first time shows "Opening the catalog..." for a moment while it reads that slot.
- **No hitch when an auction scan ends.** The market ticker and the Market and Deals pages used to redo every item in one frame right after a scan (up to 150 ms); they now keep their last lists while the new ones are worked out in the background. The sniper also files each page it reads in 2 ms pieces, the background price work hands the frame back sooner, and the loot catalog unpacks smaller pieces at a time (the first loot check after login was a 41 ms frame). The Deals page no longer says "Checking N deals" in chat on every recheck.
- **Smoother sniping and quest accepts.** The deal list and market lists no longer redo every item while the sniper runs, and the arrow's nearest-spawn lookup no longer stalls the frame you take a quest.
- **Quieter auction house while sniping.** While the sniper runs, the market lists and deals are only worked out again for the page you're looking at (at most every 10 seconds), and listings it sees unchanged no longer rewrite their price history.
- **Smoother questing.** The quest guide no longer asks the game about every quest on your route each time your quest log changes, gear variants the sniper finds are filed in small steps, and the Loot catalog lets go of the item records it unpacked once you have not looked at them for five minutes.
- **Smoother vendors and looting.** Cards placed beside a game window (the vendor, mailbox, trainer, crafting and talent cards) look for bars around the window in small steps instead of all at once, and the gear upgrade card no longer compares every item in your bags again each time you loot or sell.
- **Selling at a vendor.** Each sale no longer walks your bags once for every item the Codex ever bought you, and the vendor card redraws once per burst of sales: a sale was a 15-35 ms frame.
- **Less garbage in the auction house.** The market and deal lists built in the background, and gear tooltips, reuse their tables instead of making new ones for every item. Gear with random enchants ("of the Bear") no longer has its prices read again for every item on every deals pass, and the sniper's page sweep skips rewriting listings it already saw.
- **Quests and loot.** A bag change counts the guide's items a few at a time, and a skill-up no longer makes the loot code read every bag item again.
- **Hitch report.** `/codex perf` now names the Codex events and tooltips that ran in each slow frame and how much garbage each made.

## v0.38.15

- **The talent window points at a talent you still need.** If you put points into a talent earlier than your path does, the Codex no longer outlines it again once it's full: it reads the talents you've spent and traces the next point your path is missing.
- **Arcane mage path.** Arcane Impact now takes all three ranks at 29-31 instead of spreading them out to 41; Presence of Mind moves to 32 and Arcane Mind to 33-36 (last rank at 41). Arcane Instability is 37-39 and Arcane Power stays at 40.
- **Less stutter while questing.** Killing a mob that counts for a quest no longer makes the guide work out the whole route again (that was a small hitch on every kill); only a finished objective, a ready quest or a new quest does. The step window's progress bar, the dungeon button and the guide lists also redraw much faster.
- **Less stutter when looting.** The loot upgrade check no longer re-reads every item in your bags after each loot and each fight.
- **No hitch on quest turn-ins and accepts.** Working out the route after you accept or hand in a quest, level up, change zone, reach a step or press Next or Back is now spread over a few frames instead of done all at once, so the game no longer stutters. The step window shows the new step a split second later. The first turn-in of a session no longer builds a large table for the Journey either.
- **No hitch on the flight map, at the innkeeper, at a trainer or when you pick a guide.** Opening the flight map, learning a flight path, binding your hearthstone, closing a class trainer, killing a dungeon boss, starting or leaving a guide, Return to leveling and the quest settings now work out the route over a few frames too.
- **No hitch on the auction house pages.** The market, the deals and the movers lists are now worked out in the background a while after you log in and after each scan, so opening the Codex, Market and Deals pages is instant even with thousands of prices (it could freeze the game for a moment before). While new prices arrive the lists update in the background instead of on the page you're looking at.
- **No hitch on gear tooltips.** The "Rank #" on an item's tooltip is worked out a little at a time instead of all at once the first time you hover an item for that slot.
- **Smoother Item Book.** Clicking an item or scrolling no longer searches all 2,000 items again, and the first time you open it is instant: the book gets ready in the background after you log in.

## v0.38.14

- **Controller support.**
    - The quest step window works with the controller: bind "Controller: move into the quest step window" (Options > Keybindings > AddOns), press it, move between the buttons with the D-pad and press A. B hands the controller back to the game. The route and Find menus it opens work the same way.
    - New bindings for Next quest step and Previous quest step, so you can step through the guide without opening anything.
    - The Codex auction pages work with the controller: bind "Open or close the Codex auction pages", then use the D-pad and A on the page, LB and RB to turn the pages, the right stick to page through long lists, and B to go back to the auction house.
    - New bindings for Buy on the vendor shopping card, Buy and Skip on the auction snipe pop-up, and Learn the planned talents.
    - New, to try: Settings > Helpers > Controller > "Join the controller's window cycle (L2/R2)". With it on, the step window, the Codex window and the auction pages join the windows Previous and Next Frame cycle through, like the spellbook: the D-pad moves between their buttons, A presses and B leaves. Off by default for now. Closing another window no longer drops you into the step window: the controller goes back to the game, or to the next window still open.
- **Fewer blocked-action pop-ups with the controller.** The Codex no longer places its frames inside Blizzard's windows (the auction house, the quest reward list), no longer changes the auction house's own tabs while the controller is on, and no longer opens or closes the game's Options from its own buttons while the controller is on (it tells you where to find the page instead).

- **Less stutter on quest turn-ins.** Handing in a quest no longer works out the route several times in a row, so the game doesn't hitch on every turn-in.
- **Reward coins stay visible.** The coin that marks the best-selling quest reward (and the loot upgrade mark) now sits above the reward button, so the quest window can't cover it.

## v0.38.13

- **One look across the Codex.** The Loot tab is now bound like the Journey: leather under the page, tooled cards, the same red buttons and the same row of page ribbons (Upgrades, Compare, Tracked, Profiles) as the Journey's pages, in your theme's colours.
- **Clearer wording across the Codex.**
    - Quests: the rail reads Your route and All routes, and the back buttons say Back to route, so nothing on the Quests tab is confused with the Journey tab. The area cards under the route say Earlier, Next and Later instead of Area 2, Area 3.
    - Talent tooltips no longer say "reduces the cooldown by -2 sec" or "within 0 yds": reductions read as plain numbers and an unknown range reads as "nearby".
    - Loot settings say what they do: Upgrade advice on gear tooltips, Show the tracked items panel and Say when I get a tracked item or an upgrade, without the word "conclusive". The chat line now reads "Tracked item in your bags".
    - Item Book: the effect tags explain what they keep (Water = breathing underwater, walking on water or swimming), and Gear with Use is now Usable gear.
    - Professions: the trainer line on each guide card may take two lines instead of being cut off, and the empty page says you haven't learned a profession the Codex has a guide for yet.
    - Settings: the page rail reads Window and theme and Vendors and mail, which fit.
    - Journey: "one land have heard the hero's step" is fixed, and Then and Now no longer says "it began at level 4 and stands at 4" on a brand new journal.
    - Auction house: the sniper modes (Watch, Newest, Pages) are explained in plain words, the deal filter line reads Min profit, and gold farm lines read "Levels 12-17. The fields around...".

- **More variety in the Journey's summaries.** Today's entry, The Tale So Far, the "Last time on your journey" recap and the chapter titles have roughly three times as many lines in each narrator's voice, so they repeat far less.
    - Today's entry can now name a quest or two you finished and who killed you.
    - The Tale So Far can mention the titles you've earned, the letters you've received, your best reputation and your talent path.
    - Neighbouring chapters set in the same land no longer share a title.
    - More chapter lines for milestone levels, each kind of land, near-drownings, talents, loot rolls and the journal's anniversaries.
- **Journey fixes.** Chapters now mention your preparation for the raids, which they never did before. A chapter's closing mood line no longer starts with "After that". Fixed a few awkward lines ("rose again each time" after a single death, and a night-time line about the sky).
- **Every Journey line checked.** All 7,000+ lines of the Journey were read through for wording.
    - The Then and Now page no longer drops your name from its summary, and says "1 foe" rather than "1 foes".
    - "a artisan", "a owl" and "a Arcane sort" now read "an artisan", "an owl" and "Arcane through and through".
    - No more stars, moonlight, rain or sunrise in camp, gathering and inn lines, since the journal can't see your sky.
    - About thirty near-identical lines in quest, title and summary pools were rewritten so they don't feel like repeats.

## v0.38.12

- **The Eat and Eat & drink buttons find your food again.** Forever's well-fed food and drink (Spotted Yellowtail and friends) weren't recognised, so the button fell back to bread you didn't have and showed 0. Every food and drink in your bags now counts.
- **The Potion button knows Forever's potions.** The Discolored, Perishable and restocked healing and mana potions, the Healing and Mana Draughts and the Rejuvenation Potions are now picked when they are your best.
- **No more blocked-action popup while mining or looting with a controller.** The loot tracker no longer takes the controller's buttons, so pressing A at a vein, herb or corpse is left to the game and the "blocked from an action" popup is gone.
- **Item Book: Link in chat no longer opens chat by itself**, which caused a blocked-action popup with a controller. Click into a chat box first and the link goes there. With the controller UI on, searching the auction house uses the Codex's own look-up, and Quests > Show on map leaves opening the map to you.
- **Clearer problem reports.** When the game blocks an action, `/codex debug` now shows only the lines that matter and names which part of the Codex was involved, so a report is easier to read and share.
- **Riverglades route tidied.** Sister Rowland's sample is now handed in before the keep, and the extra ride back to Farholde Keep is gone.
- **Scaldaron's step says he respawns about every 2 hours**, so you know whether to wait or move on.
- **No more stutter on reputation kills.** A kill that raises several reputations at once used to make the game hitch for a moment while the quest guide recalculated once per reputation. It now waits for the kill's reputation changes to finish and only recalculates when you are following a reputation guide.
- **Item Book, reorganised.** The Item Book now reads like the Professions and Quests tabs: the kinds of item sit in a rail down the left, grouped as Consumables, Enhancements, Utility and Collections, each with how many items match your search. The list and the chosen item's page sit side by side, so clicking an item no longer pushes the list down, and the page also explains how to search and shift-click when nothing is chosen.
    - The search ideas and recent searches are small tags instead of a wall of buttons.
    - An item's page closes when you switch to a category or search that doesn't list it, so it can't read as part of another list.
- **Item Book, more ways to find things.** Sort by Cheapest or Dearest from the Codex's auction prices, with items that have no price yet at the end (marked "no price", and the page says how many have one). Under the search: In my bags, Has a price, effect tags (Health, Mana, Stats, Armor, Resistance, Speed, Water, Stealth, Damage, Cures, Fishing) with how many items each has, 12, 24 or 48 items a page and Reset filters.
    - An item's page shows the level it needs and whether you can use it, how many you carry, its auction prices and their age, what a vendor pays, its item ID, and up to five similar items you can open with a click.
    - The item's page stays in view when you pick an item far down a long list.
    - Clicking an item no longer jumps the page back to the top when the game's controller support is on and you use the mouse.

## v0.38.8

- **Item Book.** A new tab next to Loot (or type `/codex items`) lists every potion, elixir, flask, food, bandage, scroll, poison, device, camp object, mount, pet and piece of gear with a Use: effect in the game, over 2,000 items. Search by name or by what it does: "water walking", "run speed", "fire resistance" or "invisibility" lists every item that does it, with the game's own effect text and the level it needs. Shift-click an item to fill the auction house search and search for it (or to link it in chat when the auction house is closed); click it for its card with its auction price, how many you carry and a Search the auction house button.
    - Each category shows how many items match your search, and a category with none says where the matches are.
    - An empty search offers ideas to start from and your recent searches.
    - Sort by best match, level, name or price (from the Codex's auction prices); rows show the price and how many you have in your bags.
    - Camp objects (Lodestone, Camp Tent, Fish Bowl and the rest) have their own category, with their bonuses shown as a range by level ("12-90 Attack Power").
    - Healthstones and mana gems sit with potions, raw fish with food, fireworks with holiday items and arcanums with weapon and armor enhancements; mounts and companions that were listed as Other are now where they belong. Collection pieces, appearance sets and empty tokens are gone.
    - Clicking an item opens its card right under it, so you no longer scroll up to read it.
    - Drinks show the mana the game shows (Sweet Nectar restores 1,344 mana, not a seven-digit number), and armor kits and enchants read without leftover code.
    - Short search words aren't cut down any more: "speed" no longer finds everything with "spell" and "mining" no longer finds "mind".
- **Elite quests are labelled.** 30 more quests that need an elite killed now ask before the pickup (Settings > Elite quests), most of them in the Riverglades: King of the Wild Plains, Snargl's Snout, the Bloodmaster's Ring fights, WANTED: Ghostmaw and Scoutmaster Vargas, Twilight No More!, Death to the Executioner and Bring Me His Head for the Horde; Bring Me His Head and WANTED: Blademaster Kaijo for the Alliance. Elsewhere: Book Return and Rare Books, Twisted Hatred, Forced Disarmament, Understanding Our Present, Mana Mania, Flags of Our Forebears, WANTED: Bruuz, Chol'aruk the Ravener, Lost for Words, The Broodmother, Thundering Hearts, The Offering of Blood, Wrongly Blamed, Justly Corrected and Rear Guard Patrol.
    - 35 classic quests too, checked one by one: Battle of Hillsbrad and Humbert's Sword (Dun Garok), the Stromgarde quests, Challenge Overlord Mok'Morokk, Rise, Obsidion!, the Winterspring hunts (Ursius, Brumeran, Shy-Rotam), the Jintha'Alor quests, Facing Negolash, Gammerita, Mon!, Arachnophobia and more. Quests that are listed as elite but only ask you to talk, deliver or pick something up (The Vile Reef, Pearl Diving, In Search of the Temple...) stay unflagged.
- **The step window says when a fight is elite.** An elite quest's kill step now carries a red Elite tag (King of the Wild Plains used to say Collect), and its pickup and kill steps end with "Elite: <name>. Bring a group or a strong partner."
- **Quick route picker.** Left-click the step window's Quests button for a list of the leveling routes that fit your level: the one you're on first, then routes in the zone you're in, then the rest. Click one to start it, or to pick it up where you left it. Right-click the button still opens the Quests tab.
- **The Journey tells its summaries with more variety.**
    - **Today's entry** now gives every kind of moment its own sentence in your narrator's voice: the dungeon you went into and who with, the bosses you brought down by name, rare kills, new lands and places, battlegrounds and duels, who raised you, the workbench, the auction house, campfires, gathering, letters, loot rolls, new titles, gear, companions and holidays. The day's biggest moments are told in the order they happened, it sometimes opens with the day of the week, and it ends with a closing line or a memory from an older page ("Remember two weeks ago? Brought down Hogger, in Elwynn Forest").
    - **The tale so far** draws from your whole journal: your best profession, auction house profit, battlegrounds and honorable kills, what you've gathered, campfires, miles walked, places found, your first mount, your home inn, the dungeons you've been through, rare hunting, your fellowship, your greatest moment and where the road runs now. It picks a different handful each day.
    - **"Last time on your journey"** is told in your narrator's voice, names the bosses and the friends who were with you, and says where you left off ("You ended it by a campfire in Westfall").
    - **Chapter titles.** Every chapter gets a title from its biggest moment: "In which Edwin VanCleef is brought down", "The one where you got your mount", "Snarlmane, seldom seen". It shows under the chapter number, in the contents' tooltip and in the copied story.
- **New Journey moments.**
    - **Letters** from other players in your mailbox, with what they tucked inside (your own characters get their own lines).
    - **Broken gear**, when a piece of your armour wears down to nothing.
    - **Near drownings**, when you surface with the last of your breath.
    - **Talents**: your first talent point, the deepest talent of a tree, 31 points in one tree, and starting over after unlearning them.
    - **Loot rolls**: a Need you lost to someone else, a perfect 100 or a lonely 1, and rolls you win outside dungeons.
    - **The journal's anniversaries**: a week, a month, a hundred days, a year on the road.
    - Chapters tell all of these, and the Trophies page has a new card, SMALL MERCIES AND MISFORTUNES.
- **Journey fixes.** A character whose deaths the journal counted but the old death total missed was sometimes called "the Unbroken". Today's entry no longer says "the road has run a moment" right after you log in. "The Stockade" reads "the Stockade" inside a sentence.
- **Farms tab overhaul.** The auction house's Farms tab reads like a trading desk now:
    - **Time your own runs.** Press **Start run** on a farm's sheet when you get there and **Stop run** when you leave. The Codex counts the money you make and the farm's drops in your bags at the same prices as the estimate, so you see what the farm really pays you an hour and how that compares with the estimate. Only time you're online counts. Runs of 2 minutes or more are kept per farm, with your best. `/codex farm` shows the run, `/codex farm stop` ends it.
    - **Where the gold comes from.** Each farm's gold an hour has a bar split into drops, coin and greys, and hides, and its drops are listed biggest first with an hour's worth of each.
    - **Fit and freshness.** Each farm says how it fits your level (right for your level, easy, mobs above you), and how old the prices behind it are.
    - **Ranked list.** Rows are numbered, with a bar against the best farm and your own runs' gold an hour. Sort by gold, by closest level or by your runs.
    - **New figures** along the top: the run you're timing, your best timed run and how fresh the prices are.
    - **Your last runs.** A farm's sheet lists your last five runs there, green when they beat the estimate (hover for the dates and times). **Forget runs** clears a farm's record (click twice).
    - **A forgotten run stops itself.** Time away from the farm's zone isn't counted once it passes 5 minutes, and a run left 30 minutes outside the zone stops on its own.
    - **Item tooltips on drops.** Hovering a drop shows the game's own item tooltip with its price; click to chart it.
- **Farm guides in the Quests tab.** A new **Farms** page in Quests lists the gold farms for your level (or every level, mobs or gathering), each with its gold an hour and its best drops after the 5% auction cut. A farm's page shows every drop with what it's worth an hour, where the mobs, nodes or fish schools spawn, and your own runs.
    - **Guide me there** loads a farm as navigation: the arrow, the minimap and the map pin lead you to its spawn spots, then round them in a loop until you press Stop guiding. A farm spread over several zones lets you pick the zone.
    - The auction house's Farms tab has **Show the way** on each farm too, and `/codex farm way [name]` leads to a farm (the best for your level without a name; again to stop).
- **Farm locations checked.** Every farm's spawn spots and levels were checked against the game's data. Elite and rare mobs no longer pull the guide away from a farm (the Wetlands Dragonmaw farm now leads to Angerfang Encampment itself), Swamp of Sorrows adds its Shadow Panthers, level ranges match the mobs, and several farm descriptions now name the right spots (the Badlands rock elementals, the Gordunni ogres, the Un'Goro tar pits, the Tanaris rocs, the Deadwind ogres). The Dustwallow turtle farm no longer counts clams: its turtles don't drop them.
- **Endgame dungeon guides checked against Forever.** Every level 50-60 dungeon's boss list now matches the game's own encounters, and the tactics were rewritten where they were wrong or thin:
    - **New boss steps:** the Black Vault (Watchman Doomgrip) and Princess Moira in Blackrock Depths; Halycon and Gizrul as separate fights in Lower Blackrock Spire; Jed Runewatcher (rare) in Upper Blackrock Spire; Lord Hel'nurath for the warlock Dreadsteed ritual in Dire Maul.
    - **Dungeon Set 2 summons:** Mor Grayhoof (Lower Spire), Lord Valthalak (Upper Spire), Isalien (Dire Maul East), Kormok (Scholomance) and Jarien and Sothos (Stratholme), each with where to summon it and how to fight it. All are optional and skip in one click.
    - **Better tactics** for Scholomance, Stratholme and Lower Blackrock Spire bosses (Rattlegore's threat drop, Ras's Freeze, Anastari's Possess, Ramstein's Knockout, Malown's postmen, Wyrmthalak's adds at half health and more), Pyroguard Emberseer's altar start, Drakkisath's Conflagration and King Gordok's tribute order.
    - **Fixes:** Houndmaster Grebmar no longer claims to carry a Vault key; Warder Stilgiss's notes say to avoid frost damage; the Heart of the Mountain step explains the Relic Coffers and the Secret Safe; Baron Rivendare's notes cover Forever's gates (they close when he pulls and open when he dies or resets) and the 45 minute timer.
- **Boss plans for every role.** Every dungeon boss (267 fights, both factions) now has a job for the tank, the healer and the damage dealers: where to stand and face it, what to interrupt, dispel or cleanse, which adds die first, when to save a cooldown, and class tips like decursing, Fear Ward, Tremor Totem or Tranquilizing Shot.
    - **Your job on the boss step.** The step window shows your own job right under the boss's plan, before the mechanics, so it's quick to read mid-fight. The Quests tab's boss page lists all three roles with yours marked.
    - **Pick your role** in Settings > Group > My dungeon role (Auto, Tank, Healer, Damage). Auto uses your group finder role, else your class (mages, rogues, hunters and warlocks always deal damage), else your talent path's role, and follows a role or path change at once. The step window and Settings say what Auto picked and why (for example "Auto: Tank (from your talent path)"); until it knows, the step window shows all three.
    - **Post tactics** now sends each role's job to your group after the mechanics.
    - Sharper role tips on about 30 fights: purges and offensive dispels (Hamhock's Bloodlust, Atrexis's Unholy Frenzy), fear protection for the healer on Withermaw, and fuller lines where a role only said "steady healing".
- **Chapters chain more reliably.** When you finish a side route (the Riverglades, Loch Modan, Darkshore and the other alternates), the guide now rejoins the main route at your level. A next chapter that is still too high for you sends you to the main route instead of one across the sea, and a chapter finished just before a /reload moves on after the reload too.

## v0.38.7

- **Chapters chain into each other.** When you finish the last step of a chapter, the guide moves straight on to the route's next chapter (for example from the Riverglades' Farholde Keep chapter to Sunnyglade) and says so in chat, with no click. It follows the route's order, not your level, so playing a chapter you've outleveled from the start still leads into the next one. At level 60 the end of the guide still shows.

## v0.38.6

- **Codex auction tabs cover the game's Auctions page.** After you opened the game's Auctions tab, its Auctions / Bids tabs and its Cancel Auction button showed through every Codex tab. The Codex tabs now draw over everything in the auction house.

## v0.38.5

- **Hand in where you stand.** When a quest of your chapter is ready and you're standing by its NPC, the guide now has you hand it in first instead of leaving it in UP NEXT.
- **Goes Down Smooth (Powderfuse Port).** The port's goods stay on the route while the quest needs them, and you buy them and hand the quest in right after the beach, before the murloc camps.
- **Shopping stops.** Buy and collect rows in UP NEXT now name their item. A stop counts as bought once your quest log shows that goal met. Optional "if cheap" auction buys are no longer held back by unrelated quests.
- **Bag space.** Several quests are now handed in while you're already there, so their items don't ride in your bags: Johaan's pumpkin in Brill, A New Plague on the way back to Brill, Ishamuhale and the hoof at Camp Taurajo, Deeg's snuff at Grom'gol, Natural Materials at Uzer'i, Screecher Spirits in Tanaris, the stolen feed at Rog'mar and Kaijo's bounty at Farholde Keep.

## v0.38.4

- **No more trips to flight points that don't exist.** Powderfuse Port in the Riverglades and Tidegear Coast in Dun Morogh have no flight master and no routes. The arrow no longer sends you to them to fly or learn a flight path, and the nearest flight master and Find skip them.

## v0.38.3

- **Abandon all in the quest log clean-up.** Quests > Quest log > Clean up now has an **Abandon all** button for the quests no guide of yours uses and the grey ones nothing needs. It first shows the list and asks; nothing goes until you confirm, and never in combat. Quests a later quest of your route needs first, dungeon, class and attunement quests, and quests ready to turn in are kept, and their row says why.
- **Bought and collected quest items (Holy Candles for Keeping the Light On and the like).** The step to buy or collect them now stays until your bags hold them, even when you did later steps first or the quest log shows no objectives for that quest, and it comes back when you abandon the quest and take it again.

## v0.38.2

- **Riverglades leftovers.** Quests from the Farholde Keep chapter still in your log (Foal Play, Freshwater Fiends, Stun 'Em and Stick 'Em, Gnoll Infestation) are now finished in the Sunnyglade chapter where it already passes: Wheeler's Grange at the end of the river ride, Ember at the keep, and the Bristle Hills gnolls beside Gelinda's camp, with Captain Dalton on the way out. They only show while the quest is in your log.
- **Stun 'Em and Stick 'Em** (Alliance) is named as the game names it, and asks for 3 Bundles of Hay from the hay bales at Wheeler's Grange, as the quest does. The guide wrongly sent you to destroy Harvest Sentries.
- **The guide stays on the chapter you started.** Coming to a zone a little late and starting its first chapter from the top (the Riverglades' 36-41 Farholde chapter at 43), the guide could come back on the zone's later chapter at the next login, with the first chapter's quests still in your log. A chapter with its quests in your log now keeps its place for up to three levels past its range, and a leftover step the later chapter finishes on the way no longer pulls you into it. Riding out of the zone and back in (or along its edge) no longer hands you to the zone's other chapter either, while the one you follow still has work there.
- **Mount Hyjal, the whole zone.** The Hyjal chapter (both factions) now covers the zone the way it plays on Forever, about 70 more quests: Rites of Respect and Ancient Allies, the Ashen Reign hunts (Crystalline Collection, The Hydra's Head, A Revenge So Sweet, A Fitting End), The Dying God and the trip to Moonglade for Orokai and The Pact, Kaylaena's workshop (Premiere Parts, the timed Crate Expectations, Rubble Rummage, Siegecraft and, for the Alliance, the Ghansurok fight), the furbolg den and its elders, Mourning's Rest (Marrosis, the Veteran of the Third War, the cats of Shalla'kal), the Highfeathers and Skylord Omnuron, Kala'th's hunt, Dae'gun (Elaena, Witherbeard, Yashiro's bonfires, Maerion, Renalard) and the Summit. Alliance players also get Fenwick's tree, the Western Post's sheep and Belle's Ring, Johun's skunks and the SI:7 errand to Shaw, and Tiala's thorns and sentinel stones; the Horde gets Ortak's herbs, Kal'tinzan's flags, Tribal Colors and Abigail Sawyer's wardrobe.
- **Forever quests picked up on the way.** Greta in Felwood (Alliance) now gives The Source of the Corruption for Ketharas, and Abigail Sawyer in the Undercity (Horde, optional) gives Grain of Memory for the Hyjal chapter. A Cousin Abroad is handed to Quintus when you carry it.
- **Ways into caves.** The arrow now leads through the entrance for about thirty steps that happen inside a cave, mine or crypt: Fargodeep Mine, the Northshire mine, the Grizzled Den, Fel Rock, the Den Mother's cave, Zzarc' Vul's mound, Drywhisker Gorge and Kor'gresh's cave in Arathi, the Writhing Deep and Lord Shalzaru's cave in Feralas, the Gaping Chasm, the Gorishi hive and U'cha's Fungal Rock, Shadow Hold, the Kurzen stockpile, Skull Rock, the Burning Blade Coven and Dustwind Cave, the Den of Flame, Splithoof Hold, Mulara's cave, the Darrow Hill cave, Stagalbog Cave, the Shadowvale crypt and Thunder Bluff's Pools of Vision. Standing inside already, the arrow leads straight to the step instead of back to the entrance.
- **A tighter arrow.** The arrow only says you have arrived when you are really there: 8 yards from an NPC or object, 15 from a travel stop (which is when the step moves on), 20 from a spot where your quest's mobs spawn, 12 from a flight master on the way and 25 from your corpse. Before, most of these counted from 35 yards. The minimap pin follows the same distances.
- **Fewer trips back and forth.** A new check looks for routes that go somewhere, leave, and come back only for work they could have done the first time. Fixed: Cyrus Therepentous in the Burning Steppes takes the dragonflight molt as soon as you pick up A Taste of Flame (Alliance), Mok'Morokk's snuff, grog and strongbox are picked up as you pass them in the Wyrmbog (Horde), Gregor Greystone's and Jessica Redpath's quests in Everlook come with the hand-ins there (Horde), Maybess is visited last at the Emerald Sanctuary (Horde), and Elaena and Witherbeard in Mount Hyjal are taken while you hunt Johun's foxes beside them (Alliance).
- **Fixes.** Clarice Foster is down in the Pools of Vision, not on the Spirit Rise. The Sacred Flame's Cloven Hoof comes from the brazier at the back of Splithoof Hold. The Undead paladin's Redemption quests now hand the attack plans to Deathguard Falgan and finish with Danitha, as the game does.
- **Find the nearest service from the step window.** A new **Find** button (the magnifier) sits beside Next step. Click it for a list of what's nearby: repair, vendor, food and drink, innkeeper, mailbox, flight master, your class trainer, a trainer for each of your professions, weapon master, riding trainer (from level 38), stable master for hunters, reagents for casters, poisons for rogues, general goods, bank and auction house. Each row shows the closest one and how far it is. Pick one and the arrow, map pin and minimap lead you there as a side trip; your step comes back once you talk to them or arrive. Pick the same service again for the next closest. Right-click Find (or **Back to my step** in the list) to go back to your step at once.
- The same list is on the Quests tab's **Step** page (handy with a controller), and `/codex find repair` (or vendor, inn, mail, flight, trainer, bank, auction...) works from chat.
- **It learns as you play.** Forever's own zones (the Riverglades, Zephras Isle, Shen'dralas, Mount Hyjal) aren't in the usual NPC lists, so the Codex remembers each vendor, trainer, innkeeper, banker, auctioneer, stable master and mailbox you use there and finds them next time.
- Settings > Questing > **Show the Find button** hides the button if you don't want it.
- **Ghostmaw is in the river, not at Sunnyglade.** WANTED: Ghostmaw (both factions) now sends you to the middle river of the Riverglades, where the white crocolisk swims from the waterfall above Rog'mar down past Sunnyglade to Wheeler's Grange and back. The Alliance guide now hunts him on the ride back south from Bolder'ok, after the Sunnyglade cave, so it no longer sends you back up to the cave. The arrow sweeps the river for you, the target button targets him, and the Alliance step names his fang, as the quest log does.
- **The Sunnyglade cave in one go.** The Alliance guide now finishes everything in the cave under Sunnyglade (Claire's quests and Chogg'Zac's heads) before sending you back up to Fuzzle, whose cage stands right above it. Before, a character with Fuzzle's bones still to hand in was sent out of the cave and back in again.
- **Hunt hints for roaming targets.** About 35 quests whose target walks a patrol or spawns in one of several spots now say so in the step, and the arrow loops through the places to look, starting with the one nearest you: Old Murk-Eye's beach, the Defias Messenger's road, Lady Sathrah, Ruuzel's island, Yowler, Bhag'thera, Tethis, the Elder Saltwater Crocolisks, Caliph Scorpidsting, Gammerita, Deadmire, Steelsnap, Astor Hadren's road, XT:4 and XT:9, the Hillsbrad townsfolk, Baron Vardus and more. Stinglasher now points outside its hive, where it flies most of the time.
- **Equip upgrades in one click.** When a bag holds gear the Loot Codex is sure beats what you wear (looted, bought or a quest reward), a small card shows it: the item, the slot, how much better it is, what it replaces and the stats you gain. Click **Equip** and it goes on. **Not now** keeps it off the card on this character (`/codex equip reset` shows those again). The card waits out fights, names gear that binds when equipped before you confirm the game's own popup, and has a key binding (Equip the suggested upgrade) and `/codex equip`. Settings > Helpers > **Offer gear upgrades from your bags** turns it off.
- **The step window's buttons.** Hide moved up to the top-right corner, beside Compact. The dungeon button no longer disappears when no run is ready: while a dungeon fits your level it stays, dimmed, and lists those dungeons on hover (click opens the first one's guide); it lights up when a run is ready, as before.
- **Hearth, teleport and sail when it's quicker.** When your Hearthstone lands you much closer to the step than walking or flying would (it must save at least three minutes, since it then cools down for an hour), the arrow says "Hearth to Lakeshire: saves about 8 min" and the quest item button offers the Hearthstone. The Codex learns where your hearth lands when you set it at an innkeeper or arrive from one; until then it uses the guide's own bind steps. It never uses the Hearthstone when the guide plans a hearth of its own in the next few steps.
- **Mages teleport.** A mage who knows Teleport: Stormwind, Ironforge, Darnassus, Orgrimmar, Thunder Bluff or Undercity gets the same offer when a teleport saves a minute or more, and the button casts it.
- **Boats to the other continent.** A step across the sea with no boat named for that pair of zones now leads to the quickest boat or zeppelin (Menethil to Theramore, Booty Bay to Ratchet, Stormwind to Auberdine, the Horde zeppelins), with a flight to its dock first when that's quicker. Before, the arrow only named the zone. Settings > Questing > **Hearth, teleport and sail when quicker** turns all three off.
- **Learn your talents in one click.** When you have talent points to spend, the card above the talent window and the Talents tab now have a **Learn** button: it spends them on your chosen path, in level order, skipping ranks you already have (hover it to see exactly which points). It never works in combat, and if the game refuses a talent the Codex stops there and tells you which one to spend yourself. `/codex talents learn` does the same, and Settings > Helpers > **Offer a Learn button for my path's points** turns it off.
- **Weapon upgrades are offered too.** The equip card (and `/codex equip`) skipped a weapon whose type is named differently in the item and in your skills (a mace is "One-Handed Maces" on the item, "Maces" in your skills), so it said "No gear upgrades" while the tooltip called it an upgrade, and the tooltip asked you to check you had trained it. Both are fixed, and a weapon whose only doubt is the weapon skill is now offered anyway: if you haven't trained it, the game says so.
- **Equip upgrades by themselves (optional).** Settings > Helpers > Loot (and the Loot Codex page in the game's AddOns options) has a new switch, off by default: with it on, a conclusive upgrade goes on as soon as it lands in your bags, out of combat. Gear that binds when equipped still waits on the card for you to decide.
- **Reputation guides.** Quests > Guides has a new **Reputation** view: a guide for each faction you can earn standing with outside a raid, with your standing next to each. Both factions: Timbermaw Hold, Cenarion Circle, Thorium Brotherhood, the Steamwheedle Cartel, the Bloodsail Buccaneers, Ravenholdt, the Argent Dawn and the two Desolace centaur clans. Alliance: the Wintersaber Trainers, Stormwind, Ironforge, Gnomeregan and Darnassus. Horde: Orgrimmar, the Darkspear Trolls, Thunder Bluff and the Undercity.
- Each guide walks you through the quests, then a step per standing ("Revered with Timbermaw Hold") that finishes when you get there. The step says where you stand, how much is left and, for hand-ins, how many of the item you have and how many more you need. Quests you can repeat (Zapped Giants, the Wintersaber quests) come round again until you reach the standing.
- **Holiday guides.** Quests > Guides has a new **Holidays** view with a guide for each holiday, for both factions: the Lunar Festival (the trip to Moonglade, plus the elders of the Eastern Kingdoms and of Kalimdor for your Coins of Ancestry), Love is in the Air, Children's Week, the Midsummer Fire Festival's bonfires, the Harvest Festival, Hallow's End (the tricks for treats and the Southshore pranks) and the Feast of Winter Veil (cookies and milk, the Greench and Metzen the reindeer).
- Each row says whether the holiday is **on today**, read from the game's calendar, and the ones that are on come first. After you log in, one chat line names the holidays on today that have a guide; `/codex holidays` asks any time, and Settings > Questing > **Say when a holiday is on** turns the line off.
- **Darkmoon Faire turn-ins.** A guide for each Faire site (Elwynn Forest and Mulgore) lists every ticket turn-in, but each one only shows while your bags hold the goods it wants, so the guide is a list of what you can hand in right now.
- **Your bags clean themselves up.** The Codex now runs the game's own Clean Up Bags for you when you close your bags, a few seconds after you stop looting, and when you leave a vendor or a mailbox. It never sorts in combat (it waits until the fight is over), never while a vendor, mailbox, bank, trade or auction window is open, and never while an item is on its way somewhere. It's on by default: Settings > Helpers > **Clean up my bags by themselves** (also in the Helper Codex page of the game's AddOns options) turns it off, and `/codex sort` cleans up right now.
- **Gear upgrades keep your shield.** With a shield or held off-hand item equipped (or on a tank talent path), a one-hand weapon is only weighed against your main hand, so the upgrade card and auto-equip never offer to swap your shield for a second weapon. The card also stops saying "Check you have trained ..." when the game's proficiency spells show you already know that weapon.
- **Sparkling quest objects.** Quest objects and things you can loot now sparkle in the world, using the game's own loot effect (its outline effect is turned off meanwhile). Settings > Helpers > **Make quest objects sparkle** turns it off and gives your outline setting back. A graphics preset that switches the sparkle off no longer keeps it off, and turning it off tells you it goes at the next game restart.
- **Checks on today's helpers.** The service finder files a weapon master, riding trainer or profession trainer you talk to as what it is, never as your class trainer. Bag clean-up waits while an upgrade is being equipped. The quest object sparkle never changes a game setting while a vendor, flight master, mailbox or quest window is open. A talent the game refuses leaves nothing half-learned in the talent window.
- **Dialogue picked for you.** At a step's NPC the Codex picks the dialogue option the guide needs (Sovik's "What else do you have to say?" for Chief Engineer Scooty), and on a talk-to step it clicks through the NPC's one chat option until the objective is done. It never chooses between two options and never picks a vendor, trainer or flight option; hold Alt to stop it. Settings > Helpers > **Pick the guide's dialogue options** turns it off.
- **The target button marks its target.** A click puts a skull on an enemy or a star on a friendly NPC, so it's easy to spot in a crowd (never in a raid unless you lead or assist). Settings > Helpers > **Mark what the target button targets** turns it off.
- **Where to find each boss.** Every dungeon boss step now has a "Where:" line (the game gives add-ons no position inside a dungeon, so the arrow can't lead you there): "In the arena in the middle of the city", "On the path from the entrance down to the Ring of Law" and so on. It shows on the boss step, the boss's page in Quests > Guides and at the end of Post tactics.
- **More bosses in the dungeon guides.** Blackrock Depths adds Houndmaster Grebmar, Warder Stilgiss, Plugger Spazzring and Phalanx; Dire Maul West adds Tsu'zee (rare); Stratholme adds Hearthsinger Forresten and Skul (rares), Postmaster Malown, Malor the Zealous, Stonespine (rare) and the two blacksmith bosses, Crimson Hammersmith and Black Guard Swordsmith (marked as skippable unless a blacksmith needs them). Each has tips and what to watch for.
- **A Deadmines guide for the Horde.** It leads from Grom'gol through Duskwood into Westfall and down the Moonbrook mine to the portal, with the full boss list.
- **More dungeon quests.** Razorfen Downs: The Coldbringer's Eye (Archmage Lan'dalock in Alterac for the Alliance, Sutara Plainstalker in Mulgore for the Horde). Scarlet Monastery Cathedral (Alliance): Brother Crowley's Brother Anton lead-in from Stormwind. Blackrock Depths (Horde): Yorba's Yuka Screwspigot and Ribbly's head for Yuka at Flame Crest. Dire Maul North (Alliance): Free Knot! and the Gordok Ogre Suit, which only the Horde guide had. All are optional and show with Show optional quests or once they're in your log.
- **Guide packs can chain into another pack.** A guide whose `next` names a guide in another pack (`"OtherPack:guide-id"`, as GUIDE_PACK_API.md documents) was refused when the pack loaded. It now registers, and the next guide starts when the first one ends.
- **Gold farms, checked again.** A hide now counts only when your Skinning is high enough for the farm's mobs (the farm shows the skill it needs). Beast farms whose drops already list their grey items (turtles, jaguars, rocs, rock elementals) no longer count those greys twice. Grey drops are priced at what a vendor pays even before you've seen them at the auction house, and every drop is priced by its own item, never by another item with the same name. A gathering loop no longer says "Needs Mining" just because the game hadn't shown your skills yet. The Jadefire satyrs' cloth split follows the game's data (mageweave in the Glen, runecloth in the Run).

## v0.38.1

- **Warriors: Battle Shout and Demoralizing Shout have a button each again.** The combined Shout button only cast Battle Shout in a fight once you cleared your target, which is no good while tanking, and from level 24 it never cast Demoralizing Shout at all (it checked for the first rank, which the game forgets once you learn the second). Battle Shout keeps its button (LT + Up / G); Demoralizing Shout gets the new **Demo Shout** macro from level 14 (LT + Down / Shift+G). Your Battle Shout macro updates itself; run `/codex macros` to make Demo Shout. The Codex's macro check now refuses that kind of rank check.
- **Apprentice Claire is in the cave.** In the Riverglades the arrow now leads you down the stairs and through the hole into the lower cave under Sunnyglade, where Claire stands, instead of saying she is 9 yards away on the surface.
- **Riverglades spots checked again (both factions).** Steps that happen underground or on a ship now lead you there: the cultists inside the Sunnyglade farm buildings, the cave stairs to the Purple Ones, the ritual circles and Chogg'Zac, Gelinda's cave for her whelps, the Cubic Draconia and Scaldaron, the Forlorn Pit mine, the small caves of Sootfur and Dunston, and Trapclaw under the water east of the port. The Windstead trip takes the mountain path, ship steps name their deck, the Thrall is summoned at the top of the tower, and Clugfist and Innkeeper Toka are where they really stand.
- **Forever's own zones checked again.** In the Shen'dralas pylon chapter (both factions) the pylon shards point to the Desolace centaur villages, the Mana Sieve up the temple stairs, and the mana crystals and protectors to the rifts, and both pylons are placed. Mount Hyjal adds Sacred Refreshment before Trail Assist and moves several spots. On Zephras Isle, Zerril, Aamelia and several objectives moved, with hints for the tower. Terrence and Gordo's patrol in Tirisfal and Josephine Carson in Elwynn are placed where they are.
- **More to do in Shen'dralas.** Vindael's Phantasmal Problems chain and Mithera's Forlorn Gardens quests are now in both factions' Shen'dralas chapters. The Gelkis and Valley of Bones guide has an Alliance version, starting at Raid on the Kolkar, and both versions add the Going Home escort.

## v0.38.0

- **Step guide polish.** A Train step now finishes on its own: when you close your class trainer, when your spellbook already has everything for that level, or when you carry on with the next quest. Its title names the level ("Level 12 spells").
- **No more trips to NPCs with nothing to offer.** A pickup whose earlier quest you skipped or never had is passed (its tooltip in the route says why), and its other steps go with it. The pickups that used to say "use Next if he has nothing" in Loch Modan, Ashenvale, the Wetlands, Redridge and Duskwood now only show once you've done the quest before them. Squire Maltrake in the Searing Gorge is taken from the right NPC.
- **A smarter Run dungeon button.** When several planned dungeons are ready, the step window's **Run** button now suggests the one that best fits your level instead of the first on the list, and its tooltip lists the others that are ready too. Right-click it (or **Not now** on the Quests tab's Step page) to set a run aside for two levels, and the next ready dungeon takes the button. A single quest now reads "1 quest" instead of "1 quests".
- Long step titles are cut at a word instead of in the middle of one.
- **Gold farms for your level.** A new **Farms** tab at the auction house lists where to farm gold at your level on WoW: Forever, about 45 spots from level 10 to 60: mobs (cloth, eggs, meat, elementals, turtles), mining and herb loops, and Deviate Fish. Mob levels, zones and drop chances are checked against Forever's own mob and item data. Each farm's drops are priced from your own scans (after the 5% cut, or what a vendor pays), with coin and greys estimated by mob level and a hide a kill when you have Skinning, giving gold an hour. Gathering loops show once your skill reaches them. Click a farm for its drops, what each is worth and a tip; after a while in its zone your own coin an hour there shows beside the estimate. **Check prices** searches the top farms' drops. The Gold tab in the Codex window shows the three best farms for your level.
- **One-click relist.** Auctions that come back to you, expired or cancelled after an undercut, now wait in a **Relist** strip at the top of Quick Sell. **Relist next** posts the most valuable one at today's price (live checked, the same undercut and pricing as Quick Sell), one click each, and items a vendor now pays more for are left out. Opening the auction house says how many are waiting and checks their prices in the background, and there's a key binding (Relist the next returned auction) for a controller. An expired auction is marked from its chat line too, so taking the mail by hand works.
- **Craft for Profit.** A new **Crafting** tab at the auction house ranks every recipe of your professions by what it makes after the 5% auction cut (or what a vendor pays, when that's more) against what its materials cost right now. Sort by profit, margin or profit a day (profit times the sales the Codex has seen), show only recipes you know, the ones your skill reaches, or every recipe of a profession to see what's worth learning, and pick All to compare every profession. Click a recipe for its materials and prices, then **Shop 1** or **Shop 5** to put its materials on your Shopping list, or **Chart** it. **Check prices** in the header searches the top recipes' products and materials. Recipes you know are read from your crafting window as you open it.
- **Net worth.** The Codex now tracks what each of your characters on the realm is worth: gold, plus what the bags, bank, auctions and mail would fetch (usual prices after the 5% cut, or what a vendor pays for soulbound items). **Market > Net worth** charts it over 7, 30 or 90 days, shows today's, this week's and this month's change, where this character's worth sits, every character (click one to chart it alone) and your most valuable items. The Codex tab's first tile is now **Net worth**, with today's change. Open your bank once on each character so it counts.
- **Every corner of the map.** Each village, camp and ruin you discover for the first time is written in your Journey ("Stumbled on Fargodeep Mine in Elwynn Forest"), and your 10th, 25th, 50th, 100th... discovery gets its own line. Trophies has **Corners of the Map** (places found per land), and the Map page lists the places you've found in each land, how long you've spent there, and how many places each land on the list holds.
- **Standing with the factions.** Becoming Friendly, Honored, Revered or Exalted with a faction is written in your Journey (Exalted gets a card), and so is falling out of favour. Trophies shows **Standing Among the Factions**.
- **New abilities.** A trainer visit becomes one line in your Journey: "Came away from the trainer in Stormwind with Cleave and Hamstring". New ranks of spells you already have are left out.
- Chapters, today's entry and the "last time" recap mention the new places, standings and abilities in your narrator's voice.
- **Holidays and world events.** The Lunar Festival, Love is in the Air, Noblegarden, Children's Week, the Midsummer Fire Festival, the Harvest Festival, Brewfest, Hallow's End, the Day of the Dead, Pilgrim's Bounty, the Feast of Winter Veil, the New Year, the fishing contest and the Darkmoon Faire are written in your Journey when they arrive, read from the game's calendar. Holiday quests get their own festive lines, some level-ups during a holiday do too, a walk around the Darkmoon Faire's tents is a moment, and the funny moments joke about whatever holiday is on. Trophies has **Feasts and Festivals**, and chapters and today's entry say which holiday was on.
- **Miles on the road.** Chapters now say how far you walked at that level, and call out your longest walk yet.
- **22 new titles to earn.** Reach level 30, ride at 40, hand in 250 and 500 quests, defeat 5,000 foes, reach 20 without dying, survive 10 close calls, finish 10 dungeon runs, defeat 25 bosses, win 10 battlegrounds, earn 100 honorable kills, discover 50 and 150 places, take 25 flights, join 3 holidays, become Revered or Exalted with a faction, catch 100 fish, gather 250 times, craft 100 items, sell 50 auctions and group with 10 people. The deed titles are now grouped as Milestones, Feats, The road and Fortune and craft.
- **Records and curiosities.** A new Trophies card with your quickest and longest levels, experience per hour, your busiest day and longest run of days played, the land you did most quests in and where your time went, foes per fall, your deadliest foe, miles walked, time in the sky, your favourite hour to play, gold earned and how many people shared the road.
- **More quest lines.** About 50 more ways to tell a handed-in quest, and more for quests done late at night, deep in a dungeon or long overdue.
- **A tidier title list.** Trophies > Titles folds each group of titles into one line (how many it holds, and which one you wear), so the page no longer runs on for screens. Click a group to open it; the one you wear from starts open, and titles still to earn stay folded until you ask.
- **More ways to tell it.** The storybook has a few hundred new lines: dungeon runs, wipes and battlegrounds, close calls, rare kills, first bags and first epics, gear upgrades, gathering and fishing, holidays, faction standing and newly found places all have more ways to be told, and every narrator (Chronicler, Fireside, Bard) has at least two ways to tell each kind of chapter moment, so neighbouring chapters repeat themselves less.
- **Firsts of your class.** The first time you use one of your class's signature arts after learning it is written in your Journey: a druid's bear, cat, travel, aquatic and moonkin forms, a warlock's Voidwalker, Succubus and Felhunter, a mage's first teleport, portal and Polymorph, a shaman's Ghost Wolf and Reincarnation, a warrior's new stances, a paladin's Divine Shield, a rogue's Vanish and first picked lock, a priest's Mind Control and Levitate, a hunter's Feign Death and more. Only arts the Journey saw you learn count, so nothing you already had is called a first.
- **Tamed beasts.** A hunter's new pet gets a moment of its own, with lines for wolves, cats, bears, boars, raptors, owls, crabs, turtles, spiders and gorillas.
- **Repair bills.** Your first repair, and later a new dearest bill, are written in your Journey.
- Trophies has **Tricks of the Trade** (your class firsts, the beasts you tamed and what the smiths have charged you), and chapters and today's entry tell them.
- **The field of honour.** Your first visit to each battleground and your first win there have their own words, and the result now says how many honorable kills you made in the match and how long it took. A run of three or more losses is told as a slump, the win that ends it as a comeback, a quick win as a rout, and 3, 5, 10 or more wins in a row as a winning streak.
- **Revenge and rampages.** Killing a player who killed you is written as revenge, and three honorable kills within three minutes out in the world is a rampage. Beating someone in a duel who beat you before is a rematch, and duel wins in a row are a streak too. Trophies has **The Field of Honour** (each battleground's wins and losses, your honorable kills, longest runs, revenges, duels and the player who has killed you most).
- **More from the dungeons.** Getting further into a dungeon than ever, a run of two or more bosses where nobody fell, your 5th, 10th, 25th... run of a dungeon, and a boss that wiped you three or more times finally going down are now moments, told in chapters and listed under In the Deep.
- **Quests that cost you.** A quest you died for, the 10th, 20th, 30th... quest of a long day and the first quest after a night away now get their own lines, and every kind of quest has more ways to be told: over 140 new quest lines in all.
- **More battle lines.** Wipes, dungeon runs, battleground wins and losses, duels, deaths to other players, loot, last stands and party changes inside got more ways to be told, and the chapters' lines for dungeons, battlegrounds, duels, grudges and firsts grew in every narrator's voice.
- **Your arms and armour.** A new **Arms** page in the Journey keeps every piece you wear: where it came from (a quest reward, a boss's drop, a dungeon, looted, crafted, bought or won at auction), the level you put it on and how long you've carried it, and the old kit that saw you here, with the levels each piece lasted and what replaced it. Faithful Old Friends lists the pieces you carried longest and the weapon that felled the most foes. When an upgrade replaces something you wore for three levels or more, your Journey says goodbye to it properly, and an upgrade's line now says where the new piece came from.
- **Then and Now.** Each level-up now notes your purse, your gear, your foes, quests, falls and miles. Every chapter has a **Ledger** of what that level changed, chapters mention a level that made you much richer, poorer or better armed, and a new **Then and Now** page sets the day the journal opened against today, every tenth level side by side, with your purse and your gear charted level by level.
- **Copy my story.** The Story's contents page has **Copy my story**: the whole book as plain text (the story so far, then every chapter with its prose, its ledger and its highlights) in the copy box, ready to paste for your guild or a forum. Each chapter has **Copy this chapter** with every moment in it.
- **A book like no other.** Every character's narrator now has habits of their own: the order they tell lines in, how long their chapters run, how often they join sentences and which joining words they favour, how often your title gets a word in, and a **refrain**, one line of their own that closes the preface and now and then a chapter. Two characters with the same adventures read differently, and about 900 more lines (chapters, the preface, holidays, funny moments, given-up quests, dungeon, map, ledger and gear moments) give them more to choose from.
- **More titles.** 42 new deeds to earn, from the Fledgling (level 10) to Errand-Without-End (1,000 quests), with a new **Company** group (Toastmaster, the Well-Liked, Five Strong...), and every trait has more epithets to grow into. A title your journal already deserves when you update is earned quietly instead of a pile of pop-ups.
- **Every line read again.** The Journey's lines were audited for clarity and fit: a chapter that names two quests no longer says "was" or "has" after them, your first boss is told once with its name, a land isn't named twice in a row when the chapter opens with it, a few broken or repeated lines were rewritten, a chapter with several new flight paths no longer leaves a gap where the number goes, and lines about stars, moonlight or the sun overhead were reworded, since the game can't tell what your sky looks like.
- **Fuller storybook.** About 300 more lines for the parts of the storybook that had the fewest ways to say things: time of day and sittings, inns, campfires, trades and sales, crafting, quest kinds, dungeon records and clutch wins, battleground streaks, places, standings and new abilities, the ledger and your gear, the preface, farewells to old gear, how a level or a fall happened, and the funny class moments.
- **Fixed:** some chapter openers about a busy, quiet or wandering level, or late-night and early-morning play, were never used; titles earned in recent versions (Night Owl, Jester, Survivor, Camper, Skyfarer, Sociable, Rare-Hunter and others) now get their closing remark in the chapters that show them; and a few lines no longer lose a dungeon name or a time at the start of a sentence.
- **More funny moments.** A full quest log, an empty purse and one drink too many are now funny moments too.
- **Fresher Overview.** Today's entry and The Tale So Far have twice as many ways to say each thing, and The Tale So Far now picks new wording each day instead of reading the same forever.
- **More lines where the storybook was thinnest.** Gathering and fishing, dungeon loot and last stands, party members joining and leaving, resurrections, invitations and partings, meeting and last seeing a companion, faction standing, new abilities, holiday quests and level-ups, deaths in town and in the water, the quest log's margin notes, level-ups in cities, inns and at night, and giving up on a quest all have more ways to be told. Quests you report, research, tally, search for, buy for, or do to win a faction's trust got the most new lines, and so did quests that start or continue a chain, your first and tenth quests in a land, and quests done with a party.
- **A new look for the Leveling, Stats and Settings tabs.** They're now bound like the Journey: leather under every page, a header naming what you're looking at, tooled cards with gold edges and paper sheets for what matters most.
    - **This Level** opens with **The Road Ahead**, seven levels at a glance with their talent, trainer and macro changes (click one to open it), then this level's talent on paper, the trainer, your macros and your pace with a framed XP bar.
    - **Trainer** is a timeline: one card per visit with level markers, This level and Next tags, and figures for visits ahead, spells to learn and your next visit.
    - **Macros** and **Tips** get the same cards; Tips shows the chapter on paper with numbered steps and a contents list of every chapter.
    - **Stats** has icon tiles, a bar to your next level, your quickest and slowest levels, tagged level splits, a net gold balance and ranked zones. **Gold** puts the mount fund on a framed bar.
    - **Trainer reads your spellbook.** A visit you've reached but not trained says how many spells are waiting ("2 TO TRAIN", with an orange edge) and the header says how many you owe; only a visit whose spells are all in your spellbook says Trained. The level you're looking at, on the Trainer tab and on The Road Ahead, is lit in your theme's colour with gold edges instead of a white sheet.
    - **Settings** has its pages down a leather spine on the left (General, Questing, Map and arrow, Group, Helpers), each section on its own card.
    - The Road Ahead names each level's talent (or, before 10, its first new spell). Your macros list what each one does and tags the new ones. Trainer visits you've trained fold to one line each, so the visits still ahead come sooner. Talents puts every point in order on its own card, Stats keeps the Quickest and Slowest tags clear of the bars and skips a zone you've only just entered, and the Gold tab's auction cards use the same headings as the rest.
- **Smart Potion and Eat & drink macros for every class.** Set up macros now adds two buttons that read your bags. **Potion** uses your best healthstone, then your best healing potion. **Eat & drink** eats and drinks the best food and water you can use at your level, conjured first, and in combat drinks your best mana potion instead (warriors and rogues get **Eat**, which bandages you in combat with the best bandage your First Aid allows). The Codex rewrites them after every fight as your bags change, so a stack of better water takes over without you touching your bars. They never change in combat, and a macro of your own with the same name stays yours.
- **Feed pet needs no editing.** The hunter's Feed pet macro now picks the best food in your bags that your pet eats, raw meat and fish included, and follows your bags and your pet's diet.
- **Burst buttons use your trinkets.** Every Burst macro (Bestial Wrath, Arcane Power, Inner Focus, Blade Flurry, Cold Blood, Premeditation, Lightning Mastery, Death Wish) now ends with both trinket slots, so a trinket with a use effect fires with your cooldowns. A trinket without one, or one still cooling down, changes nothing.
- **Your talents and your Codex path agree.** If the talent path saved in the Codex doesn't match the talents you actually spent (say a Protection warrior whose saved path was an Arms-style custom plan, so Fight cast Mortal Strike and the trainer listed it), the Codex now says so in chat and shows a card. Click it to switch to the path your talents follow, and your macros and trainer list follow along.
- **Warrior Thunder Clap without the wasted Cleave.** The warrior's Fight pack button now just Thunder Claps, so you can Clap every pull, even against one enemy, without 20 Rage going into a Cleave with nothing beside your target. On a big pack, Cleave is in your spellbook. Whirlwind and Sweeping Strikes buttons on the Fury and Arms paths are unchanged.
- **Warrior interrupt card fixed.** On the Arms and Fury paths the Shield Bash button was titled "Pummel" and only talked about Pummel. It now reads "Shield Bash / Pummel": with a shield it Shield Bashes in Battle or Defensive, and Pummel is the Berserker or two-hander option.
- **Tidy old macros.** Switching talent paths or updating the Codex could leave macros behind that your path no longer uses, and they filled your 18 character slots. Set up macros and switching path now name them, and **/codex macros tidy** deletes them. Only unchanged Codex macros go: anything you edited stays.
- **Craft it or sell the materials?** Select a recipe in the crafting window and, right under its reagents, the Codex shows what the item sells for at the auction house after the 5% cut, what its materials cost (the cheapest listing from your scans, or the vendor's price for vials, thread and dye) and a clear verdict: Craft it, or Sell the materials, with the profit or loss per craft in coins and as a percentage. It adds up the profit for everything your bags can make, compares against the vendor when a vendor pays more or the item has no auction price yet, and tells you when the item's price is over a day old. Scan the auction house to price anything it doesn't know yet. Turn it off under Settings > Helpers > Professions.
- **Smaller, faster auction data.** Your saved auction prices take less than half the space they did (a 23 MB saved file drops to about 10 MB), so logging in, reloading and logging out are quicker and the game holds less in memory. The price readings behind the charts and each gear variant's prices are stored compactly, gear variants you haven't seen in 14 days are dropped (each item keeps its 16 newest), and older days keep only what the charts use. Existing prices are converted a little at a time after you log in, so nothing hitches and nothing is lost.
- **Quicker paged scans.** The paged scan asks for the next page as soon as one arrives, while it files the last one, instead of waiting for it to finish.
- **A lighter sniper.** While sniping pages, the Codex now passes over listings that can't be a deal (over the vendor price for Under vendor, or not far enough under the usual price for Flips) straight from your saved prices, so a page of hundreds of listings costs the game much less. The usual price behind tooltips, deals and the market is worked out faster everywhere too.
- **Lighter price sharing.** Shared prices that have gone stale leave the send queue before they're sorted, so a full scan no longer makes the queue sort thousands of items it can't send.
- Fixed: the quest guide kept saying "Fly to Farholde Keep" after you logged in or hearthed into the keep. A Fly step now counts as done anywhere in its destination town, not only next to the flight master.
- Fixed: portals, teleports and your hearthstone now count as travel. Crossing back to the Eastern Kingdoms on the Cozy Sleeping Bag chain is its own step, passed as soon as you're anywhere over there, whether you took the ship, the zeppelin, your hearthstone or a mage portal. A Fly or Hearth step to a capital city is done anywhere in that city, and a Hearth step anywhere in its town.
- Fixed: in the Riverglades, In Need of Relief is now offered only after the camp quests that lead to it, so the guide no longer sends you to an NPC who has nothing for you yet.
- Fixed: "Watch out here" no longer warns about friendly NPCs the guide sends you to, such as Farholde Keep's flight master.
- **/codex talents and other tabs.** `/codex talents`, `trainer`, `tips`, `journey`, `professions`, `stats`, `gold` and `settings` now open that tab (the talent card and level-up line already told you to type `/codex talents`, which did nothing). `/codex help` lists every command on short lines, and a mistyped command says so.
- **Get the step window back.** Settings > Map and arrow has **Reset step window position**, and `/codex reset` now puts the step window and the arrow back too. A new key binding shows or hides the step window (Esc > Options > Keybindings > AddOns).
- **Auction settings in one place.** Settings > Helpers and Esc > Options > AddOns > Auction Codex now have every auction house switch: the Codex tabs, price lines on tooltips, guide item searches, scan on open, the snipe pop-up and its chime (the last three were only on the Scan page).
- **Mount fund starts at Forever's price.** The Gold tab's goal now starts at 100g, what Forever asks for riding at 40 with your first mount (90g at Honored), instead of Classic's figure.
- More settings explain themselves when you hover them.
- Fixed: a few guide steps could count an item in your bags as missing, the same bug the profession guides had. Steps that ask you to collect or buy something, and the vendor's shopping card, now count it by its ID too.
- Fixed: the store's description of the auction house tabs and the commands list were out of date.
- **Clearer guide text.** Arrows in the guide's tips now read as "then" (a spell order such as "Frost Nova then Ice Lance") or "to" between numbers, instead of the controller's "Right".
- A Train step's title and its text now name the same level.
- The level-40 riding reminder says plainly when you have nothing saved yet, empty gear slots on the Loot tab say what clicking them does, and Max Level Prep's Molten Core attunement names who gives it and where.
- The snipe chime's button now says **Chime** or **Mute**, and the Gold tab's auction card lists every auction house tab.

## v0.37.3

- **A crafting shopping list at the auction house.** A new **Shopping** tab next to Deals lists every material your profession routes still need, to your current cap or all the way to 300, less what your bags, your bank and your other characters on the realm hold. Each row shows the cheapest price and what it comes to, with totals for the whole list, what you'll have left, and the vials, thread and dye a vendor sells you instead.
- **Add any recipe.** Type any recipe the game knows (all twelve professions) or any item: matching recipes show as you type, with their icon, profession, skill and what they make, and an empty box suggests recipes just above your skill. Pick how many, click one, and its materials join the list. Parts you can make yourself, like bolts of cloth or smelted bars, count as their raw materials unless you turn that off. Also `/codex shop add <name> [count]`, and `/codex shop` sums the list up in chat.
- **Shop to any skill, or to a budget.** Besides your cap and 300, pick **To a skill** (say 205) and the list and its cost stop there, or pick **On a budget** (type any amount, or 1g, 5g or 20g) and it shows how far that gets your skill at today's prices. You can type the skill too. **Steps** lists each step of the route with the materials it buys, what it costs and the running total; **Buy up to N** shows the whole list to the end of that step. Untick a material (say Empty Vials from the vendor) to skip it: it stays on the list for reference but leaves the totals and buying, here and in the Professions tab's shopping list, and **Put back** brings it back.
- **Buy it in a few clicks.** Each row's button finds the listings, then buys exactly what the list still needs (a stack asks you to confirm the total first). **Buy next** works down the list one click at a time, and **Pay up to** (10%, 25%, 50% over the cheapest listing right now, or any price) follows today's market, so a material that costs more this week still buys, while the margin keeps a big order from climbing into far dearer listings. A row that finds nothing under your limit says what the limit is ("Over 57c max"). The list updates as your skill rises and your bags fill.
- **A new look for the Professions tab.** It's now bound like the Journey and the Quests tab: your professions down a leather spine on the left with their skill, a header naming your rank, dark cards for your skill, training and the route, and the step to do now on a sheet of paper. Route rows carry their recipe icon and a tag (Now, Done, Viewing, Buy, Quest), the step shows its colour (orange, yellow, green), and Other guides opens a picker of cards.
- **Recipes to buy.** Each guide lists every recipe a trainer doesn't teach (plans, patterns, formulas, schematics, cookbook recipes and quest rewards): the skill it's for, who sells or gives it and where, whether you know it, have it in your bags or should buy it soon, and **Show the way** points the arrow at that vendor.
- **Remove a material from the Professions shopping list.** Each material has a **Remove** button for things you already have plenty of (Empty Vials, thread): it stays listed, marked removed, and leaves the costs. It's the same choice as unticking it in the auction house's Shopping tab, so it follows you there. The list is now one material per line, so long rows no longer run into each other.
- Selling snipes at a vendor now only sells items you bought as under-vendor deals. Flips and other buys are no longer sold, even when they sit under their vendor price. Soulbound items, quest items and items a quest in your log asks for are never sold. The auto-sell line also reminds you that holding Alt at the vendor keeps them.
- Fixed: the Shopping tab and the profession guides said you had none of a material that was in your bags ("need 10 Peacebloom, have 0"). They now count your bags and bank the way Forever expects.
- Fixed: **Show the way** no longer spills out of its button, and switching the shopping list between your cap and 300 keeps your place on the page instead of jumping to the top.
- Fixed: the auction house Shopping list asked you to buy materials again right after you bought them, because auction wins wait in your mailbox. What you buy now counts as soon as you buy it ("61 in the mail", and the button says In the mail) until it reaches your bags.
- Fixed: "LevelingCodex_Journey has been blocked from an action only available to the Blizzard UI" when closing a trainer or crafting window, mostly with a controller. The Journey no longer adds "Add to my journey" to the game's right-click menus (use Add my target on the Companions page, /codex add, or the key binding) and no longer touches the game's player tooltips beyond adding its lines.

## v0.37.0

- **Each module has its own name.** The parts of the Codex now go by their own names in the AddOns list, in chat and on their cards: Auction Codex, Journey Codex, Quest Codex, Talent Codex, Profession Codex, Loot Codex, Stats Codex, Endgame Codex and Helper Codex. The Leveling Codex is the shared window that holds them. Each also has its own entry in Esc > Options > AddOns with its own settings. Nothing to reinstall: folders and saved settings are unchanged.
- **A storybook Overview.** Today's entry is now told by your narrator (Chronicler, Fireside or Bard) instead of a list of numbers, and a new card, **The Tale So Far**, tells your whole journey in a few lines: where it began, how far you've come, who walked beside you, what keeps killing you and what folk call you. Chapter prose reads more smoothly, and a chapter with only a quest or two gets its own lines.
- **Dungeons in the Journey.** Boss kills say how long they took and whether anyone fell. A boss downed with most of the party on the floor, a blue or better found inside, someone leaving or joining mid-run, and a new best time all become moments. Each run's entry tells its story (falls, flawless bosses, best find), and Trophies has **Dungeon Records**: runs, best times, falls and best finds per dungeon.
- **Party moments.** A companion levelling up at your side, raising a fallen party member, taking up a stranger's invite, your first full party of five, and the end of a long group ("Parted ways with Ann after two hours...") are written in the Journey.
- **More campfire moments.** A camp right after a dungeon, a close call, a new level or a new land, a night camp, a fishing camp and a streak of camps on several days each get their own lines.
- **Fellow Adventurers stays tidy.** The list has views (Close, Recent, Noted, All) and pages of eight, so the people who matter aren't buried under everyone you grouped with for a minute.
- **Notes now do something.** Your note about a player shows on their tooltip with your bond and time together, the Codex says it in chat when they join your party, and "Remind me when I see them" also pops a card when you meet them. Settings > General > Journey pop-ups can turn the tooltip off.
- **Protection from spam between Codex players.** Each player can only send so much: someone who keeps sending toasts, sign requests or memories is ignored until you reload, and anyone can be blocked for good with "Ignore their journal" on their page. Whispered requests from strangers are dropped, other players' cards wait their turn (and at most ten an hour), and your own Sign, Toast, Thank and Share buttons show when you can use them again.
- **Dungeon steps stay out of your way.** Inside a dungeon the step window shows only the step and the boss tactics: no party list, steps ahead, tracked quests or quests nearby, just one line naming what comes next. Settings > Questing > Keep the step window short in dungeons turns it off.
- **Boss cards show the plan.** Each boss step now leads with how to fight it (kill order, positioning), then each mechanic and what to do about it.
- **Share boss tactics.** Post tactics sends the current boss's plan and mechanics to party chat, a short line each; Whisper a friend sends them to one player only, so the party isn't spammed (it fills in your target or the last name you used). Solo, they show only in your own chat. Also on the Quests tab's boss pages, and as `/codex tactics` or `/codex tactics Name`.
- Boss tactics checked again: Lord Roccor, Fineous Darkvire, Maleki the Pallid, Grimlok, the Ancient Stone Keeper, Odo the Blindwatcher, Kresh and Captain Greenskin now describe their real abilities.
- **Funny moments.** Every so often the Journey writes down something daft that happened on your quiet minutes: a staring contest with a sheep, the mystery stew at the inn, your mount refusing to hurry, your ghost trying to scare a squirrel. They fit what you're doing (swimming, riding, at the inn, in a city, the small hours, standing still, your class, the weather of the land), and your own /dance, /chicken, /flex, /sleep, /train or /cheer can make the book too. They're rare on purpose, and chapters and today's entry mention them.
- **More titles.** Every title on the Journey cover has more versions, and there are new ones to earn: the Night Owl, the Jester, the Survivor, the Camper, the Skyfarer, the Sociable and Rare-Hunter.
- **More (and funnier) deaths.** Your first death and every big round number (10, 25, 50, 100...) get their own lines, as do dying again minutes after the last time, losing to a critter, falling in the middle of town or in the water, and falls or drownings with no foe to blame.
- **No more yellow box.** The controller focus outline now only shows while you're actually using a controller (moving the mouse hides it), and it's a soft gold glow that fits the book instead of a hard yellow box.
- **The Tale So Far reads better.** A dungeon you have entered but not yet beaten a boss in gets its own sentence (no more "no boss yet who'll not be getting up"), the boss count matches your Stats, a character with kills but no quests yet is told so properly, and falls read "Down twice" rather than "Twice deaths".
- **Titles you choose to wear.** Trophies opens with **Titles**: every title you've earned, from what the journal sees in you (more unlock as a trait grows) and from deeds (Boss-Breaker, Keeper of Fools, Founder of Bands, Far-Flung and more). Click one to wear it on your cover and in other players' journals, or let the journal choose, or wear none. Earned titles stay yours, and a new one gets its own line in the book.
- **Band superlatives.** Each fellowship's page hands out awards: longest at your side, most likely to pick you up, chattiest, best trading partner, fastest climber, boss magnet and more, plus one "by popular vote" that is absolutely not rigged.
- **More funny moments.** Full bags, wandering off AFK, a new /played milestone and the time of year (winter, harvest night, sweethearts, the first of April) each get their own lines, and there are more ways to die embarrassingly.
- **More quest lines.** More ways to tell every kind of quest, more for overdue, rushed and late-night turn-ins and for giving up, and the Quest Log page has a note **scribbled in the margin** for the quest you're reading.
- **More fellowship stories.** Fellowships get milestones for what they do together (quests, bosses, runs, and yes, falls and wipes), more names and mottos, and their saga sometimes tells a running joke.
- **Community guide packs get their own home.** Guide packs from other addons now have their own **Packs** entry in the Quests tab. Each pack is one card with its author, how many of its guides you've done and the guide that fits your level; the pack you're following comes first. A pack's page shows the guides for your level first, then all its guides folded by group or level band, so a pack with 60 guides is no longer one long list. A pack that couldn't load shows there too, with what's wrong.
- **A tidier Quests tab.** Every page now opens the same way: a heading with its tag, and the way back always in the top right corner. Menu cards (Options, Quest log, level bands) are one size and show their counts, button rows share the width evenly, and the parchment card is kept for your current step. The Step tools page has a proper heading instead of a button over the page.
- **The Quests tab is bound like your Journey.** It sits on the Journey's leather now, with the rail tooled in gold like a book's spine. Cards are dark panels with a gold inner edge, and the current step is a sheet of the Journey's paper with its corners. Every page heading has the Journey's flourish, section titles have a gold diamond, and menu cards use the book's heading font. The external UI theme keeps its own look.
- **Clearer step lists and step tools.** Quest rows show their state as a coloured tag, sit in alternating shades with a gold arrow when you can open them, and keep every icon in the same small gold frame. Area step cards get a stripe in the step's colour, a status tag and a "Now" tag on your current step. Step tools are grouped into three cards: This step, Find your way and Help.
- **An easier-to-read quest log.** In progress lists ready quests first, then by level, each with its level in the game's difficulty colour, a ! or ? icon and a progress bar for its objectives ("3 / 8"); a bar under the heading shows how full your log is and turns orange when two slots or fewer are left. The Quests rail shows a count on Quest log (quests ready to hand in) and Party (members). Guide lists in Special and Packs get a progress bar under each guide's status, and empty lists (nothing to hand in, nothing missed, a tidy quest log) say so in a card instead of a line of grey text.
- **Other addons can add their own Codex tab.** Add-on tabs show in a new **Add-ons** group of the tab row, look like the rest of the window and follow your theme. A tab that breaks shows its own error card with Try again; the rest of the Codex keeps working. **`/codex tabs`** lists them and any problems.
- **Other addons can write into your Journey.** They can add moments to your story (with their own icons, in the Story filters and on the map), a page of their own in the book and a section on the Trophies page. See ADDON_API.md and the example addon on GitHub.
- **`/codex packs`** lists your installed guide packs and any problems, so you can tell a pack author exactly what to fix.
- **Guide pack API 2 for authors.** Guides can be limited to a class or race, have a top level, chain into the next guide (it starts by itself, even when it waits for your next level), group under headings, and use every Codex step kind: flights, flight paths, hearthstone, grinding, collecting and buying items, plus quest and level conditions on any step. Packs can hold up to 200 guides of 1,000 steps. Error messages now say exactly which guide, step and field is wrong. Version 2 guides use your Codex auto-accept, auto turn-in and auto-fly settings. Packs made for version 1 keep working as before. See GUIDE_PACK_API.md and the example pack on GitHub.
- New option: Scan on open (auction house Scan page, or Esc > Options > AddOns > Leveling Codex > Helpers) starts Scan all when you open the auction house, at most once every 15 minutes.
- Shorter tooltip lines: "Better to vendor: 50c vs 50c AH" with coin icons, and Shift's "Listed: 367, up to 75c".
- The Scan page's figure tiles no longer print their notes over the headings or the figures: a note shows beside the figure only where it fits, else in the tile's tooltip.
- Deals that turn out to be gone no longer sit in the Deals list until you click them: they show Gone for a few seconds, then leave by themselves (until their price changes).
- Selling sniped items at a vendor says one short line ("Sold 38 snipes for 5g 58s (+28s).") instead of a line per item. Want the per-item lines back? Turn on "A chat line per sniped item sold" in Settings > Helpers > VENDOR.
- Gear upgrade advice now knows every class can equip Miscellaneous weapons and fishing poles.

## v0.36.2

- The price tooltip's range gauge shows the lowest and highest price of the last days on either side again, on its own line under Auction so the tooltip stays narrow, with how old the price is in short form ("22m") to its right.

## v0.36.1

- **Better gear upgrade advice.** Upgrades are now scored with each Forever class and spec's own stat weights (with leveling adjustments and talent conversions such as Mental Dexterity), follow the talent tree you've spent points in, and name the build they scored for. Warriors no longer see Agility gear rated over Strength, and tanks value armor properly.
- **Estimated sales.** Listings that vanish between two of your price readings in a day are counted as likely sold (a cancelled or expired auction looks the same, so it's an estimate). Deals and Quick Sell rows show about how many sell a day, the Market chart adds "Sold a day", and the Market's new **Sales** view lists the top sellers by gold a day and the items whose sales moved most against earlier days.
- **Quick Sell is easier to read and use.** Each row shows the price each and "you get" (after the AH's cut and deposit), with the vendor comparison in its tooltip. The summary reads Sells for / You get / More than a vendor, Post next names the item on its own line, and status tags no longer get cut off. Hover an item for its own tooltip; click the price to check it again.
- Live price checks run only while Quick Sell is open and stop when you leave it. The sniper waits for them, then carries on by itself.
- Item tooltips show the vendor price ("Vendor:" with coin icons, like Sell Price) whenever the tooltip has no Sell Price line, so gear on the auction house tells you what it vendors for.
- Selling sniped items at a vendor now sells them one at a time and goes over any the game skipped, so none are left behind.
- Sniping is smoother, above all on the Market page: the movers, counts and ticker are worked out once and reused while the sniper runs, the page redraws at most every 1.5 s, and each page of results is filed over several frames.
- **The snipe pop-up follows your Deals filters.** Switch between Under vendor and Flips, or change Min profit, Flip %, Max pay, risky flips or your budget, and the pop-up updates right away. Deals you've already started buying stay on it.
- **A clearer snipe pop-up.** Step through live deals with Next. Each deal shows a VENDOR or FLIP tag (flips include SAFE, FAIR or RISKY), its profit per item and its return.
- **A smarter sniper.** On Watch, items that keep turning up nothing near a deal sit out a lap or two, so more searches go to items that do find deals. The session tooltip shows searches per minute and how many items are resting.
- **The sniper waits when you can't buy.** Once this visit's budget is spent, or your gold won't cover the cheapest deal, the sniper stops searching and says so on the Deals page. It starts again on its own when you can buy.
- **Plainer sniper wording.** The Deals page says what the sniper is doing in plain words, and the snipe pop-up shows how long ago it found the deal.
- **Sell sniped items for you (optional).** Turn on Settings > Helpers > Sell sniped items at vendors, and the items the Codex sniped to sell to a vendor are sold as soon as you open one. Hold Alt to keep them. It's off unless you turn it on.
- **The Sniped for vendor card stays put.** It no longer jumps from under the vendor window to above it after you sell something.
- **A smaller, easier price tooltip.** The Codex lines look like the game's own Sell Price line, so you can compare at a glance: right under Sell Price comes one "Auction:" line in gold, silver and copper coin icons (for the whole stack over a bag stack, with the price each), with the last days' range as a small gauge marking today's price and how old the price is, then one line of advice with the numbers ("Better to vendor: 62c vs 59c on the AH after its cut"). With Shift: how many are listed and the dearest.
- **Auction house tabs polish.** No more "+0c / -0c" on empty records (they say "nothing yet"), the header and Scan page say "from searches" instead of "Live DB", long lines on the Scan page fit, the deal count no longer squeezes into a sliver when the filters are open (the list heading counts deals too), Quick Sell's OLD tag is now RECHECK, and the sort choice reads Return % instead of ROI %.
- **Clearer wording across the auction tools.** Price advice says plainly what to do, with the numbers it compares ("Better to vendor: 62c vs 59c on the AH after its cut", "AH price 20% above usual: a good time to sell"), Quick Sell's tags and buttons say Sell to vendor, deal buttons say "Getting price..." and "No profit left", the Deals columns read Item, Price vs worth, Profit and Buy, and chat lines and tooltips drop jargon.
- **A tidier Sniped for vendor list.** Each item fits on one line with what you paid. The most valuable items come first, and anything that doesn't fit is summed on the last line.
- **A roomier Deals page.** The filters fold into one summary line (Min, Max pay, Budget, what you've spent this visit), leaving room for more deals. Click Filters or the summary to change them, and the Codex remembers which way you left them.
- **Catch up on prices when you log in.** If your last scan is over an hour old, the Codex asks other Codex users on the realm once. One player with a scan under 30 minutes old sends back up to 900 of their most valuable prices, so tooltips and deals work before you scan. Shared prices are checked the same way as always, and you can turn sharing off on the Scan page.
- **See where prices come from.** The Scan page counts items whose newest price came from another Codex user, and deals priced from shared data say so.
- **No more "blocked" error when you close a game window with a controller.** Pressing B (or Escape) at a vendor or quest giver could show "LevelingCodex has been blocked from an action only available to the Blizzard UI". The Codex windows now close on Escape their own way and leave the game's close alone.

## v0.36.0

- **Choose how much room the Codex takes.** Pick Compact, Standard, or Wide in Settings > General. Tabs share the selected width and sit in one evenly spaced footer. Choose Fit page to shrink shorter views, or choose a shared height. General settings uses two columns, and Loot and the quest overview use extra room for equipment and upcoming steps.
- **Controller focus stays inside the window.** The outline follows its control and clips at the scroll pane when a card moves behind the footer.
- **Find the window locks in General settings.** Lock the Codex window, quest step window, and arrow independently.
- **Scroll through Special guides.** Quests > Routes > Special shows guides and steps in lists with action icons, colors, and quest statuses. Select a step to preview it. While following a Special guide, open Show guide steps in the quest window to review any step and return to the active one.
- **Save named talent presets.** Save custom builds per character and load them from Talents > Custom when you switch specs.
- **Set a profession skill target.** See the materials and route budget for the skill you want to reach.

## v0.35.1

- **More room for Max Level Prep.** The overview shows guide summaries and progress bars. Checklists put milestones beside the selected step, and the window reflows on narrower screens to keep the text readable.
- **Plan your next dungeon.** Review pickups, objectives and turn-ins for Blackrock Depths, Blackmaw Hold and the Shaper's Terrace. Hide completed activities and return to the last checklist you opened in the session.
- **Your prep milestones in Journey.** The Endgame view collects attunements, dungeon keys, class set milestones and endgame boss victories.
- **Clearer dungeon encounters and controller navigation.** Boss steps put fight tactics up front, and the Codex handles its controller navigation without handing its controls to Blizzard's navigation manager.

## v0.35.0

- **Enable only the features you want.** Restart WoW after updating, then open its AddOns list. Keep Leveling Codex: Core checked and choose which of the nine feature modules to load. If you use another questing addon, uncheck Quest Guide to keep the rest of Codex available.
- **New Max Level Prep tab.** Plan Onyxia attunement, dungeon keys, Argent Dawn reputation, Mount Hyjal and more. Track all eight pieces of your class dungeon set and hover each item for its tooltip and drop sources.
- **Live Prep routes.** With Quest Guide enabled, use Settings > Questing > Quest guidance > Prep only to pause the leveling route. Load a Prep route from its checklist and follow it as quests update.
- **Public Guide Pack API.** Other addon authors can add optional routes and Prep checklists. See the [Guide Pack API documentation](https://github.com/mikertm/LevelingCodex/blob/v0.35.0/GUIDE_PACK_API.md).
- **Accurate guide progress.** Switching to a different quest guide no longer marks chapters you bypassed as complete.

## v0.34.14

- **New Horde Hall of Thanes checklist.** Find the portal below Old Ironforge and pick up An Ancient Grudge inside before fighting Faldrim Anvilmar.
- **Dungeon quest routes are clearer.** The Drowned City guide points to all four tablets and explains which pearls open the west barrier. The Alliance Wetlands checklist walks through the prerequisite for Highland Hides. City of Dalaran explains how to prepare the tome that summons Lyn the Ignored.
- **More boss and rare guides.** Added Pyromancer Braxton, Kroog, and four Blackmaw Hold rares. Updated fight advice for Deathless Marrow, Min'loth, Blazeroar, Unbound Spirit, Snowtalon, and Nanaya.

## v0.34.13

- **Clearer quest directions.** Raleigh the Devout is upstairs inside the Southshore inn. Mazen Mac'Nadir is in the library by Stormwind's Mage Quarter canal, with Acolyte Dellis upstairs. Corrected more NPC landmarks in Theramore, Booty Bay, Everlook, Gadgetzan, and Ratchet.
- **Horde leveling fixes.** Pick up Troll Charm on the first Zoram'gar visit and collect the charms during the later Thistlefur Hold loop. Durotar now covers the naga follow-ups, and Ruins of Lordaeron preparation includes both Rear Guard Patrol quests that unlock The Wrath of Rath'mael.
- **More quest pickups.** Both Razorfen Kraul checklists include the level-30 Shaman quest Elemental Aid. Westfall's Stormwind stop offers Fishin' Time when you carry the supplies, and Lakeshire points out the earlier Blackrock pickups if you've reached level 18.

## v0.34.12

- **Journey trails are off on the world map by default.** Journey still records your travel and shows it on its own maps. To show the overlay again, turn on **Show my trail on the world map** on the Journey Map page.

- **Mount Hyjal leveling for both factions.** Open the level 57–60 alternate for the Darkwhisper Gorge approach, both flight paths, the Foothills and Elderwild quests, and the Summit postal chain.
- **Four new dungeon checklists.** Horde can follow the Drowned City lead-in from Kin'weelay. Both factions get Alcaz Prison, Blackmaw Hold, and the Shaper's Terrace, with quest pickups, encounter tips, and hand-ins.
- **Quest chains filled in.** Both factions can follow Friz's shipment from Powderfuse Port to Tanaris and back. Horde can follow the Gelkis through the Valley of Bones, unlock Portals of the Legion with Hand of Iruxos, and start the Un'Goro pylon loop with Crystals of Power.
- **More late-level quest support.** Added faction quest stops in Azshara and a collection step for True Believers in Silithus. The Morrow Stone step now explains how to get the Sparkling Stone from the monolith.

## v0.34.11

- **Fixed Deliver the Second Shipment.** The Alliance Swamp of Sorrows guide now sends you to Watcher Biggs for the second shipment after you turn in Driftwood. The Farholde Keep guide handles the delivery to Demar Brant.
- **Riverglades routes updated for both factions.** The Alliance route offers the chapel quests after Saving Sunnyglade and points to Komuk outdoors for Drop the Hammer. The Horde route covers both Meadowsbrook quests in one visit and puts Step One: Rock after Clugfist's challenges.
- **Clearer travel and objectives.** Powderfuse Port directions use roads and the Steamwheedle barge. Updated the marsh gas count, the Windstead powder keg and mushroom waypoints, and Friz's quest prerequisites.
- **Krol'dok Stronghold preparation fixed.** Both faction guides show the outdoor quest chains that unlock the dungeon pickups and point to Tunk's forge for the key moulding. Alliance players can also pick up Vengeance of the Highborne in Dalaran.
- **Fixed more mid-level route steps.** Updated Swamp of Sorrows escorts and pickups, split Faldir's Cove salvage into four wreck waypoints, corrected the Mirefin Head count to 12, and placed Ghost-o-plasm Round Up in the Valley of Bones on the Shen'dralas map.

## v0.34.10
- **Fixed: party steps never showed.** Party members using the Codex always read "no step shared". Their steps, goals and quest lists now arrive, Ask to share reaches them, and your own call to the party no longer comes back to you.
- **Fixed: "the game blocked the Codex" when sharing a quest.** The game only lets you share a quest with a click, so a guide quest you accept in a party, or one a party member asks you for, now shows a card: click it to share.
- **Fixed: Journey toasts said "No answer from ... journal"** for a party member who has the Codex. Toasts, thanks, signatures, memories and fellowship toasts now reach them and get their answer.
- Bug fixes for price sharing.

## v0.34.9
- **Bug fixes and polish for price sharing:** a clearer readout under Settings > Helpers > PRICE SHARING.

## v0.34.8
- **Fixed: a boat you don't need.** In Ironforge with the Booty Bay flight path, the Stranglethorn chapter still said to take the boat from Ratchet. When you're already on the continent a boat sails to, away from its dock, the guide now passes the boat and goes on to the next step there, and the arrow finds the way by flight path or road. The same goes for the flight path and other travel steps over there that only lead to work on your side of the sea. At the dock the boat stays the step.
- **Professions: the guide tells you where to go, for your faction, with the spot.** Reported at First Aid 150/150, where the card only said "First Aid trainer (skill 150)".
    - **At your cap the crafting window card says what unlocks the next rank:** "At your cap: unlock Expert to go past 150. Buy and read Expert First Aid - Under Wraps from Deneb Walker in Arathi Highlands (27.0, 58.8)". It adds where to learn the next recipe ("Also learn Silk Bandage: Learn from Nissa Firestone in Ironforge") and the character level a rank needs.
    - **A recipe you haven't learned names the NPC for your faction and where they stand:** the vendor for a bought recipe ("Buy Manual: Heavy Silk Bandage from Balai Lok'Wein in Dustwallow Marsh (36.5, 30.4)"), the quest giver for a quest plan, or the closest trainer that teaches it. A recipe or book already in your bags says to use it.
    - **The arrow can lead there:** `/codex way` (the chat says so when a card names a place) or **Show the way** on the Professions tab's training card and step. The arrow leads to that NPC, flights included, until you talk to them; `/codex way` again leads back to your step.
    - **At the vendor, the shopping card offers the book or recipe** you need (Expert First Aid - Under Wraps, the Expert Cookbook, The Bass and You, the step's recipe), with its price.
    - **The level-up and skill-up banners, the Professions tab and the profession trainer card** name your faction's trainer or vendor with its spot too.
    - **Fixed:** Horde players can buy Recipe: Roast Raptor from Nerrist in Grom'gol as well as Keena in Hammerfall.
- **Price sharing is less strict.** A sharer was ignored for a whole session after 20 odd prices out of 208, even though no one said those prices were wrong.
    - **An odd price no longer counts against the player who sent it.** It is still held back until a second player agrees with it, but a real oddball listing (someone posting at 999g) doesn't get the sender ignored.
    - **A player is ignored only when other players keep contradicting them:** five prices that another player's price disagreed with, and at least a quarter of everything they sent (was a tenth).
    - **The odd band is wider:** a price counts as odd under a fifth or over five times the usual price (was a quarter and four times).

## v0.34.7
- **The Codex's settings are in the game's Options too.** Esc > Options > AddOns > **Leveling Codex** now lists every setting, on the same pages as the Codex's Settings tab: Leveling Codex (general), Questing, Map and arrow, Group and Helpers.
    - **Both places stay in step:** they change the same settings, so a box you tick in one shows ticked in the other.
    - **Settings > General > GAME OPTIONS** has a button that opens the game's Options at the page you're on, and `/codex options` does the same from chat.
- **Missing flight paths: the guide shows the way.** A Fly step whose flight path you don't have no longer asks you to pick a flight you can't take.
    - **The step says what to do instead:** "You don't have the Sentinel Hill flight path yet. Fly to Stormwind, the closest flight path you have, then ride south-west to Sentinel Hill and talk to Thor to learn it", or to ride straight there when no flight helps.
    - **The arrow follows it:** "Fly to Stormwind from Ironforge, then ride to Sentinel Hill", or "Ride to Sentinel Hill: learn the flight path".
    - **The step waits at the flight master** until you have learned the flight path, instead of passing as soon as you walk by.
    - **The flight map marks the flight to take instead** ("fly to Stormwind, then ride to Sentinel Hill"), and travel automation takes it.
    - **A missing connecting flight path is named:** "No flight you have reaches Rut'theran Village yet: the way there goes through Auberdine, a flight path you don't have."
    - **The flight path of the zone you're questing in** is now worth a longer way round: the arrow leads you to it when it is within 1,000 yards and at most 500 yards out of the way (was 500 and 250).
- **Price sharing: clearer, and kinder to your own characters.**
    - **Your other characters on the realm are trusted:** their prices are never held back as odd, and they are never ignored. Every character that logs in with the Codex is remembered for this.
    - **A busy sender isn't ignored for a few odd prices:** a player is now ignored only when held prices are a tenth or more of what they sent. Before, five odd prices out of hundreds were enough.
    - **Settings > Helpers > PRICE SHARING says what happened to what you heard:** how many prices came in, how many were filed, how many were older than your own, and how many are waiting for a second player. It also lists who shared with you ("Silfer Strife (your character): 224 filed of 672") and how many prices your own scans have since replaced. That is why it could say "No price in your database comes from other players" after 224 updates: your own scans always win.
    - **Fixed:** "1 players ignored" now reads "1 player is ignored for this session". A sender sending every 2 seconds could also go over the per-minute limit and lose messages without a word.
- **Price sharing: receiving prices is smoother and more accurate.**
    - **No hitches on a busy realm:** shared prices are filed a few hundred a second, and they wait while your own scan runs. Before, many players sending at once could file thousands of prices in a single frame.
    - **Shared prices keep their real time.** A price read 5 minutes ago is filed as 5 minutes old, on the Market charts too. Before, the chart point was placed at the time it arrived.
    - **Items you only know from other players now get their names,** so they show by name in the Market, Deals and look-ups.
    - **Fixed: an odd price that a second player confirmed never joined the price history.** Now both players count towards it.
    - **Fixed: the Codex pages didn't redraw for prices that arrived shortly after an earlier batch.**
- **Fixed: the guide no longer waits at hand-ins for items it never sent you to get.** Favor for Krazek stopped the Stranglethorn route on a turn-in for four Lesser Bloodstone Ore that no step asked for.
    - **"Bring me these" quests the route doesn't gather for** are offered only while your bags already hold the items.
    - **Hand-ins for drops the route can't promise** wait until your quest log says the quest is ready, and their follow-ups wait with them.
    - **About 35 such steps across both factions are fixed**, with collect and buy steps added where the route can get the items, and a missing Horde objective added.
- **Fixed: Quick Sell showing all your bags.** Items any step of the guide named anywhere, like Silk Cloth, never showed in Quick Sell. Now every tradeable item does. What your next steps or your profession still need is kept back: "KEEP 12" means Quick Sell posts only the rest, and an item you need all of shows as NEEDED, after the others, and asks before posting.

## v0.34.6
- **The quest guide carries on from your last step.** It now remembers, per character, the step you were on (and a dungeon, class or special guide you had open) and picks up there after a login, a /reload or an update, instead of working your place out again from the quest log. That could jump to a later quest of the zone at login, past pickups you hadn't done yet.
    - **Logging in mid-chapter without a saved step** (the first login on this version) no longer jumps past the chapter's earlier steps to an active quest further on.
    - **Find my place:** Quests > Step > Find my place, or `/codex resync`, works your step out again from your quest log and where you stand, if the guide ever doesn't match your quests.

## v0.34.5
- **Journey: camping, fixed and told properly.** The old check looked for any buff named like a campfire, so it could write a camp when you only passed a fire and miss the time you really sat down.
    - **A camp is a camp now:** the moment is written when you get **Camp Benefits** from sitting at a campfire, and it says what the camp gave you ("the lodestone lent you melee attack power up by 49"; several objects are listed together).
    - **The Cozy Sleeping Bag:** Unroll Bag and **Well-Rested** join the same moment ("...then crawled into the sleeping bag for a nap"), and stacking it to three reads as the deepest sleep. The bag on its own, away from a fire, is a nap of its own.
    - **One moment per camp:** what happens at the same fire within 20 minutes rewrites that moment instead of adding another, and buffs already on you when you log in are not a new camp.
    - **Many more ways to tell it:** the time of night (dawn, day, dusk, the small hours), who sat with you, a crowded fire or one all to yourself, a camp you set out yourself, your first camp and every milestone after (10th, 25th, 50th...), the old spot you keep going back to, a fire after a fall, a fire at the end of a long session, and a line for every camp object, from the lodestone's hum to the enchanted lute playing itself.
    - **Chapters tell your camps:** the camp objects you sat among, the sleeping bag, a chapter of many fires and the company you kept.
    - **Around the campfire (Trophies):** how many fires you sat at and lit yourself, nights in the sleeping bag, your deepest sleep, your favourite camp spots and the comforts you sat by most, then every camp told in BY THE FIRE.
    - **A Camps layer on the map:** every campfire and nap is its own pin now, with a switch of its own on the Map page.
    - **New comforts are noticed:** a camp object you have never had before gets its own line ("your first mana well").
    - **The land's weather:** camps in snowy, desert, swampy and gloomy lands get lines of their own (thawing your fingers in Dun Morogh, drying your boots in the Wetlands, keeping the dark of Duskwood at bay).
    - **More on the Trophies page:** each camp comfort shows the icon of the profession that makes it, and SHARED THE FIRE WITH lists the friends you camped with most.
    - **Naps look like naps:** a night in the sleeping bag away from a fire shows a sleep icon on the map and in the story.
    - **/codex camp:** says how long your Camp Benefits and Well-Rested have left, which comforts you have, and your camping so far.
    - **Before it fades:** a chat line about five minutes before Well-Rested (with its stacks) or Camp Benefits runs out, so you can rest again. Settings > General > Journey pop-ups turns it off.

## v0.34.4
- **Price tooltips, shorter and easier to read.** Four lines instead of seven:
    - **Lowest now**, then **Usual (N days)** with the last days' range beside it ("2s  (75c - 3s)").
    - **One verdict line** says how far today's price is from usual, with an up or down arrow: "Now 41% above usual: a good time to sell", "Now right at its usual price". The separate Trend line said the same thing and is gone, as are the little bars.
    - **Shift** adds a single line: how many are listed and the dearest listing.
- **Deals: tidier sniper tooltips.** Hovering THIS SESSION or the won/lost tiles now shows short label and value rows (Running, Searches, Deals found, Bought, Est. profit, Per hour, Best buy) with gains in green and losses in red, instead of a wall of text. The THIS SESSION tile shows just the estimated profit, so it no longer gets cut off; the per-hour figure is in its tooltip.
- **Fixed: Quick Sell scrolling.** The mouse wheel scrolls the list under the cursor: your bag items on the left, YOUR AUCTIONS on the right. With listings on the right, the wheel used to scroll only that list. Deals scrolls the same way.
- **Fixed: Desolace stays put in the Valley of Bones.** The game calls the south of the Valley of Bones Shen'dralas, so walking or logging in there switched the guide to the Shen'dralas route. The guide now stays on Desolace while you stand in it and it has work left.
- **Stranglethorn 35-38, both factions, walked again.**
    - **Booty Bay in one pass.** Alliance: off the boat at the docks, then the inn from the bottom floor up, Drizzlik next door, and the flight path last, right before you fly. The old order sent you up to the flight master first and back down to the docks. Horde: the same pass from the tunnel, with the flight path and Scooty at the end. Both returns to Booty Bay walk the inn top to bottom and end by the docks.
    - **Alliance second loop** goes Mistvale, Lake Nazferiti, the Lashtail Raptors, the Haunted Isle and Sin'Dall on the way back to Nesingwary, about 300 yd less riding.
    - **Fixed hunting spots.** The Lashtail Raptors live north of Grom'gol, not on the west coast; the Panthers, Elder Tigers, Stranglethorn Raptors and Shadowmaw Panthers now point at their real packs. The shards come from Crystal Spine Basilisks, not Stone Maw ones.
    - **No more "Watch out: Gringer".** The other faction's flight master in a neutral town isn't a danger warning any more.

## v0.34.3
- **Party play: the guide in a group, polished.**
    - **Steps counted across zones.** A party member in the next zone of your route (or the one before) shows as "12 ahead in Duskwood" instead of just the zone's name, and the catch-up note names them when they fall 3 or more steps behind. Dungeons, class and special guides still show by name.
    - **Who you're waiting for.** On a shared step, once your quest is ready the step window says "Waiting on Bo: Kobold Vermin slain: 3/10." When every one of you is ready, the heading reads "Party - all ready to turn in".
    - **Missing quests.** A member on your step who doesn't have its quest is named ("Bo doesn't have A Threat Within yet"), so you can share it from Quests > Party.
    - **Show their step.** A member's page in Quests > Party has Show <name>'s step: your step window shows what they are on, and your own place in the route stays put.
    - **Call the party to my step.** A button on the Party board sends your step to everyone with the Codex. They get a card, and a click shows that step in their step window.
    - **Party leader and tally.** The board marks the leader and says how many of you are on your step ("2 of 3 on your step").
    - **Elite quests in a party.** The Elite quest ahead step says when you're grouped, the best time to take one.
    - **Fixed: names with accents.** A name like Zoë lost its letters, Ask to share never reached a player with one, and that player's own messages could count them as a party member. Names now keep their letters and match.
    - **Share lists** leave out quests the game won't let you share.
- **Journey: more ways to reach another Codex player.** On a companion's page, next to Ask to sign and Raise a toast:
    - **Thank them.** The Codex picks the reason from what just happened (the resurrection, trying to save you, the run, the trade, or simply the company). It lands in both journals, and they get a "Thank you" card.
    - **Share a memory.** Sends them your journal's telling of the best moment you shared (a boss, a run, a close call...). It's a page in their book under THEIR MEMORIES OF YOU, and each moment is sent only once.
    - Their page counts what has passed between your journals: toasts, thanks and memories, both ways.
- **Journey: toast the whole fellowship.** On the Fellowships page, **Toast the band** raises a toast to every member in your party, written in each of your journals under the name each of you gave the band.
- **Journey: fellowship names travel.** Renaming a fellowship offers the name to the members in your party. They get a card, and **Use that name** takes it.
- **Journey: a much wider storybook.** Every chapter now notices far more, in all three narrators (Chronicler, Fireside, Bard):
    - **The weather and feel of the land**: snow in Dun Morogh, heat in Tanaris, fog in the Wetlands, ash in the Burning Steppes, blight in the Plaguelands, city streets, and more.
    - **Milestone levels** (1, 10, 20, 30, 40, 50, 59, 60 and every fifth level) open their chapters in their own words.
    - **How a level ended**: the hour and place of the next level (dawn, midday, dusk or night), or the quest whose turn-in brought it.
    - **Returns and breaks**: coming back after days away, a long pause inside a chapter, sittings and marathon sessions.
    - **Streaks and comebacks**: several chapters in a row without a fall (or with one), a strong chapter after a hard one, a close call with no death.
    - **Old foes**: a killer who got you in an earlier chapter, and paying one back.
    - **Firsts of the whole journal**: first dungeon, boss, battleground, honorable kill, death, resurrection, trade, duel and craft.
    - **Dungeons by name**, repeat runs of the same one, and a boss that wiped the party before it fell.
    - **Battlegrounds won and lost**, a duel and who it was with, trades, greetings, joining a guild, thanks, toasts, signatures and fellowships.
    - **Professions and gold**: a skill reached, a new rank, a busy day at the bench, purse milestones, auction sales and unsold lots.
    - **What the quests were**: a chapter of hunts, of gathering, of errands, or with an escort.
    - **The calendar**: evenings, afternoons, weekends, nights at the inn.
    - Hundreds more ways to say what it already noticed, and joining words so a chapter reads as a story, not a list.
    - **Neighbouring chapters never repeat a sentence**: each line turns with the level, and chapters run from five to seven sentences. Level-up lines turn the same way.
- **Journey: the storybook, polished.** A read-through of hundreds of chapters in all three narrators:
    - **No more pools stuck on one line.** A seven-line pool (the Bard's tally of quests and foes, among others) used to give every chapter the same sentence; every pool now turns through all its lines.
    - **Breaks and times read as spoken**: "six days", "over a week", "an hour and a half", not "147 h 0 min".
    - **Nothing said twice**: a weather opening no longer repeats the land in the next sentence; a dungeon's name replaces "you went into a dungeon"; a streak of clean chapters replaces "no deaths"; a first resurrection, dungeon or duel replaces the everyday line; a rare you paid back isn't told twice; a quest done twice is named once.
    - **Old foes**: a killer who got you before is told once, as a death and a grudge together; one that killed you and fell to you in the same chapter is a feud, not a settled score.
    - **Grammar**: one battleground win, one loss and one duel read in the singular; lists of dungeons, quests and killers agree with their verbs; joining words ("Later,", "Then") only come before things that happened, never before a tally or the clock, and never lower-case a name such as The Deadmines.
    - "Every fifth level" openers start at 15, and a few lines read better (the marshes of the Wetlands, a chapter that "cost no lives" instead of "cost nothing" while gold was spent).
- **Journey: quest moments with far more variety.** Your quest log's story no longer leans on "Kept a promise to..." and "Let X go":
    - **Every kind of quest has two to three times the ways to be told**: bounties, single foes, hunts, loot and trophies, gathering, cooking, finds, shopping, escorts, scouting, deliveries, deeds and errands.
    - **New kinds read from the title** when a quest has no objectives: a search ("Search for Tyranis" goes looking for Tyranis), a report ("Report to Captain Grayson" reports to him), and legends, tales and secrets.
    - **What was going on around the quest**: one that sat in your log for days, one carried from another land, one well above your level (fights only), one you'd long outgrown, one done in minutes, with your party, in the small hours, inside a dungeon, the first or middle part of a chain, your first deed in a new land, and your 10th, 25th, 50th... in one land. Chain ends and elite quests have more lines too.
    - **Giving a quest up** now says what you walked away from (the foes, the outlaw, the goods, the letter, the search), that you'd outgrown it, that it sat in your log for days, or that you'd carried it from another land.
- **Journey: falls, level-ups and people, told around what was going on.**
    - **Falls**: to something far below your level ("Yes, that one. Let's not talk about it"), to an elite, moments after a level-up, the third fall of a bad day, deep in a dungeon, in front of your party, or long past midnight.
    - **Level-ups**: mid-dungeon, with your party around you, in a city's streets, in your first hour in a new land, hot on the heels of the last level, carried by rest, or by candlelight. Milestone levels keep their own lines.
    - **Companions**: over twice as many ways to meet someone, and a day with several new faces no longer opens each one the same way.
    - **Milestones** (quests, foes, miles walked, falls) each have their own set of lines instead of one.
    - **Emotes aimed at you** read as moments in the past tense, by what they did ("Ann hugged you in Desolace, and the day got better", "Gus laughed at you in Desolace. Charming"). Emotes an older build wrote as the raw chat line are rewritten the next time you log in.
- **Journey: quest objectives read right.** "Kodos Tamed" is a count of kodos tamed, not a foe called "Kodos Tameds", and a reputation objective ("Friendly / Friendly Gelkis Clan Centaur") reads as winning the centaurs' trust instead of the raw text.
- **Journey: more varied moments.** Deaths, dungeon entries, bosses, flight paths, companions, wipes, dungeon runs, battlegrounds, duels, resurrections, trades, guilds, honorable kills, campfires, abandoned quests, auction sales, mailbox gold, mounts, inns and hearthstones all have more ways to be written.
- **Journey: the Fellowships page, built out.**
    - **Disband** a fellowship (click twice). It leaves your journal (its name, banner, milestones and record) and won't form again with the same company. The moments you shared stay in the story. **Let them form again** under the list undoes that, starting from nothing.
    - **Milestones:** a fellowship marks 1, 5, 10, 25, 50, 100 and 250 hours together, and 3, 7, 14, 30 and 60 days, each once, as a moment and a card.
    - **Firsts together:** the first boss, dungeon, full run, level, rare, elite, wipe, fall, toast and campfire you shared, with the day and level.
    - **Write a motto** of your own for under the banner (or let the book keep choosing one).
    - **Pin to top** keeps a fellowship first in the list.
    - The page says when you were last together, or that you're together right now.
- **Journey: fellowship names, far more of them.** A new fellowship now gets its name from hundreds of combinations. Some are grand ("The Westfall Wardens", "Knights of the Shared Flask"), some come from who rides in it ("The Hammer and Spark", "Too Many Mages", "The No Healer Club") or what it has been through ("The Corpse Run Club", "The Wipe Society", "The Bossbreakers"), and plenty are just silly ("Murloc Appreciation Society", "Who Pulled That?", "Partners in Grime"). **New name** on its page rolls another until one fits, and tells the band. Mottos got the same treatment, funny ones included. Fellowships you already have keep their names.
- **Price sharing, checked end to end.** An audit of the realm price channel:
    - **It joins in every case.** A character whose class loaded late used to miss the join until the next loading screen. A join the game refuses (ten channels already, a password someone set) is tried again every minute, five times, and Settings > Helpers says when it gave up (your guild still carries prices then).
    - **Only real prices get in.** Price messages count only from the price channel or your guild, never a whisper or party message. An item ID the game has no item for is never saved. A new item's price far off your own reading from the last three days now waits for a second player, like items with a price history already did.
    - **A player with your name on a connected realm** is no longer taken for your own echo.
    - **Chat stays clean.** Lines typed into the price channel and its owner and password notices stay out of your chat windows, on newer clients too.

## v0.34.2
- **Journey: signing journals and raising toasts, reworked.** Clicking the "asks for a line" card now opens the signing box with a line ready to send, so there's no more empty journal page. Every request is confirmed:
    - When you ask someone to sign, you hear whether their journal got the request. If it didn't, you hear why (they need the Leveling Codex with journal sharing on, and to be in your party or targeted). Their page shows "Asking..." until they answer, then "has your request".
    - A request waiting on you shows on their page in gold, with a **Write your line** button. It stays open for 30 minutes.
    - Signatures and toasts now go into both journals. The signer keeps the line they wrote (their page shows "You wrote in theirs..."), and the toast you raise is a moment in yours too.
    - When a line or a toast arrives, the sender gets a card saying so ("Your line arrived", "Toast received"). If no answer comes, they hear that too.
    - Click a toast's card to raise one back.
- **Journey: award cards fit their text.** On the Fellowships page, an award whose description runs to two lines now gets a taller box instead of spilling into the one below.
- **Loot: a score for (nearly) every piece of gear.** Most gear used to say "Score unavailable". Now it gets a rating, and the tooltip says what the rating leaves out.
    - Crit, hit, dodge, parry, block, spell penetration and Forever's "healing and damage done by up to" lines now count as stats. About 1,400 items had been left unscored because of them.
    - Gear with a Use effect, a Chance on hit effect, a set bonus, an enchant or an unknown random bonus is scored on its stats as an estimate ("about +6.2%"). A short second line says what it replaces and what the score skips ("vs Linked Chain Vest - skips use effect").
    - Gear above your level is rated for the level you can wear it: "At level 35: +8.2% gear score (upgrade)". The Loot tab sorts those results by that rating too.
    - A weapon you haven't trained says "Train Two-Handed Swords at a weapon master first" instead of "Cannot equip". One your class can never use says so ("Your class can't use Wands"). Plate and mail wait for level 40, as in the game.
    - A one-hander is rated against the two-hander it would replace. Gear with nothing your build uses says so instead of showing no score.
    - The percentage is the change to your whole equipped set's score, so a new shield over a weak one reads "+3%", not "+250%".
    - Hovering gear you're wearing shows where it stands ("Equipped | Rank #6 | 12% of your gear score") instead of comparing it with itself.
    - Tanks now value parry and block chance, and healers value spell crit.
    - Wands count their damage for casters (half as much for healers), so a 20 DPS wand beats an 11 DPS one with the same stats.
    - Librams, idols and totems say which class uses them ("Your class can't use librams").
    - Healers count the older "damage and healing done by magical spells" lines as healing too.
    - Gear that scores nothing says why: "Only its use effect: not scored", "Resistances only: not part of the score", "No stats listed: read the tooltip", or that its random bonus sets its stats.
    - Resistances on gear are read and shown in the Loot tab's stat comparison (they aren't part of the score).
    - Replacing an enchanted item says so: "You'd lose the enchant on Ironforge Breastplate".

## v0.34.1
- **Auction house: shared prices across the realm.** The Codex now shares the prices you see with other Codex users on your realm, and theirs keep your tooltips, deals and market view fresh without a scan of your own.
    - Your scans, searches and the sniper send their newest lowest prices over a hidden chat channel, the most valuable items first, about one message every 2 seconds, so it never lags the game.
    - Prices from others are marked **(shared)** in the tooltip. Your own scans always win over them.
    - A price far from an item's usual one waits until a second player reports about the same. Shared prices only count toward the usual price once two players agree, and a player whose prices keep being held back is ignored.
    - Nothing is ever bought on a shared price alone: the sniper and Deals still check the live listing first.
    - Turn it off on the Scan tab under SETTINGS (**Share prices**). The line under it counts what you sent and received this session.
    - Your own messages coming back over the channel no longer count as another player's prices.
    - Every item gets its turn: half of each batch is the most valuable items, the other half the ones that have waited longest, so a long sniper run or a big scan never keeps cheap items back for good.
- **Trade records are per character.** Wins, losses, net profit, holdings and what you paid now belong to the character that made the trades, so an alt no longer shows your main's record. Hidden items and nudged prices stay shared by the realm.
    - The record from before this update isn't tied to a character yet: on the character that made those trades, open **Market > Your trades** and click **Claim for <name>** twice.
    - The Deals scoreboard's tiles are shorter (gold rounded to its two largest coins), so they no longer cut off.
- **See price sharing anywhere.** Settings > Helpers > PRICE SHARING has the switch and what it did this session: prices sent, updates received and from how many players, when the last one came in and from whom, and how many prices in your database now come from other players.
- **Deals and the sniper start on Under vendor.** The **All deals** choice is gone: it showed flips by default, and a flip only pays when it sells again. Pick **Flips** to see and snipe them.
- **Scan tab fits the auction house again.** SETTINGS ran under the auction house's tabs: the switches now sit two to a row, **Scan all uses** moved into the FULL SCAN card, and the instant scan's hitch warning is its button's tooltip.

## v0.34.0
- **Journey: Companions grows into the social side of your story.**
    - **People you pass are pencilled in.** Friendly players you see nearby (their nameplate, your target or your mouse) go into SEEN ON THE ROAD with where and how often you saw them. They fade after 30 days unless they come back into your story. Nobody new is pencilled in while you rest in a town or an inn.
    - **Add someone by hand.** Right-click a player, a party frame or a name in chat and pick **Add to my journey**, or use **Add my target** / **Add by name** at the top of the page, **/codex add Name**, or a key (Key Bindings > AddOns > Add my target to my journey).
    - **Tags and dated entries.** Mark someone Friend, Guildmate, Healer, Tank or Rival, and write short entries that keep the day, your level and where you were.
    - **Remove someone from your journey.** **Remove from journey** (two clicks) takes out their page, notes, tags and the moments that name them, and the book stops recording them until you add them again.
    - **More kinds of contact.** Whispered conversations (once you both spoke, so spam doesn't count), who saw you fall and who tried to heal you, players who killed you in the open world, campfire company, and battleground allies and foes.
    - **Where you met, and when.** Each person's page has a heat map of where you spent time together and a timeline of the days you met.
    - **Bonds that grow:** Stranger, Acquaintance, Ally, Companion, Sworn Friend, with a bar to the next one. A card and a moment mark each new bond from Ally up.
    - **Reunions.** When someone from your book is nearby or joins your party after two days or more apart, a card says so and the moment is written.
    - **Faces you miss.** Allies and closer you haven't seen in 10 days are listed at the top of the page, and Today's entry names one.
    - **Anniversaries.** A month, a hundred days and a year after you met someone, the book marks it.
    - **FRIENDS AND STRANGERS fills in:** it counts the new contacts, and a trade now counts when both sides accept it, even if the game's "Trade complete." line isn't read.
- **Journey: the storybook reads with much more variety.**
    - Every kind of chapter sentence has more ways to be told, in each narrator's voice (Chronicler, Fireside, Bard), and chapters now read differently when they were quiet or very busy.
    - New level-up lines, and special ones at levels 5, 15, 25, 35, 45, 55 and 59.
    - Each land has four lines of lore (Riverglades, Shen'dralas and Mount Hyjal have their own now).
    - Fixed "There were one quest", "1 quests" on the chapter tiles, and a chapter heading naming a different land than its opening line: the heading now names the land where you reached the level.
    - A chapter with many companions names three and counts the rest.
    - Chapters notice much more: the quests you did by name, a finished quest chain, who killed you and who nearly did, rares by name, whether quests or fighting earned the level, rested XP, gold gained or spent, how it compares with the chapter before, late nights and early mornings, how many days it took, firsts, upgrades, a new home, milestones, bonds and reunions.
    - Some chapters open with their mood (hard, busy, wandering, deep, in company, quiet, swift) instead of the land, and each chapter picks the five things that matter most to it, so neighbouring chapters read differently.
- **Journey: the Fellowships page.**
    - A pair counts: you and one friend become a fellowship after half an hour together (or meeting again on another day), not only parties of three or more.
    - Each fellowship has a banner in its own colours, a motto earned from its record, the day and place it was founded, its roster with each person's bond and role, its story in your narrator's voice, four figures, its finest and darkest hour, the lands you crossed together with the time spent in each, and a calendar of the days you met.
    - YOUR BAND RIGHT NOW, while you're in a party: who's with you and how long until the book gives you a name.
    - The awards cabinet shows every award, the ones not yet won dimmed with how to win them; values read "3 rescues" or "2 lands together" instead of a bare number. New award: Campfire friend.
    - Fixed: a removed player could still show (on Fellowships and elsewhere) when the game gave their name with and without a surname; removing someone now clears every form of the name. You no longer appear among the people you met.
- **Journey: a Fellowships page.** The same two or more people travelling with you for half an hour (or on two days) become a fellowship with its own name (rename it any time), a page, its record and what you did together. AWARDS hand out titles across your companions (road companion, guardian angel, shield wall, pen pal, nemesis and more). GROUP PORTRAITS frame everyone who was there when you gained a level or brought down a boss; Settings can also take a screenshot each time (off by default).
- **Codex to Codex.** In a party, Codex players swap their journal titles: their page shows their journal's day, epithet and size, and what you are in their book. **Ask to sign** asks them to write a line in your journal (they type /codex sign), **Raise a toast** writes a toast into theirs, and a level gained in a party is cheered in your companions' journals. Settings > General > JOURNEY POP-UPS can turn the sharing and the social cards off.
- **Journey pop-ups can be turned off in Settings.** Settings > General > JOURNEY POP-UPS has a switch for the "A new line in your journey" card and one for the "Last time on your journey..." recap. The moments are still written in the Journey.
- **Flight paths no longer count as miles walked.** A flight (or a boat, or anything faster than a mount) leaves no trail, and the miles you have so far are worked out again without the flights. The miles you fly are kept apart: hover miles walked to see them.
- **Route fixes, 30-60.** Desolace: Carved Centaur Totems and a later Vahlarriel's Vengeance (Alliance 35), Melizza's escort (Alliance 40), and Centaur Bounty and Book of the Ancients with the Sceptre taken earlier (Horde 34). The Alliance Riverglades run makes one pass through the south-west. The Swamp of Sorrows does the sunken temple before the Lost One villages. The Horde gets the Stranglethorn crocolisk chain, and Safety Checks joins the Badlands.
- **A smarter quest arrow.** The arrow used to decide by the map the game says you're on, so a subzone, a city or a neighbouring map could throw it ("Travel to Desolace" while you stood in Desolace). It now goes by where you stand in the world, the way other guide addons do:
    - Standing inside the step's zone, it points straight at the step with its distance, whatever map the game reports.
    - A zone's flight-hub flight is only offered when it can beat walking. It no longer sends you back across Westfall to fly to Darkshire for Sven's Camp, a short walk over the east bridge.
    - A road leg moves on once you reach it (the bridge, the gate, the lift), instead of sitting on the road's name until the game changes the map. Roads and flight-hub legs now show their distance.
    - A flight plan doesn't flip between walking and flying, or between two flight masters, every few steps: a new plan has to be clearly quicker. After a hearth or a flight it plans afresh.
    - The arrow turns 20 times a second as you move, not 4, so it sweeps smoothly as you strafe past a spot.

## v0.33.0
- **Journey: a large map.** Journey > Map has **Small map | Large map**. Large opens the map across both pages of the book, more than twice as wide, with more of your trail, more of the busy places and bigger pins. The key sits under it, and your journal settings and the land's story sit on the pages below.
- **Journey: pins are round tokens.** A moment's pin is now its icon inside a round ring of its layer's colour. Before, they showed as solid coloured squares.
- **Journey: "Last time on your journey..."** The first time you log in after a break, a card and a chat line tell what happened last session: the lands you walked, the levels you gained, quests finished, falls, and up to four of its biggest moments. Click the card to open that chapter. A /reload doesn't count as a break. Turn it off with Journey > Map > Recap my last session when I log in.
- **Journey: quest lines that match the quest.** Every collect quest read as "Ran an errand" because Forever writes objectives as "0/7 Alterac Signet Ring". The journal now reads both forms and tells a bounty, a hunt for one foe, a cull, loot taken from foes ("Took seven Alterac Signet Rings off the Syndicate"), trophies brought back as proof, gathering, food for the kitchen, a lost thing found, shopping, an escort, scouting, a deed, a delivery and an errand apart. Each has its own set of lines, foe families add their own, and a line that opens like one of your last few quest moments gives way to another.
- **Journey: the Overview's numbers, audited.**
    - **Miles walked** was always 0.0: the trail measured distance from map sizes it read the wrong way. It counts now, and your miles so far are worked out from the trail you already have.
    - **Lands explored** and WHERE YOU ARE now count the same lands (one said 6, the other 7).
    - **Quests done**, **dungeons** and **deaths** take the larger of the journal's count and the Stats tab's, so neither undercounts when one started later.
    - **Today's entry** adds the experience earned, how much heavier or lighter your purse is, and flights taken. On a short day so far it also says what happened last time.

## v0.32.1
- **Snipe pop-up:** while the deal sniper runs, a small card next to the auction house shows the best deal it found, with what it's listed at, what it's worth and the estimated profit. **Buy** buys it (a commodity asks you to click again to confirm the price) and **Skip** hides that deal until its price changes. Settings on the Scan tab can turn the pop-up off.
- **Sniper session stats:** a SNIPER SESSION tile on the Deals tab counts how long the sniper has run, its searches, the deals it found, what you bought and the estimated profit per hour. Hover it for the details.
- **Gear with random enchants ("of the Bear", "of the Eagle"...) gets its own prices:** each variant is priced apart, so a cheap "of the Monkey" no longer looks like a deal against the price of "of the Tiger". A flip on such gear needs two days of prices for that same variant, and the purchase checks the exact variant.
- **Mailbox: the Take all card no longer sticks on screen** when you walk away from the mailbox without closing it. It now hides once you are a few steps from the mailbox, or when the mail window closes.

## v0.32.0
- **Journey: fixed your first mount being a flight path.** The game says you're mounted on a flight path too, so the Journey wrote a flight down as your first mount. A flight path no longer counts, and you have to stay in the saddle for a few seconds. The wrong moment is taken out of your book, and your next real ride is written in its place.
- **Journey: a busy chapter stays readable.**
    - Three or more of the same small moment on one day fold into a single line, for example "Traded at the auction house 14 times" with the gold spent in all. Click it to read each one, and click again to fold it away. This covers auction trips, sales, mailbox gold, flights, inns, campfires, gathering, fishing, crafting and trades. Quests fold only on a very busy day.
    - Trips to the same auction house within three hours now go into one moment that keeps count ("3 visits, bought 40 lots").
    - A long chapter runs over several pages with **Page 2 of 3 >** and **< Page 1** turns, filling both sides of the book instead of one endless column.
    - Each chapter opens with its **HIGHLIGHTS**: up to three big moments (bosses, firsts, rares, dungeons, close calls, your first mount).
- **Journey: a cleaner map.** Your trail is drawn as a line in your level's colour, with gaps where you hearthed or flew. Before, it was hundreds of dots that ran into blobs. Soft washes mark the places you kept coming back to. Nearby pins gather into one with a count, and small moments (gathering, gold, flights, inns) are small dots, so only the big ones wear an icon. The world map trail is a line too.
- **Journey: watch the story being written.** A big moment (a boss, a first, a rare, a new land, a fall, a close call, a dungeon run) shows a small card as it goes into the book. Click the card to open that chapter. Turn it off with Journey > Map > Show a card when a big moment is written.

## v0.31.7
- **The profit record now matches the gold you made:**
    - Old trades that drop off the trade log keep their money in the record. Before, a sale whose purchase had dropped off counted as pure profit, so NET PROFIT kept rising by itself.
    - Selling your own loot of an item you once sniped no longer counts as sniping profit. Only the quantity the Codex bought counts.
    - Selling a sniped stack slot by slot is one sale and one win, not one per click.
    - A sale mail left in the mailbox is never counted again when the inbox loads slowly.
    - **Reset record** on Market > Your trades starts wins, losses and profit over (two clicks). Items you still hold from snipes keep what they cost.
- **Buying:** an item buy the auction house confirms late is still logged with its cost, so it never sells later as free profit. The Codex won't buy with full bags.
- **Flips without a vendor price:** the Deals list and the sniper now find flips on items a vendor won't buy (recipes, many trade goods), as long as they have two days of prices.

## v0.31.6
- **Fixed a game crash while the deal sniper ran for a long time:** the ticker across the auction tabs no longer sorts every priced item each time it redraws. It picks the top few directly, and redraws at most every 6 seconds while sniping. The market list asks the game about each unknown item only once a session.

## v0.31.5
- **The Codex, Market and Scan tabs get the same look as Deals and Quick Sell:** dark trading-desk cards, the new buttons and switches, and item icons framed in their quality colour.
- **Codex tab:** a scoreboard across the top shows your gold (and mount fund), this visit's posts and buys with their estimated profit, what your bags would sell for, the deals waiting with their potential profit, and your net profit with wins and losses. Click TO SELL, DEALS or NET PROFIT to open that page. YOUR TRADES now shows what you made and lost, a small profit line and your latest trades.
- **Market tab:** a pulse strip shows how many items are tracked, how many are rising and falling, the share going up, the hot items and signals, and whether the data is live or stale. Click RISING, FALLING or HOT / SIGNALS to jump to that list.
- **Scan tab:** a strip shows the health of your price data: items priced, how many have two days of history, how many were priced in the last hour, vendor prices known, this session's live updates and the last scan. A running scan shows its speed and about how long is left. The look-up card lists your recent look-ups (or your bags' most valuable items) to click, and **x** clears the look-up.

## v0.31.4
- **Take all at the mailbox:** a small MAILBOX card beside the mail window counts the items and gold in your inbox, with one **Take all** button that empties it mail by mail (click again to stop). It waits for the server between takes, never pays for Cash on Delivery mail, keeps taking gold when your bags are full and says what stayed behind. Items back from an expired or cancelled auction are tagged **RELIST** for Quick Sell.
- **Controller and key binding:** Esc > Options > Keybindings > AddOns > **Take all mail**, so a controller button can empty the mailbox too. Settings > Helpers > MAILBOX can also take all by itself whenever you open a mailbox (off by default).

## v0.31.3
- **Deals and the sniper: price guards you can trust:**
  - **Resale check on flips:** once you buy everything under your limit, the cheapest listing left is what you'll compete with. The Codex now prices your resale just under that listing (never above the usual price), and leaves out the dear end of a stack when it sits too close to that listing to keep your profit. A flip with no profit left after that shows **No margin**. The tooltip says where the resale price comes from and how many it left out.
  - **No buying on an old price:** a quote older than 45 seconds says **Recheck price**, and clicking it searches the listings again before any gold moves. A commodity price lock older than 30 seconds is let go and searched again instead of confirmed.
  - **Vendor deals follow today's vendor price:** if what a vendor pays has dropped since the check, the buy is blocked when it would no longer make money.
  - **What you were charged:** a commodity purchase records what actually left your purse, and says so in chat if it was more than the quote.
- **Buying in batches:** the Deals console shows **Ready to buy: N deals, X for est. +Y** for every checked deal, and **Next deal** says **Buy 1 of N** as it steps through them, one click per purchase.
- **Quick Sell:** every row has an **R** button that refreshes that item's live price on its own, and the rows are more compact, so six fit on a page (the Show hidden and Scan my bags buttons moved onto the page line).
- **Honest profit figures:** every buy is said in chat with its estimated profit after resale, the trade record keeps that estimate, and the budget line shows this visit's spending with its estimated profit. The sniper's deal alert adds the estimate for the whole stack.

## v0.31.2
- **Quick Sell, rebuilt for making gold:**
  - **Live price checks:** opening Quick Sell searches what's listed right now for the items in your bags (rows say LIVE, OLD or QUEUED). A post whose price is older than 10 minutes checks it first, and the next click posts at the live price. **Live check** turns this off.
  - **Never undercut yourself:** your own listings are left out of the price to beat. When you're already the cheapest, Quick Sell matches your price (YOURS).
  - **Lone listings passed over:** a few items listed 30% or more under the rest no longer drag your price down (LONE). **Beat all** undercuts the very cheapest instead.
  - **Pricing modes:** Undercut, Smart (undercut, but never under 80% of the usual price) or Usual (post at the usual price).
  - **What you keep:** every row shows what you keep after the 5% cut and the deposit, and what that gains over a vendor. The new summary strip shows TO POST, YOU KEEP and VS VENDOR.
  - **Cancel undercut:** one click per auction cancels your undercut auctions, the most valuable first (the first click arms it). They come back by mail tagged RELIST.
- **Deals and the sniper:**
  - **Spending budget per visit:** No cap, 1g, 5g, 25g or 100g. A buy that would go over the budget is refused, and a commodity stack is cut to fit what's left.
  - **Flip confidence:** each flip is SAFE, FAIR or RISKY, scored from its days of prices, how many are listed, how steady the price is, and whether the discount looks too good to be true. **Risky flips hidden** removes risky ones from the list and the sniper.

## v0.31.1
- **Deals and sniping overhaul:**
  - **Graphical sniper console and custom profit filters:** redesigned the **Deals** tab with a trading-terminal layout, custom minimum-profit input (`-`, coin box, `+`, `Set`), **Max pay** cap (`10s` to `25g`), **Sort** modes (`Profit`, `ROI %`, `Price`, `Newest`), quality-rimmed item cards, and margin meters.
  - **Fixed multi-item auction buys and logs:** non-commodity items (bags, patterns, recipes and gear) are bought one listing per click by the game. Deals now queues every profitable listing (`Buy 1 for 3c (1/80)`), verifies that each purchase actually completed before logging it, and advances to the next lot instead of claiming or logging all 80 in one click.
  - **Strict 1-copper price lock and ceiling safeguards:** commodity purchases cancel automatically if the server quotes even 1 copper above the total shown on the button or crosses your deal limit, and flip limits now enforce both your chosen discount (`Flip at`) and minimum profit (`Worth at least`) after the 5% cut.
  - **Instant price refresh and live listing checks:** **Recheck deals** now runs exact live listing checks on visible deals so vanished listings drop off right away and ready rows show their exact totals; every deal row also has its own **R** button to refresh its live listings on the spot (or **X** to cancel an unconfirmed lock).
  - **Three sniper modes (`Watch`, `Newest`, `Pages`) and rapid buying:** switch **Snipe deals** between **Watch** (smart 5-tier watch list prioritizing `*`-pinned favorites, active deals, proven past winners, and realistic near-floor items rather than overpriced epics), **Newest** (walks pages 1-4 alternating newest posts and cheapest server listings so 12h, 24h and 48h snipes are all caught), and **Pages** (continuously walks page by page across the entire auction house on its own to discover deals on every page). Step through **Check, Buy and Confirm** from one **Buy top / Check top** button, cap large commodity stacks with **1 / 1/2 / All** chips, pin favorite targets with **`*`**, and track **Wins / Losses**, **Made / Lost**, and **Vendor-snipe sales** automatically when selling sniped items to merchants.
  - **Live price-history, smooth incremental scans, and real-time ticker updates:** non-deal listings encountered during sniper sweeps aggregate across item variants and update stored market prices, daily live points (`Against days` and `Auto`/`1d` charts), and tick histories on the fly without frame hitching; verified sniper deals and freshly scanned movers stream directly onto the header's **LIVE** market ticker every 1.5 seconds ahead of older listings, while grey trash (`quality 0`) and single-listing vanity spikes are filtered out and the header shows live database update counts (`Live DB: +N`).
  - **Non-vendorable item exclusions and hotfixes:** excluded non-vendorable items such as Blinding Powder, Thistle Tea, Soul Shards and Healthstones (plus bag items flagged `hasNoValue` or refused by merchants) across the Deals list, sniper modes and Buy; applied Forever vendor hotfixes for Iron Grenade (1s 25c) and Minor Arcane Elixir (5c); and fixed grouped non-stackable item buyouts (such as White Leather Bags) and variant-specific buyout verification.

## v0.31.0
- The Scan tab offers both scans: Paged scan (smooth, any time) and Instant scan (everything at once, every 15 minutes), with a note that an instant scan can make the game hitch while it loads the data. Scan all uses the paged scan unless you pick Instant scan under Scan > Settings (saved).
- Full auction scans no longer hitch the game: every item the scan loaded made the loot comparisons re-read your gear and bags ten times a second. Item data the loot code didn't ask for now waits until the scan is done.
- A scan that stops mid-way (it could sit at "Reading" for good) is restarted where it was after 8 seconds; /codex debug shows the rows read, slow frames and restarts while a scan runs.
- The Journey book fills your screen, so long pages need less scrolling; the other tabs keep their usual height (Settings > This window: Auto, Fit the screen for every tab, or Short).
- Journey chapters: the map plate moved to the right page, so a chapter fits on one spread.
- Your last name is read from the game (WoW Forever's UnitFullName), even with My Secondary Name off in the nameplate options.
- **Journey > Companions** became a page for each person: click a name to read how you met (where, their level and yours), the time and lands you shared, the quests, foes, bosses, dungeons, falls and resurrections you went through together, in your narrator's voice, with their figures and every shared moment. Moments written while you're in a party now remember who was there.
- **Write a note** on anyone in the book ("Steady tank from Lakeshire, owes me a drink") and click **Save note** (Cancel leaves it as it was); a scroll marks the people you wrote about.
- **Journey > Map** shows every moment where it happened, not only level-ups and falls: quests, battles, travels, fortunes and fellowship each have their own pin, and pins on the same spot share one with a count. Hover a pin to read it (and what else happened there); click to mark it.
- **Map layers:** switches under the map turn the trail and each kind of moment on and off, with how many of each the map holds. Your choice is kept.
- **What happened here:** the right page lists the moments on that map, newest first; click one to mark it on the map.
- Continents (Eastern Kingdoms, Kalimdor) no longer show up as lands explored.
- An emote aimed at someone else ("Max thanks Takria Doyouknow") is no longer written as a kind word to you: only one that says "you" or "your" counts, and the ones an earlier build wrote are taken out.
- Companion names are written in ink, so a priest's white no longer vanishes on the paper. Friends and strangers moved under the list, and their names open their page too.

### Gold

- New **Gold** page (next to Stats) with a **mount fund**: how much of your riding goal you have, what's left, and about how long it takes at this session's net gold per hour. Set the goal amount and level with the - and + buttons. A riding trainer's price is noted when you visit one, and reaching the goal level tells you in chat where the fund stands.
- **Stats > Zones** has a **Time | Money** switch: gold earned and spent in each zone, net gold, and net gold per hour there.

### The Codex tabs at the auction house
- **Five tabs of their own** next to Buy, Sell and Auctions: **Codex** (your visit and the market), **Market**, **Deals**, **Quick Sell** and **Scan**. They join the row after Auctionator's tabs when it's installed. With Auctionator, they now sit after its tabs instead of hidden under them. (They also didn't show for players who had turned off the old floating auction card: that setting no longer hides them.) Nothing floats over the auction house any more, and the Codex opens again on the tab you left it on next time.
- **Market, like a stock market:** **Top gainers** and **Top losers** (against earlier days, or since the scan before when an item has only one day), each with a little price line and its change; **Hot and signals**: big moves while the supply dries up, and BUY / SELL signals for items far from their usual price; click any item for its **price chart**, a line of its days (or of your scans on the first day) with the usual price dashed across, its change, supply, how much it swings, its range and the vendor price. **Price at least** keeps cheap items off the lists.
- **A market ticker** runs edge to edge across every Codex tab: each of the biggest moves scrolls past with its icon, name, price, an up or down arrow and its change on a green or red tag. A LIVE light breathes while prices are fresh. Hover the ticker to stop it, hover an item for its details and click it to open its chart. Your gold and the scan age moved up into the header to make room.
- **Your trades: wins and losses.** Every buy from Deals, every post from Quick Sell and every sale or expiry the game reports in chat is kept between visits. A sale of something you bought is a flip: its profit after the 5% cut against what it cost. The page shows your net profit, how many flips you won, what you still hold and what it's worth if sold now, the deposits lost to expired and cancelled auctions, a line of your profit flip by flip, your holdings and your recent trades.
- **A quick refresh on every tab**, next to Scan all in the header: Update (Codex), Recheck movers (Market), Recheck deals (Deals), Reprice bags (Quick Sell, which also reads your auctions and checks them for undercuts). No need to go back to the Scan tab.
- **Overview:** what you posted, bought and paid in deposits this visit, your mount fund, the market data and how old your last full scan is, the money to make (your best deal, what your bags are worth, undercut auctions), and what your guide still needs with today's prices.
- **Deals:** every listing a vendor pays more for, and every flip (listed far under its usual price), with the profit per item after the 5% cut and how many are listed. Filter by **All deals / Under vendor / Flips**, drop small ones with **Worth at least** (any, 10c, 1s, 10s, 1g), and set how far under usual a flip must be. **Check** looks up the listings, then the button shows how many and the total ("Buy 2 for 40c"); a commodity asks you to confirm the server's total, and the Codex cancels it when the price went up. **Hide** an item you never want to see; Show hidden brings it back.
- **Selling:** your tradeable bag items, most valuable first, each with a price tag (SELL NOW, FAIR, FEW LISTED, FALLING, BELOW USUAL, VENDOR IT; hover it for the reason), its price, the lowest and usual prices and what the stack comes to. **- / +** nudge a price by 5% (Auto goes back), **Post** posts the whole stack, and **Post next** posts the most valuable item in one click, then the next. Undercut and auction length sit at the top.
- **Your auctions** (on Selling): **Check undercuts** searches each item you have listed and marks it UNDERCUT or CHEAPEST with the cheapest price that isn't yours. **Cancel** (two clicks) takes one down; the item comes back by mail and the deposit is lost.
- **Smooth full scans:** Scan all waits until the auction house has sent every listing, then reads them a slice of each frame (Scan speed: Smooth, Balanced or Fast) and saves the prices the same way, so the game no longer stutters. Vendor prices for scanned items are looked up a few at a time afterwards. The server still allows one full scan every 15 minutes.
- **Snipe deals** (on Deals): between full scans, the Codex searches the items worth watching one a second, lap after lap, and when one is listed as a deal it chimes, says it in chat and marks it LIVE at the top of Deals. It follows your choices on the page (All deals / Under vendor / Flips, Worth at least, Flip at): change one and it watches the new list at once. Each deal it finds is checked straight away, so its row shows how many are under the limit, the total and the **potential profit**, and the sniper's line adds up the potential profit of every live deal. Buying stays a click.
- **Your trades counts every sale:** items you posted through Blizzard's Sell tab or Auctionator join the record from your auctions list, and each sale takes its real price from the mailbox's "Auction successful" invoice, including sales made while you were offline. A sale whose mail hasn't been read yet shows as waiting.
- A deal whose listings are gone, or no longer cheap enough, now leaves the list after Check instead of staying as "Gone".
- **Full scans that get no answer recover.** The Codex now also checks the auction house's row count every second (the client doesn't always send the "rows ready" event), and when a full scan gets no answer within a minute (the server allows one every 15 minutes, and another addon's full scan, like Auctionator's, uses it up) it reads page by page instead, and Scan all won't offer the instant scan again until the 15 minutes are up. When Auctionator runs its own full scan, the Codex now files those prices too.
- **A scan no longer gets stuck** on one item that errors while its price is saved (it stopped at "Saving prices 4,025 of 6,900"): that item is skipped and the scan finishes; `/codex debug` names the error.
- **The paged scan keeps going** when the server drops a request for the next page: it asks again (three times) instead of stopping.
- **Smoother big scans:** a full scan of about 200,000 listings no longer makes the game hang while it reads and saves. Listings are now added up per item, so the scan no longer creates one table per listing for the game to clean up afterwards. While a scan runs, the page redraws once a second, and the market and deal lists wait until the scan ends instead of being rebuilt over and over. The deal list also rebuilds at most every 3 seconds while the sniper keeps finding new prices. Reading now watches how long the game's own frames take: reading listings makes the game load item data, so when a frame runs long the Codex pauses a moment, reads far fewer rows in the next one and speeds up again once the game keeps up. The page redraws every 2 seconds during a scan.
- **Quick refresh buttons show their progress:** Update, Recheck movers, Recheck deals and Reprice bags count "Working 3 / 12" with a bar under the button, then say Done.
- **No more "item 763" with a question mark:** items a page-by-page scan or another addon's scan filed by ID now take their name and icon from the game (the icon at once, the name as the game loads it).
- **With Auctionator, the Codex tabs become side tabs** on a gold-framed rail fixed to the auction house's right edge, each with an icon, instead of running off past the window. Without Auctionator they stay in the row after Auctions.
- A lit choice too narrow for the check mark (like Auto above the chart) keeps its label inside the button.
- **Chart intervals like a trading chart:** Auto, 1m, 5m, 15m, 1h, 12h and 1d above the price chart. Every **Search it now** at least a minute after the last one adds a point to the line (a search within the minute updates the last point), and the Codex keeps up to 40 readings per item for a week.
- **Price chart figures:** "Since last look" (was "Since last scan") and "Listed" now work after one search: a price saved before this version counts as the first reading, and a search soon after the last one no longer replaces the only reading there is. Listed shows "1 -> 3"; Swings needs two days of prices (was three). A figure without enough readings yet says what it needs instead of "--".
- **Scan all whenever you like.** The instant scan is a server limit of one every 15 minutes; in between, Scan all reads the auction house page by page instead, with no cooldown and spread over frames so the game stays smooth.
- **Scan:** Scan all with its progress, **Scan my bags** (prices everything you could sell), **Scan guide items**, a waiting list you can stop, and **Look up an item** (type a name or Shift-click an item): its lowest, usual, median and high prices, how many are listed, the vendor price, the trend, a verdict and a line chart of its last two weeks (Open in Market charts it there).
- **Protections:** the Codex never posts below what a vendor pays after the 5% cut ("Vendor it"). A price far under the usual one (30% by default) needs a second click, and so does posting something you bought through Deals for less than you paid.
- Every post, purchase and cancel is one click on a Codex button: nothing happens by itself.
- **Price history and trends** per realm, from your own scans: the usual price over the last two weeks and whether today's price is up or down.
- **A new price block on item tooltips:** a Codex prices heading with its age, the lowest price now and the usual one in coin icons, the trend as a coloured percentage with the last days drawn as small bars, the vendor price, and a one-line verdict ("Above usual: a good time to sell", "Vendor it: a vendor pays more than a sale here"). Hold Shift for low, median and high and how many were listed.
- **Works with Auctionator.** Every Auctionator price the Codex looks at (your bags, your guide's items, items you hover, items it already tracks) is filed into the Codex price history for the day Auctionator scanned it, so trends, Deals, Selling and the price chart grow from Auctionator's scans as well as your own. The Codex leaves the automatic searching to Auctionator, so the two never search over each other. **Search in Auctionator** on Overview puts your guide's items into its search. Tooltips keep Auctionator's own price lines, and the Codex block adds the usual price, the trend and the verdict.
- Gold tab: how many prices you have, what your guide needs with today's prices, the selling settings (undercut 1c, 1%, 5% or 10%; loss warning; flips; auction length; deals worth at least), and switches for the tooltip block, the Codex tab and the automatic searches.

### A tidier Codex window

- The tabs under the window are now groups: **Leveling** (This Level, Talents, Trainer, Macros and Tips), Quests, Journey, Professions, Loot, Stats and Settings. A group with several pages shows them as a strip of buttons above the page and opens the one you used last. The tab row no longer squeezes to fit.
- Settings is split into pages instead of one long list: General, Questing, Map and arrow, Group, and Helpers (trainers, professions, gathering and the vendor).

### New: the Journey tab, your adventure journal

- **An open book.** The Journey opens wider than the other tabs, like Loot: a leather cover with your name, portrait, chapter and a line about the land you stand in, a ribbon for each page, and every page laid out across two parchment sheets with a spine, page corners, running heads, page numbers and a bookmark in the colour of your level band. Headings carry a flourish and paragraphs open with a large initial letter.
- Six spreads instead of one long scroll: Overview (today's entry, your journey in numbers as wax-sealed tiles and where you are on the left; the road from 1 to 60, the latest chapter in full and who you travel with on the right), Story, Quest Log (the list on the left page, the chosen quest on the right), Map (the map and its key on the left; the land's story and every land explored on the right), Trophies (its sections flow across both sheets) and Companions (your fellow adventurers on the left; your closest companion and the people you met on the right).
- **More storybook.** Every chapter opens with a few sentences of its own (where it happened, the quests and foes it took, the dungeons, the falls, who shared the road), and the chapter where you first reached a land opens with a line about that land (about fifty of them, from Elwynn Forest to Silithus). The Story opens with a preface: your whole journey so far in a paragraph. The Map page tells each land's story: when you first reached it, the moments written there, quests, levels, great foes and falls.
- **New moments:** your **first mount**, a **new home** when you bind your hearthstone somewhere else, **resting at an inn** (at most every two hours), **milestones** (your 50th, 100th, 250th... quest, 100, 500, 1,000... foes, 5, 10, 25... miles walked, a 10th and 25th fall) and the first time you walk into each **great city**. Levels 20, 30, 40 and 50 have their own lines, and quests, bosses, dungeons, new lands, deaths, flight paths and companions have more ways of being told.
- **A page for every level.** The Story reads one chapter per spread, like turning the pages of a book: the chapter's heading and days, the land's lore, the level-up line, a full-width map of where you walked, the chapter's prose and its numbers on the left; everything that happened, day by day, on the right. **< Previous chapter / Next chapter >** (and the page turns at the foot of the sheets) go back through your whole journey, **Latest** returns to the page you're writing, and **Contents** opens the preface and a list of every chapter.
- **Your name, first and last.** WoW Forever's last names are on the cover, the running heads and in the preface. If the book can't read it from the game, **Set last name** on the Contents page sets it (or none).
- **A narrator of your own.** Each character's story is told by one of three narrators (**Chronicler**, a formal history; **Fireside**, a tale told across a campfire; **Bard**, a song in prose), picked for your character and changeable on the Contents page. Two characters doing the same thing get different words for it.
- **Traits and an epithet.** The journal works out who you are from what you do (the Wanderer, the Unbroken, the Undaunted, Friend of Many, the Lone, the Gatherer, the Angler, the Artisan, the Merchant, the Delver, the Warbound, the Dutiful, the Restless) and shows the strongest under your name on the cover. It colours the chapters too.
- **Chapters that build on each other:** returning to a land you left behind, a clean chapter after a bad one, the hardest chapter yet for falls, the quickest or the longest level so far. Moments remember too: dying to the same foe again ("a grudge is forming") and the third favour for the same quest giver read differently.
- **Gathering and fishing.** Mining, herbalism, skinning and fishing now write moments: your first vein, herb, hide and catch; the first of every new ore, herb, hide and fish; rare finds (gems, green items, crates and bottles from the water); the 10th, 25th, 50th, 100th... of each; and long sessions told when they end ("Cast a line for 40 minutes at Lake Everstill: 22 catches, ..."). Trophies has **In the wilds** (counts, what you gathered most and your best finds) and **From the land and water**; the chapter's prose mentions them.
- **Many more ways of telling** quests, kills, errands, bosses, dungeons, new lands, deaths, flight paths, companions, level-ups, your first mount, a new home and an evening at an inn, plus a second line for almost every land.
- The book is old paper in sepia ink in every theme, so it reads as a journal. A continent (a position read on the Eastern Kingdoms map) no longer counts as a land you explored.
- **Quest Log** polish: a proper heading with how full your log is, rows with a ? or ! mark, the level in its difficulty colour and a progress bar, zone headings with counts, a READY TO TURN IN stamp, the guide's note for the quest, and LATELY COMPLETED: your last quests as the journal told them. Fixed: in game the Quest Log page stopped drawing halfway (no buttons and no paper).
- **A taller window:** Settings > This window has **Height - / +**, **Fit the screen** and **Normal**, and the grip in the window's bottom right corner drags it taller or shorter. **Size** still scales the whole window down or up.
- **Quest Log** page: every quest in your log under the game's own zone headings, like the game's quest log. Pick one to read it as a page of the journal: its level and difficulty, when and where you took it up, who gave it and who waits for it, its goals with progress bars, the reward, and the line the journal will write when you finish it. Show in guide, Track and Abandon (two clicks) sit at the bottom.
- **Today's entry** opens the Overview: this session told as a few sentences (how long, the levels and lands, quests, foes, bosses and rares, your firsts, close calls and falls).
- A storybook of your character's journey that writes itself as you play: every level, every new land, quests turned in, dungeon runs and bosses, deaths, flight paths and the friends you grouped with, each told as a line of the story ("Conquered Edwin VanCleef and saved Westfall", "Heroically did the chores: murloc duty in Hillsbrad Foothills").
- Chapters by level (Chapter I, II, III...), newest first: each opens with the line of its level-up, names the land where most of it happened, shows the time, quests, foes and falls of that level, and tells its moments in order along a timeline. Filters for Quests, Battles, Travels and Deaths.
- The map: your trail on each zone you visited, coloured by your level then, with stars where you levelled up and skulls where you fell, and every land you explored as a row of chips. Click a moment in the story to see where it happened.
- The same trail on the world map (Journey > Show my trail on the world map), plus the road from 1 to 60, the journey in numbers (quests, foes, lands, miles walked, dungeons, deaths) and your fellow adventurers.
- More moments: your **first bag** and your **first green, blue and epic**, **close calls** (a fight you walked away from under 15% health), **gear upgrades** you keep wearing for a minute, **rares** you slay, and each **profession tier taken to its cap**. A death now names who did it.
- Each chapter of the story shows a small map of where that level happened, with that level's trail and pins. Click it to open the Map page. The Treasures filter shows your firsts and upgrades.
- The MMO moments too: **dungeon runs** told when you leave (time, bosses, wipes and who came), **wipes** on a boss (and a boss you beat "after 3 wipes"), **battlegrounds** won and lost, **honorable kills**, **duels**, being killed by another player (with their race and class), **resurrections** by other players, **trades**, waves and other emotes aimed at you, joining a **guild**, **campfires** you light or sit by, **crafting sessions** ("Toiled late into the night at the anvil: made 12 Copper Bracers"), profession milestones, the **auction house** (your visits, sales, lots that came back unsold and the gold you collected at the mailbox), your purse's high marks (your first gold coin, ten gold, a hundred) and quests you gave up.
- New story filters: **Fortunes** (firsts, upgrades, crafts, professions, the auction house and your purse) and **Fellowship** (companions, resurrections, trades, duels, waves and campfires). Today's entry tells these moments too.
- **Trophies** page: your four firsts as cards (the ones still to come stay greyed), your nemeses (who killed you most), close calls, bosses and rares, gear upgrades and craft milestones. Below them THE LEDGER (battles, fortunes and fellowship in numbers) and lists of your crafting, auction house, dungeon runs and battlefields. Companions adds **Friends and strangers**: the players who raised you, traded with you, duelled you or waved at you.

## v0.30.7

### Dungeon guides

- Alliance Stratholme now lists Ezra Grimm and Magistrate Barthilas, and Alliance Scholomance lists Marduk Blackpool and Vectus, like the Horde guides. Each ticks off when it dies.

## v0.30.6

### Quest guide fix

- Theramore: "They Call Him Smiling Jim" is skipped once you have turned in "James Hyal" (the Missing Diplomat), because the game makes the two exclusive. Guard Byron no longer sends you for a quest he cannot give.
- Vendor errands for a quest's items (such as the Soothing Spices Swamp Eye Jarl wants) no longer vanish because some unrelated later step of the guide was already done; they stay until that quest is handed in, so you buy before you accept.

## v0.30.5

### Quest guide fixes

- Buy and collect steps (such as the Southshore cloth and thread errands) no longer come back after you log out once you've handed the items in.
- Logging in no longer jumps to a later guide in the same zone (the 39-40 Arathi guide at level 34): the guide that fits your level keeps the step.

## v0.30.4

### Quest guide fix

- The Hillsbrad to Arathi step now points at the gap in Thoradin's Wall on the road instead of a spot in the hills north of Durnhold Keep, on both factions' routes.

## v0.30.3

### Quest guide fixes

- Both Horde Brackenwall routes now send you to Darkfang spiders near the Theramore Infiltrators for the 6 Acidic Venom Sacs required by **The Black Shield**.
- **Jarl Needs Eyes** now shows the Forever requirement of 40 Unpopped Darkmist Eyes on both factions' routes.

## v0.30.2

### Quest guide fix

- The quest arrow keeps pointing until you are within 8 yards of the final waypoint, so it can guide you closer to quest NPCs in cities and buildings.

## v0.30.1

### Quest guide fix

- Returning to Southshore with Brewer's Trade ready to turn in no longer switches you from Soothing Turtle Bisque to the older Coastal Patrols route. The guide keeps following your current route when you have outleveled the alternate.

## v0.30.0

### Profession guides

- Hover over a profession in the game's profession book to see your skill and current leveling step. Mining, Herbalism, Fishing and Skinning also show what to gather or where to go.
- Open a profession window for a compact guide beside the list. It shows recipe difficulty, estimated crafts, materials and prerequisites, or gathering advice when the route calls for it.
- The Professions tab has a skill progress bar, separate material and bag counts, and clearer leveling route previews.
- Audited all 12 guides against the latest Forever client data. Blacksmithing switches to Bronze Warhammer at 129, and the guides include updated Cooking alternatives, gathering routes, Fishing Rack and Seed Hybridizer advice.

## v0.29.1

### Quest guide fixes

- Fixed the guide sending you to objectives or turn-ins for quests you never picked up, including **Foreboding Plans** and **Venom Bottles**.
- Earlier pickups you still need for a follow-up can appear under **Quests > Quest log > Missed pickups**.
- Clarified how to accept separate quests from objects such as the Syndicate Documents, Corpse Laden Boat, and Bloodsail Correspondence.

## v0.29.0

### Dungeon encounter guides

- Dungeon guides show boss mechanics and progress in the Quests tab and step window. The guide follows supported encounters when they start and marks bosses defeated when the game reports a kill.
- Optional bosses and rare spawns can be skipped or marked defeated manually.

### Quest step guide

- The NPC portrait sits in a recessed frame that matches your theme. The step's status color now fades behind the title, and the **Next step** button is beveled with hover and press feedback.
- Stranglethorn routes keep their own guide suggestions on cross-zone steps. Those suggestions stay available when a dungeon checklist is ready.

## v0.28.3

### Druid macros

- **Fight Cat, Fight Bear, and Prowl Cat** can dismount and shift before their usual attacks or Prowl. Cat shifting accounts for whether you have learned Aquatic Form.
- **Heal Up** starts with instant Rejuvenation in combat and Healing Touch between fights from level 12. Press again for Regrowth. Both sequences heal you even with an enemy targeted.
- **Panic Bear** can dismount and shift into Bear or Dire Bear Form before using Frenzied Regeneration and Enrage. **Cancel Form** returns you to caster form and is available from level 10 on every Druid path.
- Run `/codex macros` to update your existing Codex macros and add Cancel Form.

## v0.28.2

### Travel and guide resumes

- Reloading at Sentinel Hill during the Darkshire chapter now points you across Duskwood to Rebel Camp for **Jungle Secrets**.
- Added arrival checks to 41 boat, zeppelin, and airship crossings, including the Skyborne skycutter and Horde dungeon, class, and attunement trips. Each leg of a round trip advances at its own destination.
- Fixed earlier travel steps reappearing when you resume the relevant guides at Ironforge, Refuge Pointe, Everlook, Thunder Bluff, or on the Westfall coast.

## v0.28.1

### Alliance and Horde leveling routes

- Reviewed the level 1–60 guides, including racial starts, alternate routes, and class and dungeon quests. Starter pickups now follow their prerequisites, and the Durotar coast and Silverpine routes need fewer trips.
- Added nearby quests to existing loops, including Ambermill Investigations, Wanted! Marez Cowl, and Repurposed Totems. Updated directions for the Kurzen Stockpile and Krol'dok Stronghold.
- Added missing turn-ins in Uldaman and the Plaguelands. Booty Bay now points players carrying Ruzzgot's or Lozgil's delivery to the Farholde guide before the trip to Ratchet.
- More boat and zeppelin steps advance at the destination. Taking the flight marked by the guide keeps the selected route active on landing. Harlo's Wetlands pickup can reappear when you reach him after joining the route midway.

## v0.28.0

### Find your next gear upgrade

- **New Loot Journal.** Click any slot on your equipment overview to see upgrades you can get at your current level. Each result shows how it compares and where to get it. Set a higher level in Filters to plan ahead.
- **Pick the sources you want.** Toggle sources individually, or use **Clear sources** to build a shortlist. **Dungeon drop** includes bosses and regular dungeon enemies. You can also filter weapons by type and handedness. Protection Warriors start with weapons that leave room for a shield.
- **Compare a drop before you swap.** Choose an item from your bags or paste an item link into **Compare** to see estimated score and stat changes. Your talent path sets the default scoring priorities. Change them under **Profiles**, where you can also turn on tooltip ranks for other specs.
- **Follow a reward to its source.** Quest routes show known chain steps, quest givers, and pickup points. Save a target to the floating tracker and hover over it for item stats. In controller mode, **Map** sets the pin for you to view with your usual world-map button.
- **Less tooltip clutter.** Enemy mouseovers use the game's normal tooltip. The quest guide's target button shows the creature names it can target.

### Quest routes and travel

- **More Alliance quests in Stranglethorn Vale.** The guides add 36 quest entries across Rebel Camp, the Kurzen Stockpile, Booty Bay, and the southern shore. Grouped objectives cut down on repeat trips, and revised directions help you find keys, strongboxes, ships, and quest handoffs.
- **New Drowned City checklist.** The optional Alliance dungeon guide shows which quests to pick up before diving in, then walks through the encounters and post-run turn-ins.
- **Clearer travel steps.** Corrected the Thandol Span return directions and the Wetlands boat handoff. The Duskwood guide keeps **Armed and Ready** active when your flight lands at Sentinel Hill, even if a Westfall turn-in is ready nearby.

## v0.27.0

- Replaced the scrolling Quests tab with a journey board: connected area map previews, route progress, one selected quest panel, and area checklists paged six cards at a time.
- A side rail opens two-column route and dungeon boards, quest-log categories, party panels and focused option groups. Guide previews keep the followed route, dungeon plans remain separate from entering a run, and quest searches open the matching area and page.
- Area previews use the client's world-map artwork and explored terrain. Route cards show their zone's map; dungeon cards label their entrance-area map. Missing map APIs or artwork leave a readable fallback without opening or changing the world map.
- Cleaned up documentation, guide notes and interface wording. Optional integrations retain their existing behavior.

## v0.26.0

### Quest chat announcements

- Quest announcements use a recognizable chat marker, native quest and item links when available, clear progress counts, and distinct accepted, objective-complete, ready-to-turn-in and turned-in messages. Codex clients display a badge and colored status icons. A private preview is available in Settings and Quests > Party.
- Existing opt-in switches, message throttling, raid exclusion and quest tracker duplicate suppression remain in effect.

### Quest guide buttons

- Place the quest item and target buttons independently on the left, right, top or bottom of the step window. Each has horizontal and vertical offset sliders, controller-friendly adjustment buttons and a position reset.
- Settings and Quests > Guide setup offer the same placement controls and separate switches to hide either button. Changes made in combat apply when combat ends.
- Unlock button dragging in either screen to move separate Item and Target handles with the mouse, then lock them again. Handles preview missing buttons and pause in combat; drops update the saved offsets, whose range now covers the screen.

### Quest steps and dungeon preparation

- **Wetlands eastern loop:** gather Crocs of the Sky scales, Carnage's Rotclaw bait, Razormaw incisors and Perfect Razormaw Eggs on the same Green Belt/Raptor Ridge trip, with shared progress in the step window. Carnage offers the existing elite Take/Skip choice and gives a cave entrance waypoint, Offering Stone instructions and a clickable bait item. Raptor pickups wait until after the coast quests to keep the first Menethil visit's quest log lighter.
- **Step-guide travel and dungeon preparation:** clickable items show live cooldowns, flights initialize connecting routes, and return steps name the next flight. Completed-history handling accepts keyed sets and keeps confirmed completions for the session. Corrected Snellig's wreck and lower-deck directions. Dungeon pages and the Route tab offer outdoor quest preparation before the run; readiness waits for all outdoor pickups, and a small footer icon replaces the wide Run button.
- **Sovik's Gnomeregan errand:** both Horde guides now name the gossip option "What else do you have to say?", explain retries and automatic acceptance, and remind you to check the quest log before leaving Orgrimmar. The pickup is no longer hidden when Rig Wars is absent.
- **Alliance and Horde quest interactions:** corrected missing dialogue, event triggers, escort releases, and quest-item actions in leveling, alternate, dungeon, class, and special guides. The dated audit notes list each change and its sources. These steps still need in-game verification.

## v0.25.0

### Horde quest guide, levels 30-60

- **The Horde route now runs to 60.** 27 new leveling guides follow on from Thousand Needles:
  - **30-40:** Tarren Mill, Alterac and Hammerfall, the Shimmering Flats, Desolace, Grom'gol and Nesingwary, Brackenwall Village, Alterac and Arathi again, then Kargath.
  - **40-50:** Grom'gol, Stonard, Desolace, Gadgetzan and Brackenwall, Camp Mojache, Booty Bay and the southern jungle, the Swamp of Sorrows, Lost Rigger Cove, Revantusk Village, then Feralas and Un'Goro.
  - **50-60:** the Blasted Lands, the Searing Gorge and Burning Steppes, Azshara, Felwood, Un'Goro, Winterspring, the Plaguelands (the Bulwark, Tirion Fordring, Darrowshire and Northdale), then Moonglade and Silithus, ending with Calm Before the Storm in Orgrimmar.
- **Alternate routes for every level.** Each level from 30 to 60 has at least three guides to choose from, the main route included. The alternates include early Stranglethorn, Desolace or Dustwallow, the Badlands before Arathi, the Searing Gorge, the Blasted Lands and Un'Goro in the late 40s, and other orders through the 50s. Forever's **Riverglades** has three Horde routes from **Rog'mar**: the Plains, Bolder'ok and the Twilight's Shroud, and the Eastsea pirates out of Powderfuse Port. There is also a route through **Shen'dralas**. Each guide suggests where to go next.
- **Horde dungeon guides for 30-60.** Every dungeon from Gnomeregan to Stratholme has a Horde guide with Horde quests and travel, before, inside and after the run. That includes Forever's Excavation Site, City of Dalaran and Krol'dok Stronghold. Uldaman is two runs, because Jarkal hands out the gem quest in between. The Horde reaches Gnomeregan through Scooty's transporter in Booty Bay.
- **Horde attunements.** New guides cover Onyxia (from Warlord's Command to Blood of the Black Dragon Champion), the Seal of Ascension, Attunement to the Core, the Shadowforge Key and the Key to Scholomance.
- **Horde class quests 30-60.** These include the Whirlwind weapon, Celestial Power, the Felsteed, the Orb of Orahil and Kroshius, Forever's shaman weapon chain (The Tempest's Weapons), Da Voodoo, and every class's Sunken Temple chain. Where the route already passes a class objective, such as the Bloodscalp tusks, the Twisted Totems or the Azshara errands, your class gets a step for it while the quest is in your log.
- **Quest log clean-up.** At 30, 46 and 48 the guide reminds you to drop grey dungeon quests you never ran.
- The new guides are not yet tested in game. Steps that need a check carry a note.

### Quests tab

- **A tidier Quests tab.** The step card is shorter (its instructions use the smaller font) and holds the Previous, Next, Show on map and Hide buttons along its bottom, with the guide's progress on its top line. The Step, Route, Guides, Quest log and Party tabs are one row of choices, so the open one stands out. The Quest log lists your quests as rows with small Show and Track buttons instead of two columns of long buttons, and the clean-up list does the same with a small Abandon button.
- **Guides opens on your level.** Instead of one long list of every guide, Guides now has five views: **Your level** (the guide you're on, the others that fit your level, what's coming up next, dungeons at your level and class quests you can do), **All levels** (every leveling guide by level band), **Dungeons**, **Special** and **Class**. The Guides tab always opens the list, and the search works in every view.

### Fixes

- **Picking a route asks first.** Clicking a guide under Quests > Guides used to switch to it at once, with nothing to say so. It now opens the guide's page, and **Start this route** switches to it and says so in chat. The Route tab starts with a **You are on this route** card (with a **Change route** button, and a short "Started" line right after you switch). The other routes for your level sit below it as guide rows with their levels and progress, so they no longer look like a choice you still have to make. A route's page lists its steps, says how it fits your level (not started yet, outleveled, or how far along you are), and clicking one of its steps no longer moves your step window before you start it.
- **The quest log clean-up note stays read.** The note at the start of a band (Tarren Mill, Alterac and Hammerfall and the others) came back after every /reload or login until you pressed Next again. Next now keeps it passed, and it also counts as passed once you've done a later step of that guide.
- **No flying straight back.** The arrow could send you to a flight point in the next zone to walk the rest (Darkshire to Sentinel Hill for Sven's Camp), then tell you to fly back once you landed. It now points on to the step, with its distance across the zone border.
- **Eastern Plaguelands positions.** Forever redrew the Eastern Plaguelands map. The arrow pointed at the old spots for Tirion Fordring's hut, the Symbol of Lost Honor in Northdale and the Stratholme gate.
- **Krol'dok Stronghold.** Entering it now opens its guide, and each boss is checked off when it dies.
- A level 28 entering a zone that has a later chapter (Duskwood at 30, Hillsbrad at 30) no longer jumps into that chapter past the route's own next guide.

### Alliance quest guide, levels 30-60

- **The route now runs to 60.** About 35 new leveling guides follow on from the Wetlands:
  - **30-40:** Darkshire, Southshore and Alterac, Refuge Pointe, Theramore and the Shimmering Flats, Desolace, Stranglethorn, the Swamp of Sorrows, Arathi and Aerie Peak, then Dustwallow.
  - **40-50:** Desolace again, the Badlands, Stranglethorn and the Swamp, Tanaris, Feralas, the Hinterlands and Un'Goro.
  - **50-60:** Booty Bay, the Searing Gorge, the Blasted Lands, the Plaguelands, Felwood, Feralas, Azshara, Un'Goro, Winterspring and the Burning Steppes, ending in Silithus and Moonglade.
- **Alternate routes for every level.** Each level from 30 to 60 has at least three guides to choose from. They include Forever's **Riverglades** (Farholde Keep, then Sunnyglade and the Twilight's Shroud), **Shen'dralas**, early Stranglethorn, Theramore, the Searing Gorge, the Blasted Lands, Azshara, Winterspring and Silithus.
- **Dungeon checklists for 30-60.** Each dungeon from the Scarlet Monastery to Stratholme has a checklist, including Forever's Krol'dok Stronghold.
- **Class quests 30-60.** These include the Warrior Whirlwind weapon, the Paladin Tome of Nobility, the Warlock Felsteed and Orb of Orahil, Mage Celestial Power, and each class's Sunken Temple chain. Each dungeon checklist recommends itself to the classes whose chains need it.
- **Attunement guides.** New guides cover the Drakefire Amulet (Onyxia), the Seal of Ascension (Upper Blackrock Spire), Attunement to the Core, the Key to Scholomance and the Shadowforge Key.
- **Item notes.** Steps say what to buy and where: Soothing Spices, Elixir of Water Breathing, Thorium Bars and Fine Thread. They also say what to get from a crafter or the Auction House.
- **Quest log clean-up.** At 30 and again in Booty Bay, the guide reminds you to drop grey dungeon quests you never ran.
- The Quests tab now splits 30-60 into three level bands: 30-40, 40-50 and 50-60.
- The new guides are not yet tested in game. Steps that need a check carry a note.

## v0.24.0

### Macros

- **Macros for every talent path.** Each talent path now has its own macro set, built for how that spec plays while leveling: Arms and Fury Warriors, Holy and Protection Paladins, Beast Mastery and Survival Hunters, Assassination and Subtlety Rogues, Arcane and Fire Mages, Demonology and Destruction Warlocks, Discipline and Holy Priests, Elemental and Restoration Shamans, and Balance, Cat, Bear and Restoration Druids.
- **Your macros follow your path.** Set up macros, the level-up refresh, the Macros tab and the level-up banner all use the path you follow. Switch path and the Codex's macros change to the new path's versions in place, on the same buttons and keys. A custom path uses the set of the path closest to your points.
- **Every guide's macros audited and fixed.** Every class's guide macros were checked against WoW: Forever's own spell data:
  - Cast sequences that waited on a cooldown are gone: Paladin's Judgement and Holy Strike, Mage's Frost Nova, Hunter's Aimed Shot, Shaman's shocks, Rogue's Kick and Gouge.
  - Lines that could never fire are fixed: Frost Mages lost Fire Blast once Ice Lance arrived, so targets that weren't frozen had no finisher.
  - The Rogue's builder and finisher now sit on two buttons, so a miss or a crit no longer finishes at the wrong count.
  - The Warrior's Bloodrage tips now say when it really fires.
- **Smarter buttons.**
  - Heals go to whoever you hover, else your friendly target, else whoever your enemy is attacking, else you.
  - Fight buttons pick the next enemy after a kill.
  - Openers know Stealth and Prowl.
  - Pet buttons know whether your pet is out, dismissed or dead.
  - Mana gems and Healthstones are made out of combat and used in combat.
  - Interrupts stop your own cast first.
  - Cooldowns that must land first, like Cold Blood, Presence of Mind or Nature's Swiftness, get their own Burst button, so they never block your main attack.
- Every new macro has tips: what each press does and when a new piece joins.
- Macros made by an older Codex still update in place, even when WoW: Forever doesn't load your saved settings.

### external UI

- **The Codex takes on external UI's look.** With external UI installed, the Codex window, the step window, the macro copy box, the level-up banner and the trainer, vendor, crafting and talent cards use its window frame, dark panels, close button and page arrows, your accent colour and your UI font. The parchment cards become its dark panels.
- It's on whenever external UI is installed. Turn it off for the Codex in external UI's options (skin settings > Window Skins > Third-Party Addons), or pick Forever (teal) or Codex (gold) in the Codex's Settings > Theme: that pick is kept for as long as external UI is installed.
- Change your accent colour in external UI and the Codex follows straight away.

### Party play

- **Your whole party in the step window.** Everyone in your party gets a row: on your step (with their kill or loot count), how many of your steps ahead or behind they are, in another guide, offline, or not sharing a step. The heading says when you're all on the same step, and the compact step window sums it up in one line. Party members need the Codex to share their step.
- **Quests > Party.** A card for each party member with their guide, their step, their live count and when you last heard from them. When you're in different guides, Follow their guide switches yours in one click.
- **Quests one of you is missing.** The Party tab lists the guide quests a party member has that you don't, with Ask to share (their Codex offers it to you), and the ones you have that they don't, with Share.
- **Quest sharing is on by default.** A guide quest you accept is offered to party members who don't have it yet. It waits a moment, so two of you taking it together don't get each other's offer. Turn it off in Settings > Party.
- **Catch-up cues.** The step window says when someone is 3 or more steps behind you, and a soft chime plays when the last of you reaches the same step. Settings > Party > Ping sound picks the sound (Soft chime, Party invite or Ready check) and plays it so you can hear it.
- **Party chat lines, like quest tracker's.** Optional lines in party chat for the steps you finish, the quest items you pick up (with your count), finished objectives and quests that are ready to turn in. At most one a second, never in a raid, and what quest tracker already says in party chat is left to it. Each one is off until you turn it on.
- **Every party option in the guide setup card**, next to the same switches in Settings > Party and Quests > Party.
- **Steadier sync.** Your step goes out again every minute, so a long kill step no longer drops you from your partner's window, and going Back to look at an earlier step no longer tells the party you're behind.

## v0.23.1

### Quest guide

- **A smooth arrival bounce.** When you reach a step, the arrow turns into the step's icon and bobs. It used to jump at the top of every bounce; now it rises and falls in one smooth motion.
- **Sharper step icons.** The pickup !, the turn-in ?, the sword, the loot bag and the flight, hearth, vendor and trainer icons now use the game's own high-resolution art, picked to fit your screen, so they stay crisp from 1080p to 4K. They show on the arrow, in the step window and on the minimap and world map. Hearth and bind steps now show a hearthstone.
- **Smoother glows.** The gold ring around your destination on the flight map pulses smoothly. The arrival ring, the minimap pin's ring and the level-up banner no longer flash as they fade out.

## v0.23.0

### Talents

- **A talent path for every spec.** Besides the Codex guide's own build, every class now has a recommended leveling path for each of its three trees, even the ones that aren't the fastest to level with: Arms and Fury Warriors, Fire and Arcane Mages, Holy and Protection Paladins, Discipline and Holy Priests, and so on. Druids get Feral Cat, Bear tank, Balance and Restoration next to the guide's Feral. They're built from the Forever guides published since launch and checked point by point against the game's own trees.
- **Your own custom path.** Pick Custom, start from any path, from the talents you already have, or from nothing, and click the tree to place each point in level order. The Codex checks the game's rules as you go (points per row, prerequisites, ranks) and says why a talent isn't open yet. Undo and Clear are a click away.
- **Share codes.** Copy your custom path as a short code and paste it on another character, or back in if you ever lose it.
- **A new Talents tab.** Path cards at the top with each path's role and its split at 60, then the full game tree for all three trees side by side with your path filled in to the level you're viewing, prerequisite lines and every point in order. Click a talent for its tooltip and every point your path puts into it.
- **Everything follows your path.** This Level, the level-up banner and chat line, the minimap tooltip and the outline in your talent window all show your path's point. The trainer list follows it too: an Arms Warrior sees Mortal Strike ranks instead of Shield Slam. Macros and tips stay with the Codex guide.
- **Remembered per character.** Your choice is saved. If WoW: Forever doesn't load your saved settings, the Codex picks the path that the talents you've already spent follow.

### Horde quest guide

- **Smoother loops from 30 to 60.**
  - The Horde route was checked chapter by chapter for back-and-forth walking.
  - Gadgetzan, Booty Bay, Silithus's Cenarion Hold and the Riverglades' ring fights are each one sweep now.
  - Pickups you used to come back for are taken on the first visit: Enemies in the Water, Thundering Hearts, Super Sticky, Nafien's quest in Felwood.
- **Quests the guide missed.**
  - Stranglethorn's hunting quests and Weed Whacked, The Severed Head, Sunken Treasure, News for Fizzle.
  - Noggenfogger Elixir, Fuel for the Zapping, Locked Away, the Jeremiah chain in the Plaguelands, the Riverglades side quests.
  - A few quests started by items you find.
- **Cozy Sleeping Bag for the Horde.** A new special guide for the chain that ends with the sleeping bag (up to 3% bonus XP): it starts at the burned watchtower south of Camp Taurajo. The Camp Taurajo chapter offers it.
- **Ruins of Lordaeron.** The New Plague is only offered after Apothecary Renferrel's three-part A Recipe For Death, so the dungeon guide now runs that chain first.
- **Buy it before you go.**
  - Quests that need a bought item say so at the step before the trip: the Southshore Stout that gets you past the Syndicate in Strahnbrad, the Blasted Lands reagents, Gorilla Fangs, Silk Cloth, the Mithril Casing, Gregan's bait.
  - Auction House items are optional steps.
- **Dungeons at the right moment.**
  - Zul'Farrak, Krol'dok, City of Dalaran, Razorfen Downs, Sunken Temple, Scholomance, Stratholme and Upper Blackrock Spire are offered at the steps that lead into them.
  - The Scholomance key guide works with Thunder Bluff's call to arms too.
- Elite quests ask first (see Elite quests below): King Bangalash, Gorlash, the Bloodsail captains, the Swamp Talker, Vile Priestess Hexx, Hitah'ya the Keeper, Overseer Maltorius, Marez Cowl and Or'Kalar.
- Class objectives on the route sit where they add the least walking.
- The quest log stays at 20 or fewer with every dungeon planned.

### Alliance quest guide

- **Smoother loops from 1 to 60.**
  - The whole Alliance route was checked chapter by chapter for back-and-forth walking, like the Horde's.
  - Fixed: Brother Anton in Nijel's Point, the troll tablets in Stranglethorn, the Badlands buzzards and the Sign of the Earth, Torwa's chain in Un'Goro, the Slag Pit in the Searing Gorge, Silithus in one sweep (Bronzebeard's Encampment once), Deadwood of the North and Salfa in Felwood, Are We There, Yeti? in Winterspring.
  - A Refuge Pointe to Southshore flight replaces a long ride; Felwood starts with a hearth to Ironforge.
- **Chains that never showed now work.** Stranglethorn's Nesingwary hunts, Colonel Kurzen, Troll Witchery, Ansirem's Key, Sunken Treasure, ... and Bugs, Goblin Sponsorship and Rhapsody's Kalimdor Kocktail had hand-ins in the forties but no pickup. The thirties now give them. Reassignment is handed in at Stormwind Keep instead of riding in your log to 60.
- **Riverglades fixes.** Several quests came in an order the game doesn't offer them in; the Riverglades chapters now follow the game's chains, with corrected spots and the shopping steps.
- **Quests the guide missed.** Supply and Demand and Some Assembly Required, Hemet Nesingwary, Talk of the Town, This Light of Mine, Crystal in the Mountains, Anyone Can Cook, Parts for Kravel, Sword in the Slime, Stranglethorn Fever, the Talrendis Point quests, Alien Ecology, Lost!, Chasing A-Me 01, Better Late Than Never, Chillwind Horns, Locked Away, Are We There, Yeti? part 3 and more in Silithus.
- **Dungeon guides:** Power Stones (Uldaman), The Ancient Egg and The God Hakkar (Sunken Temple), A Taste of Flame (Blackrock Depths), The Argent Hold (Stratholme), Gnome Improvement (Gnomeregan) and Return to the Hinterlands (Zul'Farrak). Steps that lead into a dungeon offer its guide.
- **Buy it before you go.** Stormwind Seasoning Herbs for Chef Grual, Hillman's Cloak, water breathing, a Moonsteel Broadsword, Silk Cloth, the bloodmage parts, the Mithril Casing, Gregan's bait and more say where to get them before the trip.
- **Class objectives on the route** for Warriors, Mages, Warlocks, Hunters, Priests and Rogues from 36 to 57 (Cyclonian's tusks, the Desolace orbs, the Blasted Lands and Azshara quests, the Ichor of Undeath), shown only to that class while the quest is in your log. Three early ones moved to where they cost the least walking.
- The quest log stays at 20 or fewer with every dungeon planned.

### Elite quests (both factions)

- **The guide asks before an elite quest.** When the route reaches the pickup of a quest whose target is an elite, the step window says so and asks: **Take it** keeps the quest on your route, **Skip** passes it and the quests that need it. Back asks again.
- The Quests tab's Step view has the same Take it and Skip it buttons, for controller players.
- Your choice is kept for your character. If WoW: Forever doesn't load your saved settings, the guide just asks again.
- **Settings > Elite quests** (also on the guide setup card): Ask (the default), Always take or Always skip.
- A quest already in your log is never asked about.
- Alliance elite quests include Hogger, Vagash, Oakenscowl, Stonewatch Keep's Tharil'zun and Gath'Ilzogg, Morbent Fel, Mor'Ladim, Fozruk, Colonel Kurzen, King Bangalash, King Mukla, Overseer Maltorius, the black dragonkin of the Burning Steppes and High Chief Winterfall.

### Step window

- **See up to 10 steps ahead.** Up next can now list up to 10 of the next steps (it was 5), and it carries on into the next guide, naming it where it starts. Before, it stopped at the end of the current guide. Pick 2, 5 or 10 on the setup card's new Steps ahead row, or any number from 0 to 10 in Settings > Steps shown ahead. The default is still 2.
- **It shows up on a new character.** The intro cinematic (and Alt+Z) hides the game's interface. The step window took that as you closing it and stayed hidden until you showed it in the Quests tab; it now comes back with the interface.
- **NPC portraits load.** A portrait used to give up after one second and show the step's icon (a "?") when the game hadn't loaded that NPC yet. It now keeps trying and shows the NPC once it loads, and targeting the NPC shows it at once.
- "Also on this loop" is now **While you're here**.

### Minimap button

- **Left-click** opens or closes the Codex. **Right-click** shows or hides the step window (Settings is a tab in the Codex). The addon compartment entry works the same way.

### Quests tab

- A fresh character no longer sees a few percent on guides it hasn't started. Forever lists flight points as already known, and those flight path steps counted as done. A guide now counts nothing until you've done one of its quests.

### Quest rewards

- **The best-selling reward waits for slow prices.** When the game hadn't loaded a reward's price yet, the Codex gave up on it after a second and a half, so the coin could land on a cheaper reward. It now waits up to 3 seconds. If a price still hasn't loaded, chat names that reward instead of saying the marked one sells for the most.
- **Ties say so:** "Mail Vest sells for the most (4s 50c), tied with Cloth Gloves."
- Closing the quest window while a price was still loading no longer prints the line afterwards, and opening it again quickly no longer prints it twice.
- `/codex debug` shows what the last reward choice read: each reward's price and which one got the coin.

## v0.22.0

### Step window

- **Colour-coded steps.** Each step shows what it asks of you in a chip before its title, and the title and a stripe down the left take its colour: pickups gold, turn-ins green, kills red, collecting orange, travel blue, dungeons purple. Travel chips say Fly, Flight path, Boat, Hearth or Bind, and a step without a name shows the first sentence of its instructions as its title.
- **Goals you can read at a glance.** Every objective has a bar that fills as you go, and a finished one says "done". The quests you can work on along the way get bars too.
- **Up next with distances.** Each coming step shows its icon and how far away it is ("340 yd"), or its zone when it's elsewhere, and the distance counts down as you move.
- **Turn-in XP.** A turn-in shows the XP it gives ("+2,100 XP") and "levels you up" when it will.
- **NPC portraits.** A small 3D portrait of the quest giver, the NPC you turn in to, or the creature you're hunting sits beside the step's title (Settings > Show the NPC portrait).
- **New buttons.** A wide Next step button in the theme's colour, with small Back, Quests and Hide buttons around it.
- **Made for smaller screens.** Shrink the window to as little as 50% (Settings, the guide setup card, or Ctrl+mouse wheel over the window), turn down its background, let it fade while you fight (the mouse over it brings it back), or switch to compact mode with the button in its corner: just the step, its count or distance, a progress bar and the buttons.
- **Progress you can feel.** A completion bar under the step counts the guide's steps (hover it for the quests turned in too), a goal that moves on flashes, and a step the game finishes glows and plays a sound.

### Arrow, minimap and world map

- **An arrow that says you're on course.** It turns green as you head for the step, stays gold with the step off to your side and goes red when it's behind you (Settings > Colour the arrow by direction).
- **Move the arrow anywhere.** Drag it, Ctrl+mouse wheel over it to resize it, or lock it; when you arrive, the step's icon bobs over a gold ring.
- **The route on your minimap.** Pins for the current and next two steps, a dotted line from you to the step that bends through tunnels and caves, an arrow on the rim when the step is off the minimap (it steps aside for the game's own waypoint arrow), and tooltips on hover.
- **The route on your world map.** Numbered pins for the current and next steps that keep their size as you zoom, and a dotted line from you to the step (on or off in Settings and the guide setup).
- The map pin keeps following your steps after a /reload.

### Quests tab

- **A new layout.** The current step sits at the top with its buttons, and the rest is split into Route, Step, Guides and Quest log.
- **A clearer guide setup.** Choices light up when they're on: pace, dungeons, the automation helpers, the map lines, the step window's size and compact mode, and the vendor helpers.
- **Guides as quest-log rows.** Each guide shows a progress bar and one tag (Current, Suggested, Side, Later, Done, Outleveled), and level bands fold away.
- **What you get.** Special chains and class quests say what they give you, from the Cozy Sleeping Bag's bonus XP to the attunements and the class spells.
- A dungeon run you finished before its guide could see you enter no longer leaves the guide stuck on its entry step.

### Level-up banner

- The level-up banner always closes by itself after 8 seconds, even with the cursor on it. With a controller the hidden cursor sits in the middle of the screen, so the banner used to stay up.

### Vendors

- **Junk and repairs.** At a vendor the Codex sells your grey items (never quest items or the Hearthstone) and repairs with your own money. Both can be turned off in Settings or the guide setup; hold Alt as you open the vendor to skip them once.
- **A shopping card.** When a coming step needs something this vendor sells, a card lists it with one Buy button.
- Selling and repairing now wait for the vendor window: in Forever it opens a moment after the vendor does, and the Codex used to give up before its first sale, so nothing was sold or repaired. `/codex debug` says what the last vendor visit did.
- Grey items now sell: the Codex read item prices the old way, which Forever doesn't answer, so no grey had a price. The same fix brings back the coin on the best-selling quest reward and your bag items in the Enchanting tab's disenchanting list.

### Stats and pace

- **A Stats tab.** Headline tiles, your level splits as bars, gold earned and spent by source, activity and zones, for this session or for the character.
- **Pace you can trust.** The This Level card reads your saved stats, so a /reload keeps the level's time and counts, with an XP bar showing your rested XP and your last levels. Kills are counted in every client language.

### Routes

- **Duskwood:** Seasoned Wolf Kabobs now shows on the Ira's Dagger hunt and in the spider woods, where its wolf flanks also drop.

## v0.21.1

### Alliance quest guide, levels 30-60

- **The route now runs to 60.** About 35 new leveling guides follow on from the Wetlands:
  - **30-40:** Darkshire, Southshore and Alterac, Refuge Pointe, Theramore and the Shimmering Flats, Desolace, Stranglethorn, the Swamp of Sorrows, Arathi and Aerie Peak, then Dustwallow.
  - **40-50:** Desolace again, the Badlands, Stranglethorn and the Swamp, Tanaris, Feralas, the Hinterlands and Un'Goro.
  - **50-60:** Booty Bay, the Searing Gorge, the Blasted Lands, the Plaguelands, Felwood, Feralas, Azshara, Un'Goro, Winterspring and the Burning Steppes, ending in Silithus and Moonglade.
- **Alternate routes for every level.** Each level from 30 to 60 has at least three guides to choose from. They include Forever's **Riverglades** (Farholde Keep, then Sunnyglade and the Twilight's Shroud), **Shen'dralas**, early Stranglethorn, Theramore, the Searing Gorge, the Blasted Lands, Azshara, Winterspring and Silithus.
- **Dungeon checklists for 30-60.** Each dungeon from the Scarlet Monastery to Stratholme has a checklist, including Forever's Krol'dok Stronghold.
- **Class quests 30-60.** These include the Warrior Whirlwind weapon, the Paladin Tome of Nobility, the Warlock Felsteed and Orb of Orahil, Mage Celestial Power, and each class's Sunken Temple chain. Each dungeon checklist recommends itself to the classes whose chains need it.
- **Attunement guides.** New guides cover the Drakefire Amulet (Onyxia), the Seal of Ascension (Upper Blackrock Spire), Attunement to the Core, the Key to Scholomance and the Shadowforge Key.
- **Item notes.** Steps say what to buy and where: Soothing Spices, Elixir of Water Breathing, Thorium Bars and Fine Thread. They also say what to get from a crafter or the Auction House.
- **Quest log clean-up.** At 30 and again in Booty Bay, the guide reminds you to drop grey dungeon quests you never ran.
- The Quests tab now splits 30-60 into three level bands: 30-40, 40-50 and 50-60.

### Horde quest guide, levels 30-60

- **The Horde route now runs to 60.** 27 new leveling guides follow on from Thousand Needles:
  - **30-40:** Tarren Mill, Alterac and Hammerfall, the Shimmering Flats, Desolace, Grom'gol and Nesingwary, Brackenwall Village, Alterac and Arathi again, then Kargath.
  - **40-50:** Grom'gol, Stonard, Desolace, Gadgetzan and Brackenwall, Camp Mojache, Booty Bay and the southern jungle, the Swamp of Sorrows, Lost Rigger Cove, Revantusk Village, then Feralas and Un'Goro.
  - **50-60:** the Blasted Lands, the Searing Gorge and Burning Steppes, Azshara, Felwood, Un'Goro, Winterspring, the Plaguelands (the Bulwark, Tirion Fordring, Darrowshire and Northdale), then Moonglade and Silithus, ending with Calm Before the Storm in Orgrimmar.
- **Alternate routes for every level.** Each level from 30 to 60 has at least three guides to choose from, the main route included. The alternates include early Stranglethorn, Desolace or Dustwallow, the Badlands before Arathi, the Searing Gorge, the Blasted Lands and Un'Goro in the late 40s, and other orders through the 50s. Forever's **Riverglades** has three Horde routes from **Rog'mar**: the Plains, Bolder'ok and the Twilight's Shroud, and the Eastsea pirates out of Powderfuse Port. There is also a route through **Shen'dralas**. Each guide suggests where to go next.
- **Horde dungeon guides for 30-60.** Every dungeon from Gnomeregan to Stratholme has a Horde guide with Horde quests and travel, before, inside and after the run. That includes Forever's Excavation Site, City of Dalaran and Krol'dok Stronghold. Uldaman is two runs, because Jarkal hands out the gem quest in between. The Horde reaches Gnomeregan through Scooty's transporter in Booty Bay.
- **Horde attunements.** New guides cover Onyxia (from Warlord's Command to Blood of the Black Dragon Champion), the Seal of Ascension, Attunement to the Core, the Shadowforge Key and the Key to Scholomance.
- **Horde class quests 30-60.** These include the Whirlwind weapon, Celestial Power, the Felsteed, the Orb of Orahil and Kroshius, Forever's shaman weapon chain (The Tempest's Weapons), Da Voodoo, and every class's Sunken Temple chain. Where the route already passes a class objective, such as the Bloodscalp tusks, the Twisted Totems or the Azshara errands, your class gets a step for it while the quest is in your log.
- **Quest log clean-up.** At 30, 46 and 48 the guide reminds you to drop grey dungeon quests you never ran.

### Leveling guides 1-30

- **Fewer trips back and forth.** Every leveling guide from 1 to 30, Alliance and Horde, was checked for pickups taken only after you had walked past their objectives, and for hubs visited twice when once would do. Kharanos, Auberdine, Darnassus, Menethil Harbor, Lakeshire, Thunder Bluff, northern Durotar and the Sepulcher are now single passes. Darnassus alone drops from about 3,800 to 1,700 yards of walking.
- **Quests the guides missed.** About 25 quests are now on the route, among them Uncovering the Past and Ormer's second hunt at the Wetlands dig, Daily Delivery, Report to Ironforge, One Shot. One Kill., Gerenzo's Orders, Stop the Spread, A New Ore Sample, The Weathered Grave, Traditions of the Bluff, and the Camping 101 gathering lessons. Group quests such as Chol'aruk and the Goaz Warder are optional.
- **The Wetlands dig in one visit.** In the 20-25 Wetlands guide, Prospector Whelgar's Uncovering the Past is taken when you arrive, next to Merrin, and the fragments you pass on the way to the raptors count. Ormer's second hunt and the rest of the fragments share the dig.

### Step window

- **A cleaner step window.** Quest objectives are now a checklist under the step's instructions, each on its own line with its count on the right ("Mottled Raptor slain ... 2/10"); the count turns gold once you've started and a finished goal gets a green tick. Quests you can work on during the same trip sit under **ALSO ON THIS LOOP**, goals the route passed under **ON THE WAY**, and the next steps under **UP NEXT**, each with its own heading. A quest's place in its chain sits under the step's name, and warnings (full quest log, level too low, elites nearby) stand out in their own colours. The Quests tab's step card lists one objective per line too.

### Fixes

- **Eastern Plaguelands positions.** Forever redrew the Eastern Plaguelands map. The arrow pointed at the old spots for Tirion Fordring's hut, the Symbol of Lost Honor in Northdale and the Stratholme gate.
- **Krol'dok Stronghold.** Entering it now opens its guide, and each boss is checked off when it dies.
- A level 28 entering a zone that has a later chapter (Duskwood at 30, Hillsbrad at 30) no longer jumps into that chapter past the route's own next guide.
- **Fly steps finished too early.** In many Horde guides and in the new 30-60 guides, a "Fly to" step counted as done as soon as you reached the flight master you leave from, so the flight map didn't mark the flight and auto-fly didn't take it. Every Fly step now stays current until you land.
- **The 26-30 Wetlands guide after the 20-25 one** listed Howin's quests, Blisters on the Land, War Banners and more under Missed quests and sent you to Stormwind. It now starts at Howin.
- **Assessing the Threat** in Redridge pointed at a camp with no Poachers. It now points at the south camp.
- **Silverpine:** Wild Hearts and Wild Eyes had no hunting step, so the guide sent you to the turn-in empty-handed. Ivar the Foul now waits for Return to Quinn (Again).
- **Moonglade (Alliance):** the guide named the druid-only flight point at Sindrayl instead of the Moonglade one.

## v0.20.1

### Quest guide

- **The flight map lights up the guide's flight master.** When you open a flight map, the flight point to fly to turns yellow inside a pulsing gold ring, instead of having the Codex badge beside it, and the line at the top still names it. Click it as usual.
- **Auto-fly is easier to find.** The travel automation setting is now Settings > **Auto-fly: take the guide's flights and binds** (the guide setup's **Auto-fly and bind**). It is still off by default.

### Fixes

- **The flight map marks the flight the arrow names.** When the arrow said "Fly to" a zone's flight hub, such as Menethil Harbor from Ironforge for Ironbeard's Tomb, the flight map marked nothing and auto-fly didn't fly: the trip planner measures walks as a straight line, over mountains too, and only its own trips were marked. The hub's flight now lights up, and auto-fly takes it.
- **No more "LevelingCodex has been blocked from an action only available to the Blizzard UI".** For the dungeon boss steps the Codex switched the combat log on or off at every loading screen and zone change: logging in, a /reload, flying over a zone border, being sent to a graveyard. WoW: Forever doesn't let addons touch the combat log, so the game blocked it every time. Bosses now tick off from the game's encounter events only, and a rare without one is passed with Next.
- **Binds are yours to accept.** With Settings > Auto-fly: take the guide's flights and binds on, the Codex still picks the innkeeper's bind option, and you accept the game's popup. Accepting or closing a game popup from an addon risks the same block.
- **Trip planning when your speed is hidden.** The trip planner read your speed, which WoW: Forever sometimes hides from addons, and failed every moment it was hidden (a Lua error in the background). It now plans at walking speed when your speed is hidden.
- The key bindings no longer log "Binding header LEVELINGCODEX was attempted to be loaded more than once" at every login and /reload.
- **If the game ever blocks the Codex again**, the Codex says in chat which part of it was blocked, and /codex debug lists it, so it can be fixed quickly.

## v0.20.0

### Quest guide: flights and dungeons

- **Trips through flight masters.** For a long trip the arrow now leads to a flight master when flying is quicker, for example "Fly to Lakeshire from Sentinel Hill" with the distance to the flight master, and "talk to the flight master" once you're there. It only uses flight paths you have, and it works inside one zone too, such as Crossroads to Ratchet.
- **The flight map marks the guide's flight.** When you open a flight map, the Codex badge sits on the flight to take and a line names it. With Settings > Take the guide's flights and binds on, the Codex takes that flight for you (Alt holds it back), not only on Fly steps.
- **Flight paths you don't have.** If the flight master closest to you is one you haven't talked to, the arrow says to learn that flight path and fly on. A flight master you don't have close to the way is visited first so you pick up the flight path (Settings > Lead me to flight paths I don't have). This starts once the game has listed your flight paths, or after you open a flight map.
- **Nearest flight master.** Quests > **Nearest flight master** points the arrow at the closest one, until you open a flight map or press **Back to the step**.
- **Dungeon ahead.** Dungeon quests no longer hide behind a setting. Before the first quest of a dungeon run, the route stops at a Dungeon ahead step: the run's levels, how many quests on your route need it, and whether it's recommended for you. **Plan** (for example **Plan The Deadmines**) adds the run and its quests to your route; **Skip** leaves the run out. Back returns to the choice, and Quests > Guide library > Dungeons can still change it. The Quests tab has both buttons for controllers.
- **Find a group.** When a planned run is ready, the step text starts with "Find a group for" and the dungeon's name until you go.
- **Boss by boss inside a dungeon.** Inside a dungeon the step window now walks its bosses in order, one step each with the tip for the fight, and the target button targets the boss. A boss ticks off when it dies (the game's encounter events, or the combat log for rares), and Next passes a rare that isn't there. Your quests for the run show under the boss as "On the way", and the item button still offers their quest items.
- **The guide opens when you zone in.** Entering a dungeon the Codex has a guide for switches the step window to it, even if you didn't press Run. Dying and running back in keeps the bosses already down (Settings > Open a dungeon's guide when you enter it).
- **The way in.** The arrow now leads through the Deadmines tunnels, the Wailing Caverns cave and the passage down to the Hall of Thanes, point by point, to the portal. The Deadmines tunnel quests point to their undead and to Foreman Thistlenettle.
- Boss lists now match the game's encounters: Lorgus Jett joins Blackfathom Deeps, the Horde's Ruins of Lordaeron adds the rare Lordaeron Captain, and City of Dalaran and Scarlet Monastery are now recognised when you enter them.
- New settings: Plan trips through flight masters, Lead me to flight paths I don't have, and Open a dungeon's guide when you enter it (all on).

### Quest guide, tier 2

- **Guide setup.** A new character gets a quick setup in the Quests tab: Fastest or Every quest, recommended dungeons or none, and the auto-accept, auto turn-in and flight helpers. The step window offers "Set up the guide" until you press Done, and Quests > **Guide setup** opens it any time.
- **Watch out here.** The step window names hostile elites and rares close to the current step, such as the Defias elites around the Moonbrook mine, until you outlevel them (Settings > Warn about elites and rares near the step).
- **Party play.** Party members who use the Codex see each other's current step in the step window, with how far ahead or behind they are. Two options, off by default: share guide quests with your party when you accept them, and say your flights in party chat.
- **Your pace.** The This Level tab shows your XP per hour this session, about how long the next level takes at that pace, and this level's XP from quests and kills, with quests, kills and deaths. Finished levels are listed with their times.
- **Arrival time and flight timer.** The arrow shows about how long until you reach the step while you're moving. In flight it shows where you're going and how long you've flown, and once a flight has been timed, about how long is left.
- **Show on map, report a step.** Quests > **Show on map** opens the world map where the step is. **Report this step** copies what the guide sees (your position, the step and your quest log) for a bug report.
- **Steps shown ahead.** Settings > Steps shown ahead lists 0 to 5 of the next steps in the step window (2 by default).
- **Quest tracker.** The current step's quest goes on the game's objective tracker. Quests you track yourself are left alone (Settings > Track the step's quest in the quest tracker).
- **Why a step was skipped.** Hovering a step in the route list says why it isn't the current one: turned in, passed with Next, grey for your level, the follow-up already started, or needed for a later quest.
- **Hearthstone cooldown.** A hearth step says when your hearthstone will be ready, and the arrow leads you by road or flight while it's on cooldown.
- **More kinds of steps** for the guides: collecting or buying items (done when your bags hold them), abandoning a quest, goals to pick up on the way, waypoints that loop through a spread-out area or lead to the nearest of several spots, and steps that only apply below a level, with a profession, or depending on another quest.

### Alliance quest guide

- **Warriors: Fire Hardened Mail's fangs at Thelgen Rock.** The Leech and Cave Stalkers you kill for Alchemical Hazards' gland also drop the 50 Scorched Spider Fangs, so with Fire Hardened Mail in your log the Wetlands guides add a step to collect them there. Other classes, and Warriors without the quest, don't see it.
- **Class quests on the way.** Where the route already passes a class objective, your class now gets a step for it while the quest is in your log: Shaman reagents and waterskins (Dwarf and Horde), Druid pendant halves, Cliffspring sample, Lunar Fungus and Lunaclaw, Rogue lockboxes, Klaven's Tower, Sethir and the Southsea treasure, Warlock Surena and the Heartswood, and Horde Warrior scales and antennae. Other classes, and players without the quest, don't see them.
- Fixed: with Settings > Show optional quests on, the step window could ask you to turn in a quest you never took, such as Unrequited Love (Hollee's note from Darkshore) in Menethil. Optional turn-ins and objectives now show only while the quest is in your log.

## v0.19.0

### quest tracker compatibility

- **Works side by side with quest tracker.** While quest tracker's own auto-accept or auto-complete is on, the Codex leaves those quests to quest tracker, so the two never pick different quests from one NPC. Settings says so under each tickbox.
- **One key holds both back.** quest tracker's key (Shift by default) now stops the Codex's auto-accept and auto-turn-in too. Alt now also stops the quest window, not just the NPC's list.
- **The step window sits beside external quest tracker** until you drag it somewhere, on the side facing the middle of the screen, and follows the tracker when you move it.
- **Last-mile arrow with quest database.** With quest database installed (quest tracker needs it), the arrow leads to the nearest mob or object you still need once you reach a kill or collect step's camp, for example "Kobold Vermin - 42 yd". Items lead to whatever drops them. Turn it off in Settings > Point the arrow at the nearest objective (quest database).
- **The last-mile arrow skips a spawn you just cleared** for 90 seconds, so it leads on to the next mob instead of back to an empty spot. It also works on clients in other languages, keeps the arrow on screen when the step window sits high, and checks quest database once more if it wasn't ready at login.

### Alliance quest guide

- **Early Wetlands (20-25) rebuilt around Menethil Harbor.** The chapter now starts where the Auberdine ship lands: two short coast loops, then one trip east and back along the road. That trip covers the Green Belt, Thelgen Rock, the Mosshide camps, Ironbeard's Tomb and then the Whelgar dig. It adds quests already on the way: Alchemical Hazards, Digging Through the Ooze, the Excavation Team delivery, The Third Fleet, the statuette's Forever follow-up for Captain Stoutfist, The Greenwarden, and Hollee's note when you carry it. That's 19 quests instead of 12, with less walking.

### Quest guide helpers

- **Map pin.** The current step gets the game's own map waypoint, so it shows on your world map and minimap. A waypoint you place yourself is never replaced (Settings > Pin the current step on the map).
- **Corpse arrow.** As a ghost, the quest arrow leads back to your corpse ("Your corpse - 120 yd"), then returns to your step once you're alive.
- **Target quest mobs.** On objective steps the target button now targets the creatures the quest needs, for kills and for drops near the step, so you can bind it to a key and pull the next one. It still targets the quest giver on pickup and turn-in steps.
- **Hearthstone on the item button.** Hearth steps put your Hearthstone on the item button when it's set to the step's town.
- **XP to go.** "Level up" steps show your XP, how much is left, about how many kills that is (from your last kills), your rested XP, and the XP waiting in finished quests in your log. A grind step can now stop partway through a level.
- **Flights and binds for you (optional).** Settings > **Take the guide's flights and binds**: at a flight master on a Fly step the Codex takes the step's flight, and at the step's inn it sets your hearthstone. Off by default, and Alt holds it back.
- **Quest log cleanup.** Quests > Guide library lists quests no guide of yours uses and grey quests worth little XP, each with an Abandon button that asks twice. The full-log warning points there.
- **Best-selling reward.** When a quest offers a choice, a coin marks the reward that sells for the most and chat names its price. The Codex never picks for you (Settings > Mark the best-selling quest reward).

### Class trainer

- **What to train.** At your class trainer a card above the window lists the guide's spells you can learn now, their total cost and anything else on offer, or your next visit when there's nothing to train. It never buys anything (Settings > Class trainer).

### Forever hotfixes (November 5-10)

- **Blacksmithing:** Coarse Grinding Stone now gives points up to 90, so the 65-80 and 80-95 steps list it as a cheap alternative.
- **Enchanting:** the Arcane Salvager camp object needs a Runed Golden Rod (was Truesilver), and its disenchanting bonus now works for lower-level enchanters.
- **Cooking:** the Journeyman Campfire places from Cooking 90 (was 140).
- **Engineering:** Iron Grenades sell for only 1s 25c now, so the step says to use them.
- **Fishing:** the Fishing Rack's lure fix, and Blizzard's note that some "There is no loot" errors remain.
- **Zephras Isle:** Camping 101: Herbalism is now handed in to Halassa Fernbreeze in Shen'dar Village, not in Valanaar.
- **Razorfen Kraul:** Lonebrow's Journal has moved a little down the road, and the step says so.

## v0.18.0

### Horde quest guide (new)

- **Horde levels 1-30.** The step window, arrow and Quests tab now guide Horde characters. Every Horde race starts in its own zone and joins the shared route at the Crossroads:
  - Orcs and Trolls: Valley of Trials, Sen'jin and Razor Hill, northern Durotar and Orgrimmar.
  - Tauren: Camp Narache, Bloodhoof Village and Thunder Bluff.
  - Undead: Deathknell, Brill and the Undercity, then Silverpine Forest.
  - Skyborne (Windshaper): Zephras Isle with the Windshaper chains and the Shaman totem quests, then the airship to Mulgore, Thrall in Orgrimmar and the Crossroads.
  - Everyone: the Crossroads and the northern and southern Barrens, Sun Rock and Camp Taurajo, Zoram'gar, then the Sepulcher, Hillsbrad, Stonetalon, Ashenvale (Splintertree) and Thousand Needles to Freewind Post. Shimmering Flats is an alternate at the end.
- **Forever content included:** the new starting-zone quests, Camping 101's Cooking intro (other professions are optional), the Orc Mage and Troll Warlock class letters, Forever's new quests in Durotar, the Barrens, Stonetalon and Ashenvale, and Orgrimmar's city errands.
- **Horde dungeon checklists:** Ragefire Chasm, Ruins of Lordaeron, Wailing Caverns, Shadowfang Keep, Blackfathom Deeps and Razorfen Kraul, with their Horde quest chains before, inside and after the run, and bosses in order. Planned runs add their solo pickups to the route.
- **Tirisfal and Silverpine alternate** for Orcs, Trolls, Tauren and Skyborne at 12-15: the zeppelin to Brill, the Undercity flight path, the Silverpine quest loop and back to the Crossroads. Offered at the end of Durotar, Mulgore and Zephras Isle beside the Barrens.
- **Tighter loops:** the Crossroads arrival, Freewind Post, Thunder Bluff and several starting-zone hubs are now one pass each, and northern Durotar no longer doubles back for Fizzle Darkstorm.
- Fixed: Undead objective steps in Deathknell, Tirisfal and Silverpine pointed the arrow at Elwynn Forest.
- **Horde class quests to 30**, inline where they sit on the route and as class guides in the Quests tab otherwise:
  - Warrior: Defensive Stance, Forged Steel, Agamand Heirlooms, the Field of Giants trial, the Brutal armor set, Berserker Stance.
  - Paladin (Undead): Redemption, Lumina Windsinger, Wolfsbane.
  - Hunter: Taming the Beast for Orcs and Trolls.
  - Rogue: the Orgrimmar chain, Lockpicking, Poisons, Tools of the Trade, the Horn of Xelthos, Ravenholdt, Syndicate Sabotage, the Eye of Bhossca.
  - Priest: Hex and Touch of Weakness, Shadowguard, Dark Sacrifice.
  - Mage: Study, Ju-Ju Heaps, Spellfire Robes, Nether-lace Garment, the Mage's Wand.
  - Warlock: Voidwalker for Orcs and Trolls, Succubus and Incubus, the Orb of Soran'ruk, Felhunter.
  - Druid: Bear Form, Moonglade (Skyborne), Cure Poison, Aquatic Form, Cat Form.
  - Shaman: the Fire, Water and Air totems.

### Alliance quest guide

- Fixed: the Wailing Caverns checklist's Raptor Horns step pointed at the far northern Barrens instead of the plains south-east of the Crossroads.
- Tighter loops in Westfall (Poor Old Blanchy's oats on the first farm visit), Stormwind (Shoni with Sprite), Darkshire's arrival and Anvilmar.

## v0.17.0

### Alliance quest guide

- **More routes.** New alternate routes for Ashenvale, Stonetalon, the early Wetlands, late Redridge and Duskwood, and Southshore. The **Guide library** in the Quests tab searches guides, quest names and IDs. It also has dungeon checklists (before, inside and after the run) and special quest chains such as Seeking Caitlin and the Cozy Sleeping Bag. You can track up to three active quests in the step window.
- **More quests, 1-30:**
  - Elwynn and Dun Morogh errands, the Deeprun Tram rats, the Dwarf/Gnome Honor Students flight chain and the Moss-twined Heart.
  - The Westfall lighthouse, Redridge's late bounties, and Duskwood's Look to the Stars, Sven and Abercrombie chains.
  - Darkshore's Murkdeep board, escorts and Absent Minded Prospector.
  - Gaxim's Stonetalon letters and Ashenvale's satyr and Velinde quests.
  - Forever's reworked Wetlands: Bloom of the Heavens, the Doomed Fleet chain, the Thandol Span and the Dragonmaw Retreat.
- **Dungeon plans.** In Quests > Guide library > Dungeons, plan your runs one by one, or use Plan recommended / all / none. A planned run's quest pickups join your route. When its pickups are done at the right level, the step window and the Quests tab offer **Run** with the dungeon's name (for example **Run The Deadmines**), and chat says to find a group. Each dungeon page lists its **bosses in order** with a short tip. The Stockade checklist now continues with the Stormwind chain to King Varian.
- **Questing helpers.** Step text shows a quest's place in its chain ("Chain: part 2 of 5"). Pickups warn when your quest log is full, and Active quests shows how full your log is. A key-bindable **target button** targets the step's quest giver. Settings > **Show optional quests** turns on side errands such as Camping 101.
- **Guide list by level.** The Quests tab groups the leveling guides into level bands. Each guide shows how much of it you've done and whether it's current, suggested, done, outleveled or for later. Suggested guides are in gold.
- **Outleveled pickups leave the route.** A pickup that has gone grey for your level is dropped, unless a later quest needs it. Dropped pickups are listed under Missed quests > Outleveled. Turn on Settings > Keep grey quests in the route to keep them.
- **Tidier step window.** The banner shows the guide's short name and always fits its frame. The level range sits beside the step title. The Pin button and the "Unverified" labels are gone.
- **More Forever quests.** Added:
  - the Dwarf/Gnome and Night Elf Camping 101 skinning lessons;
  - Stormwind's library errand (Reading Room, Shelf Picked);
  - Business in Auberdine and Unrequited Love (Darkshore to Menethil);
  - Bolvar's A Friend of the Family follow-up and The Shamed Lieutenant to Southshore;
  - Forest Song's Vengeful Trail and Shared Fury in Ashenvale.

  The detours are optional, and their turn-ins show whenever the quest is in your log.
- **Shorter town loops.** About a dozen hubs no longer send you away and back for a turn-in that was already ready. These include Saldean's Farm, Sentinel Hill, Menethil, Auberdine, Dolanaar, Darkshire, Astranaar and the end-of-Wetlands Stormwind visit.
- **Special chains offered on the way.** The step window offers "Plan Cozy Sleeping Bag" in Westfall, "Plan The Legend of Stalvan" at Madame Eva and "Plan The Missing Diplomat" in the Cathedral.
- Fixed: logging in or arriving in a zone could keep you on another zone's guide. This happened when a quest ahead needed an earlier chain you skipped there, such as Sven's chain in Duskwood for The Doomed Fleet in the Wetlands. The guide now starts with work in your zone, drops chains you skipped elsewhere, and only sends you for a single missing pickup when the route reaches the quest that needs it. The Greenwarden's turn-in now shows if you have it.
- Fixed: the quest step window no longer takes Forever's controller focus, which could leave the analog sticks unresponsive. Controller step controls stay in the Quests tab.

### Warrior macros

- **Smarter buttons, fewer slots.** Each Warrior macro now does something a spellbook icon can't. Abilities that skip the global cooldown ride along on the attack they belong with:
  - **Fight** fires Bloodrage in combat whenever it's ready.
  - **Fight pack** queues Cleave after every Thunder Clap that lands.
  - **Revenge** and **Shield Slam** keep Shield Block rolling, and **Shield Block** fires Revenge when it's lit.
  - **Taunt** puts a Sunder Armor on the enemy in the same press.
  - The separate Bloodrage and Cleave macros are gone.
- **Context, not copies.** **Fight** and **Victory Rush** select the nearest enemy when you have none or yours just died. **Battle Shout** casts Demoralizing Shout in combat. **Revenge** casts Overpower in Battle Stance. **Taunt** reaches the enemy hitting a party member you've selected, or the enemy under your mouse. **Shield Bash** takes a mouseover enemy.
- Run Set up macros (or `/codex macros`) to update your buttons in place. You can delete the old Rage up and Cleave macros.

## v0.16.0

- The Alliance quest guide now switches to an available local route when you enter a zone. It resumes active objectives and ready turn-ins, and checks completed quest history to catch you up while keeping required prerequisites.
- The Quests tab shows route options for your level, including Loch Modan and Darkshore when eligible.
- Flight-path and hearthstone steps explain how to skip them with Next. Learned flight paths can advance the guide automatically.
- **Duskwood** batches spider drops, the Darkshire inn hand-ins, and the Raven Hill cemetery quests. Ira's Dagger appears when you find the quest starter.
- **Loch Modan** streamlines the Silver Stream Mine loop, adds Excavation Progress Report, and gives each of Bingles' supplies its own waypoint. The timed boar hunt starts at a closer spawn cluster.

## v0.15.0

- Added **Alchemy, Engineering, First Aid, Cooking, and Fishing guides from 1 to 300**. The Professions tab now covers all 12 WoW: Forever professions.
- Crafting guides show the tools and stations you need and can highlight intermediate recipes when you have the materials to make them.
- Rank reminders cover profession books and quests. Cooking keeps the Clamlette Surprise ingredients on your shopping list until you unlock Artisan, and Fishing shows where to catch Nat Pagle's four quest fish.

## v0.14.0

- Added **Skinning and Leatherworking guides, 1–300**. Skinning shows beasts and farming spots by faction, including Zephras Isle for Skyborne. Leatherworking shows the current recipe, material estimates and a read-only crafting outline. The guide includes the Tanning Rack unlock at skill 125.
- **Tailoring** now finishes with Runecloth Shoulders from 280 to 300 and lists the Cenarion Circle ranks for the Venomspew alternative.
- **Enchanting** adds fallbacks for sold-out formulas. Disenchanting estimates use item level and show Nexus Crystals for high-level epics.

## v0.13.0

### Alliance quest guide

- Added an in-game **Alliance leveling guide for levels 1–30**. It starts in Northshire, Coldridge Valley, Shadowglen, or Zephras Isle according to your race, then follows Westfall, Lakeshire, Duskwood, and Wetlands. Loch Modan and Darkshore offer alternate routes, and Deadmines steps are optional.
- Added class quest routes for abilities and milestones such as Hunter pets, Druid forms, Shaman totems, and class spells. Follow them from the Quests tab and return to your leveling route when finished.
- Open the **Quests** tab or use `/codex quests` to browse routes and show the step window. The guide reads your quest log, tracks objectives and turn-ins, and can resume an active quest. Missed pickups stay available, and obsolete breadcrumb steps are skipped when you already have their follow-up.
- The step window names the next zone at section handoffs and shows an end card after the last step. Hearthstone steps explain how to keep your current bind and how to reach the destination if you are bound elsewhere.
- **Also on this loop** shows live progress for unfinished quests that share the current trip. It covers the four starter routes and loops such as Westfall's harvest fields, Redridge's goulash and Blackrock camps, Raven Hill's skeletons, and Wetlands' Razormaw and Angerfang quests.
- The waypoint arrow shows distance on the current map and uses known routes or flight paths for cross-zone travel. It pauses during flights and loading, then recalculates after you arrive. The Westfall mine survey and Wetlands attack plans advance to the next unfinished objective. The Lake Everstill toolbox pin now marks the Sunken Chest.
- Use the Quests tab to move between steps, pin the current step, or show and hide the overlay with a controller. The overlay leaves gameplay input available when the Codex closes. It also has a quest-item button with its own keybind and a completion sound. Settings cover the arrow, item button, class and dungeon steps, hearthstone binding, window lock, and sound.
- **Auto-accept** and **auto-turn-in** have separate settings and start off, so you can read quest text. With either enabled, hold Alt to handle the interaction yourself. Reward choices stay manual.
- Duskwood now pairs Night Watch kills with Rot Blossoms after the follow-up unlocks. Players under 26 get catch-up options before the Wetlands trip. Quest data was checked against Forever build `1.60.1.70862`. Solo XP pacing still needs a live playthrough.
- Added the opt-in `/codex record` quest recorder and quest API diagnostics in `/codex debug` for checking quest credit and waypoints in the client.

### Classes and professions

- **Warrior macros and tanking priorities.** Fight gains Charge at 4 and handles the Battle-to-Defensive opener from 10, with direct Defensive Charge when Vanguard is learned. Thunder Clap gets its own button from 6 in the existing Fight pack slot. Taunt, Shield Block and Shield Wall can enter Defensive on the same bind. From 38, the interrupt button picks Shield Bash or Pummel by stance and equipment. Run `/codex macros` to refresh your bars.
- **Warrior guide.** The leveling tips explain how to pool Rage for Clap, spread threat on packs, and use Victory Rush when lit. Tactical Mastery retains 10 Rage baseline, with up to 15 more from the Arms talent.
- **Mining**: The crafting hint suggests Smelt Gold through skill 184. Added Thelgen Rock in the Wetlands for Tin and Incendicite. The guide shows the skill needed for each rank and marks the character-level requirements as unconfirmed.
- **Blacksmithing**: Added Daeann Steelwind in Valanaar for Journeyman, plus the Sharpening Wheel, Anvil and Master Forge camp objects. The guide explains Iron Buckle's green skill-ups and the Bronze Warhammer alternative. Check Derotain's Imperial Plate quest at skill 240 before buying materials. If it's locked, the guide covers Ebon Shiv with Spectral Essence and Bold Dirk to 300.
- **Enchanting**: Added Annora as the source for Bracer - Greater Strength and Kania as an option for Lesser Mana Oil. The guide flags Shield - Greater Stamina as a limited-stock, bind-on-pickup formula and lists the Enchanted Lute, Arcane Salvager and Arcane Forge camp objects.
- **Herbalism**: Added Felwood as a reported late-game route alongside Eastern Plaguelands. The guide flags conflicting Dreamfoil skill-up cutoffs and Zephras Isle trainer listings, and marks the Seed Hybridizer blueprint drop source as unconfirmed.
- New: **Herbalism guide, 1-300**, in the Professions tab: seven skill bands with every standard herb through Black Lotus, its yellow, green and grey cutoffs, and where to find it (Alliance, Horde and Zephras Isle zones), trainer steps at 1, 50, 125 and 200 and the Incense Candle, Greenhouse and Seed Hybridizer camp objects. Skill-up cards announce a NEW HERB and the next training. Herb colours and zones come from the Forever object pages (the game files don't tie herbs to nodes), so the audit lists what to confirm in game.
- The Professions tab's switch now shows only the professions you've learned, and updates as you learn or unlearn one. If the Skills heading is collapsed in the character window it tells you to expand it.
- New: **Enchanting guide, 1-300**, built for WoW: Forever from the game's own recipe colours and reagents: the cheapest route with two cheap formulas (Enchant Cloak - Minor Agility from Dalria or Kulwia, Enchant Shield - Greater Stamina from Mythrin'dir or Daniel Bartlett) and no reputation: the Runed Copper Rod, Dust to Motes and the Inferior Stamina bracer, then mostly bracer, chest, cloak, boots and gloves enchants with Strange, Soul, Vision and Dream Dust, and Shield - Greater Stamina from 265 to 300 (no Runed Arcanite Rod needed: the game says Superior Defense only needs the Truesilver rod). Forever's new Mote of Magic is counted as Strange Dust. Artisan is taught only by Annora, inside Uldaman.
- Each Enchanting step says which rod it needs (a better rod counts too) and what to enchant, and a **disenchanting** section shows what each required-level band gives, marks the one your step needs, and lists the green and blue items in your bags with what each would give.
- The crafting window guide covers Enchanting: it outlines your next rod first when you don't have it (a better rod counts), and Dust to Motes when the step needs Motes and you only have Strange Dust.
- Enchanting is in the Professions tab, the skill-up cards, the level-up training reminders and the trainer check in `/codex debug`.

## v0.12.1
- Fixed: on the controller, the crafting window's recipe list could stop scrolling. When the window opened with the guide's recipe scrolled out of view, the Codex selected that recipe, scrolled the list and clicked its row by itself, and that took the list away from the controller. The crafting guide now only outlines the recipe and shows its card: it never selects, scrolls or clicks anything in the crafting window.
- Removed: the **Show it** button on the crafting card (it did the same thing). When the recipe is out of view, the card says to scroll to it, and the outline appears as soon as it's on screen.

## v0.12.0
- New: **profession guides for Mining, Blacksmithing and Tailoring, 1-300**, built for WoW: Forever. Forever reworked Blacksmithing (about 200 new plans, and many recipes turn yellow and grey 25 points earlier than in Classic), so the route uses Forever's own recipe colours and reagents, checked against the game files.
  - **Blacksmithing**: the cheapest trainer route: stones, Copper Chain Belt, Runed Copper Belt, Rough Bronze Leggings, Heavy Grinding Stones (kept for Golden Scale Bracers), Iron Buckle, Bronze Warhammer, Green Iron Bracers, Golden Scale Bracers, the Heavy Mithril pieces and Dense Sharpening Stones, then the Imperial Plate plans from Derotain Mudsipper's quests in Tanaris from 240. Every step has an alternative.
  - **Mining**: what to mine and where for your faction (Zephras Isle for Skyborne), and what to smelt for points. Smelting only gives points up to 185 (Smelt Gold).
  - **Tailoring**: the cheapest trainer route to 225 (bolts, Linen Belt, Woolen Cape, Double-stitched Woolen Shoulders, Azure Silk Hood, Earthen Vest, Crimson Silk Vest, the Black Mageweave pieces, Runecloth Belt), then Forever's vendor patterns: Runecloth Gloves (Qia, Winterspring), Runecloth Cuffs (Pexmit, Mount Hyjal) and Venomspew Gloves and Cord (Mishta, Silithus). Forever's trainers stop at 225, and only Timothy Worthington (Theramore) and Daryl Stack (Tarren Mill) teach Artisan.
  - Tailoring's shopping list is in raw cloth (bolts you hold count), and a **cloth** section shows the mob levels and zones for each cloth for your faction, with the cloth your step needs first.
- New **Professions** tab: your skill, the recipe to make now with how many more and the materials against your bags, where to learn it, the trainer to visit when Journeyman (50), Expert (125) or Artisan (200) is due, the whole route (click a step), and a shopping list to 300.
- New: **crafting window guide**. Open Blacksmithing, Smelting or Tailoring and the Codex outlines the recipe to make for your skill, with a card showing how many more, how many you have materials for and its colour. Not learned yet: where to learn it. Gone grey: what's next. **Show it** selects a recipe scrolled out of view. In Tailoring, when the step needs bolts and you only have the cloth, it outlines the bolt recipe first and says how many your cloth makes.
- New: a **skill-up card** in the level-up banner's look when your Mining, Blacksmithing or Tailoring reaches a new step, can train the next tier, hits its cap, or can mine a new vein. Ordinary points stay quiet.
- When your skill is ready for the next tier before your level is (Journeyman needs level 10, Expert 20, Artisan 35), the level-up banner and chat tell you to train it at the level that opens it.
- Settings > Professions turns the crafting window guide and the skill-up cards on or off.
- Fixed: **Show it** did nothing in Forever's crafting window. It now scrolls the list to the recipe and selects it.
- Controller support: the Codex window works with Forever's controller navigation (D-pad, A, B, LB/RB to switch tabs, right stick to scroll), with its own navigation as a backup (Settings > Controller). On the controller the crafting card selects the guide's recipe as the crafting window opens, so there's nothing to press.
- Opening the Codex within a minute of a level-up banner or a skill-up card opens what it was about (that level, or the Professions tab on that profession).
- New look for the minimap button: the Level 60 badge instead of the brown book many addons use, and it now starts on the right side of the minimap instead of the lower left, where most addon buttons pile up (drag it anywhere as before). The Codex is also listed in the addons button under the clock.
- Fixed: the card beside the crafting and talent windows covered the controller hints the game shows under a window near the top of the screen. It now goes below them.
- The skill a trainer teaches each recipe at isn't in the game files, and the Forever guides disagree on it. Visit your Blacksmithing, Mining or Tailoring trainer, then `/codex debug`: it lists any recipe whose trainer requirement differs from the guide.

## v0.11.0
- Every guide checked against WoW: Forever's own game data (build 1.60.1.70862) and Blizzard's 2 Nov notes and 5-6 Nov hotfixes: talent order, the reason for every talent, trainer spells and ranks, macros and tips. 116 fixes across the nine classes:
  - **Warrior:** new **Rend again** macro (RT+Y / 4): a cast sequence moves on even when Rend misses, so press this to put Rend back up. Panic no longer gets stuck at 26-27 before Shield Wall. Tactical Mastery keeps 25 Rage (not 10), Charge gives 9 Rage at 25 (12 from 26), Thunder Clap lasts 10-30 sec by rank.
  - **Mage:** Get away no longer gets stuck before Blink at 20 (Frost Nova only at 10-19). Cone of Cold Rank 5 added at 58. Shatter adds 50% crit against frozen targets (not "almost every crit"); Fire Blast beats Ice Lance on targets that aren't frozen.
  - **Paladin:** Divine Protection and Divine Shield share one 5 min cooldown (Panic tip and trainer notes); Divine Shield Rank 2 lasts 12 sec; Seal of Command's Judgement numbers at 20; Greater Blessing of Kings has no rank.
  - **Druid:** Faerie Fire costs mana and needs caster form; Swipe hits 3 enemies; clearer Feral Swiftness, Natural Instinct, Ferocity and Rend and Tear reasons.
  - **Hunter:** Beast Training (10) added so your pet's Growl keeps up; Aspect of the Pack, Rapid Recuperation, Trueshot Aura duration and trap placement corrected.
  - **Priest:** Shadow Word: Death ranks added to the training reminder; Improved Mind Blast is 2/5 at 33-34; Shadow Reach and Death's backlash corrected; Fear Ward gets its own line.
  - **Rogue:** poisons use the game's names (Instant Poison II...VI and so on); Distract, Adrenaline Rush and poison charges corrected.
  - **Shaman:** the training reminder now includes totems, Fire Nova, Chain Lightning and heals; talent reasons give the value per point; totem durations corrected.
  - **Warlock:** new Fight version from 40 that casts Wrack; Fel Concentration is a 70% chance (not immunity); Improved Corruption is instant from 14; Spell Lock at 36.

## v0.10.0
- New: Find Herbs and Find Minerals stay on. WoW: Forever turns gathering tracking off when you log in, reload, zone or die; the Codex now turns the one you had back on a couple of seconds later. It waits until you're alive and out of combat, leaves another tracking you picked (like Track Beasts) alone, remembers which one you switched to last, and turns tracking on when you learn Herbalism or Mining. At login, tracking that already looks on is toggled off and on so the minimap shows it. Turn it off under Settings > Gathering.
- `/codex debug` now reports gathering tracking.
- The Test level-up button is gone from the This Level tab; it's still under Settings > Level-up banner.
- The Codex window now uses the game's own frame art: the dialog border with the gold title banner, a round class portrait, character-sheet tabs along the bottom, red Blizzard buttons, check boxes in Settings, spellbook page arrows for browsing levels, and cards with the tooltip border.
- The level-up banner and the talent card above the talent window got the same treatment: Blizzard gold titles, gold lines and icon rims like the game's.
- The talent guide only appears when you have a talent point to spend, and goes away as soon as you've spent it. With several points to spend it shows the earliest one first.
- The talent highlight now follows the talent's shape (round, square or choice) instead of always drawing a square box.
- New `/codex debug` lists what the Codex can see (art, talent window, talent points) to paste into bug reports.
- Theme colours (Forever teal or Codex gold) now tint the highlights and accents.
- New talent tree on the Talents tab: your build fills in up to the level you're viewing (gold when a talent is maxed, green when partly taken, grey for later points with the level they come at), the point for that level glows, and clicking a talent lists every point that goes into it and why. Once you've opened your talent window, the tree matches the game's layout.
- The Macros tab now shows where each macro goes: your controller's button sets (R2, L2, L2 + R2...) with each macro on its button, and an action bar with each macro on its key. Controller bindings are drawn as the game's button badges and glyphs (PlayStation shapes, Xbox letters, Switch letters) and keys as keycaps, everywhere in the Codex.
- Parchment cards in the Forever theme get the teal wash of Forever's quest log.
- Fixed: the tab hover glow sat off the text and lit up the selected tab.
- The talent highlight now takes the theme colour (Forever teal) instead of the node's own green, and the card above the talent window moves below it when the window is near the top of the screen.
- The level-up banner is now an unlocks card ("New at Level 17": your talent point, trainer spells, macros, new chapter) that appears after the game's own level-up display instead of repeating "You have reached Level 17". It finds the game's display and waits for it, or waits about 4 seconds, then takes that display's spot on screen (unless you moved the banner).
- Controller glyphs: the PlayStation circle is drawn as a real ring, keycaps have a light face, and empty halves of the controller panels are hidden.

## v0.9.0
- Fixed: the talent highlight and its card stayed on screen after closing the talent window. They now disappear the moment the window closes.
- Fixed: levelling up in combat could create every macro for your level when the fight ended. Now only the macros the Codex made are updated.
- Set up macros no longer overwrites a macro of your own that has the same name (for example your own "Fight"): it keeps yours, tells you, and shows the Codex version in the copy box.
- Auto-updating macros now works even when WoW: Forever doesn't load your saved settings, and the Codex tells you (once, and in Settings) when that happened.
- The talent guide is lighter: once it has found your talent it stops searching the talent window, follows the talent if the window reuses buttons, and also finds talent windows that load later.
- New: a Copy button on every macro, and a copy box with the macro text selected when your macro slots are full.
- New: close the Codex with B or Back on a controller (or Esc), and bind a key or controller button to open it (Key Bindings > AddOns).
- Each tab now remembers where you scrolled to.
- "Updated N macros" only appears when a macro actually changed.

## v0.8.0
- Talent window guide: the talent to take for your level is traced with a glowing outline, sparks and a "Codex pick" tag, with a card above the talent window showing it and your next two picks.

## v0.7.0
- Forever theme (teal, default) and Codex theme (gold) in Settings.
- Test level-up button on the This Level tab and in Settings; `/codex test 30` tests any level.

## v0.6.0
- Minimap button: left-click opens the Codex, right-click opens Settings, drag it around the minimap.

## v0.5.0
- The Codex window redesigned with tabs: This Level, Talents, Trainer, Macros, Tips and Settings, plus level browsing.

## v0.4.0
- Level-up fanfare banner with icons for every unlock.

## v0.3.0
- Settings: controller button names, banner size and position, chat messages, auto-updating macros, window size.

## v0.2.0
- Level-up banner.

## v0.1.0
- First beta: talent per level, trainer reminders, one-click macro setup.
