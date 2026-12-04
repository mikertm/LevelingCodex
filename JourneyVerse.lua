-- JourneyVerse.lua: more storybook lines for the thinnest pools (after JourneyLedger.lua).
-- Data only: every table here is appended to one another Journey file already defines, so chapters,
-- the preface, title asides, farewells to old gear, level and death situations and the funny class
-- moments get more ways to say the same thing. Each line keeps the placeholders its pool already uses.
-- ASCII, our own wording; nothing about weather or the sky right now (the game can't report it).
local _, ns = ...
local J = ns.journey
if not J then return end
local Vo = J.voice

local function append(list, more)
  if type(list) ~= "table" or type(more) ~= "table" then return end
  local have = {}
  for _, s in ipairs(list) do have[s] = true end
  for _, s in ipairs(more) do
    if not have[s] then list[#list + 1] = s; have[s] = true end
  end
end
local function voiced(pools, new)
  if type(pools) ~= "table" then return end
  for slot, voices in pairs(new) do
    pools[slot] = pools[slot] or {}
    for voice, list in pairs(voices) do
      pools[slot][voice] = pools[slot][voice] or {}
      append(pools[slot][voice], list)
    end
  end
end

----------------------------------------------------------------------------
-- Chapter sentences (Vo.M)
----------------------------------------------------------------------------
if Vo and Vo.M then
  voiced(Vo.M, {
    afternoon = {
      chronicle = { "The greater part of this chapter was lived between noon and supper." },
      fireside = { "Afternoons again. The best time for getting things done, apparently." },
      bard = { "An afternoon verse, slow and golden and unhurried." } },
    evening = {
      chronicle = { "The record of this chapter was set down mostly after the day's work was done." },
      fireside = { "Evenings, mostly, with one eye on the clock." },
      bard = { "A lamplit verse, sung when the day's chores were done." } },
    morning = {
      chronicle = { "Much of this chapter belongs to the early hours." },
      fireside = { "Early starts, this level. The bakers were barely up." },
      bard = { "A morning verse, still cool with the dew." } },
    weekend = {
      chronicle = { "The chapter fell mostly on rest days, and was the longer for it." },
      fireside = { "Mostly a weekend job, this level. Long sittings, no rush." },
      bard = { "A verse for the free days, when the road ran long." } },
    inns = {
      chronicle = { "The common rooms of more than one inn appear in this chapter." },
      fireside = { "You got to know a few innkeepers this level. They got to know your tab." },
      bard = { "From inn to inn the hero went, and every hearth was kind." } },
    marathon = {
      chronicle = { "A single unbroken sitting of %d% carried the chapter forward." },
      fireside = { "There was one stretch of %d% in there. Eat something." },
      bard = { "%D% the hero walked without a pause, and the verse with them." } },
    sittings = {
      chronicle = { "The work was taken up %n% times before the chapter closed.", "Across %n% sittings the chapter was completed." },
      fireside = { "Bits and pieces: %n% sittings before it was done." },
      bard = { "The thread was picked up %n% times, and the cloth still grew." } },
    flights = {
      chronicle = { "Flight masters added %N% new paths to the record in this chapter." },
      fireside = { "%N% new flight paths. Less walking, more snacking in the air." },
      bard = { "%N% new threads of sky were spun for the hero." } },
    trades = {
      chronicle = { "Goods changed hands between %name% and others %n% times." },
      fireside = { "%N% trades. You'd haggle with a mailbox if it let you." },
      bard = { "%N% times the trade window opened, and both sides went away content." } },
    sales = {
      chronicle = { "The auctioneers paid out on %n% lots for %name%." },
      fireside = { "%N% auctions sold. The mail was heavy with coin." },
      bard = { "%N% wares went to new hands, and coin came back in their place." } },
    expired = {
      chronicle = { "The auction house returned %n% unsold lots to %name%." },
      fireside = { "%N% auctions came back. The market wasn't hungry this time." },
      bard = { "%N% wares made the long trip there and back again, unsold." } },
    crafted = {
      chronicle = { "The chapter records %n% items made by the hand of %name%." },
      fireside = { "%N% things off the bench. Some of them even useful." },
      bard = { "The bench rang %n% times, and each time something new was born." } },
    capReached = {
      chronicle = { "The craft of %name% reached the rank of %c%." },
      fireside = { "%c% now. Time to find a trainer who'll teach you more." },
      bard = { "Hands grown wise, the craft rose to %c%." } },
    kindness = {
      chronicle = { "Small kindnesses passed between %name% and strangers on the road." },
      fireside = { "Somebody was decent to you this level, and you were decent back." },
      bard = { "A kind word given, a kind word returned, and the road was lighter." } },
    toasts = {
      chronicle = { "Others lifted their cups to %name% in this chapter." },
      fireside = { "Somebody drank to your health. Very civilised." },
      bard = { "A cup was raised and a name was called, and the name was yours." } },
    signed = {
      chronicle = { "%who% added a line in their own hand to this journal." },
      fireside = { "%who% scribbled something in your book. Keep it safe." },
      bard = { "A friend's hand, %who%'s, now graces these pages." } },
    emotes = {
      chronicle = { "%who% and others paused to greet %name% along the way." },
      fireside = { "Folk kept being friendly at you. %who% especially." },
      bard = { "A nod, a bow, a wave from %who%: the road was full of friends." } },
    fellowship = {
      chronicle = { "Here the record first speaks of a fellowship, travelling together by choice." },
      fireside = { "You stopped grouping with strangers and started grouping with friends." },
      bard = { "Here the separate roads became one road, and the song grew voices." } },
    guildJoin = {
      chronicle = { "%name% took the tabard of %g% in this chapter.", "The rolls of %g% gained the name of %name%." },
      fireside = { "You signed up with %g%. Guild chat will never be quiet again." },
      bard = { "%g% opened its doors, and the hero stepped inside." } },
    hdChapter = {
      chronicle = { "The chapter coincides with %h%, and the record shows it." },
      fireside = { "%H% was going on, and you made time for it." },
      bard = { "%H% lit the land while this verse was sung." } },
    hdFaire = {
      chronicle = { "The tents of the Darkmoon Faire appear in this chapter." },
      fireside = { "The Faire was in town, and so were you. Somebody won a prize. Not you." },
      bard = { "The Faire came, all lanterns and music, and the hero went to see.", "Between the tents and the music the hero spent a happy hour." } },
    campMany = {
      chronicle = { "%N% camps were made on the road through this chapter." },
      fireside = { "%N% campfires. You could write a guide to sitting down." },
      bard = { "%N% times the kindling caught, and the road paused to listen." } },
    campSleep = {
      chronicle = { "The sleeping bag was put to use %n%, to good effect." },
      fireside = { "You unrolled that bag %n%. It's seen better days, and so have you." },
      bard = { "Beneath the open sky the old bag was spread %n%." } },
    campDeep = {
      chronicle = { "On one night the rest of %name% was as deep as rest can be." },
      fireside = { "Once you slept so long the bag gave up counting." },
      bard = { "One night the hero slept as stones sleep, deep and long.", "Once the sleep was so deep the road itself grew patient." } },
    campWith = {
      chronicle = { "By one fire %name% was joined by %w%." },
      fireside = { "%W% shared your fire. Somebody brought the good bread." },
      bard = { "Two travellers and one fire: %w% and the hero.", "By the firelight %w% told a tale, and the hero told one back." } },
    climCity = {
      chronicle = { "The chapter keeps mostly to the streets and squares of %a%." },
      fireside = { "%a% again: bankers, trainers and a very long queue somewhere." },
      bard = { "Within the walls of %a% the verse was sung." } },
    climCoast = {
      chronicle = { "The shores of %a% frame this chapter." },
      fireside = { "%a%: sand in your boots for the whole level." },
      bard = { "Along the shores of %a% the verse wandered." } },
    comeback = {
      chronicle = { "Chapter %r% had gone badly; this one set things right." },
      fireside = { "After the mess of chapter %r%, this was much better. Told you so." },
      bard = { "Chapter %r% ended in shadow; this one walked into the light." } },
    firstDeath = {
      chronicle = { "In this chapter %name% learned what every traveller learns: the way back from the spirit healer." },
      fireside = { "First death. Everyone has one. Yours is in here." },
      bard = { "Here the hero first saw the grey country, and came home again." } },
    rareWho = {
      chronicle = { "%who%, seldom seen, was brought down by %name%." },
      fireside = { "%who%! A rare one, and now a rare dead one." },
      bard = { "Out of the old stories stepped %who%, and into the journal it fell." } },
    purseMark = {
      chronicle = { "%S%, according to the ledger." },
      fireside = { "%S%. Don't spend it all at once." },
      bard = { "%S%, and the purse grew proud." } },
    mirthAlso = {
      chronicle = { "Among the lighter entries: %M%." },
      fireside = { "And don't think nobody noticed: %M%." },
      bard = { "A grin crept into the margins: %M%." } },
    -- quest kinds
    kindErrand = {
      chronicle = { "Messages and small errands made up most of the work in this chapter." },
      fireside = { "Errands, errands, errands. Your boots did most of the work." },
      bard = { "A verse of knocking on doors and carrying word." } },
    kindEscort = {
      chronicle = { "%name% saw a charge safely along a dangerous road." },
      fireside = { "An escort quest. You survived it, and so did they, eventually." },
      bard = { "Step by slow step, the hero guarded a stranger home." } },
    kindGather = {
      chronicle = { "Gathering made up the greater part of the tasks in this chapter." },
      fireside = { "Mostly picking things up off the ground this level. Glamorous." },
      bard = { "A verse of full pockets and bent backs." } },
    kindHunt = {
      chronicle = { "The tasks of this chapter mostly ended in a hunt." },
      fireside = { "Mostly hunting this level. The local wildlife filed a complaint." },
      bard = { "Track and chase and the kill: a hunter's verse." } },
    -- the road
    roadLong = {
      chronicle = { "Some %mi% miles of walking are recorded across this chapter." },
      fireside = { "%mi% miles on foot, give or take. Your soles are thin." },
      bard = { "%mi% miles the boots sang under the hero this verse." } },
    roadShort = {
      chronicle = { "The chapter's ground was close together; little walking was needed." },
      fireside = { "You stayed put, mostly. Everything was in shouting distance." },
      bard = { "Close-gathered deeds, a short road: a quiet verse for the feet." } },
    roadRecord = {
      chronicle = { "Never before had a chapter covered so much ground on foot: %mi% miles." },
      fireside = { "%mi% miles. That's a record, and your feet want it known." },
      bard = { "The longest road yet, %mi% miles, sung mile by mile." } },
    -- exploring
    exPlace = {
      chronicle = { "The record gains %p%, newly found." },
      fireside = { "You found %p%. Somebody had to." },
      bard = { "And %p% was found, and the map grew richer." } },
    exPlaces = {
      chronicle = { "%N% new places were found in this chapter, beginning with %p%." },
      fireside = { "%N% new corners of the map, %p% first. Curious, aren't you?" },
      bard = { "%N% new names on the map, and %p% the first sung." } },
    exStanding = {
      chronicle = { "Among %f%, the name of %name% now carries the weight of %tier%." },
      fireside = { "%f% think you're %tier% now. Don't let them down." },
      bard = { "The folk of %f% spoke the hero's name as %tier%." } },
    exLearned = {
      chronicle = { "The trainers added %s% to what %name% knew." },
      fireside = { "New buttons this level: %s%. Find room for them." },
      bard = { "New arts for old hands: %s%." } },
    -- the ledger and the armoury
    ldGear = {
      chronicle = { "The arms of %name% were much improved: item level %from% rose to %to%." },
      fireside = { "Item level %from% to %to% in one level. You look like a different person." },
      bard = { "The hero's gear shone anew: %from% became %to%." } },
    ldRicher = {
      chronicle = { "The chapter closed with the purse %gain% heavier." },
      fireside = { "%gain% better off. Mind the pickpockets." },
      bard = { "%gain% rang into the purse before the verse was done." } },
    ldPoorer = {
      chronicle = { "The chapter's costs left the purse %loss% lighter." },
      fireside = { "%loss% down this level. Training is never cheap." },
      bard = { "%loss% went out the door, and the purse sighed." } },
    armsFound = {
      chronicle = { "%Boss% yielded %item%, and %name% took it up." },
      fireside = { "%Item%, straight off %boss%. Still warm." },
      bard = { "The spoils of %boss% were %item%, and the hero wore them proudly." } },
    -- dungeons
    dgChurn = {
      chronicle = { "Not all who began the run finished it: %who%.", "The party changed shape partway through: %who%." },
      fireside = { "Some came, some went: %who%. Dungeons are like that." },
      bard = { "The company shifted in the dark: %who%.", "Faces changed in the deep, and still the road went on: %who%." } },
    dgRecord = {
      chronicle = { "%name% passed through %d% faster than on any earlier run.", "The record shows the quickest run yet through %d%." },
      fireside = { "A record run through %d%. Was anyone even looting?" },
      bard = { "Never had %d% seen the hero pass so quickly.", "Like wind through %d%, quicker than ever." } },
    dgClutch = {
      chronicle = { "%B% was defeated by a company more fallen than standing." },
      fireside = { "%B% went down with most of you on the floor. Somebody frame that." },
      bard = { "With friends fallen all around, %b% was brought down at the last." } },
    dgDeeper = {
      chronicle = { "Halls of %d% unseen in earlier runs are recorded here." },
      fireside = { "New bits of %d% this time. Bigger monsters, too." },
      bard = { "Deeper into %d% than any earlier verse had gone." } },
    dgRegular = {
      chronicle = { "%D% was entered for the %nth% time." },
      fireside = { "%D%, run number %n%. You could do it blindfolded by now." },
      bard = { "Once more into %d%, the %nth% time sung." } },
    dgAtLast = {
      chronicle = { "%N% failures preceded the defeat of %b%." },
      fireside = { "%B% beat you %n% times. Not the next one." },
      bard = { "%N% times the company fell to %b%; at the last, %b% fell to them." } },
    -- the battlefield
    btDuels = {
      chronicle = { "%N% duels in succession went to %name%." },
      fireside = { "%N% duels on the trot. Stop showing off." },
      bard = { "%N% blades were crossed with the hero's, and %n% were lowered." } },
    btFirstWin = {
      chronicle = { "At %bg%, %name% stood on the winning side for the first time." },
      fireside = { "First win at %bg%. It only took a few goes." },
      bard = { "At %bg% the horns sounded victory, the first of many." } },
    btHonor = {
      chronicle = { "The war account of %name% grew by %n% honorable kills." },
      fireside = { "%N% honorable kills. The %foe% are taking notes." },
      bard = { "%N% times the war cry rang, and %n% times it was answered." } },
    btRampage = {
      chronicle = { "%N% foes fell to %name% in the space of a single fight." },
      fireside = { "%N% in a few minutes. That was a good few minutes." },
      bard = { "Like a storm the hero came, and %n% were swept away." } },
    btSlump = {
      chronicle = { "%N% battlegrounds in succession ended in defeat." },
      fireside = { "%N% losses in a row. The queue still loves you." },
      bard = { "%N% times the banners fell, and the hero carried them back anyway." } },
    -- the closers: how the level ended
    dingDawn = {
      chronicle = { "Level %next% was reached in %z% as the night ended." },
      fireside = { "Level %next% in %z%, before the early birds were up." },
      bard = { "Level %next% came to %z% with the first grey light." } },
    dingDusk = {
      chronicle = { "Level %next% was reached in %z% as the working day ended." },
      fireside = { "Level %next% in %z%, just in time for supper." },
      bard = { "As the lamps were lit in %z%, level %next% arrived." } },
  })
  -- the openers about a chapter's mood
  voiced(Vo.M, {
    moodBusy = {
      chronicle = { "There was little rest in this chapter for %name%." },
      bard = { "A busy verse, with hardly room to breathe." } },
    moodQuiet = {
      chronicle = { "This chapter passed gently." },
      fireside = { "A quiet one. You took your time and nobody minded." },
      bard = { "A soft verse, this, sung without hurry." } },
    moodWander = {
      chronicle = { "Much of this chapter is road." },
      bard = { "A wandering verse, all crossroads and signposts." } },
  })
end

----------------------------------------------------------------------------
-- The chapter's place lines (Vo.L)
----------------------------------------------------------------------------
if Vo and Vo.L then
  voiced(Vo.L, {
    cleanAfter = {
      chronicle = { "After the losses of the chapter before, this one passed without a fall." },
      fireside = { "Last level you kept dying. This level, not once. Progress." },
      bard = { "After the dark verse, a clean one." } },
    worstFalls = {
      chronicle = { "No chapter before it records as many falls." },
      fireside = { "The worst level yet for dying. Let's not do that again." },
      bard = { "Never had the grey gates opened so often as in this verse." } },
    questsFew = {
      chronicle = { "Only %q% %qv% recorded in this chapter, but each was seen through." },
      bard = { "Few were the tasks, %q% in all." } },
    mount = {
      chronicle = { "Here %name% first rode a mount of their own, and the roads grew shorter." },
      bard = { "Hooves on the road at last, and the miles fell away." } },
  })
end

----------------------------------------------------------------------------
-- The preface
----------------------------------------------------------------------------
if Vo and Vo.PREFACE then
  voiced(Vo.PREFACE, {
    clean = {
      chronicle = { "No death is yet written in these pages." },
      fireside = { "No deaths so far. Don't jinx it." },
      bard = { "No grave has yet been dug for this hero." } },
    deeds = {
      chronicle = { "The count so far: %q% and %f%." },
      fireside = { "%Q% and %f%, and the book's not half done." },
      bard = { "%Q% and %f% already fill the song." } },
    falls = {
      chronicle = { "The record holds %d%; %first% returned from every one." },
      fireside = { "%D% so far. You always come back, which is the important bit." },
      bard = { "%D% the grey road has been walked, and always back again." } },
    family = {
      chronicle = { "The house of %last% has a new name to add to its history." },
      fireside = { "The %last% lot will want to hear about this one." },
      bard = { "Let the house of %last% hear this, and be proud." } },
    known = {
      chronicle = { "In the camps and inns, %first% is spoken of as %epithet%." },
      fireside = { "Ask around and they'll tell you: %first%, %epithet%." },
      bard = { "The singers call them %first% %epithet%." } },
    lands = {
      chronicle = { "%N% have been crossed since the first page." },
      fireside = { "%N% so far. The map keeps getting bigger." },
      bard = { "%N% have heard the hero's step." } },
  })
end

----------------------------------------------------------------------------
-- Title asides (the trait a chapter shows)
----------------------------------------------------------------------------
if Vo and Vo.TRAITS then
  local PLAIN = {
    wanderer = { "The map was never quite big enough.", "Another signpost, another road not yet taken." },
    unbroken = { "Not a scratch that the spirit healers had to see to.", "The graveyard waited, and waited, and gave up." },
    undaunted = { "Down, up, and on again. That's the way of it.", "Every fall was followed by a longer stride." },
    friend = { "Good company made the miles go quicker.", "Friends along the road, as always." },
    lone = { "One shadow on the road, and that was enough.", "The quiet of travelling alone suited you." },
    gatherer = { "The pack bulged with what the land gave up.", "Every bend in the road had something worth picking." },
    angler = { "The line went in wherever the water was still.", "Any pond was worth a cast or two." },
    artisan = { "The bench was never far from your thoughts.", "Something was always half-made in your bags." },
    merchant = { "The auctioneers knew your step.", "A good price was never far from your mind." },
    delver = { "Below ground, as usual, was where the stories were.", "The dark kept its doors open for you." },
    warbound = { "The war went on, and you went with it.", "Somewhere a banner was raised, and you answered." },
    dutiful = { "Every task taken up was a task finished.", "The notice boards were cleared, one by one." },
    restless = { "Some tasks were set aside for better ones.", "Not every road was worth walking to its end." },
  }
  for key, list in pairs(PLAIN) do
    local t = Vo.TRAITS[key]
    if t and type(t.aside) == "table" and #t.aside > 0 then append(t.aside, list) end
  end
  local VOICED = {
    nightowl = { chronicle = { "The candles burned late again in this chapter." },
      fireside = { "Night after night, long past sensible. You know who you are." },
      bard = { "The owls kept you company through the small hours." } },
    jester = { chronicle = { "Foolishness, too, has its place in a history." },
      fireside = { "Something silly happened, naturally. It's in the margins." },
      bard = { "A fool's note in a hero's song, and none the worse for it." } },
    survivor = { chronicle = { "Again %name% stood when standing seemed unlikely." },
      fireside = { "Another close one. Your luck's a muscle at this point." },
      bard = { "On the knife's edge again, and again the hero kept their feet." } },
    camper = { chronicle = { "Fires were lit wherever the road allowed." },
      fireside = { "And you stopped for a sit by the fire, as you do." },
      bard = { "Wherever the hero rested, a small fire burned." } },
    skyfarer = { chronicle = { "The flight masters had a good chapter of it, thanks to %name%." },
      fireside = { "More flying than walking. Your gryphon deserves a raise." },
      bard = { "The sky was the hero's road, as often as the ground." } },
    socialite = { chronicle = { "The record grows another page of names." },
      fireside = { "You met people. You always do." },
      bard = { "New faces, new names, and the song grew wider." } },
    rarehunter = { chronicle = { "Once more a rare creature crossed the path of %name%, and regretted it." },
      fireside = { "A rare one again. Do they come looking for you?" },
      bard = { "The rarest beasts walk into this hero's tale, and do not walk out." } },
  }
  for key, voices in pairs(VOICED) do
    local t = Vo.TRAITS[key]
    if t and type(t.aside) == "table" and #t.aside == 0 then
      for voice, list in pairs(voices) do
        t.aside[voice] = t.aside[voice] or {}
        append(t.aside[voice], list)
      end
    end
  end
end

----------------------------------------------------------------------------
-- Farewells to old gear (JourneyArmoury.lua)
----------------------------------------------------------------------------
if J.arms then
  append(J.arms.FAREWELL_OLD, {
    "%old% was older than this journal. It finally gave way to %item%",
    "Put away %old%, which had been with you since before the first page. %item% now",
    "%old% predates the record entirely. Today %item% took over",
  })
  append(J.arms.FAREWELL_WEAPON, {
    "%old% saw %kills% foes off between level %from% and %to%. It rests; %item% takes up the work",
    "Wiped %old% clean after %kills% foes and %levels% levels, and hung %item% at your side",
  })
  append(J.arms.FAREWELL, {
    "Folded %old% away after %levels% levels. %item% is the new favourite",
    "%old% did its job from level %from%. Now it's %item%'s turn",
  })
end

----------------------------------------------------------------------------
-- How a level or a death happened (JourneyStory.lua)
----------------------------------------------------------------------------
if J.story then
  local LS, DS = J.story.LEVEL_SIT, J.story.DEATH_SIT
  if LS then
    append(LS.city, { "Level %lvl% in %zone%, somewhere between the bank and the auction house",
      "The city of %zone% barely noticed: level %lvl%" })
    append(LS.dungeon, { "Level %lvl% in %zone%, with a boss still to come",
      "Dinged %lvl% in %zone%; the party said grats and pulled the next pack" })
    append(LS.newLand, { "Level %lvl%, and %zone% still new under your boots",
      "Had hardly unpacked in %zone% before level %lvl% arrived" })
    append(LS.night, { "Level %lvl% in %zone% at an hour best left unmentioned",
      "Reached level %lvl% in %zone% while the inns were shuttered" })
    append(LS.party, { "Level %lvl% in %zone%, shared with the party",
      "Dinged %lvl% in %zone%, and the group stopped to celebrate" })
    append(LS.quick, { "Level %lvl% in %zone%, barely an hour after the last",
      "Level %lvl% in %zone%. You're on a roll" })
    append(LS.rested, { "Level %lvl% in %zone%, well rested and it showed",
      "A good night's sleep, and then level %lvl% in %zone%" })
  end
  if DS then
    append(DS.badDay, { "%killer% in %zone% made it %n% deaths today. Maybe tomorrow will be kinder",
      "Fall number %n% today, this time to %killer% in %zone%" })
    append(DS.dungeon, { "%killer% caught you in %zone%; the party carried on and came back for you",
      "Fell in the depths of %zone% to %killer%. The run was not over" })
    append(DS.night, { "%killer% in %zone%, in the dead of night. Bed was the better plan",
      "Fell to %killer% in %zone% at an hour for sleeping, not fighting" })
  end
end

----------------------------------------------------------------------------
-- Funny moments by class (JourneyMirth.lua)
----------------------------------------------------------------------------
if J.mirth and J.mirth.LINES then
  local CL = {
    WARRIOR = { "Tried to intimidate a signpost in %zone%. The signpost held firm",
      "Sharpened your sword in %zone% for an hour. It was already sharp" },
    MAGE = { "Conjured a feast in %zone% and ate all of it yourself",
      "Practised a fireball in %zone% and singed your own eyebrows" },
    PRIEST = { "Spent ten minutes in %zone% trying to bless a stubborn goat",
      "Prayed for patience in %zone%. Got a slightly longer queue" },
    ROGUE = { "Hid behind a barrel in %zone% for no reason at all. Old habits",
      "Counted your coins in %zone% twice, just to be sure nobody had picked your pocket" },
    HUNTER = { "Your pet growled at a teapot in %zone%. The teapot did not back down",
      "Tracked a set of footprints across %zone% that turned out to be your own" },
    DRUID = { "Spent a while as a cat in %zone% chasing your own tail",
      "Spent a while as a seal in %zone%, flapping about, for no reason at all" },
    SHAMAN = { "Asked a totem in %zone% for directions. It said nothing, as totems do",
      "Called on the earth in %zone% and got a very small rock" },
    PALADIN = { "Judged a loaf of bread in %zone%. Found it wanting",
      "Blessed your mount in %zone%. It was unimpressed" },
    WARLOCK = { "Lost an argument with your imp in %zone%",
      "Tried to summon a snack in %zone%. Got a voidwalker instead" },
  }
  for class, list in pairs(CL) do append(J.mirth.LINES[class], list) end
end
