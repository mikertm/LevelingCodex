-- JourneyAlmanac.lua: more lines for the Journey's summaries (data only, after JourneyChronicle.lua).
--
-- Today's entry (Ch.TODAY, Ov.TODAY), the tale so far (Ch.TALE, Ov.TALE), the login recap (Ch.RECAP),
-- chapter titles (Ch.TITLES) and the thinnest chapter pools (Vo.M) had two or three lines a voice after
-- the 2026-12-07 round. This file appends lines to them (and fills the new pools JourneyChronicle.lua
-- reads: questName, questNames, killer, titles, letters, standing, path), keeping each pool's
-- placeholders: a line may only use what its call site passes (J.fill leaves a missing one empty).
-- ASCII, our own words, no live sky or weather.
local _, ns = ...
local J = ns.journey
if not (J and J.chronicle and J.overview and J.voice) then return end
local Ch, Ov, Vo = J.chronicle, J.overview, J.voice

local function more(pool, add)
  if type(pool) ~= "table" then return end
  for slot, voices in pairs(add) do
    pool[slot] = pool[slot] or {}
    for voice, list in pairs(voices) do
      local to = pool[slot][voice] or {}
      pool[slot][voice] = to
      local have = {}
      for _, line in ipairs(to) do have[line] = true end
      for _, line in ipairs(list) do if not have[line] then to[#to + 1] = line end end
    end
  end
end

----------------------------------------------------------------------------
-- Today's entry
----------------------------------------------------------------------------
more(Ch.TODAY, {
  -- new: a quest or two by name (q = "X" or "X and Y")
  questName = {
    chronicle = { "Among the day's work: %q%.", "The record names one task in particular: %q%.", "%Q% was seen through today.",
      "Of the day's quests, %q% is the one set down by name." },
    fireside = { "Remember %q%? That was today.", "%Q%, done and dusted.", "One of them was %q%. You'll remember that one.",
      "Including %q%. Not a bad one." },
    bard = { "Sing of %q%, a promise kept.", "%Q%: a task done, a line in the song.", "Among the day's labours, %q%.",
      "The verse remembers %q%." } },
  questNames = {
    chronicle = { "Among the day's work: %q%.", "The record names two tasks in particular: %q%.", "%Q% were both seen through today.", "Two tasks stand out from the day: %q%." },
    fireside = { "Remember %q%? Both today.", "%Q%, both done.", "That included %q%. Busy, busy.", "Highlights of the quest log: %q%." },
    bard = { "Sing of %q%, promises kept.", "%Q%: two tasks, two lines in the song.", "Among the day's labours, %q%.", "Two promises kept: %q%." } },
  -- new: who killed you last (who = a foe, "the X" mid-sentence)
  killer = {
    chronicle = { "%Who% was responsible for the worst of it.", "The record lays one fall at the feet of %who%.",
      "It was %who% who sent %name% to the spirit healer.", "One fall belongs to %who%." },
    fireside = { "%Who% got you at one point. We don't talk about it.", "And yes, %who% killed you. It happens.",
      "Blame %who% for the walk back from the graveyard.", "%Who% had the last laugh, once." },
    bard = { "By the hand of %who% the hero fell, and rose.", "%Who% struck the hero down, but could not keep them down.",
      "Once %who% won the field, and once was all.", "The song names %who%, who laid the hero low." } },
  weekday = {
    chronicle = { "The page is headed %day%.", "On this %day% the record was kept." },
    fireside = { "%Day%, eh? Could be worse.", "Right, %day%. Off you go." },
    bard = { "A %day%, and a verse to fill it.", "The %day% song begins." } },
  wipes = {
    chronicle = { "The whole party was laid low %w%, and every time it gathered itself again.", "%W% the party fell together; the record does not dwell on it.",
      "The stones of the deep saw the party fall %w%." },
    fireside = { "Your group wiped %w%. Somebody pulled too many. Not naming names.", "%W% the whole lot of you hit the floor. Good times.",
      "Everyone dead %w%. The run back is good exercise." },
    bard = { "%W% the company fell, and %w% the company stood again.", "As one they fell %w%, as one they rose.",
      "The deep halls heard the band fall %w%, and heard them laugh after." } },
  rare = {
    chronicle = { "A rare creature, %who%, was found and defeated.", "%Who% is seldom seen; today it was seen, and slain.",
      "The day includes a rare kill: %who%." },
    fireside = { "%Who%! The rare one. You actually found it.", "You bumped into %who% and it didn't go well for %who%.",
      "A rare: %who%. Somebody else is going to be very disappointed." },
    bard = { "Out of the wild came %who%, and into the song it went.", "The seldom-seen %who% was seen, and was the last thing it saw.",
      "Few ever meet %who%, but the hero did, and won." } },
  pvp = {
    chronicle = { "The day had its share of battle against other players: %what%.", "Rivals were met in the field: %what%.",
      "The record of the day's fighting: %what%." },
    fireside = { "A spot of player fighting today: %what%.", "Real opponents, real tempers: %what%.",
      "You went looking for a fight, and found one: %what%." },
    bard = { "The banners clashed: %what%.", "Rival met rival, and the song took note: %what%.",
      "Horn and banner and blade: %what%." } },
  rez = {
    chronicle = { "%Who% returned %name% to life.", "The record thanks %who%, who raised %name% from the dead.",
      "A fall was undone by %who%." },
    fireside = { "%Who% picked you back up after you died. Owe them one.", "Dead, then not dead, thanks to %who%.",
      "%Who% saved you the walk from the graveyard." },
    bard = { "The grey road ended early: %who% called the hero home.", "By %who%'s word the hero woke.",
      "Death came, and %who% sent it away." } },
  rezAnon = {
    chronicle = { "A fall was undone by another's spell.", "Someone raised %name% from the dead; the record is grateful." },
    fireside = { "Somebody brought you back. Hope you said thanks.", "You were dead for a bit, then somebody fixed that." },
    bard = { "A stranger's word, and the hero breathed again.", "From the grey, a kind hand reached the hero." } },
  craft = {
    chronicle = { "Work was done at the bench%late%.", "The tools of the trade were put to use%late%.",
      "%name% made things today%late%." },
    fireside = { "A bit of crafting today%late%. Making things is nice.", "You spent some time making things%late%. Smells of %smell%.",
      "Bench work today%late%. Mind your fingers." },
    bard = { "The bench rang with the hero's work%late%.", "Tools in hand, the hero made and mended%late%.",
      "A part of the day went to the bench and its work%late%." } },
  skill = {
    chronicle = { "Skill in %prof% climbed to %n%.", "The record notes %prof% at %n%.", "%Prof% advanced to %n% today." },
    fireside = { "%Prof%: %n% now. Your hands know what they're doing.", "Up to %n% in %prof%. Practice pays.",
      "%n% in %prof%. Show off." },
    bard = { "The craft of %prof% grew to %n%.", "%Prof% stands at %n% now, and is still climbing.", "The hero's hand grew surer in %prof%, and the skill came to %n%." } },
  auction = {
    chronicle = { "Trade was done at the auction house%sold%.", "%name% visited the auctioneers%sold%.",
      "The day included business at the auction house%sold%." },
    fireside = { "A trip to the auction house%sold%. Ka-ching, hopefully.", "You haggled at the auction house%sold%.",
      "Some trading at the auction house%sold%. Don't spend it all at once." },
    bard = { "The market saw the hero%sold%.", "At the auctioneers' tables the hero did business%sold%.",
      "At the auction house gold went one way and goods the other%sold%." } },
  camp = {
    chronicle = { "%name% rested a while by a campfire in %where%.", "A fire was lit in %where%, and rest was taken.",
      "Rest by the fire in %where% is recorded." },
    fireside = { "Campfire in %where%. Boots off, toes warm.", "You stopped by a fire in %where% for a breather.",
      "A sit-down by the fire in %where%. You'd earned it." },
    bard = { "By firelight in %where% the hero sat a while.", "In %where% the embers glowed, and the road could wait.",
      "A fire, a rest, a breath in %where%." } },
  abandon = {
    chronicle = { "%Q% abandoned, and the record lets it go.", "%name% set aside %q%.", "%Q% struck from the log." },
    fireside = { "%Q% chucked out of the log. Fair enough.", "You gave up on %q%. Sometimes that's wise.",
      "%Q% went back in the drawer." },
    bard = { "%Q% left by the wayside.", "Some roads are not walked to the end, and the hero set down %q%.", "%Q% let go, and the song moved on." } },
  gather = {
    chronicle = { "The land yielded %what%.", "Gathered along the way: %what%.", "The day's gathering included %what%." },
    fireside = { "You picked up %what% as you went. Bags filling nicely.", "Gathering, too: %what%.",
      "Bit of %what% on the side. Every copper counts." },
    bard = { "Root and ore and fin: %what%.", "The land was generous: %what%.", "The wild gave up %what%." } },
  letter = {
    chronicle = { "%Who% sent %name% a letter.", "The mail held a letter from %who%.", "A letter from %who% is noted." },
    fireside = { "Letter from %who% today. Someone's thinking of you.", "%Who% sent you a letter. Write back!",
      "Mail from %who%. Real mail, not an auction note." },
    bard = { "A letter came from %who%, and was read twice.", "%Who% put pen to paper, and the hero read.",
      "From far off, %who%'s words found the hero." } },
  roll = {
    chronicle = { "A roll of the dice: %what%.", "The dice decided: %what%.", "Fortune's verdict: %what%." },
    fireside = { "Roll of the day: %what%.", "Dice, dice, dice: %what%.", "The dice did their thing: %what%." },
    bard = { "The dice spoke: %what%.", "The dice rolled across the stones: %what%.", "Chance had its say: %what%." } },
  broken = {
    chronicle = { "%Item% wore out completely today.", "%Item% gave out in the field.", "Some gear broke today: %item%." },
    fireside = { "Your %item% gave up the ghost. Smith. Now.", "%Item%: broken. All red. Very fashionable.",
      "Something broke today. It was your %item%." },
    bard = { "Worn by the long road, %item% failed.", "%Item% broke, and the hero fought on.", "Even good gear tires: %item% gave way." } },
  breath = {
    chronicle = { "Under water too long: %name% surfaced barely in time.", "A near drowning is recorded today.",
      "%name% came up for air with nothing to spare." },
    fireside = { "You nearly drowned today. Gills would help.", "Breath bar: very nearly empty. Stay out of the water.",
      "You came up gasping. Swimming lessons?" },
    bard = { "The water held its breath, and so did the hero, almost too long.", "The deep nearly sang its own song over the hero.",
      "Up from the deep, at the last breath." } },
  talent = {
    chronicle = { "The talents were touched today: %what%.", "A matter of talents: %what%.", "In the talents: %what%." },
    fireside = { "Talent stuff: %what%.", "You poked at your talents: %what%.", "Talents, yes: %what%." },
    bard = { "A gift of talent: %what%.", "A talent stirred in the hero: %what%.", "The hero's path of talents took a turn: %what%." } },
  title = {
    chronicle = { "%name% earned the title %what% today.", "A title was added to the record: %what%.", "Newly earned: %what%." },
    fireside = { "Look at you, %what%. Fancy.", "New title today: %what%. Say it out loud.", "%what%: that's you now." },
    bard = { "Sing the hero's new title: %what%.", "The hero is %what% now, and the song says so.", "A title won: %what%." } },
  upgrade = {
    chronicle = { "New gear is recorded: %what%.", "The kit improved today: %what%.", "Equipment of note: %what%." },
    fireside = { "New kit: %what%. Very nice.", "Gear day: %what%.", "Shiny: %what%." },
    bard = { "New steel and new cloth: %what%.", "The hero wore something new: %what%.", "Arms anew: %what%." } },
  pals = {
    chronicle = { "%Who% travelled with %name% today.", "Company today: %who%.", "The road was shared with %who%." },
    fireside = { "%Who% kept you company today. Nice.", "You weren't alone: %who% was there.", "Friends on the road: %who%." },
    bard = { "Beside the hero, %who%.", "With %who% the road was shorter.", "%Who% walked in the song today." } },
  mount = {
    chronicle = { "The day brought %name% a mount of their own.", "Today %name% first rode a mount they owned.",
      "A mount of one's own: the record marks it." },
    fireside = { "Your own mount, today! Ride it everywhere.", "You rode your very own mount. Your boots are on holiday.",
      "A mount! Finally. No more walking." },
    bard = { "The hero took the saddle, and the miles fell away.", "Today the road was ridden, not walked.",
      "There were hoofbeats today, and for the first time they were the hero's own." } },
  home = {
    chronicle = { "%Place% became home today.", "The hearth moved to %place%.", "%name% set the hearthstone at %place%." },
    fireside = { "New home: %place%. Know where the bar is?", "You moved your hearth to %place%. Fresh start.",
      "%Place% it is, then. Home sweet home." },
    bard = { "The hearth burns now at %place%.", "%Place% is home, the hearthstone says.", "The hearthstone now remembers %place%." } },
  standing = {
    chronicle = { "Standing with %f% rose to %tier%.", "%f% now hold %name% %tier%.", "The record notes %tier% with %f%." },
    fireside = { "The %f% think you're alright: %tier%.", "%tier% with %f%. They like you.", "You're %tier% with %f%. Smile and wave." },
    bard = { "%f% think better of the hero today: %tier%.", "Among %f% the hero is counted %tier% now.", "The hero's standing with %f%: %tier%." } },
  holiday = {
    chronicle = { "%Hol% is under way.", "The world keeps %hol% at present.", "It is the season of %hol%." },
    fireside = { "%Hol% is on. Go and join in.", "Don't forget, it's %hol%.", "%Hol%! Have you been?" },
    bard = { "%Hol% is kept in every town.", "Sing of %hol%, while it lasts.", "The world is merry: %hol%." } },
  missed = {
    chronicle = { "%Who% has been absent from these pages for %days% days.", "%Days% days have passed since %who% was last with %name%." },
    fireside = { "%Days% days without %who%. Drop them a line.", "Seen %who% lately? Not for %days% days." },
    bard = { "%Days% days the road has run without %who%.", "The song has been missing %who% for %days% days." } },
  mirth = {
    chronicle = { "For the lighter side of the record: %what%.", "Not every entry is grave: %what%.", "Noted, for the amusement of later readers: %what%." },
    fireside = { "And this happened: %what%.", "Also, %what%. Don't ask.", "The funny bit: %what%." },
    bard = { "A merry verse: %what%.", "And here is one for laughter: %what%.", "Between the serious lines: %what%." } },
  closeNight = {
    chronicle = { "Late as it is, the record closes here for now.", "The hour is small; the entry waits for morning.",
      "Even the record keeper must sleep." },
    fireside = { "Bed. Now. The story will keep.", "You'll be yawning tomorrow. Worth it, though.",
      "One more quest and then bed? Sure. That's what you said an hour ago." },
    bard = { "Let the lute rest; the night is long.", "Sleep, hero; the verse will wait.",
      "The candle gutters, and the song goes quiet." } },
  closeDay = {
    chronicle = { "The entry will continue as the day does.", "So stands the record, for the moment." },
    fireside = { "Right. Back to it, then.", "And on we go." },
    bard = { "The song takes a breath, and goes on.", "More verses wait beyond this one." } },
  oldPage = {
    chronicle = { "Recall, from %ago%: %what%.", "The pages from %ago% hold this: %what%." },
    fireside = { "Way back, %ago%: %what%. Seems like forever.", "Think back %ago%: %what%. You've come a long way." },
    bard = { "From %ago% an old verse rises: %what%.", "Remember, from %ago%: %what%." } },
  runs = {
    chronicle = { "The record follows %name% into %dungeon%%with%.", "%Dungeon% was attempted%with%." },
    fireside = { "Dungeon time: %dungeon%%with%.", "You and the dark of %dungeon%%with%. Fun." },
    bard = { "Down the stair of %dungeon% the hero went%with%.", "%Dungeon% called, and the hero came%with%." } },
  bosses = {
    chronicle = { "The day's great foes, defeated: %bosses%.", "%Bosses% will trouble no one for a while." },
    fireside = { "%Bosses%: sorted.", "You beat %bosses%. Tell everyone." },
    bard = { "They were mighty, and they are fallen now: %bosses%.", "The verse names the fallen: %bosses%." } },
  newLand = {
    chronicle = { "New to the record: %land%.", "The road opened into %land% for the first time." },
    fireside = { "%Land%, for the first time. Take a look around.", "New land today: %land%." },
    bard = { "Over the border into %land%, new and strange.", "%Land% unfolded before the hero." } },
  places = {
    chronicle = { "%p% was found and marked%more%.", "Discoveries today: %p%%more%." },
    fireside = { "You poked about and found %p%%more%.", "Nosing about turned up %p%%more%." },
    bard = { "The hero's map took in %p%%more%.", "The hero found and named %p%%more%." } },
})

more(Ov.TODAY, {
  levels = {
    chronicle = { "%name% went from level %a% to %b% over the day.", "Levels %a% to %b%, all in this one day." },
    fireside = { "Level %a% when you started, %b% now. Lovely.", "%a% up to %b%. Nicely done." },
    bard = { "From %a% to %b% the hero climbed.", "The day lifted the hero from %a% to %b%." } },
  single = {
    chronicle = { "Level %b% was reached today.", "The day's great mark: level %b%." },
    fireside = { "Level %b% today. Ding!", "You hit level %b%. Have a biscuit." },
    bard = { "At %b% the hero stands now.", "Level %b%, reached as the day ran on." } },
  xp = {
    chronicle = { "%xp% experience was gained over the day.", "The day's experience stands at %xp%." },
    fireside = { "%xp% experience today. It adds up.", "That's %xp% experience in the bag." },
    bard = { "The hero gathered %xp% experience along the way.", "The day gave %xp% experience to the hero." } },
  purse = {
    chronicle = { "The purse closes the day %money% %way%.", "%money% %way%: so says the purse." },
    fireside = { "Your purse is %money% %way%. Interesting.", "Money-wise: %money% %way%." },
    bard = { "The hero's purse tonight is %money% %way%.", "Count the coins, and the hero is %money% %way%." } },
  flights = {
    chronicle = { "%Flights% carried %name% across the land.", "The day's travel included %flights%." },
    fireside = { "%Flights% today. Wave to the gryphons.", "You took %flights%. Saves the boots." },
    bard = { "On wings the hero went: %flights%.", "%Flights%, high above the road." } },
  close = {
    chronicle = { "%Close% nearly ended badly.", "%Close% was won by the barest margin." },
    fireside = { "%Close% where you nearly didn't make it.", "%Close% went right down to the wire." },
    bard = { "%Close% carried the hero to the very edge of death and back.", "In %close%, the hero walked the knife's edge." } },
  young = {
    chronicle = { "The day's entry has barely been started." },
    fireside = { "Early days. Literally.", "Nothing much yet. Go and do something interesting." },
    bard = { "Little has happened yet today, and the song is in no hurry." } },
})

----------------------------------------------------------------------------
-- The tale so far
----------------------------------------------------------------------------
more(Ch.TALE, {
  -- new: titles earned (n/N in words)
  titles = {
    chronicle = { "%N% titles have been earned along the way.", "The record grants %name% %n% titles so far.", "%N% names of honour stand to %name%'s account." },
    fireside = { "You've picked up %n% titles. Wear them in rotation.", "%N% titles, and counting.", "People call you all sorts: %n% titles' worth." },
    bard = { "The hero has earned %n% titles, and the song has to choose between them.", "%N% titles the hero has earned, and wears one at a time.", "The heralds have %n% titles to read out before the hero may come in." } },
  letters = {
    chronicle = { "%N% letters have reached %name% on the road.", "The post has found %name% %n% times.", "%N% letters are kept with this record." },
    fireside = { "You've had %n% letters. Somebody likes you.", "%N% letters in the mailbox, from real people.", "%N% letters so far. Somebody out there keeps writing." },
    bard = { "%N% letters crossed the land to find the hero.", "By %n% letters friends have spoken across the miles.", "%N% times the post found the hero on the road." } },
  standing = {
    chronicle = { "%f% hold %name% %tier%.", "Among %f% the standing of %name% is %tier%.", "The record names %name% %tier% in the eyes of %f%." },
    fireside = { "%f% count you as %tier%. You've earned that.", "%tier% with %f%. They save you a seat.", "Ask around %f%: they'll tell you you're %tier%." },
    bard = { "With %f% the hero stands at %tier%, and they raise a glass to it.", "In the halls of %f% the hero is %tier%.", "The banners of %f% dip for the hero, whose standing there is %tier%." } },
  path = {
    chronicle = { "The talents of %name% follow the %spec% path.", "In the talents, %name% has chosen %spec%.", "The %spec% path guides the talents of %name%." },
    fireside = { "Talents-wise, you're %spec% through and through.", "You went %spec% with your talents. Suits you.", "Your talents say %spec%, loud and clear." },
    bard = { "The hero walks the %spec% path.", "Of all the paths of talent, the hero chose %spec%.", "The hero fights in the %spec% way, and has the talents to show for it." } },
  craft = {
    chronicle = { "%Prof% stands at %n%, the skill of %arank%.", "The bench has made %name% %arank% of %prof%." },
    fireside = { "A proper %rank% of %prof% now: %n%.", "%Prof% at %n%. You could sell that stuff." },
    bard = { "In %prof% the hero is %arank% now, with a skill of %n%.", "Ask at the bench and they will tell you: %arank% of %prof%, and a skill of %n%." } },
  merchant = {
    chronicle = { "The auction house ledger shows %money% in %name%'s favour." },
    fireside = { "Your trading is %money% up. Shrewd." },
    bard = { "The market has paid the hero %money%." } },
  merchantLoss = {
    chronicle = { "The auction house ledger runs %money% against %name%." },
    fireside = { "The market's had %money% off you. You'll win it back." },
    bard = { "The market has taken %money%, for now." } },
  warbound = {
    chronicle = { "Battlegrounds won: %won%. Lost: %lost%.", "%name% has fought in the battlegrounds: %won% won, %lost% lost." },
    fireside = { "In the battlegrounds: %won% won and %lost% lost. Not bad.", "Battleground record: %won% won, %lost% lost." },
    bard = { "The war-song counts %won% won and %lost% lost.", "Of the battlegrounds: %won% won." } },
  honor = {
    chronicle = { "%Hk% foes of the other faction have fallen to %name%.", "In the field, %hk% honorable kills." },
    fireside = { "%Hk% honorable kills. The other side has a file on you.", "You've got %hk% honorable kills. Busy hands." },
    bard = { "%Hk% rivals the hero has bested.", "The song of honor counts %hk% kills to the hero's name." } },
  wilds = {
    chronicle = { "Gathered from the land so far: %what%.", "The wild places have yielded %what%." },
    fireside = { "From the land you've taken %what%. Thrifty.", "Your gathering so far: %what%." },
    bard = { "Out of the hills and the rivers the hero has brought %what%.", "The land's gifts: %what%." } },
  camps = {
    chronicle = { "Rest has been taken by %camps% campfires.", "%Camps% fires have been lit or shared along the road." },
    fireside = { "%Camps% campfires and counting. You like a sit-down.", "You've rested by %camps% fires. Very sensible." },
    bard = { "%Camps% fires have warmed the hero's hands.", "The road is marked by %camps% fires." } },
  miles = {
    chronicle = { "On foot, %name% has covered %miles% miles.", "%Miles% miles of road lie behind %name%." },
    fireside = { "%Miles% miles on foot. Your boots have earned a rest.", "You've walked %miles% miles. Your boots have opinions about that." },
    bard = { "%Miles% miles the hero has walked.", "Mile after mile, %miles% in all." } },
  places = {
    chronicle = { "%N% places bear the mark of %name%'s visit.", "The map counts %n% places discovered." },
    fireside = { "%N% places found. You do like a wander.", "Your bootprints are on %n% spots of the map." },
    bard = { "%N% places the hero has found and put on the map.", "The map grew by %n% of the hero's finds." } },
  mount = {
    chronicle = { "%name% first rode at level %l%.", "A mount has carried %name% since level %l%." },
    fireside = { "You got your mount at level %l%. Best day.", "Riding since %l%. Never looked back." },
    bard = { "The saddle came at level %l%.", "From level %l%, the hero rode." } },
  mountNo = {
    chronicle = { "%name% has not yet ridden a mount of their own." },
    fireside = { "Still walking everywhere. Your calves look great, though." },
    bard = { "The hero walks, and the saddle waits." } },
  home = {
    chronicle = { "The hearth of %name% is set at %place%.", "%Place% is where %name% returns." },
    fireside = { "Home is %place%. Kettle's always on.", "You call %place% home these days." },
    bard = { "At %place% the hero's hearth is kept.", "%Place%: the hero's hearth." } },
  best = {
    chronicle = { "The finest moment yet recorded: %what%.", "The record's brightest page: %what%." },
    fireside = { "Proudest moment? %what%. Has to be.", "If you tell one story, tell this one: %what%." },
    bard = { "Brightest of all the verses: %what%.", "The song's high note: %what%." } },
  now = {
    chronicle = { "The road currently runs through %land%.", "Most recently, %name% has been in %land%." },
    fireside = { "Right now you're mostly in %land%.", "These days it's all %land%." },
    bard = { "In %land% the song is sung now.", "Lately, %land% hears the hero's step." } },
  fellowship = {
    chronicle = { "The fellowship %band% stands foremost in the record.", "%Band% has shared more of the road than any other." },
    fireside = { "%Band%. Your lot. The best lot.", "You and %band%. Thick as thieves." },
    bard = { "Sing of %band%, the hero's sworn company.", "Under the banner of %band% the hero rides." } },
  rares = {
    chronicle = { "%N% rare foes have fallen, the first of them %who%.", "Rare kills: %n%, beginning with %who%." },
    fireside = { "%N% rares, starting with %who%. You've got an eye for them.", "You've found %n% rares. %Who% was the first." },
    bard = { "%N% rare foes, and %who% the first of them.", "The rare-song begins with %who% and counts %n%." } },
  dungeonsNamed = {
    chronicle = { "Among the dungeons entered: %dungeons%.", "The deep places of %dungeons% are in the record." },
    fireside = { "You've done %dungeons%. Proper adventurer.", "Dungeons on your list: %dungeons%." },
    bard = { "Into %dungeons% the hero went, and out again.", "The song remembers %dungeons%." } },
  closing = {
    chronicle = { "The story goes on." },
    fireside = { "Onward, then." },
    bard = { "The road runs on, and so does the song." } },
})

more(Ov.TALE, {
  beganToday = {
    chronicle = { "This record was begun only today, in %start%.", "The first page was written today, in %start%." },
    fireside = { "You only started today, in %start%. Welcome.", "Day one, in %start%. Here we go." },
    bard = { "Today the song began, in %start%.", "In %start% the first verse is still ringing." } },
  summit = {
    chronicle = { "%name% has reached the summit: level sixty.", "Level sixty: the climb is complete." },
    fireside = { "Sixty. The top. You did it.", "Level sixty! Take a bow." },
    bard = { "The summit is reached: sixty, and the song swells.", "At sixty the hero stands, and looks back down the road." } },
  workQ = {
    chronicle = { "%Q% have been completed, with words more often than blades.", "The quest log tallies %q%." },
    fireside = { "%Q% done. You do like helping people.", "That's %q% done, mostly by talking." },
    bard = { "%Q% kept, each a small promise.", "By errand and word: %q%." } },
  workF = {
    chronicle = { "The record shows %f% felled, and few quests besides.", "The record of the sword: %f%." },
    fireside = { "You've felled %f% and hardly touched a quest. Straight to business.", "Just fighting, mostly: %f%." },
    bard = { "By the hero's hand fell %f%.", "No quests stand in the song so far, only %f%." } },
  deep = {
    chronicle = { "%Runs% %name% has gone below, and %bosses% have fallen there.", "The dungeons know %name%: %bosses% defeated." },
    fireside = { "Dungeons: %runs%, and %bosses% beaten. Not bad.", "You've gone down %runs% and come back up with %bosses% beaten." },
    bard = { "%Runs% down among the torches, and %bosses% laid low there.", "Deep the halls, and %bosses% fallen in them." } },
  deepNoBoss = {
    chronicle = { "%Runs% %name% has entered the dungeons.", "The dungeons have been visited %runs%." },
    fireside = { "You've popped into a dungeon %runs%. Brave.", "%Runs% underground, so far." },
    bard = { "%Runs% the hero has gone below, and the lords of the deep still hold their halls.", "%Runs% the hero has walked the deep halls, and not yet beaten a master of them." } },
  fallsPlain = {
    chronicle = { "%Times% %name% has fallen, and every time risen.", "The spirit healers have seen %name% %times%." },
    fireside = { "You've died %times%. Happens to the best of us.", "%Times% dead. Not that anyone's counting." },
    bard = { "%Times% the hero fell, and the song went on.", "The grey road has been walked %times%." } },
  falls = {
    chronicle = { "%name% has fallen %times%; %nem% claims more of those falls than any other." },
    fireside = { "%Times% dead, and %nem% did a lot of it. You know who you are, %nem%." },
    bard = { "%Times% the hero fell; %nem%'s name is in most of those verses." } },
  unbroken = {
    chronicle = { "Not once has %name% fallen.", "The record shows no fall at all." },
    fireside = { "Never died. Not once. Don't jinx it.", "Not a single death. Touch wood." },
    bard = { "The grave has not once claimed the hero.", "Unfallen, the hero walks on." } },
  friend = {
    chronicle = { "%Pal% has spent %time% at %name%'s side, more than anyone." },
    fireside = { "%Pal%'s your most loyal mate: %time% together." },
    bard = { "Longest at the hero's side: %pal%, for %time%." } },
  alone = {
    chronicle = { "%name% has mostly walked alone.", "Few companions appear in these pages." },
    fireside = { "Mostly solo, you. Nothing wrong with that.", "You like your own company. Fair." },
    bard = { "The hero walks a lonely road, and sings their own song.", "For the most part, the hero has gone alone." } },
  known = {
    chronicle = { "Some now call %name% %ep%.", "The record knows %name% as %ep%." },
    fireside = { "These days some call you %ep%. It suits you.", "%Ep%, they say. Not bad." },
    bard = { "Call the hero %ep%, and you'd not be wrong.", "%Ep%: so the hero is known." } },
})

----------------------------------------------------------------------------
-- The recap and the chapter titles
----------------------------------------------------------------------------
more(Ch.RECAP, {
  opening = {
    chronicle = { "The record resumes", "Picking up the record" },
    fireside = { "Okay, catching you up", "So, last time" },
    bard = { "Take up the tune again", "The song resumes" } },
  ending = {
    chronicle = { "The record left off in %land%.", "When the entry closed, %name% stood in %land%." },
    fireside = { "You stopped in %land%. Pick it back up?", "Last stop: %land%." },
    bard = { "The song stopped in %land%.", "In %land% the hero rested the lute." } },
  endingCamp = {
    chronicle = { "%name% rested by a campfire in %land% when the entry closed.", "The record closed at a fire in %land%." },
    fireside = { "You stopped by a campfire in %land%. Perfect place to stop.", "Last seen warming your hands in %land%." },
    bard = { "The song ended by firelight in %land%.", "A fire in %land% held the last verse." } },
})

more(Ch.TITLES, {
  boss = { chronicle = { "Of the defeat of %who%", "In which %who% is overcome" },
    fireside = { "Bye bye, %who%", "Goodnight, %who%" },
    bard = { "The doom of %who%", "Down went %who%" } },
  rare = { chronicle = { "Of %who%, seldom seen", "In which a rare quarry falls" },
    fireside = { "Lucky find: %who%", "The %who% surprise" },
    bard = { "A rare song for %who%", "The finding of %who%" } },
  nemesis = { chronicle = { "Of %who%, and the spirit healer", "In which %who% wins again" },
    fireside = { "%Who%, again", "Not %who% again" },
    bard = { "%Who%'s shadow", "The old foe, %who%" } },
  dungeon = { chronicle = { "In which %who% is entered", "Of the halls of %who%" },
    fireside = { "Torches out for %who%", "A trip to %who%" },
    bard = { "Below, in %who%", "The dark of %who%" } },
  mount = { chronicle = { "In which the road grows short", "Of saddle and stirrup" },
    fireside = { "No more walking", "Giddy up" },
    bard = { "Hoofbeats", "The hero rides" } },
  fellowship = { chronicle = { "In which %who% is born", "Of companions bound" },
    fireside = { "The gang's all here", "Friends for keeps" },
    bard = { "The band of %who%", "Sworn together" } },
  newLand = { chronicle = { "In which %who% is reached", "Of new country: %who%" },
    fireside = { "Off to %who%", "New place: %who%" },
    bard = { "Over the hills to %who%", "New roads, %who%" } },
  death = { chronicle = { "Of falls and rising", "In which much goes amiss" },
    fireside = { "The one with all the dying", "Ouch" },
    bard = { "The graveyard verse", "Fall and rise" } },
  pvp = { chronicle = { "In which rivals are met", "Of banner against banner" },
    fireside = { "The scrappy one", "Fighting people, on purpose" },
    bard = { "Banners in the field", "The rival's song" } },
  craft = { chronicle = { "In which things are made", "Of the bench and the trade" },
    fireside = { "Arts and crafts", "Busy hands" },
    bard = { "The maker's verse", "The song of tools" } },
  camp = { chronicle = { "Of the campfire", "In which %name% rests a while" },
    fireside = { "Marshmallow time", "A nice sit-down" },
    bard = { "Embers and quiet", "The fireside verse" } },
  talent = { chronicle = { "In which %who% is learned", "Of talents and choices" },
    fireside = { "Picking %who%", "Talent time" },
    bard = { "The first gift", "%Who%, chosen" } },
  quests = { chronicle = { "Of duties done", "In which the quest log is kept full", "Of many hands helped" },
    fireside = { "Errands, errands, errands", "The helpful one", "Running about" },
    bard = { "The labourer's verse", "A hundred small promises", "The song of the road's work" } },
  land = { chronicle = { "Of %who%, and its roads", "Further days in %who%", "In which %who% is walked" },
    fireside = { "Back in %who%", "More %who%", "%Who%, still" },
    bard = { "The roads of %who%", "%Who% sings", "A long verse in %who%" } },
  quiet = { chronicle = { "Of a calm season", "In which the road is kind", "Of small things" },
    fireside = { "The easy one", "Nice and calm", "A breather" },
    bard = { "A gentle air", "The still verse", "A song for resting" } },
  current = { chronicle = { "The chapter still open", "In which the story continues" },
    fireside = { "This one, now", "Right about here" },
    bard = { "The song in the air", "Still being sung" } },
})

----------------------------------------------------------------------------
-- The thinnest chapter pools
----------------------------------------------------------------------------
more(Vo.M, {
  moBreath = {
    chronicle = { "The water nearly took %name% in this chapter; the record shows a last gasp.", "%name% came within a breath of drowning." },
    fireside = { "You nearly drowned this level. Next time, look up for the surface sooner.", "Too long underwater. You remember the panic." },
    bard = { "The deep pulled, and the hero pulled harder.", "Under the water, a breath held long; above it, a breath taken." } },
  moTalent = {
    chronicle = { "The talents of %name% began with %t%.", "First among the talents: %t%." },
    fireside = { "%t% was your very first talent. Good start.", "First talent point: %t%. No regrets." },
    bard = { "The path of talents opened, and %t% led the way.", "Of all the hero's talents, %t% was the first." } },
  moCapstone = {
    chronicle = { "%t%, the deepest talent of %tree%, was claimed by %name%.", "The bottom of the %tree% tree was reached: %t%." },
    fireside = { "%t%! The best one in %tree%. Took long enough.", "All the way down %tree% to %t%." },
    bard = { "At the deep root of %tree%: %t%, the hero's own.", "%t%, the crown of the %tree% talents, was the hero's at last." } },
  moRespec = {
    chronicle = { "The talents of %name% were unlearned and chosen anew.", "A new choice of talents was made." },
    fireside = { "You reset your talents. Change is good.", "New talents. The old ones weren't working." },
    bard = { "The hero set the old talents aside, and set out by a new path.", "The talents were chosen over again, to a different tune." } },
  moRoll = {
    chronicle = { "%item% went to %who% on the roll.", "%name% rolled for %item% and lost to %who%." },
    fireside = { "%who% beat you to %item% on the dice. Rude.", "Lost %item% to %who% on a roll. Grr." },
    bard = { "%item% slipped away to %who%.", "The dice chose %who%, and %item% went with them." } },
  moRollWon = {
    chronicle = { "%item% was won on the dice by %name%.", "Fortune, on the roll, gave %name% %item%." },
    fireside = { "You won %item% on the roll. Lucky.", "%item% off a good roll. Nice." },
    bard = { "The dice gave the hero %item%.", "Luck rolled high, and %item% was the hero's." } },
  moJubilee = {
    chronicle = { "During this chapter the record passed %days%.", "%Days% of the journey were marked in this chapter." },
    fireside = { "The journal hit %days% this level. Cake?", "%Days% since you started. Time flies." },
    bard = { "%Days% of song, and the verse marked it.", "Here the song turned %days% old." } },
  moLetter = {
    chronicle = { "%who% wrote to %name% during this chapter." },
    fireside = { "A letter from %who% turned up this level." },
    bard = { "From %who%, a letter, and a smile with it." } },
  moBroken = {
    chronicle = { "The %item% of %name% broke in this chapter." },
    fireside = { "Your %item% broke this level. Repair bill incoming." },
    bard = { "In this verse the %item% failed at last." } },
  mark1 = {
    chronicle = { "The first chapter of every story is a short one.", "So it begins: level one, and everything ahead." },
    fireside = { "Level one. Look at you, all new.", "Fresh off the boat, or out of the cradle, or wherever you came from." },
    bard = { "Soft and small the first verse, and full of promise.", "Here the first note is struck." } },
  mark10 = {
    chronicle = { "Ten levels behind, and the first choices ahead.", "Level ten: the hero's training truly began." },
    fireside = { "Double digits! Ten levels in.", "Ten. You're not a beginner any more. Well, a little." },
    bard = { "Ten verses, and the song finds its key.", "At ten the hero stood at the first crossroads." } },
  mark59 = {
    chronicle = { "Level fifty-nine: the summit in sight.", "The final climb began here." },
    fireside = { "Fifty-nine. Last push.", "So close. Keep going." },
    bard = { "One more verse to the summit.", "The summit glimmers, one verse away." } },
  climJungle = {
    chronicle = { "%a% is a jungle, and this chapter was spent beneath its leaves.", "The green of %a% surrounds this chapter." },
    bard = { "Deep in the green of %a% the verse was sung.", "%a%, the green and the wild." } },
  climBlight = {
    chronicle = { "The sickness of %a% touches every page of this chapter.", "%a% is poisoned ground, and this chapter was spent there." },
    bard = { "Sick the land of %a%, and sorrowful the verse.", "Through the blight of %a% the hero walked." } },
  climDark = {
    chronicle = { "This chapter is set in the gloom of %a%.", "Dark %a% frames this chapter." },
    bard = { "The gloom of %a% hung on every line." } },
  climSwamp = {
    chronicle = { "%a%, all marsh and mud, is the scene of this chapter.", "The wet ground of %a% runs through this chapter." },
    bard = { "Through the reeds and the mire of %a%.", "%a%, where every step sinks." } },
  climSnow = {
    chronicle = { "Snow country: %a% is the setting of this chapter." },
    bard = { "White %a%, and the hero's footprints in it." } },
  climCity = {
    chronicle = { "The city of %a% is the scene of much of this chapter." },
    fireside = { "City life in %a%. Crowded, noisy, lovely." },
    bard = { "The streets of %a% rang with the hero's step." } },
  mark20 = {
    chronicle = { "Level twenty: the apprentice years were over." },
    fireside = { "Twenty. You know which end of the sword to hold now." },
    bard = { "Twenty verses sung, and the voice grown stronger.", "At twenty the hero's name began to travel ahead of them." } },
  mark30 = {
    chronicle = { "Thirty levels: the first half of the road was done." },
    fireside = { "Thirty! Look how far you've come." },
    bard = { "Thirty verses, and as many still to sing.", "At thirty the song turned toward the high country." } },
  mark40 = {
    chronicle = { "Level forty brought the promise of a saddle." },
    fireside = { "Forty. Start saving for that mount, if you haven't." },
    bard = { "Forty verses, and the sound of hooves on the wind.", "At forty the road ran faster under the hero." } },
  mark50 = {
    chronicle = { "Fifty: the final stretch began here." },
    fireside = { "Fifty! Nearly there. Don't slow down now." },
    bard = { "Fifty verses, and the last ten the hardest.", "At fifty the summit stood close enough to name." } },
  mark60 = {
    chronicle = { "Sixty levels: the climb was finished, and the record marks it." },
    fireside = { "Level sixty. Every quest, every fall, every mile: this is where it led." },
    bard = { "Sixty verses, and the song reaches its height.", "At the top of the world the hero stood, and the song rang out." } },
  markFive = {
    fireside = { "Level %n%. Another notch on the belt." },
    bard = { "Five more verses sung: %n% now." } },
  climDesert = {
    chronicle = { "The dry country of %a% is the scene of this chapter.", "%a%, all sand and stone, frames this chapter." },
    bard = { "Over the sands of %a% the verse was carried." } },
  climPlains = {
    chronicle = { "%a%, open and rolling, is where this chapter unfolds." },
    bard = { "Across the grasslands of %a% the song ran free.", "Wide %a%, and the road straight across it." } },
  climHills = {
    chronicle = { "Up and down the slopes of %a% this chapter went." },
    bard = { "Over the ridges of %a% the song climbed.", "High %a%, and every hilltop a verse." } },
  climFire = {
    chronicle = { "%a%, scorched and smoking, is the setting of this chapter." },
    bard = { "Through the ash of %a% the hero walked.", "The burning land of %a% gave the verse its heat." } },
  climForest = {
    chronicle = { "Among the trees of %a% this chapter was spent." },
    bard = { "Under the boughs of %a% the song was sung." } },
  climCoast = {
    chronicle = { "The coast of %a% runs through this chapter." },
    fireside = { "Sea air in %a%. Sand in everything." },
    bard = { "It was all salt and wave and gulls in %a%." } },
})

more(Vo.L, {
  backLandIt = {
    chronicle = { "%name% knew this ground already, from chapter %r%." },
    fireside = { "Back on old ground. Chapter %r% feels like ages ago." },
    bard = { "Familiar roads, last walked in chapter %r%." } },
  newLandIt = {
    chronicle = { "The land was new to %name%, and every road in it a first." },
    fireside = { "Unfamiliar ground. You had to ask for directions twice." },
    bard = { "A land unsung until now, and the hero its first verse." } },
})

-- the kinds that still had one to three titles a voice
more(Ch.TITLES, {
  craft = { fireside = { "Glue on everything", "You made a thing" }, bard = { "Thread, tongs and song" } },
  death = { chronicle = { "Of a hard road, walked twice" }, fireside = { "Face down again", "Hello again, spirit healer" }, bard = { "Down, and up again" } },
  talent = { chronicle = { "Of a choice well made" }, fireside = { "Who do you want to be?", "A clever new trick" }, bard = { "The turning of the path", "A gift is chosen", "The gift of %who%" } },
  land = { fireside = { "Still in %who%", "%Who%, there and back", "All over %who%" } },
  newLand = { fireside = { "Hello, %who%", "Where are we? %Who%" }, bard = { "First footsteps in %who%" } },
  quiet = { chronicle = { "Of the road, and not much else" }, fireside = { "A nice slow one", "Nobody set fire to anything" }, bard = { "A verse sung softly", "The road hums" } },
  mount = { fireside = { "Look, four legs" }, bard = { "The first ride", "Hoofbeats", "Riding song" } },
  pvp = { bard = { "Two banners, one hill" } },
  nemesis = { fireside = { "%Who%: still winning" }, bard = { "%Who%, sung through gritted teeth" } },
})
