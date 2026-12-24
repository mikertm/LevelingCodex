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
      bard = { "%N% new flight paths were strung across the sky for the hero." } },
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
      bard = { "A cup was raised and a name was called, and the name was the hero's." } },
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
      bard = { "Out in the wild the old sleeping bag was spread %n%." } },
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
      bard = { "It was a verse of gathering, of full pockets and a bent back." } },
    kindHunt = {
      chronicle = { "The tasks of this chapter mostly ended in a hunt." },
      fireside = { "Mostly hunting this level. The local wildlife filed a complaint." },
      bard = { "Track and chase and the kill: a hunter's verse." } },
    -- the road
    roadLong = {
      chronicle = { "Some %mi% miles of walking are recorded across this chapter." },
      fireside = { "%mi% miles on foot, give or take. Your soles are thin." },
      bard = { "For %mi% miles the hero's boots kept time with this verse." } },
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
      bard = { "The folk of %f% thought better of the hero, and called it %tier%." } },
    exLearned = {
      chronicle = { "The trainers added %s% to what %name% knew." },
      fireside = { "New buttons this level: %s%. Find room for them." },
      bard = { "New arts for old hands: %s%." } },
    -- the ledger and the armoury
    ldGear = {
      chronicle = { "The arms of %name% were much improved: item level %from% rose to %to%." },
      fireside = { "Item level %from% to %to% in one level. You look like a different person." },
      bard = { "The hero's gear shone brighter: item level %from% became %to%." } },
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
      bard = { "%N% challengers in a row crossed blades with the hero, and all of them yielded." } },
    btFirstWin = {
      chronicle = { "At %bg%, %name% stood on the winning side for the first time." },
      fireside = { "First win at %bg%. It only took a few goes." },
      bard = { "At %bg% the horns sounded victory, the first of many." } },
    btHonor = {
      chronicle = { "The war account of %name% grew by %n% honorable kills." },
      fireside = { "%N% honorable kills. The %foe% are taking notes." },
      bard = { "%N% times the hero struck down a rival of the %foe%, and %n% times honor was counted." } },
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
      bard = { "Chapter %r% was full of falls; this one had not a single fall in it." } },
    worstFalls = {
      chronicle = { "No chapter before it records as many falls." },
      fireside = { "The worst level yet for dying. Let's not do that again." },
      bard = { "Never had the spirit healer been so busy as in this verse." } },
    questsFew = {
      chronicle = { "Only %q% %qv% recorded in this chapter; the rest of it was road." },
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
      bard = { "The owls kept the hero company through the small hours." } },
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

----------------------------------------------------------------------------
-- The book's refrain (Vo.REFRAINS): each character's narrator keeps one of these as their own, and it
-- closes the preface and now and then a finished chapter. Only %name%.
----------------------------------------------------------------------------
if Vo and Vo.REFRAINS then
  local R = {
    chronicle = { "And so the record continues.", "Thus it was written, and thus it remains.",
      "The account is true in every particular.", "Let the record show that %name% went on.",
      "So ends the entry; the road does not.", "Set down faithfully, as it happened.",
      "The ink dries; the journey does not wait.", "Nothing here has been embellished. Much has been omitted.",
      "Another page, another day, the same %name%.", "Here the scribe rests the pen, briefly.",
      "What follows, follows. What is written, stands.", "The chronicle notes it, and moves on.",
      "These are the facts. The legend can wait.", "Recorded without fear or favour.",
      "One more stone in the long wall of the record.", "And the road ran on, as roads do.",
      "So it was, and so it is set down.", "The history of %name% is not yet finished.",
      "Witnessed, weighed and written.", "Turn the leaf; the account goes on.",
      "This much is certain. The rest is yet to be written.", "Let it stand in the record.",
      "The scribe counts the days and keeps the faith.", "Duly noted, and duly kept." },
    fireside = { "Anyway. Where was I?", "And that's how it went. More or less.",
      "Pass the bread. There's more to tell.", "You had to be there, really.",
      "I'm not making this up. Mostly.", "Not bad, for %name%.", "Right. Next bit.",
      "Same old %name%. Wouldn't have it any other way.", "Put another log on. We're not done.",
      "Anyway, that's the gist.", "Ask anyone. They'll tell you the same.",
      "And the kettle's still warm, so let's keep going.", "That's the story. The short version, anyway.",
      "Funny old road, this.", "Good times. Mostly.", "And off we go again.",
      "Bit of a pattern forming, isn't it?", "Remind me to tell you the rest later.",
      "Where does the time go?", "No regrets. Well, a few.", "Classic %name%, that.",
      "And you thought that was the end of it.", "Pour another. This one runs long.",
      "Swear on my boots it's true." },
    bard = { "And the song goes on, and so does %name%.", "Strike the chord again; the road is long.",
      "So sing it once, and sing it twice.", "Hey, the road; ho, the road; on and on it goes.",
      "And the lute plays on.", "Remember this verse; it comes again.",
      "One more verse for %name%, one more for the road.", "And the tale grows taller with every telling.",
      "Raise a cup to the road, and to %name%.", "Let the hall ring with it.",
      "Hum it if you know it; it is not yet done.", "And still the boots kept singing.",
      "So the verse ends, and the next one waits.", "On, ever on, the song of %name%.",
      "Pluck the string, and the story answers.", "Sing low, sing long, sing on.",
      "And the drum keeps the time of the road.", "Every road a verse, every verse a road.",
      "Lift your voice; the tale is not yet told.", "The song has no last line, only the next.",
      "And the harp remembers what the heart forgets.", "From the first note to this one, the road.",
      "Sing it true, and sing it bold.", "And the chorus rises once again." },
  }
  for voice, list in pairs(R) do
    Vo.REFRAINS[voice] = Vo.REFRAINS[voice] or {}
    append(Vo.REFRAINS[voice], list)
  end
end

----------------------------------------------------------------------------
-- Round C: more lines for the slots still at two or three a voice
----------------------------------------------------------------------------
if Vo and Vo.M then
  voiced(Vo.M, {
    abandon = {
      chronicle = { "%Q% %qv% set aside unfinished.", "%name% chose not to complete %q%." },
      fireside = { "%Q% didn't make the cut.", "You walked away from %q%, and slept fine." },
      bard = { "%Q% the hero left behind, no verse for them.", "Some roads end untaken: %q%.", "%Q% fell from the song unfinished." } },
    bond = {
      chronicle = { "Trust between %name% and %who% grew in this chapter.", "%who% became a familiar ally." },
      fireside = { "%who% is starting to feel like part of the furniture. The good kind.", "You and %who%: a proper pair now." },
      bard = { "Two roads ran as one: the hero's and %who%'s.", "A friendship was sung into being with %who%.", "Shoulder to shoulder with %who%, the bond held fast." } },
    btRevenge = {
      chronicle = { "The account between %name% and %who% was settled.", "%Who% paid for an old victory over %name%." },
      fireside = { "%Who% had it coming, and you delivered.", "Remember %who%? They remember you now." },
      bard = { "The wheel turned, and %who% lay where the hero once had lain.", "An old score settled in steel with %who%.", "%Who% learned that debts are paid." } },
    byKills = {
      chronicle = { "Battle, more than duty, furnished this level.", "The foes of the field paid for this level." },
      fireside = { "You hit things until the bar filled. Effective, if not elegant.", "Mostly fighting. Your sword arm noticed." },
      bard = { "The clash of arms, not the quest-giver's word, raised the hero here.", "Most of the climb was fighting, each foe a step upon the stair.", "It was fighting, more than errands, that won this level." } },
    byQuests = {
      chronicle = { "The quest-givers of the land paid for this level.", "Duties done, rather than foes felled, earned this level." },
      fireside = { "Errands, mostly. Somebody has to do them.", "The notice boards did most of the work this time." },
      bard = { "Promise by promise, quest by quest, this level was earned.", "The quest-givers' thanks lifted the hero most of the way.", "Errand on errand, the stair was climbed." } },
    campObjs = {
      chronicle = { "The camps were furnished: %o%.", "%name% found %o% beside the fires." },
      fireside = { "%O% by the fire. Some people really do bring the house.", "Camps with %o%. You could get used to this." },
      bard = { "By the embers stood %o%, and weary hands were glad.", "The camps were rich with %o%.", "%O%, and the fireside felt like home." } },
    chainDone = {
      chronicle = { "%t% was completed in full.", "The last part of %t% was handed in during this chapter." },
      fireside = { "%t%, done and dusted. Finally.", "You saw %t% to the end. Somebody give you a medal." },
      bard = { "The final verse of %t% was sung.", "%t% reached its last page, and the hall cheered.", "Every link of %t% forged, and the chain complete." } },
    cleanStreak = {
      chronicle = { "The %o% chapter running passed without a death.", "This was the %o% chapter in succession in which %name% did not fall." },
      fireside = { "That makes it the %o% level in a row with no deaths. Showing off now.", "Still no deaths. That's the %o% level running." },
      bard = { "The %o% verse in a row without a fall.", "It was the %o% verse running, and the spirit healer sat idle.", "For the %o% verse the hero stood unbowed." } },
    closeNoFall = {
      chronicle = { "Danger came near, but no death is written here.", "The margin was narrow at times; it held." },
      fireside = { "A few scares, but you're still here.", "Your health bar had a rough time. You didn't." },
      bard = { "The grave's door creaked, and stayed shut.", "It was close, so close, and still the hero stood.", "The thread of life wore thin in places, and did not break." } },
    closeWho = {
      chronicle = { "%who% left %name% with %pct% health.", "Against %who%, only %pct% health remained." },
      fireside = { "%who%. %pct% health. Never again.", "You and %who% had a moment, and you won it with %pct% to spare." },
      bard = { "With %pct% health left the hero stood before %who%, and did not yield.", "%who% struck again and again, and the last %pct% health was just enough.", "The hero was at %pct% health, a hair from the grave, and then it was %who% who fell." } },
    dgLoot = {
      chronicle = { "%I% was taken from %d%.", "%d% yielded %i% to %name%." },
      fireside = { "%I%, straight out of %d%. Worth the trip.", "You won %i% in %d% and grinned all the way out." },
      bard = { "%I%, the prize of %d%.", "Out of %d% came %i%, gleaming.", "The dark of %d% gave up %i%." } },
    dgSpotless = {
      chronicle = { "Every member of the party survived %d%.", "%d% was cleared with no loss of life." },
      fireside = { "Nobody died in %d%. Tell everyone.", "%D%, start to end, and everybody walked out." },
      bard = { "%D% was walked and every soul came home.", "Not a single grave in %d%.", "Whole they went into %d%, and whole they came out." } },
    dingDay = {
      chronicle = { "Level %next% was won in %z% in the middle of the day.", "In %z%, at midday, the chapter came to its end." },
      fireside = { "Level %next% in %z%, lunchtime-ish.", "Level %next%, %z%, with plenty of the day still left." },
      bard = { "At midday in %z% the next verse began: level %next%.", "%Z% at noon, and level %next%.", "In the noon of %z%, level %next% was sung." } },
    dingNight = {
      chronicle = { "In %z%, long after dark, level %next% was attained.", "Night had fallen in %z% when the chapter ended." },
      fireside = { "Level %next% in %z%, at an hour no sensible person keeps.", "Level %next%, %z%, way past bedtime." },
      bard = { "Late in %z%, by lantern light, level %next%.", "The night hours in %z% brought level %next%.", "When %z% slept, level %next% came." } },
    dingQuest = {
      chronicle = { "The turn-in of %t% marked level %next%.", "%t% concluded both itself and the chapter." },
      fireside = { "%t% handed in, ding, level %next%. Perfect timing.", "%t% was worth exactly one level. Neat." },
      bard = { "With %t% done, the next verse began: level %next%.", "%t% sealed the verse, and level %next% came.", "%t%: the final word of the chapter." } },
    duel = {
      chronicle = { "%N% duels are entered in this chapter.", "%name% accepted %n% challenges." },
      fireside = { "%N% duels. Somebody can't say no.", "You duelled %n% times. Win some, lose some." },
      bard = { "%N% times the duelling flag was planted, and the hero stood beside it.", "%N% friendly bouts, for honour and for fun.", "%N% times a challenge was called, and %n% times the hero answered." } },
    fallStreak = {
      chronicle = { "Again a fall, the %o% chapter running.", "Death was present in the %o% chapter in succession." },
      fireside = { "%O% level running with a death in it. The graveyard's saving you a spot.", "Another death. You're keeping the spirit healers busy." },
      bard = { "The %o% verse in a row, and the hero fell in this one too.", "%O% verse running, and still the graveyard was on the way.", "The spirit healer sighs: the %o% verse, again." } },
    faster = {
      chronicle = { "This level took %d% less than its predecessor.", "%name% finished this chapter %d% sooner than the last." },
      fireside = { "%D% faster than before. Getting the hang of it.", "Beat the last level by %d%." },
      bard = { "Quicker by %d% than the last, the verse ran on.", "%D% swifter than the verse before.", "This level took %d% less than the one before." } },
    firstCraft = {
      chronicle = { "The first crafted work of %name% is recorded here.", "Here %name% first made something by hand." },
      fireside = { "First thing you ever made. Keep it, even if it's ugly.", "Your first craft. Everyone starts somewhere." },
      bard = { "The first thing was shaped by the hero's hands, and it held together.", "The hero made something for the first time, and somewhere a craftsman stirred.", "From raw stuff the hero made a first finished thing." } },
    firstDuel = {
      chronicle = { "Here %name% answered a duel for the first time.", "The first duel of %name% took place in this chapter." },
      fireside = { "First duel. Nerves, then fun.", "You fought your first duel and lived to brag about it." },
      bard = { "The hero's first duel was offered, and accepted.", "A flag in the earth: the first duel.", "Blades met in sport for the first time." } },
    firstRez = {
      chronicle = { "%name% was restored to life by another for the first time.", "The first resurrection by another hand is noted here." },
      fireside = { "First time someone saved you the corpse run.", "Someone brought you back. First time. Never forget it." },
      bard = { "A friendly hand drew the hero back from the dead, the first of many such debts.", "The hero was raised by another's spell for the first time.", "By a stranger's grace the hero was raised, and that was a first." } },
    firstTrade = {
      chronicle = { "%name% concluded a first trade with another adventurer.", "The first exchange with another player took place in this chapter." },
      fireside = { "First trade with a real person. Count your change.", "Your first trade. Hope you got the better end." },
      bard = { "Goods for goods, the first fair trade.", "The first deal struck between two travellers.", "A first trade, sealed with a nod." } },
    home = {
      chronicle = { "%S%. A new hearth was chosen.", "%S%, and a new home was recorded." },
      fireside = { "%S%. Nice spot. Good inn.", "%S%, because everybody needs a place to come back to." },
      bard = { "%S%, and the hearth was made home.", "%S%: a place to return to.", "%S%, a door to come home through." } },
    killer = {
      chronicle = { "%who% claimed the life of %name% in this chapter.", "A fall at the hands of %who% is recorded." },
      fireside = { "%who% got you. It happens.", "You lost to %who%. Grudge noted." },
      bard = { "Before %who% the hero fell, and the verse notes it.", "One fall in this verse belongs to %who%, and the song remembers.", "The verse names %who%, who laid the hero low." } },
    killers = {
      chronicle = { "Recorded as slayers of %name%: %who%.", "%name% fell to %who%." },
      fireside = { "A list of names you won't forget: %who%.", "%who%. Each one got you once." },
      bard = { "The verse names them all: %who%.", "First one and then another laid the hero low: %who%.", "A roll of foes who won the day: %who%." } },
    manyDays = {
      chronicle = { "%n% days are covered by this chapter.", "The chapter stretched across %n% days." },
      fireside = { "%N% days on this one. No rush.", "Took you %n% days. The level wasn't going anywhere." },
      bard = { "%N% days the verse was sung.", "Across %n% days the chapter wound.", "%N% days it took, and none of them wasted." } },
    milestone = {
      chronicle = { "%S%. The record marks it.", "%S%, as the tally shows." },
      fireside = { "%S%. Not bad at all.", "%S%. Somebody bake a cake." },
      bard = { "%S%, and the drums rolled.", "%S%: a marker on the road.", "%S%, and the hall cheered." } },
    mirth = {
      chronicle = { "A lighter moment was also recorded: %m%.", "The record allows itself one smile: %m%." },
      fireside = { "And let's not forget %m%.", "Also: %m%. Yes, really." },
      bard = { "A laugh in the verse: %m%.", "And the hall chuckled at %m%.", "A merry interlude: %m%." } },
    moodSwift = {
      chronicle = { "The chapter was concluded swiftly.", "Little time passed between the start and the end of this chapter." },
      fireside = { "That one flew by.", "Blink and you missed it." },
      bard = { "A verse sung in a single breath.", "Swift as a bowstring, this verse.", "Over before the echo faded." } },
    night = {
      chronicle = { "Most of this chapter was written by lamplight.", "The greater part of these entries were made after midnight." },
      fireside = { "Late nights again. The innkeeper knows you by name.", "You did this one at owl o'clock." },
      bard = { "By lamplight the verse was made.", "In the dark hours the hero walked.", "The night watch knew this verse by heart." } },
    oneSitting = {
      chronicle = { "This chapter began and ended on the same day.", "A single day sufficed for this chapter." },
      fireside = { "One day. Done.", "All in one go. Tidy." },
      bard = { "All of it, sung in a single day.", "From morning to night, the full verse.", "A single day, a single verse." } },
    pause = {
      chronicle = { "The chapter was interrupted for %d%.", "A gap of %d% divides this chapter." },
      fireside = { "You wandered off for %d% in the middle.", "%D% off in the middle. Life happens." },
      bard = { "%D% of quiet broke the verse in two.", "The song paused %d%, and found its place again.", "A rest of %d%, and then the tune returned." } },
    poorer = {
      chronicle = { "The chapter closed with %name% %m% poorer.", "Expenses exceeded income by %m%." },
      fireside = { "Down %m%. Gold comes and goes.", "%M% lighter. The trainers thank you." },
      bard = { "The road cost the hero %m% more than it paid.", "The hero spent more than was earned, by %m%.", "%M% spent, and the verse none the worse." } },
    rested = {
      chronicle = { "Rested experience accounted for much of the gain.", "Time spent at rest repaid itself in this chapter." },
      fireside = { "The inn bonus did half the work. Cheers, innkeeper.", "Rested XP: the best kind of XP." },
      bard = { "The hero had rested well, and the experience came easier for it.", "A good night's sleep went into every blow, and the level came quicker.", "Rested and bright, the hero climbed." } },
    returnBreak = {
      chronicle = { "After %d% away, %name% returned to the road.", "%name% resumed the journey after %d%." },
      fireside = { "Back after %d%. Welcome back.", "%D% away. The road kept your spot." },
      bard = { "For %d% the road lay empty, and then the hero's step returned.", "After %d%, the boots found the road again.", "The silence lasted %d%; now the verse resumes." } },
    reunion = {
      chronicle = { "%name% and %who% met once more.", "After a long absence, %who% was encountered again." },
      fireside = { "%who% turned up again. Small world.", "Bumped into %who% again. Good to see them." },
      bard = { "%who% returned, and the verse grew warm.", "Old roads crossed again, and %who% was standing where they met.", "There was an old friend's face in the crowd: %who%." } },
    richer = {
      chronicle = { "Income exceeded expense by %m%.", "The chapter's balance stands at %m% gained." },
      fireside = { "Up %m%. Treat yourself.", "%M% in the black. Nice." },
      bard = { "%M% the richer, and the purse sang.", "The hero's purse grew by %m% along the way.", "%M% to the good, and a jingle in the step." } },
    skillUp = {
      chronicle = { "%p% advanced to %r%.", "%name% raised %p% to %r%." },
      fireside = { "%p% at %r% now. Practice pays.", "Your %p% hit %r%. Getting handy." },
      bard = { "%p% rose to %r%, and the hands grew wise.", "With practice the hero's %p% came to %r%.", "The hero reached %r% in %p%, and the work sang." } },
    slower = {
      chronicle = { "This level took %d% more than its predecessor.", "%name% spent %d% longer on this chapter than the last." },
      fireside = { "%D% slower than the last. Who's counting? Me, apparently.", "Took %d% longer. Scenic route." },
      bard = { "Longer than the last by %d%, and none the poorer for it.", "The verse lingered %d% longer than the one before it.", "This level took %d% longer than the last, and was savoured." } },
    upgrade = {
      chronicle = { "%S%. The equipment of %name% improved.", "%S%, a welcome change." },
      fireside = { "%S%. Shiny.", "%S%. You kept checking your character sheet." },
      bard = { "%S%, and the hero gleamed.", "%S%, new gear for the road ahead.", "%S%, and the old kit was retired." } },
    upgrades = {
      chronicle = { "%N% items of equipment were replaced.", "The equipment of %name% changed in %n% places." },
      fireside = { "%N% pieces of new kit. Dress-up time.", "You swapped %n% bits of gear. The vendor got the rest." },
      bard = { "%N% new pieces, and the hero shone.", "%N% times the gear grew better.", "Steel and cloth renewed in %n% places." } },
  })
end

if Vo and Vo.L then
  voiced(Vo.L, {
    auction = {
      chronicle = { "%name% did business with the auctioneers." },
      fireside = { "There was the usual auction house browsing.", "You checked prices. Then checked them again." },
      bard = { "The auctioneer's bell rang for the hero.", "Gold for goods, under the hammer.", "Bid and buyout, the market's song." } },
    camp = {
      chronicle = { "A camp was made and a rest taken." },
      fireside = { "A fire, a seat, five minutes of peace.", "You rested by a campfire and nobody bothered you." },
      bard = { "By the fire the weary hero sat.", "The embers hummed a resting tune.", "A camp, a fire, a breath." } },
    close = {
      chronicle = { "One encounter nearly proved fatal." },
      fireside = { "One fight. You know the one.", "You very nearly didn't make it, once." },
      bard = { "Once death came close enough to touch, and the hero lived.", "Once death leaned in close, thought better of it, and leaned away.", "One fight nearly ended the song." } },
    craft = {
      chronicle = { "Crafting occupied some of the hours of %name%." },
      fireside = { "Some time at the bench, too. Productive.", "You made some things. Useful, mostly." },
      bard = { "The bench rang with honest work.", "Tools in hand, the hero made.", "Craft and care between the fights." } },
    fish = {
      chronicle = { "The rod produced %f%." },
      fireside = { "Fishing break: %f%.", "You landed %f% and called it a good afternoon." },
      bard = { "The line came up with %f%.", "Patience at the water brought %f%.", "From the shallows, %f%." } },
    flight = {
      chronicle = { "%name% added a flight path to the map." },
      fireside = { "New flight path. Fewer long walks.", "One more flight master knows your face." },
      bard = { "One more gryphon road, and the world a little smaller.", "The flight masters added a name to their books.", "A new flight path was learned, and the sky had one more road in it." } },
    rare = {
      chronicle = { "A seldom-seen creature fell to %name%." },
      fireside = { "Bagged a rare. Lucky.", "A rare one, and you got there first." },
      bard = { "A rare beast met its end.", "A beast few have ever seen was found, and felled.", "The rare one fell, and the tale grew." } },
    rez = {
      chronicle = { "%name% was returned to life by an ally." },
      fireside = { "Someone brought you back. Be grateful.", "A rez from a friend. Saved a long run." },
      bard = { "A friend's spell was spoken, and the hero rose.", "The hero lay dead, and a kindly voice called them back.", "At a friend's word the hero came back from the dead." } },
  })
end

if Vo and Vo.PREFACE then
  voiced(Vo.PREFACE, {
    clean = {
      chronicle = { "The record holds no death so far." },
      fireside = { "Never died. Not once. Yet." },
      bard = { "Death has knocked at no door of this tale.", "Unbroken, unburied, the hero walks." } },
    close = {
      chronicle = { "The chapters follow, one for every level." },
      fireside = { "Each level gets its own chapter. Get comfortable." },
      bard = { "A verse for every level; listen now.", "Level by level, the song unfolds." } },
    deeds = {
      chronicle = { "To date: %q% and %f%." },
      fireside = { "%Q% and %f% so far. Busy, busy." },
      bard = { "%Q% done and %f% fallen, and more to come.", "The tally sings: %q%, %f%." } },
    falls = {
      chronicle = { "The record counts %d%." },
      fireside = { "%D% times down. Not that anyone's keeping score. The book is." },
      bard = { "%D% times fallen, and as many times risen.", "%D% times the grey road, and back each time." } },
    family = {
      chronicle = { "The name %last% is set down here for the first time, but not the last." },
      fireside = { "Somewhere, a grandmother of the %last% line would be proud." },
      bard = { "Sing out the name of %last%.", "Let %last% ring in every hall." } },
    known = {
      chronicle = { "%first% is known abroad as %epithet%." },
      fireside = { "They've started calling %first% %epithet%. It stuck." },
      bard = { "The road names %first% %epithet%.", "Hear the name: %first%, %epithet%." } },
    lands = {
      chronicle = { "The journey has taken %first% through %n%." },
      fireside = { "%N% visited, and counting." },
      bard = { "%N% the hero's boots have known.", "Through %n% the song has travelled." } },
    open = {
      chronicle = { "These pages tell of %full%, %who%, from the first day in %zone%." },
      fireside = { "So. %full%. %Who%. Started in %zone%. Let me tell you about it." },
      bard = { "Gather round for %full%, %who%, whose road began in %zone%.", "In %zone% the song of %full% began: %who%, and nothing more." } },
  })
end

if Vo and Vo.M then
  voiced(Vo.M, {
    exLearned = {
      chronicle = { "The training of %name% added %s%.", "Instruction this chapter covered %s%." },
      fireside = { "Fresh from the trainer: %s%.", "You paid the trainer and walked out with %s%." },
      bard = { "The masters taught, and the hero took up %s%.", "%s%, new skills for the road." } },
    exPlace = {
      chronicle = { "%p% was entered on the map of %name%.", "The record adds %p% to the known places." },
      fireside = { "Wandered into %p%. Nice spot.", "%P%: found it, ticked it off." },
      bard = { "%P% rose up before the hero, new and strange.", "The road gave up %p%, a name for the map." } },
    exPlaces = {
      chronicle = { "%N% places, %p% the first, were added to the map.", "The explorations of this chapter found %n% places, %p% among them." },
      fireside = { "%N% new places, and %p% was the first. You do like a wander.", "You uncovered %n% bits of map, %p% first." },
      bard = { "%N% new places sang their names to the hero, %p% the first.", "From %p% onward, %n% places joined the map." } },
    roadLong = {
      chronicle = { "On foot alone, %name% covered about %mi% miles.", "The trail records roughly %mi% miles walked." },
      fireside = { "%mi% miles of walking. Your boots need a holiday.", "Roughly %mi% miles on foot. Every one of them felt." },
      bard = { "For %mi% miles the road unrolled, and the hero walked it.", "The road was long, %mi% miles of it." } },
    roadShort = {
      chronicle = { "Very little ground was covered on foot in this chapter.", "The work of this chapter lay within a short walk." },
      fireside = { "Barely left the neighbourhood this time.", "Short walks, all of them. Efficient." },
      bard = { "Few steps, many deeds.", "The road stayed close to home this verse." } },
    titles = {
      chronicle = { "The work of this chapter included %t%.", "Recorded among the deeds of this chapter: %t%." },
      fireside = { "Among them, if you remember: %t%.", "And %t%, of course." },
      bard = { "Sing too of %t%.", "In the verse there is room for %t%." } },
    hdChapter = {
      chronicle = { "%H% was observed during this chapter.", "The season of %h% marks these pages." },
      fireside = { "%H% was on. Festive.", "This one happened during %h%, so there were decorations everywhere." },
      bard = { "The bells of %h% rang through this verse.", "In the season of %h% the hero walked." } },
    ldRicher = {
      chronicle = { "The accounts of this chapter close %gain% to the good.", "%gain% was added to the purse of %name%." },
      fireside = { "%gain% richer. Not bad at all.", "Up %gain% this level. The purse is pleased." },
      bard = { "%gain% richer, and the purse sang.", "The verse ended %gain% heavier in gold." } },
    ldPoorer = {
      chronicle = { "Outgoings exceeded income by %loss%.", "%name% closed this chapter %loss% poorer." },
      fireside = { "%loss% gone. Easy come, easy go.", "Down %loss%. The trainers send their regards." },
      bard = { "The road took %loss% from the purse, as roads do.", "The purse wept %loss% this verse." } },
    ldGear = {
      chronicle = { "The equipment of %name% advanced from item level %from% to %to%.", "Item level %from% gave way to %to% over the chapter." },
      fireside = { "Kit went from %from% to %to%. Practically new.", "Item level %from% in, %to% out. Upgrades everywhere." },
      bard = { "Piece by piece the hero was clad anew, from item level %from% to %to%.", "There was new steel and new cloth, and item level %from% became %to%." } },
    rsRepair = {
      chronicle = { "%Bill% was paid to the armourers.", "The cost of repairs in this chapter came to %bill%." },
      fireside = { "%Bill% to the smith. Ouch.", "Repairs: %bill%. Your armour has seen things." },
      bard = { "The anvil rang, and %bill% was paid.", "It cost %bill% to have the hero's gear made whole again." } },
    armsFarewell = {
      chronicle = { "%Old% was retired from use.", "After long service, %old% was put away." },
      fireside = { "%Old%: retired with honours.", "You let go of %old%. Sniff." },
      bard = { "The road of %old% was done, and the hero laid it down gently.", "Something better came along, and %old% was hung upon the wall." } },
    dgRegular = {
      chronicle = { "The %nth% run into %d% is recorded.", "%D% was visited again, the %nth% time." },
      fireside = { "%D%, the %nth% time. Regular customer.", "Back to %d%. Run %n%. Same old." },
      bard = { "Down into %d% again, the %nth% time.", "The %nth% descent into %d%." } },
  })
end

----------------------------------------------------------------------------
-- More epithets: each trait unlocks more of its list as it grows, so these are the later, grander titles
----------------------------------------------------------------------------
if Vo and Vo.TRAITS then
  local MORE = {
    wanderer = { "Map-Eater", "the Roadworn", "Dust-on-Boots", "Over-the-Next-Hill", "the Far-Gone" },
    unbroken = { "the Unfallen", "Grave-Shy", "Never-Knelt", "the Spotless", "Untouched-by-Death" },
    undaunted = { "Thrice-Risen", "the Unkillable", "Back-Again", "the Grave-Walker", "Gets-Up-Anyway" },
    friend = { "Hearth-Friend", "Shares-the-Loot", "the Trusted", "Shoulder-to-Lean-On", "Everyone's Second" },
    lone = { "the Unaccompanied", "One-Shadow", "Party-of-One", "the Quiet Blade", "No-Need-for-Help" },
    gatherer = { "Pack-Heavy", "Leaf-and-Lode", "the Forager", "Every-Node", "Bag-Full" },
    angler = { "Line-Caster", "the Still Water", "Bobber-Watcher", "Fish-Whisperer", "Lord of the Line" },
    artisan = { "Bench-Bound", "Tool-Belt", "Sure-Hands", "Maker-of-Many", "the Craftsworn" },
    merchant = { "Gold-Hand", "the Haggler", "Buy-Low", "the Auctioneer's Friend", "Purse-Proud" },
    delver = { "Torch-Bearer", "Stone-Deep", "the Underway", "Depth-Sworn", "Of-the-Deep-Halls" },
    warbound = { "the Warborn", "Honour-Bright", "Field-Tested", "the Relentless", "Battle-Scarred" },
    dutiful = { "Notice-Board Hero", "the Steadfast", "Errand-Runner", "Keeps-Their-Word", "the Ever-Willing" },
    restless = { "Never-Finished", "the Distracted", "Next-Thing", "Wanders-Off", "the Impatient" },
    newcomer = { "the Green", "Just-Arrived", "Starter-Sword" },
    nightowl = { "the Lamplit", "Midnight-Blade", "the Wakeful", "Owl-Friend" },
    jester = { "Laughs-Last", "the Pratfall", "Banana-Peel", "the Merry" },
    survivor = { "Sliver-of-Life", "the Barely-There", "Edge-Walker", "One-Hit-Left" },
    camper = { "Ember-Friend", "the Bedrolled", "Fire-Sitter", "Smoke-in-Hair" },
    skyfarer = { "Wing-Bound", "the High Road", "Gryphon's Regular", "Lands-Anywhere" },
    socialite = { "Met-on-the-Road", "Hand-Shaker", "Never-a-Stranger", "Says-Hello" },
    rarehunter = { "Rare-Finder", "the Fortunate", "Silver-Eye", "Sees-Them-First" },
  }
  for key, list in pairs(MORE) do
    local t = Vo.TRAITS[key]
    if type(t) == "table" and type(t.epithets) == "table" then append(t.epithets, list) end
  end
end

----------------------------------------------------------------------------
-- Round C, second batch: more for the slots at three a voice
----------------------------------------------------------------------------
if Vo and Vo.M then
  voiced(Vo.M, {
    afternoon = {
      chronicle = { "The chapter was chiefly an afternoon's work.", "Most entries in this chapter bear afternoon hours." },
      fireside = { "Afternoon adventuring. Tea break optional.", "Mostly afternoons. The sensible hours." },
      bard = { "The long gold of afternoon carried this verse.", "Between noon and dusk the verse was made." } },
    evening = {
      chronicle = { "In this chapter the evenings did most of the work.", "The work of this chapter was done after supper." },
      fireside = { "An after-supper sort of level.", "Evenings again. Feet up, sword out." },
      bard = { "When the day's work ended, the verse began.", "The evening lamps lit this verse." } },
    morning = {
      chronicle = { "Much of this chapter was completed in the morning hours.", "%name% did most of this work before noon." },
      fireside = { "Morning person, are we? Most of this before lunch.", "Early starts this level. Coffee first, then kobolds." },
      bard = { "With the first light the verse began.", "A morning verse, fresh as dew." } },
    weekend = {
      chronicle = { "The chapter was largely written over a weekend.", "Weekend days account for most of this chapter." },
      fireside = { "Weekend adventuring. No alarms, no excuses.", "A lazy weekend's level, and a good one." },
      bard = { "When the week's work rested, the verse ran free.", "A holiday from the week, a verse for the road." } },
    inns = {
      chronicle = { "Inns sheltered %name% more than once in this chapter.", "The road passed through several inns." },
      fireside = { "A few nights at the inn. The beds were lumpy.", "Inns along the way. Someone always snores." },
      bard = { "Inn doors opened, and the weary came in.", "The inns rang with tales, and the hero's was among them." } },
    sittings = {
      chronicle = { "The chapter was written across %n% sessions.", "%N% separate sessions make up this chapter." },
      fireside = { "%N% sittings. A little here, a little there.", "Bit by bit: %n% sessions in all." },
      bard = { "%N% times the tale was taken up.", "In %n% sittings the verse was woven." } },
    marathon = {
      chronicle = { "One session lasted %d% without pause.", "%name% once played on for %d% without stopping." },
      fireside = { "%D% straight, once. Did you eat?", "One session went on for %d%. Hydrate." },
      bard = { "%D% the hero rode without rest.", "A single long ride of %d%." } },
    flights = {
      chronicle = { "%N% flight paths were added in this chapter.", "The flight masters recorded %n% new paths." },
      fireside = { "%N% new flight paths. Fewer blisters.", "You learned %n% flight paths. Lazy, efficient, same thing." },
      bard = { "%N% new ways to cross the world by wing.", "The sky opened %n% new ways." } },
    emotes = {
      chronicle = { "%who% acknowledged %name% along the way.", "Greetings were exchanged with %who%." },
      fireside = { "%who% said hello. Nice people about.", "You got a wave from %who%. Wave back next time." },
      bard = { "%who% hailed the hero on the road.", "A greeting from %who%, warm as fire." } },
    trades = {
      chronicle = { "%N% trades with other players are recorded.", "%name% concluded %n% trades." },
      fireside = { "%N% trades. Wheeling and dealing.", "You traded %n% times. Fair deals, mostly." },
      bard = { "%N% times goods crossed hands.", "%N% trades were made with other travellers, each sealed with a nod." } },
    crafted = {
      chronicle = { "%N% items were crafted in this chapter.", "%name% made %n% items." },
      fireside = { "%N% things made. Your bags are full of them.", "You crafted %n% things. Some were even useful." },
      bard = { "%N% things shaped by careful hands.", "%N% works of the bench, each a small song." } },
    sales = {
      chronicle = { "%N% auctions were sold in this chapter.", "The auction house sold %n% of %name%'s lots." },
      fireside = { "%N% sales. The mailbox jingled.", "You sold %n% things at the auction house. Kerching." },
      bard = { "%N% lots sold, and the purse rejoiced.", "%N% times the hammer fell, and the hero's goods were sold." } },
    expired = {
      chronicle = { "%N% auctions expired unsold.", "%n% lots returned without a buyer." },
      fireside = { "%N% auctions came home. Try lower.", "%N% unsold. The market wasn't in the mood." },
      bard = { "%N% auctions ran out, and the goods came home unsold.", "%N% wares returned, unwanted for now." } },
    purseMark = {
      chronicle = { "%S%. The purse reached a new mark.", "%S%, a sum worth noting." },
      fireside = { "%S%. Treat yourself. Or don't.", "%S%. Someone's doing well." },
      bard = { "%S%, and the coins sang.", "%S%: a fortune for the road." } },
    capReached = {
      chronicle = { "%c% was reached in this chapter.", "The record notes %c%." },
      fireside = { "%c%. Time to see the trainer.", "%c%. Next rank, here we come." },
      bard = { "%c%: the rank was reached, and the next one waits.", "%c%! The hero's craft had grown great enough to have a name." } },
    dungeonRuns = {
      chronicle = { "%N% times the record finds %name% at the gates of %d%.", "%N% runs through %d% are recorded." },
      fireside = { "%n% runs of %d%. You've got the map memorised.", "%d% again and again: %n% times." },
      bard = { "%N% times into %d% went the hero.", "%d% knew the hero's step, %n% times over." } },
    firstBoss = {
      chronicle = { "%name% defeated a boss for the first time.", "The first boss kill of %name% is recorded here." },
      fireside = { "First boss down. Remember that feeling.", "Your first boss. The loot was probably cloth." },
      bard = { "The first great foe fell.", "A first boss was beaten, and the halls rang with it." } },
    firstDeath = {
      chronicle = { "The first death of %name% is recorded in this chapter.", "%name% fell for the first time." },
      fireside = { "First death. It's a rite of passage.", "You died for the first time. Everyone does." },
      bard = { "It was the hero's first fall, and the first rising after it.", "The long road back from the graveyard was walked for the first time." } },
    firstDungeon = {
      chronicle = { "%name% entered a dungeon for the first time.", "The first dungeon of %name% is recorded here." },
      fireside = { "First dungeon. You followed the tank and hoped.", "Your first dungeon. You'll never forget the smell." },
      bard = { "The first descent into the deep.", "Into a dungeon the hero went, for the first time in the song." } },
    firstFind = {
      chronicle = { "%S%, the first of its kind.", "%S%. A first." },
      fireside = { "%S%. First of many, hopefully.", "%S%. You kept looking at it." },
      bard = { "%S%, a first treasure.", "%S%, and the hero's eyes shone." } },
    wipeOnly = {
      chronicle = { "%b% defeated the company.", "Against %b% the party fell." },
      fireside = { "%b% wiped you. Rude.", "%b% won. Rematch pending." },
      bard = { "%b% beat the whole company, and went unbeaten in this verse.", "Before %b% the band lay low." } },
    wipeThenWin = {
      chronicle = { "%b% won the first encounter and lost the next.", "After a wipe, %name% returned and defeated %b%." },
      fireside = { "%b% got you once. Then never again.", "Wiped on %b%, ran back, won. Classic." },
      bard = { "%b% laughed once, and fell the second time.", "Back from the grave to bring %b% down." } },
    grudge = {
      chronicle = { "%who% slew %name% once more, as in chapter %r%.", "Again %who%, as in chapter %r%." },
      fireside = { "%who% again. They've got your number since chapter %r%.", "Chapter %r%, and now this. %who% has a habit." },
      bard = { "It was %who% again, just as in chapter %r%, and again the hero fell.", "The old foe %who% struck again, as in chapter %r%." } },
    revenge = {
      chronicle = { "%who%, victor of chapter %r%, was defeated.", "The fall of chapter %r% was repaid in kind: %who% fell." },
      fireside = { "%who% had it coming since chapter %r%.", "Remember chapter %r%? %who% does now." },
      bard = { "The debt from chapter %r% was paid: %who% fell.", "%who% fell, and chapter %r% was answered." } },
    comeback = {
      chronicle = { "After the hardships of chapter %r%, this chapter went well.", "Chapter %r% was hard; this one less so." },
      fireside = { "Chapter %r% was rough. This one, not so much.", "Bounced back from chapter %r%. Nicely done." },
      bard = { "From the dark of chapter %r% the hero rose.", "After chapter %r%, a brighter verse." } },
    moodCompany = {
      chronicle = { "Much of this chapter was spent in company.", "Others travelled alongside %name% for much of this chapter." },
      fireside = { "Plenty of friendly faces on this stretch.", "Friends around, the whole level long." },
      bard = { "A verse for many voices.", "Shoulder to shoulder through this verse." } },
    moodDeep = {
      chronicle = { "Dungeons dominated this chapter.", "Much of the chapter was spent underground." },
      fireside = { "Mostly underground this level. Pale, are we?", "Dungeons, dungeons, dungeons." },
      bard = { "A verse sung in the deep.", "The dark halls held this verse." } },
    kindErrand = {
      chronicle = { "Errands and deliveries made up much of the work.", "The chapter's quests were mostly messages and errands." },
      fireside = { "Lots of 'take this to so-and-so'.", "Errands. So many errands." },
      bard = { "Word and parcel carried far.", "The messenger's verse." } },
    kindEscort = {
      chronicle = { "An escort is recorded in this chapter.", "%name% guided someone safely in this chapter." },
      fireside = { "An escort. Walking slowly, fighting quickly.", "You babysat an escort. They lived, mostly." },
      bard = { "A charge was kept and brought home safe.", "The hero led someone through danger, and they lived." } },
    kindGather = {
      chronicle = { "Gathering quests made up much of the work.", "Many of this chapter's quests asked for things collected." },
      fireside = { "Bring me eight of those. Then ten of these.", "Collecting. Lots of collecting." },
      bard = { "The gatherer's verse, piece by piece.", "Things were gathered, and things were given, and so the verse grew." } },
    kindHunt = {
      chronicle = { "Hunting quests made up much of the work.", "The chapter's quests called mostly for slaying." },
      fireside = { "Kill ten of these. Then ten more.", "Hunting season, all level long." },
      bard = { "The hunter's verse, blade and bow.", "The wild thinned before the hero." } },
    kindness = {
      chronicle = { "Gratitude was expressed to %name% in this chapter.", "Thanks were given and received." },
      fireside = { "Somebody was grateful. Feels nice.", "A thank-you or two. Manners still exist." },
      bard = { "Thanks were given, and thanks were received, and nobody was the poorer.", "Somebody on the road had a kind word for the hero." } },
    fellowship = {
      chronicle = { "A fellowship was formed in this chapter.", "%name% joined with others in a lasting band." },
      fireside = { "A real band now. Matching tabards next?", "You found a group worth sticking with." },
      bard = { "A fellowship was born.", "Bound by the road, a band was made." } },
    toasts = {
      chronicle = { "A toast was raised to %name%.", "%name% was toasted in this chapter." },
      fireside = { "A toast in your name. Drink up.", "A toast in your honour. Don't let it go to your head." },
      bard = { "Cups were raised to the hero.", "A toast rang out for the hero." } },
    signed = {
      chronicle = { "%who% signed the journal of %name%.", "A line from %who% now stands in this book." },
      fireside = { "%who% signed your book. Fancy.", "%who% left a note in your journal." },
      bard = { "%who% wrote a line in the book of the road.", "The book bears %who%'s mark." } },
    guildJoin = {
      chronicle = { "%name% joined %g%.", "Membership of %g% is recorded." },
      fireside = { "Joined %g%. New friends, new drama.", "You're in %g% now. Welcome aboard." },
      bard = { "Under the banner of %g% the hero stood.", "%g% gained a new name on its rolls, and the hero gained a guild." } },
    rareWho = {
      chronicle = { "%who%, a rare creature, was defeated.", "%name% slew %who%, seldom seen." },
      fireside = { "%who%! Rare, and now dead.", "You got %who%. Lucky." },
      bard = { "%who% of legend fell.", "Rare %who% met the hero's blade." } },
    campDeep = {
      chronicle = { "One camp offered the deepest possible rest.", "A night's rest was taken in full." },
      fireside = { "Slept like a log once. Fully rested.", "One perfect sleep in the bag." },
      bard = { "Once the hero slept as deep as stone.", "One rest was so deep that the hero woke with nothing left to be tired of." } },
    campMany = {
      chronicle = { "%N% camps were made in this chapter.", "%name% rested at %n% campfires." },
      fireside = { "%N% campfires. You do love a sit-down.", "Camped %n% times. Practically outdoorsy." },
      bard = { "%N% fires lit the road.", "By %n% fires the hero rested." } },
    campSleep = {
      chronicle = { "The sleeping bag was unrolled %n%.", "%name% slept in the open %n%." },
      fireside = { "Bedroll out %n%. Comfy.", "You slept out %n%. Bit of a back ache." },
      bard = { "The bedroll knew the ground %n%.", "The hero slept out under no roof at all %n%." } },
    campWith = {
      chronicle = { "%w% shared a fire with %name%.", "The campfire was shared with %w%." },
      fireside = { "Sat by the fire with %w%. Swapped stories.", "%w% joined you at the fire." },
      bard = { "With %w% by the fire, tales were told.", "Embers and %w%, and a song between." } },
    bgWin = {
      chronicle = { "A battleground was won.", "Victory on the battlefield is recorded." },
      fireside = { "One battleground, won. Nice.", "A win on the field." },
      bard = { "The banners rose in victory.", "The field was won." } },
    bgLoss = {
      chronicle = { "A battleground was lost.", "Defeat on the battlefield is recorded." },
      fireside = { "One battleground, lost. Shake it off.", "Lost one. Next queue." },
      bard = { "One battle was fought beneath the banners, and it was lost.", "The field was lost, and the hero lived." } },
    feud = {
      chronicle = { "%name% and %who% traded victories.", "A rivalry with %who% continued." },
      fireside = { "You and %who%: honours even.", "%who% won one, you won one. Rematch?" },
      bard = { "%who% and the hero, blow for blow.", "A feud with %who%, still unsettled." } },
  })
end

----------------------------------------------------------------------------
-- Holidays: more for the arrival, quest and level lines of each event (%zone%, %quest%, %n%)
----------------------------------------------------------------------------
if J.holidays and J.holidays.EVENTS then
  local H = {
    lunar = {
      arrive = { "The Lunar Festival began, and every elder in Azeroth had a word for you; you were in %zone%", "Lanterns and old ancestors: the Lunar Festival found you in %zone%" },
      quest = { "Sought out an elder's blessing in %zone% (%quest%)", "Honoured the ancestors in %zone%: %quest%", "Followed the elders' trail through %zone% (%quest%)" },
      level = { "Level %n% in %zone%, and an elder nodded as if they'd known all along", "Level %n% in %zone%, firecrackers popping somewhere nearby", "Reached level %n% in %zone% in a lucky Lunar Festival hour" } },
    love = {
      arrive = { "Love is in the Air came round, and every guard in %zone% was suddenly wearing cologne", "Hearts and rose petals: Love is in the Air reached %zone%" },
      quest = { "Delivered something sweet in %zone% for Love is in the Air (%quest%)", "Love is in the Air had a job for you in %zone%: %quest%", "Untangled a romantic mess in %zone% (%quest%)" },
      level = { "Level %n% in %zone%. Somebody blew you a kiss. Probably a mistake", "Level %n% in %zone%, smelling faintly of perfume", "Reached level %n% in %zone% during Love is in the Air, and loved every bit of it" } },
    noble = {
      arrive = { "Noblegarden came, and rabbits outnumbered guards near %zone%", "Brightly painted eggs appeared in every field near %zone%: Noblegarden" },
      quest = { "Gathered Noblegarden eggs around %zone% (%quest%)", "Did Noblegarden's bidding in %zone%: %quest%", "Traded chocolate for favours in %zone% (%quest%)" },
      level = { "Level %n% in %zone%, an egg in each hand", "Reached level %n% in %zone% during Noblegarden, slightly rabbit-shaped", "Level %n% in %zone%, with chocolate on your boots" } },
    children = {
      arrive = { "Children's Week began, and %zone% filled with small, curious visitors", "The orphan matrons asked for heroes with time to spare; you were in %zone%" },
      quest = { "Took an orphan to see the sights for %quest% in %zone%", "Children's Week in %zone%: %quest%, and many questions answered", "Bought an orphan a treat in %zone% (%quest%)" },
      level = { "Level %n% in %zone%. The orphan said they'll be level sixty by next week", "Reached level %n% in %zone% and an orphan wrote it down", "Level %n% in %zone%, with a small hand holding yours" } },
    midsummer = {
      arrive = { "The Midsummer bonfires were lit across the land; one burned near %zone%", "Midsummer came with fire and flowers, and %zone% caught the glow" },
      quest = { "Tended a Midsummer fire in %zone% (%quest%)", "Midsummer business in %zone%: %quest%", "Carried a flame for Midsummer through %zone% (%quest%)" },
      level = { "Level %n% in %zone%, still smelling of Midsummer smoke", "Reached level %n% in %zone% with a Midsummer flower behind your ear", "Level %n% in %zone%, and a bonfire nearby roared its approval" } },
    fishing = {
      arrive = { "The great fishing contest was on; the docks were full of hopeful anglers, and you were in %zone%", "Every angler in the world went to Stranglethorn. You heard about it in %zone%" },
      quest = { "Weighed in at the fishing contest (%quest%)", "Took a fine fish to the contest judges (%quest%)", "Raced the other anglers to the prize (%quest%)" },
      level = { "Level %n% in %zone%, rod over your shoulder", "Reached level %n% in %zone% while the contest raged elsewhere", "Level %n% in %zone%, and somewhere a prize fish laughed" } },
    harvest = {
      arrive = { "The Harvest Festival tables were set; you paused in %zone% to remember old friends", "Bread, cider and quiet thanks: the Harvest Festival reached %zone%" },
      quest = { "Honoured a fallen hero at the Harvest Festival (%quest%, %zone%)", "Shared the Harvest Festival's bounty in %zone% (%quest%)", "Did the Harvest Festival's quiet work in %zone% (%quest%)" },
      level = { "Level %n% in %zone%, with a slice of harvest bread in hand", "Reached level %n% in %zone% and raised a cup to absent friends", "Level %n% in %zone%, grateful for the harvest" } },
    brewfest = {
      arrive = { "Brewfest was on, and %zone% could hear the dwarves singing", "The Brewfest rams were out, and the smell of hops drifted over %zone%" },
      quest = { "Rode a Brewfest ram in %zone% for %quest%, more or less in a straight line", "Brewfest errand in %zone%: %quest%. One for the road", "Tasted a Brewfest sample in %zone% for science (%quest%)" },
      level = { "Level %n% in %zone%, and the Brewfest crowd bought you a round", "Reached level %n% in %zone% with foam on your moustache", "Level %n% in %zone%, toasted by three dwarves and a goblin" } },
    hallow = {
      arrive = { "Hallow's End came: candy, masks and the smell of burning pumpkin near %zone%", "Hallow's End lanterns grinned from every inn near %zone%" },
      quest = { "Played a Hallow's End trick in %zone% (%quest%)", "A Hallow's End errand in %zone%: %quest%, with candy for payment", "Put out a Hallow's End fire in %zone% (%quest%)" },
      level = { "Level %n% in %zone%, wearing a mask nobody asked about", "Reached level %n% in %zone% with a bucket of Hallow's End candy", "Level %n% in %zone%, and somewhere a headless laugh echoed" } },
    dead = {
      arrive = { "The Day of the Dead came, with music for the departed near %zone%", "Sugar skulls and candles: the Day of the Dead reached %zone%" },
      quest = { "Left a candle for the departed in %zone% (%quest%)", "Day of the Dead in %zone%: %quest%", "Shared bread with the departed in %zone% (%quest%)" },
      level = { "Level %n% in %zone%, and the departed would have been proud", "Reached level %n% in %zone% with a marigold in your pack", "Level %n% in %zone%, on a day for remembering" } },
    pilgrim = {
      arrive = { "Pilgrim's Bounty came, and every table near %zone% groaned with food", "The smell of roast and pie reached %zone%: Pilgrim's Bounty" },
      quest = { "Cooked for Pilgrim's Bounty in %zone% (%quest%)", "Pilgrim's Bounty in %zone%: %quest%, and gravy everywhere", "Passed the plates for Pilgrim's Bounty in %zone% (%quest%)" },
      level = { "Level %n% in %zone%, belt let out a notch", "Reached level %n% in %zone% between the turkey and the pie", "Level %n% in %zone%, and the Pilgrim's Bounty table cheered" } },
    darkmoon = {
      arrive = { "The Darkmoon Faire's music drifted in while you were in %zone%", "The Faire came to town; even %zone% heard about it" },
      quest = { "Swapped a favour for Darkmoon tickets: %quest%", "Ran an errand for the Darkmoon Faire: %quest%", "Turned in for the Faire: %quest%" },
      level = { "Level %n%, with Faire music still in your head", "Reached level %n% with a Faire prize in your bags", "Level %n%, celebrated on the Faire's rides" } },
    winter = {
      arrive = { "Winter Veil came, and every capital put up a tree; you were in %zone%", "Greatfather Winter returned, and the gift piles grew; word reached %zone%" },
      quest = { "Delivered Winter Veil gifts in %zone% (%quest%)", "Did Greatfather Winter a favour in %zone%: %quest%", "A Winter Veil task in %zone%: %quest%, with cookies after" },
      level = { "Level %n% in %zone%, wrapped up like a Winter Veil gift", "Reached level %n% in %zone% with a sprig of mistletoe in your hat", "Level %n% in %zone%, and Greatfather Winter's list just got shorter" } },
    newyear = {
      arrive = { "The year turned over in a burst of fireworks; you watched from %zone%", "Fireworks over the capitals: a new year, and you were in %zone%" },
      quest = { "A New Year's errand in %zone%: %quest%", "Kept a New Year's promise in %zone% (%quest%)", "Saw the year in properly in %zone% (%quest%)" },
      level = { "Level %n% in %zone%, already ahead of this year's resolutions", "Reached level %n% in %zone% with fireworks still ringing in your ears", "Level %n% in %zone%, the first good news of the year" } },
  }
  for key, pools in pairs(H) do
    local ev = J.holidays.EVENTS[key]
    if type(ev) == "table" then
      for f, list in pairs(pools) do if type(ev[f]) == "table" then append(ev[f], list) end end
    end
  end
end

----------------------------------------------------------------------------
-- Funny moments: more for the land and holiday pools (%zone%)
----------------------------------------------------------------------------
if J.mirth and J.mirth.LINES then
  local ML = {
    Desert = { "Emptied a whole boot of sand in %zone%. Then the other one", "Mistook a cactus in %zone% for a quest giver. Asked it for work", "Got lost in %zone% following your own footprints in a circle" },
    Dark = { "Walked into a cobweb in %zone% and fought it for a full minute", "Lit a candle in %zone% for courage. It went out. So did your courage", "Whistled through %zone% to keep your spirits up. Something whistled back" },
    Forest = { "A squirrel in %zone% stole your lunch and you let it", "Spent ten minutes in %zone% looking for the path you were standing on", "Got chased by a very small boar in %zone% and ran anyway" },
    Plains = { "Tried to herd some wild kodo in %zone%. They herded you", "Walked so far across %zone% you forgot where you were going", "Fell asleep in the grass of %zone% and woke up next to a curious raptor" },
    Snow = { "Slipped on ice in %zone% and slid a lot further than seemed fair", "Your teeth chattered all the way across %zone%. Loudly", "Found a frozen fish in %zone% and kept it as a good luck charm" },
    Swamp = { "Fell face first into a bog in %zone% and came up wearing a frog", "Tried to wash in a pond in %zone% and came out dirtier", "Mistook a log in %zone% for a crocolisk. Then the other way round" },
    Coast = { "A crab in %zone% followed you for a mile and you never found out why", "Tried to skip stones in %zone%. Hit a murloc. Ran", "Fell asleep on the beach in %zone% and woke up with sand in your ears" },
    lunar = { "Set off a firecracker in %zone% and ducked behind a guard", "Bowed to the wrong elder in %zone%. It was a statue", "Ate a festival dumpling in %zone% in one bite. Regretted it" },
    love = { "Got a box of chocolates in %zone%. All the good ones were gone", "Tried to woo a guard in %zone%. They asked to see your papers", "Sneezed into a bunch of roses in %zone%" },
    noble = { "Chased a rabbit across %zone% thinking it was an egg", "Found an egg in %zone% that turned out to be another adventurer's lunch", "Ate so much Noblegarden chocolate in %zone% you saw double" },
    children = { "Your orphan in %zone% asked why the sky is blue. You blamed the gnomes", "Lost your orphan in %zone% for ten terrifying minutes. They were behind you", "Your orphan in %zone% demanded a pony. You don't have a pony" },
    midsummer = { "Burned the toast at a Midsummer bonfire in %zone%. Then the bread. Then your glove", "Tried to juggle torches in %zone%. Tried", "Fell into a Midsummer flower garland in %zone% and wore it for the rest of the day" },
    fishing = { "Cast your line in the fishing contest and hooked your own hat", "Shouted 'got one!' during the fishing contest. It was seaweed", "Watched another angler catch the prize fish right next to you" },
    harvest = { "Fell asleep at the Harvest table in %zone% and woke up covered in crumbs", "Ate the decoration at the Harvest Festival in %zone%. It was wax", "Gave a speech at the Harvest Festival in %zone%. Forgot the end" },
    brewfest = { "Tried to dance at Brewfest in %zone%. The floor won", "Woke up in %zone% wearing a Brewfest hat you don't remember buying", "Called a Brewfest ram 'sir' in %zone%. It didn't correct you" },
    hallow = { "Got turned into a skeleton at Hallow's End in %zone% and rather liked it", "Ate all the Hallow's End candy in %zone% at once", "Screamed at your own reflection in %zone%. Great costume" },
    dead = { "Tried to out-dance a skeleton in %zone%. Lost by a bone", "Left a marigold for a departed friend in %zone%. A goat ate it", "Got your face painted for the Day of the Dead in %zone%. Smudged it immediately" },
    pilgrim = { "Ate so much at the Pilgrim's Bounty table in %zone% you couldn't mount up", "Dropped the pie at Pilgrim's Bounty in %zone%. Ate it anyway", "Got into a gravy argument at Pilgrim's Bounty in %zone%" },
    winter = { "Wrapped a present in %zone% and wrapped your own hand with it", "Sang Winter Veil songs in %zone% until someone paid you to stop", "Hung mistletoe in %zone% and stood under it alone for a while" },
    newyear = { "Made three New Year's resolutions in %zone% and broke two by lunch", "Lit a firework in %zone% that went sideways", "Cheered the new year in %zone% a little too early" },
    darkmoon = { "Spent all your tickets at the Faire on one very small hat", "Rode the Faire's rides until you were greener than an orc", "Lost a staring contest with a Faire fortune teller" },
    fools = { "Put a 'kick me' sign on a guard in %zone%. Nobody dared", "Told everyone in %zone% you'd hit level sixty. You hadn't", "Swapped the salt and sugar at an inn in %zone%" },
  }
  for key, list in pairs(ML) do
    if type(J.mirth.LINES[key]) == "table" then append(J.mirth.LINES[key], list) end
  end
end

----------------------------------------------------------------------------
-- Giving up a quest: more for the thinner kinds
----------------------------------------------------------------------------
if J.questLines and J.questLines.GIVE_UP then
  local G = {
    carried = { "Took %title% the long way from %from% and dropped it in %zone%", "%title% came all the way from %from%. It stopped in %zone%", "Gave up %title% in %zone%, a long way from %from%" },
    seek = { "Called off the search for %quarry%", "Some things don't want to be found: %quarry%", "Stopped turning over rocks for %quarry%" },
    standing = { "The %faction% will have to win you over some other way", "Walked away from the %faction%'s errand", "Left the %faction% to sort out their own troubles" },
    tally = { "Stopped counting for %title%: the %things% won", "Gave the %things% of %zone% a rest", "%title% will have to wait; the %things% can keep" },
    deliver = { "Kept the parcel from %title%. Finders keepers", "The post for %title% never arrived. Blame the roads" },
    escort = { "Waved %ward% off from a safe distance: %title%, abandoned", "%ward% walked on alone. You did not" },
    slay = { "Gave %target% a stay of execution", "%target% lives another day, thanks to you" },
  }
  for key, list in pairs(G) do append(J.questLines.GIVE_UP[key], list) end
end

----------------------------------------------------------------------------
-- Lines for the audit's joins: a first boss told with its name (instead of "your first boss" and then
-- the boss line saying it again), and a new or old land told without its name when a land opening
-- already named it.
----------------------------------------------------------------------------
if Vo and Vo.M and Vo.L then
  voiced(Vo.M, {
    firstBossNamed = {
      chronicle = { "%B% was the first dungeon master to fall before %name%.", "The first boss of the record fell in this chapter: %b%.",
        "Here %name% brought down a boss for the first time: %b%.", "%B% fell, and with it the first boss of this record." },
      fireside = { "Your first boss: %b%. You'll never forget that one.", "%B% went down, your very first boss. The party cheered. So did you.",
        "First boss ever, and it was %b%. Not a bad one to start with.", "%B%: the first boss you ever beat. The loot hardly mattered." },
      bard = { "The first great foe fell, and its name was %b%.", "%B%, the first of the mighty, fell, and the song found its chorus.",
        "Sing of %b%, the first great foe to fall before the hero.", "In the deep, %b% fell: the first of many, the song says." } },
  })
  voiced(Vo.L, {
    newLandIt = {
      chronicle = { "%name% had never walked this land before.", "These roads were new to %name%.", "It was a land not yet in these pages." },
      fireside = { "You'd never set foot here before.", "First time here, and you got lost twice.", "New ground. You stood at the edge of it just to look." },
      bard = { "The hero had never walked this land, and walked all the taller for it.", "It was new ground, and the road unrolled one hill at a time.", "The hero had never set foot here before." } },
    backLandIt = {
      chronicle = { "%name% had walked here before, in chapter %r%.", "The record first found %name% here in chapter %r%." },
      fireside = { "You'd been here before, back in chapter %r%.", "Familiar ground since chapter %r%. You knew the shortcuts." },
      bard = { "Old roads, first walked in chapter %r%.", "The land remembered the hero from chapter %r%." } },
  })
end
