-- JourneyFables.lua: every chapter's tale of the road (J.fables, Fa; after JourneyBestiary.lua).
--   the tale    Fa.tale(l, events) -> title, text, moment: the chapter's greatest moment told as a small
--               story in three beats (Fa.TALES[kind] = { a, b, c }, each voiced: how it began, how it
--               turned, how it ended). Each beat turns one line per level (Vo.tell), so a tale isn't told
--               the same way twice in a row. Fa.kindOf(e) picks the pool; a chapter with nothing to tell
--               gets the tale of the road itself.
--   the gossip  Fa.gossip(l, events, n) -> { { text, by } }: what people who weren't there say about it
--               (Fa.GOSSIP by kind, Fa.SPEAKERS), the same whoever narrates
--   captions    for the pictures of tools/uisagas.py (J.tome.CAPTIONS / NAMED)
-- JourneyBook.lua's chapterSpread draws them through Fa.taleCard and Fa.gossipCard. Data and drawing only:
-- nothing here writes to the journal. ASCII, our own wording; no weather, no sky.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J or not J.voice or not J.tome then return end

local Fa = {}
J.fables = Fa
local To = J.tome

local function plain(s) return Q.plain(tostring(s or "")) end
local function n0(v) return tonumber(v) or 0 end
local function capital(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
local function mid(s) return (plain(s):gsub("^The ", "the ")) end
local function hash(s) return J.voice.hashOf(s) end
local function tell(pool, key, l, vars) return J.voice.tell(pool, key, l, vars) end

----------------------------------------------------------------------------
-- The tales
----------------------------------------------------------------------------
Fa.TALES = {
  boss = {
    title = { "The Tale of %who%", "The Last Day of %who%", "How %who% Fell" },
    a = { chronicle = { "For as long as anyone near %land% could remember, %who% had held the deep places and answered to nobody.",
        "There was a door that sensible people did not open, and behind it sat %who%.",
        "Of %who% the common talk was plain enough: many had gone down, and few had come back up to correct the story." },
      fireside = { "So. %Who%. You'd heard the stories, and you went anyway.", "Everybody has a \"we really shouldn't be here\" moment. Yours had %who% in it.",
        "Let me tell you about the day you met %who%, since you always skip the good parts." },
      bard = { "Hear now of %who%, whose name was a locked door.", "Deep sat %who%, and deep was the dread of it.", "Who will go down to %who%? asked the song. And the song waited." } },
    b = { chronicle = { "%name% came on foot, with a mended strap and no particular plan. The fight was long, and twice it was nearly over in the wrong direction.",
        "What followed was not elegant. The witnesses agree only that it was loud, and that %name% was at no point seen to step back.",
        "Steel was tried first, then stubbornness, and it was the stubbornness that told." },
      fireside = { "It went wrong almost at once. Then it went wrong in a new way. Then, somehow, it started going right.",
        "There was shouting. Most of it was yours. And there was one long second when the whole thing hung by a thread.",
        "You had a plan, and the plan lasted about as long as it takes to say so. After that it was all elbows." },
      bard = { "Then rang the hall with it, blow upon blow, and the old stones shook the dust from their shoulders.",
        "Once the hero's knee found the floor. Once. The floor did not get to keep it.",
        "Great was the foe and greater the din, and in the midst of it one small light that would not go out." } },
    c = { chronicle = { "When the noise stopped, %who% did not rise. The door has stood open ever since.", "By evening the news was in every inn, and by morning it was already taller than the truth.",
        "%name% took what was owed, looked once around the room, and left it to the quiet." },
      fireside = { "And then %who% was on the floor and you were still standing, looking more surprised than anybody.", "You walked out of there grinning like a fool. I'd have done the same.",
        "Next time somebody tells the story of %who%, you get to say how it ends." },
      bard = { "Down went %who%, and the dark let out its breath.", "Now the door swings idle, and children dare each other through it.", "So ends the verse of %who%, and the hero's goes on." } } },
  foe = {
    title = { "The Tale of %who%", "A Reckoning with %who%", "%Who%, Met on the Road" },
    a = { chronicle = { "The shepherds of %land% counted their losses by the name of %who%.", "It was said in %land% that %who% could not be found by looking, only by being unlucky.",
        "There are common dangers and there are named ones. %Who% had earned the name." },
      fireside = { "You weren't even looking for trouble. Trouble was called %who%, and it was looking at you.", "Every place has one. %land% had %who%.",
        "Somebody told you to keep clear of %who%. So of course you went and had a look." },
      bard = { "Wild was %who%, and the wild gave way before it.", "In %land% they hush the little ones with the name of %who%.", "A shadow with a name walked in %land%, and the name was %who%." } },
    b = { chronicle = { "%name% met it in the open, where there was nothing to put one's back against.", "They saw each other at the same moment, and neither found a reason to turn aside.",
        "The first blow decided nothing. Nor did the tenth." },
      fireside = { "You could have walked round. There was plenty of room to walk round.", "It was bigger up close. They always are. You said a word I won't write down.",
        "You circled it. It circled you. Then you both stopped being polite." },
      bard = { "Eye met eye, and the grass went still.", "Tooth or blade or bitter will: each brought what it had.", "Round they went, and round, till the ground wore a ring." } },
    c = { chronicle = { "When it was over the birds began again, one at a time.", "%land% is a little safer now, though few there could say whom to thank.", "The name of %who% passed that day out of the warnings and into the stories." },
      fireside = { "And that was that. You sat down for a bit afterwards. Nobody would blame you.", "They still talk about %who% in %land%. In the past tense, thanks to you.",
        "You've got a scar from it, or you say you have. It moves about." },
      bard = { "Then one lay down, and it was not the hero.", "Hushed is the name now, and the flocks go where they please.", "Sing it for the shepherds, who will sleep tonight." } } },
  deathBy = { short = true,
    title = { "The Fall to %who%", "An Unpaid Debt", "What %who% Did" },
    a = { chronicle = { "Pride goes a little ahead of most falls, and so it was in %land%.", "The hour had been going well. That, looking back, was the warning.",
        "It must be recorded that %name% had been told about %who%." },
      fireside = { "You said \"I can take that one\". I remember, because I winced.", "It was all going so nicely, wasn't it?", "Right. This is the one with %who%. We don't have to talk about it. We're going to, though." },
      bard = { "Light was the step, and light the heart, and the road said nothing.", "Boast not on the road, for the road has ears.", "Up strode the hero, whistling; and %who% heard the tune." } },
    b = { chronicle = { "%Who% was quicker, or closer, or simply there first. The ground of %land% did the rest.", "There was a moment in which it could have gone either way, and then there was not.",
        "One mistake was made, and %who% needed no second." },
      fireside = { "And then %who% did what %who% does, and you were lying down, looking very thoughtful.", "You ran. Not fast enough, and not in the right direction.",
        "I won't describe it. Let's say %who% won on points." },
      bard = { "Swift was %who%, and the song broke off in the middle of a word.", "Down went the light, and grey went %land%.", "%Who% struck once more than the hero, and once was enough." } },
    c = { chronicle = { "%name% walked back from the graveyard with the matter still open.", "The spirit healer asked nothing. It has seen the look before.", "A debt was written down that day, and it is not in the habit of %name% to leave those unpaid." },
      fireside = { "Up you got, dusted off, and gave %land% a look that said \"this isn't finished\".", "The walk back is good for thinking. Mostly you thought about %who%.",
        "We've all got one of those. Yours has a name." },
      bard = { "But grey is only a colour, and the hero walked out of it.", "Rise, said the quiet; and the quiet was obeyed.", "Remember it, %who%. The hero does." } } },
  death = { short = true,
    title = { "The Long Walk Back", "A Fall in %land%", "The Grey Hour" },
    a = { chronicle = { "Not every fall has a villain in it.", "The road through %land% asks for a toll now and then.", "The chapter has a dark place in it, and the record does not go around." },
      fireside = { "It wasn't anybody's fault. All right, it was a bit your fault.", "You were doing so well.", "There's no good way to tell this one, so quickly:" },
      bard = { "The road gives, and the road takes a while.", "One false step, and the verse goes under.", "Hush the strings a moment." } },
    b = { chronicle = { "%name% fell, and %land% went on about its business.", "One misjudged moment was enough. It usually is.", "There was a noise, and then a great deal of silence." },
      fireside = { "One second you were there and the next you were a lesson to others.", "Down you went. I'd like to say it looked heroic.", "You'd swear it wasn't your fault, and nobody was there to argue." },
      bard = { "Down the hero went, as a lamp goes down when the oil is done.", "The ground came up like an old acquaintance.", "And all of %land% was the colour of ashes." } },
    c = { chronicle = { "Then the long walk, and the first breath, and the road again.", "It is set down here because it was got up from.", "The armour was mended by evening. The pride took longer." },
      fireside = { "And then you got up. That's the only part that counts.", "The walk back gets shorter every time. Or you get quicker.", "Back on your feet, checking nobody saw. I saw." },
      bard = { "But the lamp was lit again, for that is what lamps are for.", "Up, then; for a song that lies down is no song.", "Breath came back, and with it the whole loud world." } } },
  close = {
    title = { "By a Hair", "The Narrowest Hour", "One Breath Left" },
    a = { chronicle = { "It should have been an easy fight.", "There was a moment in %land% that %name% does not tell lightly.", "The book very nearly ended on this page." },
      fireside = { "You always leave this bit out. I'm putting it back in.", "Hands up who nearly didn't make it out of %land%.", "This is the one where I stopped breathing too." },
      bard = { "Thin was the thread, and sharp the shears.", "Now sing it soft, for it was near the end.", "A candle in a draught: such was the hero in %land%." } },
    b = { chronicle = { "%name% was down to the last of everything: the last of the strength, the last of the breath, the last idea.",
        "Blow followed blow until there was almost nothing left to hit.", "Those last seconds were longer than the hour before them." },
      fireside = { "You had about one good sneeze left in you.", "There was more of your blood on the outside than the inside.", "You were holding on with your fingernails and bad language." },
      bard = { "One breath stood between the hero and the hush, and the hero would not spend it.", "Down to the wick burned the flame, and there it held.", "Nearer came the grey, and nearer, and it had its hand out." } },
    c = { chronicle = { "And then it was the other who fell.", "The other side ran out first. That is the whole of the difference, and it is enough.", "Nobody cheered. There was nobody there. %name% sat down where the fight had stopped." },
      fireside = { "And you won. By a whisker, but nobody measures whiskers afterwards.", "Then you had a very long sit-down and swore never again. It was about a day.", "Alive! Not tidy. But alive." },
      bard = { "Then fell the foe, and the flame stood up.", "Not this time, said the hero; and the grey went away unpaid.", "So near the end, and yet the verse goes on." } } },
  dungeon = {
    title = { "Down into %who%", "The Dark of %who%", "Under the Lintel of %who%" },
    a = { chronicle = { "There is a point in the stair of %who% after which the daylight is only a rumour.", "Of %who% the maps say little, and that little in a nervous hand.",
        "%name% went down into %who% with a torch, a full pack and more questions than either." },
      fireside = { "Somebody said \"let's do %who%\", and nobody had the sense to say no.", "%Who%. It smells of wet stone and bad decisions.", "First rule of %who%: stay together. You forgot it by the second corner." },
      bard = { "Open stood %who%, as a mouth stands open.", "Down where the day has never been goes the road to %who%.", "Knock on the hill, and hear %who% answer." } },
    b = { chronicle = { "Room gave way to room. What had lived there did not care for visitors, and said so.", "The company learned the place the way one learns any hard thing, by being wrong in it first.",
        "They counted the turnings, and lost count, and went by the sound of water." },
      fireside = { "Somebody pulled too many. Somebody always does. We'll not say who.", "You got lost twice, argued once, and shared the last of the bread.", "Left was a dead end. Right was full of teeth. You went right." },
      bard = { "Hall after hall woke up, and hall after hall was put back to sleep.", "Torch by torch they stitched a thread of light.", "The echo went before them, and it did not sound sure." } },
    c = { chronicle = { "When %name% came up again the air tasted of grass, and everyone talked at once.", "What was brought out of there could be carried. What was learned could not be put down.", "The dark of %who% closed behind them. It has been a little less dark since." },
      fireside = { "And then outside again, blinking like owls, all of you laughing at nothing.", "You came out with your pockets full and your ears ringing.", "Would you go back? You were already asking when." },
      bard = { "Up they came, and the world was wider for having been without them.", "Now %who% has their footprints, and they have its songs.", "Out of the deep, out of the deep, with the light on their faces." } } },
  friend = {
    title = { "The Tale of a Friend", "Two on the Road", "%Who%, and How It Began" },
    a = { chronicle = { "Most who meet on the road part at the next bend. %Who% did not.", "The name of %who% first stands beside %name%'s somewhere in %land%.", "A person can cross %land% alone. It is not the same journey." },
      fireside = { "You're going to say you'd have managed fine without %who%. You wouldn't.", "Then %who% turned up. You know how it goes from there.", "It started the usual way: same road, same trouble, same idea about how to deal with it." },
      bard = { "One set of footprints, and then there were two.", "Whence came %who%? From down the road, as all good things.", "Hail, said the stranger; and was a stranger no more." } },
    b = { chronicle = { "There was no oath and no ceremony. They simply went the same way, and then went on doing it.", "One watched the left and one the right, and between them there was suddenly a middle, where it was safe.",
        "Neither asked where the other had come from. Both asked who was carrying the food." },
      fireside = { "You didn't even talk much. You just kept saving each other.", "They laughed at your worst joke. That's how you know.", "You shared a fire, then a fight, then the blame." },
      bard = { "Back to back they stood, and the world had only sides.", "What one could not lift, two forgot was heavy.", "They traded tales for bread, and bread for tales." } },
    c = { chronicle = { "If this book should ever be read by others, let them note the name: %who%.", "The road is measured in miles. It is remembered in people.", "Later pages may tell whether they meet again. This one is content that they met." },
      fireside = { "Write that down properly: %who%. With the good ink.", "And if you ever see %who% again, you owe them a drink.", "You'll forget half of what happened here. You won't forget that." },
      bard = { "Sing %who% in, and let the chorus have the name.", "Long be the road, and long the two upon it.", "The hero has a hundred verses; %who% is in the best of them." } } },
  quest = {
    title = { "\"%Title%\"", "The Matter of \"%Title%\"", "A Favour Asked in %land%" },
    a = { chronicle = { "It began, as so much does, with somebody who had a problem and %name%, who had just arrived.", "The business called \"%title%\" fills only a line in the ledger. It filled rather more of the week.",
        "Someone in %land% needed help, and was honest enough to ask." },
      fireside = { "Somebody said \"you there!\", and you turned round. You always turn round.", "\"%title%\". Remember? You said it'd take five minutes.", "All you did was stop to ask the way." },
      bard = { "A voice by the road said: stranger, a word.", "Small was the asking, and long the way of it.", "Who will go? was the question in %land%, and one was already going." } },
    b = { chronicle = { "It was further than had been said, and there were more of them than had been mentioned.", "%name% walked there, and did it, and walked back, which is the whole of most heroism.",
        "Halfway through it became a matter of principle." },
      fireside = { "It was not five minutes. It was never going to be five minutes.", "First you went to the wrong place. Then you went to the right place, at the wrong end.", "Did they mention the teeth? They did not mention the teeth." },
      bard = { "Over the hill, and over the next, for the hills had not been counted.", "The boots complained, and the heart did not.", "Twice the road said no, and the hero did not hear it." } },
    c = { chronicle = { "The thanks were brief and the pay was modest. A child waved.", "Somebody in %land% slept well that night, and does not know how near it was.", "Thus closed a small matter. The large ones are made of these." },
      fireside = { "And at the end you got a few coins and a very nice \"thank you\", and you were pleased with both.", "You said you'd never do that again. There was somebody waving at you across the road.", "Good deed done. Feet ruined." },
      bard = { "Paid in copper and kept in gold: so go the kindnesses.", "The door closed, the lamp was lit, and somebody was safe behind it.", "None will build a statue for it, so here is a verse." } } },
  flight = {
    title = { "The Tale of the High Road", "What the Gryphon Saw", "Above %land%" },
    a = { chronicle = { "There is a second road above the first, and in this chapter %name% took it.", "The flight master checked the straps, took the coin and wished no luck, which seemed ominous." },
      fireside = { "You closed your eyes for the first part. I felt you.", "\"Perfectly safe,\" said the flight master, with three fingers on that hand." },
      bard = { "Leave the dust to the dusty, and up!", "Two wings, one whistle, and the ground let go." } },
    b = { chronicle = { "All of %land% lay below like something spilled on a table, and every place of danger in it could be covered with a thumb.", "From that height the roads look like decisions, and one can see where they join.",
        "It is hard to hold a grudge against a place once one has seen the whole of it." },
      fireside = { "You could see everything. The river, the towers, the exact field where you lost that fight.", "Somewhere past the hills you stopped gripping and started pointing.", "You shouted something. The wind ate it. It looked like a happy sort of shout." },
      bard = { "Under the wing went river and ruin, and the long walk of yesterday no longer than a word.", "Little were the walls of kings, and little the lairs of monsters.", "The hero laughed, and the laugh fell a mile and landed as a rumour." } },
    c = { chronicle = { "Then the ground came back, with all its errands.", "%name% has walked a little taller since, as people do who have looked down." },
      fireside = { "Then you landed, and your legs had opinions about it.", "Next time, you said, you'd keep your eyes open the whole way." },
      bard = { "Down again, down, but something stayed aloft.", "Feet are for the earth. The rest is only visiting." } } },
  camp = {
    title = { "The Tale the Fire Told", "One Night on the Road", "A Fire in %land%" },
    a = { chronicle = { "Between the great events of a life there are the fires.", "The day's walking was done, and the wood was, for once, dry." },
      fireside = { "Best part of the day, this. Boots off, pot on.", "You built that fire. It only went out twice." },
      bard = { "Stone in a ring, and a spark in the straw.", "Come closer; the dark will keep." } },
    b = { chronicle = { "%name% sat with the pack for a backrest and mended what could be mended. The fire did most of the talking.", "Something moved out beyond the light, looked at the flames, and thought better of it.",
        "There was bread, and there was silence, and both were of good quality." },
      fireside = { "Somebody told the one about the ogre and the bucket. You'd heard it. You laughed anyway.", "You said you'd just rest your eyes. We let you.", "Supper was burnt on the one side and raw on the other, so on average it was perfect." },
      bard = { "The old wood sang of when it was a tree.", "Out in the dark went the padding feet, round and round and away.", "Sparks went up like small brave messengers." } },
    c = { chronicle = { "In the morning there was a ring of ash, and nothing else to say that anyone had been happy there.", "The road was no shorter next day, but it was lighter." },
      fireside = { "If I had to pick a page to live in, it'd be this one.", "And off again in the morning, smelling of smoke and feeling like a person." },
      bard = { "Cold are the ashes, and warm the remembering.", "Sleep, hero. The road will wait; it is good at it." } } },
  duel = {
    title = { "The Tale of Two Blades", "A Quarrel with %who%", "Steel in %land%" },
    a = { chronicle = { "Beasts fight for food. It takes people to fight for an answer.", "%Who% and %name% met in %land%, and the road was not wide enough." },
      fireside = { "It takes two to be that stubborn.", "%Who% gave you a look. You gave it back, with interest." },
      bard = { "Two came to the crossing, and neither would be second over it.", "%Who% drew a line, and the hero stepped on it." } },
    b = { chronicle = { "There is a kind of courtesy in it: each paid the other full attention.", "%Who% was good. It should be said, and here it is said.", "They tried each other high and low, and each learned something they would rather not have known." },
      fireside = { "It was fast. I blinked and missed the clever bit.", "You tried your best trick. %Who% had seen it. So you tried your worst one.", "Everybody nearby stopped pretending to be busy." },
      bard = { "Ring and answer, ring and answer, till the steel had said it all.", "Step for step they danced it, and neither one was leading.", "Bright went the edges, and quick went the eyes." } },
    c = { chronicle = { "How it ended is written with the moments of this chapter. That it was fought well is written here.", "They parted without a word, which between such people is a compliment." },
      fireside = { "Whoever tells it, it was closer than they say.", "You'd know %who% anywhere now. I expect it's mutual." },
      bard = { "Sheathe it, sheathe it; the song has its fill.", "Somewhere %who% is telling it too, and the tune is the same." } } },
  craft = {
    title = { "The Tale of the Workbench", "Something Made", "Hands and Patience" },
    a = { chronicle = { "No one sings of the hours at the bench, and so this book will.", "The first one was crooked. So, it must be said, was the second." },
      fireside = { "You said you'd make just the one.", "There's a patience you only ever show to things that can't talk back." },
      bard = { "Leave the sword on its hook a while, and take up the smaller tools.", "What the hand has not learned, the hand must be told again." } },
    b = { chronicle = { "%name% worked with the tongue between the teeth and would not be spoken to. Somewhere past the tenth, the thing began to come right.", "There were burns, and pricked fingers, and one remark that singed the curtains.",
        "The skill does not arrive. One day it is noticed to have been there for some time." },
      fireside = { "You ruined some very good materials. We buried them quietly.", "There was a lot of muttering. Then a lot less. Then you were humming.", "People came to watch. You pretended you hadn't noticed." },
      bard = { "Measure and cut, and mend and swear, and measure it over again.", "Slowly the hands grew wise, and did not tell the head.", "Shaped by a hundred small corrections, as the hero was." } },
    c = { chronicle = { "It bears no maker's mark. Those who know will know.", "It was sold for less than it was worth and more than it cost, which is the most that can be said of any trade." },
      fireside = { "It's a good one. Turn it over, look at the back. Told you.", "You'd have shown it to a tree if there'd been nobody else about." },
      bard = { "Here is a thing that was not in the world this morning.", "Let kings have crowns; somebody made them." } } },
  water = {
    title = { "The Tale of the One That Got Away", "Still Water", "An Hour by the Bank" },
    a = { chronicle = { "There were a dozen urgent things to do in %land%. %name% went fishing.", "All great journeys have a river in them somewhere, and somebody sitting beside it." },
      fireside = { "You told everyone you were scouting.", "A hook, a line, and absolutely no intention of being useful." },
      bard = { "Set down the shield, for the fish are not at war.", "Water said hush, and even the hero hushed." } },
    b = { chronicle = { "The float did not move for some time. Neither did %name%. Of the two, the float was the more alert.", "Something very large took the bait, considered the matter, and gave it back.",
        "A heron stood opposite and was plainly doing better." },
      fireside = { "It was THIS big. Your arms aren't long enough, so you did it twice.", "You talked to the fish. The fish did not feel the same way.", "One boot. One bit of weed. One tiny fish that looked at you with such disappointment." },
      bard = { "Down in the green something old turned over, and slept again.", "Nibble and nothing, nibble and nothing, the drowsiest drum.", "The line drew a circle, and the circle drew another." } },
    c = { chronicle = { "By evening there was supper, and a sort of peace that is not sold in any market.", "Nothing whatever happened. It is one of the best days in the book." },
      fireside = { "You came back with wet feet and a very good mood.", "The world didn't end while you were out. It never does." },
      bard = { "Reel it in softly; the quiet is the catch.", "Many the battle forgotten, and none of the rivers." } } },
  lode = {
    title = { "The Tale of the Deep Vein", "What the Hill Was Hiding", "Stone and Lantern" },
    a = { chronicle = { "The hill had kept its secret for an age. %name% had a pick.", "To most travellers it was only a grey bump beside the road." },
      fireside = { "You saw something shiny. We all knew that was the end of the walk.", "Anyone else sees a rock. You see breakfast, lunch and a new pair of boots." },
      bard = { "Knock, knock, said the iron, and the hill pretended to sleep.", "Under the roots, under the rain-smoothed stone, the bright thing lay." } },
    b = { chronicle = { "It came away grudgingly, a fist at a time, with a noise that brought everything in %land% to see.", "Dust, sparks, and the particular ache behind the shoulder that miners do not mention to beginners.", "The lantern was moved a foot to the left, and there was more of it, and nobody was sorry." },
      fireside = { "Clink, clink, clink. Then a growl. Then clink, clink, quicker.", "You nearly had your thumb off. Twice. The same thumb.", "You held a lump up to the lantern and gave it a name. I heard you." },
      bard = { "Strike for the vein, and strike for the road, and strike once more for luck.", "The stone gave a note, then a crack, then a gleam like an opening eye.", "Shoulder and iron, shoulder and iron, till the dark gave up its shine." } },
    c = { chronicle = { "The pack was heavier afterwards, and so was the purse, eventually.", "Somewhere a sword is made of that afternoon." },
      fireside = { "You carried all of it back. You complained about all of it, too.", "And there it was, just sitting there. Finders keepers." },
      bard = { "Now the hill is lighter by a song's weight of silver.", "From dark to hand, from hand to flame, from flame to a hero's side." } } },
  market = {
    title = { "The Tale of the Clever Bargain", "A Day Among the Traders", "Buyer, Beware" },
    a = { chronicle = { "Not all of the dangers in this chapter had teeth. Some had scales, and a thumb on them.", "%name% entered the auction hall with a full purse and a firm resolve. The resolve went first." },
      fireside = { "\"I'm only looking,\" you said. Those are the last words of a full purse.", "There's no beast in Azeroth as dangerous as a good deal." },
      bard = { "Sing of the hall where the hammers fall and nobody bleeds but the purse!", "Who'll give me ten? cried the man with the gavel; and hope put up its hand." } },
    b = { chronicle = { "Offers were made with the eyebrows. A goblin wept on purpose. Somewhere a gavel came down on somebody's month.", "It was bought low, or it was sold high, or so it was maintained by both parties.", "%name% walked away twice, slowly, and was called back once." },
      fireside = { "You haggled so hard the poor man offered to pay you to leave.", "You bid. Somebody outbid you. You took it personally.", "\"Last one,\" the seller said, standing in front of a whole crate of them." },
      bard = { "Up went the price as a lark goes up, and down as a stone comes home.", "Smile met smile across the coin, and neither smile was sleeping.", "They weighed it and rang it and bit it and sighed, and swore by the health of their mothers." } },
    c = { chronicle = { "%name% left with fewer coins or more. The hall, as ever, left with a share.", "The accounts of the day are kept elsewhere. This is only the pleasure of it." },
      fireside = { "And you walked out feeling clever, which is what they sell there, really.", "You've still got one of those in the bank. You don't know why either." },
      bard = { "Gone is the gold, and gone is the evening, and wasn't it fair while it rang?", "Let the bold boast of dragons. The hero once got a discount." } } },
  home = {
    title = { "The Tale of a Warm Room", "A Lamp in the Window", "Where the Boots Came Off" },
    a = { chronicle = { "Every traveller has one door they do not knock at.", "After so much road, %name% wanted for one evening to be nobody in particular." },
      fireside = { "You know that feeling when you can smell supper before you can see the house?", "You'd have fought a bear for a chair by then. A chair with a back." },
      bard = { "Follow the lamp, for the lamp has been waiting.", "What is the sweetest word on the road? Here." } },
    b = { chronicle = { "The keeper of the place asked no questions and brought two bowls. Nobody there had heard of any of it, and that was the best part.", "There was a corner, and a kettle, and a cat who had seen heroes before and was not impressed.", "The stairs complained at every step, the bed was short, and %name% has seldom slept as well." },
      fireside = { "You fell asleep in your soup. Almost. Somebody moved the bowl.", "Everyone wanted a story. You gave them the short version. It took two hours.", "Somebody washed your socks. I don't know who. A saint, probably." },
      bard = { "Bread on the board, and a bench by the blaze, and talk that went nowhere at all.", "The fire asked, the hero answered, and the kettle sang the harmony.", "Up went the feet on the warm hearthstone, and down went the cares by the door." } },
    c = { chronicle = { "In the morning the road was where it had been left.", "It takes courage to go out. It takes sense to come in." },
      fireside = { "One more night, you said. And then you looked at the door, the way you do.", "Leave the light on. That one always comes back." },
      bard = { "Rest now; the drum is hung on the wall.", "Go when you must, but the lamp stays lit." } } },
  wonder = {
    title = { "The Tale of %who%", "The Day %Name% Saw %who%", "Under the Eyes of %who%" },
    a = { chronicle = { "Of all the places written in this book, few were looked at as long as %who%.", "%name% had heard of %who% since the first page, and had not altogether believed it.", "The road turned, and there without any warning was %who%." },
      fireside = { "You actually stopped talking. That's how I knew it was something special.", "Pictures of %who% don't do it. I've tried, and I'm good.", "\"Oh,\" you said. That was all. Just \"oh\"." },
      bard = { "Lift up your eyes: here is %who%.", "Songs had been sung of %who%, and every one was too small.", "Slow the drum, and bare the head, and look." } },
    b = { chronicle = { "Greater hands than ours made the world, and now and then they signed it.", "Kings had stood on that spot, and beggars, and all had done the same thing: nothing at all, for a good while.",
        "One feels very small in such a place, and, oddly, not at all unimportant." },
      fireside = { "You tried to work out how anybody could have made it. Then you gave up and had a sandwich.", "There was somebody there selling little carvings of it. You bought one. Don't deny it.", "You walked all the way round it, twice, with your mouth open." },
      bard = { "Old when the oldest song was new, it did not turn its head.", "How many roads had led there? One more, now.", "The hero spoke, and the place gave the word back grander." } },
    c = { chronicle = { "%name% went on at last, looking back until the road put a hill in the way.", "Should all else in this chapter be forgotten, let it be kept that %name% was there.", "It will stand when the ink of this has faded. That is a comfort." },
      fireside = { "One day you'll tell somebody \"I've been there\", and you'll get that look on your face again.", "Tick it off, you said, like it was a list. But you were quiet all the way down.", "I drew it for you. It's not to scale. Nothing is." },
      bard = { "Away then, away; but the eyes had drunk deep of it.", "Some things are won, and some are only seen, and the seeing is the prize.", "Mark it in gold on the hero's map." } } },
  road = {
    title = { "The Tale of the Road Itself", "A Quiet Stretch", "Through %land%" },
    a = { chronicle = { "Some chapters are only walking, and are no worse for it.", "Between one adventure and the next lies %land%, and it has to be crossed like anywhere else.", "It was a stretch of road like any other, and so it is worth describing." },
      fireside = { "Nothing much happened. I like these ones.", "Just you, your boots, and that tune you can't get rid of.", "Let me tell you about the bit nobody ever asks about." },
      bard = { "Sing the long middle, where nobody wins and nobody weeps.", "One foot, then the other: the oldest verse there is.", "Not every page has thunder in it." } },
    b = { chronicle = { "%name% shared a wall with a shepherd, a joke with a guard, and an apple with somebody else's mule.", "There was a milestone with the number worn off. %name% sat on it for a while, and felt that this was fair.", "The boots held. The bread was old. A dog followed for a mile and then remembered something." },
      fireside = { "You named a rock. You were on your own a bit too long, I think.", "You waved at a farmer. The farmer waved back. Lovely moment. Nobody died.", "You took a short cut. It was four hours long." },
      bard = { "A crow kept pace, and made remarks.", "The hills lay down like cattle, and let the hero by.", "Dust on the boots, and a grass-stem to chew, and %land% going by like a hum." } },
    c = { chronicle = { "It is of such days that the years are made.", "And then there was a voice ahead, or a light, or a cry for help, and the quiet part was over.", "%name% was a little further on by the end of it. That is all a road promises." },
      fireside = { "And that's it. That's the story. Best one in the book, if you ask me.", "Then something growled in the bushes, and we were back to normal.", "You'll miss days like that one, you know." },
      bard = { "On, and on, and the song keeps step.", "Rest easy, quiet page; the loud ones lean on you.", "The road said nothing, and the hero understood." } } },
}

-- More beats for the everyday tales, which had two openings and two endings a voice.
for kind, beats in pairs({
  flight = {
    a = { chronicle = { "%name% paid for a seat on something that had not been consulted.", "The road to the next errand was long, and there was a gryphon standing idle." },
      fireside = { "You said you weren't scared of heights. You said it four times.", "It was fly or walk, and your boots had already voted." },
      bard = { "Who would be a stone, when a feather is for hire?", "Up stepped the hero, and down looked the beast, and the two came to terms." } },
    c = { chronicle = { "The beast was fed and the traveler was steadied, and both went about their business.", "It had taken less time than lacing the boots that were meant for the walk." },
      fireside = { "You tipped the gryphon. It ate the tip.", "Your hair never did go back the way it was." },
      bard = { "Fold the wings, and find the feet, and walk on a little lighter.", "The dust took the hero back, and did not ask where the hero had been." } } },
  camp = {
    a = { chronicle = { "A good stopping place is known by the ashes of those who stopped there before.", "%name% had meant to go one mile more. The legs had not been told." },
      fireside = { "\"Just five minutes,\" you said, and took off both boots. Nobody takes off both boots for five minutes.", "There was a flat bit of ground, a log to lean on and half a sausage. Luxury." },
      bard = { "Here is a hollow the wind has forgotten; here let the bundles come down.", "First comes the smoke, and then comes the kettle, and after the kettle the tale." } },
    c = { chronicle = { "The embers were covered with care, and the place left ready for whoever came next.", "Nothing was won there and nothing was lost, and %name% rose from it stronger than from many a victory." },
      fireside = { "You stamped out the fire, counted your socks and set off again. One short, as usual.", "You smelled of smoke for two days. I didn't mind it." },
      bard = { "Smoke on the cloak is the only keepsake, and the hero wears it well.", "Up, and away, and the ring of stones waits for another." } } },
  duel = {
    a = { chronicle = { "There had been no quarrel until the moment there was one.", "It is the custom to begin such things with a bow. On this occasion it was a short one." },
      fireside = { "One of you said something. The other one said \"oh, really?\" And there we were.", "I held your cloak. I always end up holding the cloak." },
      bard = { "Clear a ring, and hush the dogs: here are two who will not bend.", "Steel knows steel across a road, as old friends know each other." } },
    c = { chronicle = { "Both of them were seen, later on, practicing the same stroke.", "The grass of %land% stood up again within the day. Tempers took a little longer." },
      fireside = { "You spent the evening showing everyone what you should have done.", "Cloak back on, chin up, and not a word about the limp." },
      bard = { "The ring is trodden, the crowd is gone, and the tale walks off in two directions.", "Let there be ale for the pair of them, and the better story to whoever buys it." } } },
  craft = {
    a = { chronicle = { "The tools were laid out in order, and stayed in order for almost a minute.", "%name% had fought for the materials. It remained to be seen whether they would fight back." },
      fireside = { "You cleared a space on the table. You didn't ask whose table it was.", "It looked so easy when the trainer did it." },
      bard = { "Light the lamp and sweep the board, for here a different labor waits.", "Iron or leather, thread or root, it all begins as stubbornness." } },
    c = { chronicle = { "%name% put it down, picked it up again, and was seen to smile at it.", "The bench was swept. The pride was left where it lay, for the next day's work." },
      fireside = { "And it worked! You looked round to see who'd noticed. I noticed.", "You made nine more after that. Nobody needed nine more." },
      bard = { "Set it on the shelf and stand away; it can speak for itself.", "Out went the lamp, and the made thing shone a little on its own." } } },
  water = {
    a = { chronicle = { "%name% found a flat stone by the water in %land%, and the flat stone found an occupant.", "The pole was borrowed, the bait was doubtful, and the afternoon was free." },
      fireside = { "\"I'll just try the one cast,\" you said, and sat down like somebody planning to stay.", "Everybody else was off saving %land%. You'd found a good spot." },
      bard = { "Come down, come down to the slow green edge, where nobody asks for a hero.", "A pole for a spear and a worm for a banner: so went the hero to war." } },
    c = { chronicle = { "%name% packed up the line without hurry. The water closed over the place, and kept its counsel.", "It is not known what was thought about in that hour. It seems to have done good." },
      fireside = { "You named the one that got away. I've promised not to say what.", "You gave the little ones back. Big softy." },
      bard = { "Home with the basket, light or laden, and the ripples going the other way.", "The river ran on with the end of the tale, and will tell it down at the sea." } } },
  lode = {
    a = { chronicle = { "A glint, a pause, and a change of plan: thus began the business.", "The books say that good ore is found by study. %name% found it by tripping over it." },
      fireside = { "We were in a hurry, remember? Then you saw a rock.", "You tapped it. You listened. You nodded, like you knew what you were listening for." },
      bard = { "Deep in the hill a splinter of brightness was waiting to be somebody's.", "Out came the pick with a grin on its iron, for the pick knows its own." } },
    c = { chronicle = { "A hollow in the rock marks the spot, and a slightly bent pick marks the owner.", "%land% did not miss it. The smith was very glad of it." },
      fireside = { "Your pockets clanked for the rest of the day. So much for sneaking.", "One more, you said. There's always one more." },
      bard = { "Blow out the lantern and shoulder the load; the hill may go back to its dreaming.", "Dull in the hand is the lump of it now, but the fire will teach it to sing." } } },
  market = {
    a = { chronicle = { "The hall was crowded, the prices were scandalous, and everyone was having a wonderful time.", "It began with a small thing that %name% did not strictly need." },
      fireside = { "You had a list. It was a good list. We never saw it again.", "You can always spot a hero in the auction hall. They're the one asking what the bucket costs." },
      bard = { "Come buy, come buy! cried a hundred throats, and a hundred purses trembled.", "No sword was drawn in that bright hall, and nobody left it unwounded." } },
    c = { chronicle = { "Both parties went home certain of having robbed the other. It is the mark of a fair price.", "%name% counted the purse again outside, in better light, with much the same result." },
      fireside = { "You told everyone what you'd paid. You left a bit off. Everybody does.", "Next time, you said, you'd bring somebody sensible. You brought me. I bought a hat." },
      bard = { "The gavel sleeps and the lamps burn low, and the bargain walks home on its new owner's arm.", "Coin is a bird that never nests; the hero had the song of it." } } },
  home = {
    a = { chronicle = { "The sign over the door was past reading, and the smell of stew made reading unnecessary.", "%name% had slept in worse places all week, and had begun to compare them." },
      fireside = { "You knocked the mud off your boots at the door. Most of it. Some of it.", "Somebody shouted \"shut that door!\" and I've never seen you look so happy." },
      bard = { "Long was the lane, and gold at the end of it, small and square, was a window.", "Lay down the shield where the cat may sleep on it, and let the world go by." } },
    c = { chronicle = { "%name% paid the bill, thanked the cook, and took the road up again like a dropped thread.", "The room was let again by noon. The traveler remembered it rather longer." },
      fireside = { "You left a coin under the mug. It was a big one. I saw.", "You packed so slowly. You folded things. You never fold things." },
      bard = { "Out goes the hero, and in stays the warmth, to be kept for the next one who knocks.", "There is a chair by that fire still, and it creaks when the hero is spoken of." } } },
}) do
  for beat, voices in pairs(beats) do
    for voice, list in pairs(voices) do
      for _, line in ipairs(list) do table.insert(Fa.TALES[kind][beat][voice], line) end
    end
  end
end

local KIND = { boss = "boss", atlast = "boss", rare = "foe", elite = "foe", giant = "foe", payback = "foe", wipe = "death", close = "close", dungeon = "dungeon", run = "dungeon",
  pal = "friend", bond = "friend", reunion = "friend", rez = "friend", raised = "friend", boon = "friend", chain = "quest", quest = "quest", flight = "flight", mount = "road",
  camp = "camp", nap = "camp", duel = "duel", pvp = "duel", revenge = "duel", craft = "craft", skill = "craft", cap = "craft", fish = "water", mine = "lode",
  auction = "market", sold = "market", gold = "market", trade = "market", home = "home", rest = "home", feast = "home", homecoming = "home", wonder = "wonder" }
-- how much a tale of each kind is worth telling
local WORTH = { boss = 10, wonder = 9, dungeon = 7, foe = 7, friend = 6, deathBy = 6, close = 6, duel = 6, quest = 3, death = 4, home = 3, camp = 3, flight = 3, craft = 3,
  water = 3, lode = 2.5, market = 2.5, road = 0 }

local function title(e)
  local t = type(e.d) == "string" and e.d:match("Quest: ([^,;]+)")
  return t and #t <= 44 and plain(t) or nil
end
-- The pool a moment is told from, and who it is about; nil when it has no tale.
function Fa.kindOf(e)
  local who = type(e.who) == "string" and e.who ~= "" and #e.who <= 40 and plain(e.who) or nil
  if who == "" then who = nil end
  if e.k == "death" then return who and not e.pvp and "deathBy" or "death", who end
  local kind = KIND[e.k]
  if not kind then return nil end
  if kind == "friend" then
    if who and J.companions and J.companions.nameText then who = J.companions.nameText(who) end
    if e.k == "boon" and who == nil then return nil end
  end
  if (kind == "boss" or kind == "foe" or kind == "dungeon" or kind == "friend" or kind == "duel" or kind == "wonder") and not who then return nil end
  if kind == "quest" and not title(e) then return nil end
  return kind, who
end
-- The chapter's tale -> title, text, moment. told = the kind the chapter before told (it gives way when
-- another is nearly as good).
function Fa.pick(l, events, told)
  local best, second
  local count = {}
  for _, e in ipairs(type(events) == "table" and events or {}) do
    local kind, who = Fa.kindOf(e)
    if kind then
      count[kind] = (count[kind] or 0) + 1
      local w = WORTH[kind] + math.min(2, (count[kind] - 1) * 0.3) + (hash("fable" .. tostring(l) .. kind) % 10) / 5
      local c = { kind = kind, who = who, e = e, w = w }
      if not best or w > best.w then
        if best and best.kind ~= kind then second = best end
        best = c
      elseif kind ~= best.kind and (not second or w > second.w) then second = c end
    end
  end
  if best and second and told == best.kind and best.w - second.w < 3.5 then best = second end
  return best or { kind = "road" }
end
function Fa.tale(l, events, before)
  local told = before and Fa.pick(n0(l) - 1, before).kind
  local p = Fa.pick(l, events, told)
  local T = Fa.TALES[p.kind]
  local land = p.e and p.e.m and J.landOf(p.e.m)
  if not land then
    for _, e in ipairs(events or {}) do land = e.m and J.landOf(e.m); if land then break end end
  end
  land = land and mid(land) or "the wilds"
  local name = (J.voice.names())
  local who = p.who and (p.kind == "friend" and p.who or mid(p.who)) or ""
  local q = p.e and title(p.e) or ""
  local vars = { who = who, Who = capital(who), land = land, Land = capital(land), title = q, Title = q, name = name, Name = name }
  local key = "fable" .. p.kind
  local parts = {}
  -- (each beat turns at its own pace: every third chapter has the same page design, and would otherwise
  -- come round to the same three lines)
  local n = n0(l)
  parts[1] = tell(T.a, key .. "a", n + math.floor(n / 3), vars)
  -- the middle is two of its lines, in the order they were written; a fall is told in one
  local mids = T.b[J.voice.style()] or T.b.fireside
  local i = (hash(key .. "b") + (n + math.floor(n / 9)) * J.voice.step(#mids, key .. "b")) % #mids + 1
  local k = i % #mids + 1
  if T.short or k == i then parts[2] = J.fill(mids[i], vars)
  else parts[2], parts[3] = J.fill(mids[math.min(i, k)], vars), J.fill(mids[math.max(i, k)], vars) end
  parts[#parts + 1] = tell(T.c, key .. "c", 2 * n + math.floor(n / 3), vars)
  local heads = T.title
  local head = J.fill(heads[(hash(key) + n + math.floor(n / 3)) % #heads + 1], vars)
  return head, table.concat(parts, " "), p.e, p.kind
end

----------------------------------------------------------------------------
-- The gossip
----------------------------------------------------------------------------
Fa.GOSSIP = {
  boss = { "They say %name% did it alone, with a spoon. Now, I wasn't there.", "%Who%, dead? Then who've I been paying to leave my cellar alone?", "My cousin saw the body. Says it was the size of a barn. Says a lot of things, my cousin.",
    "%Who% is gone and nobody's thought what to do on a dark night now, with nothing to be afraid of.", "Somebody ought to stuff it and charge admission.", "I heard %who% slipped. On a boot. That %name% was in." },
  foe = { "%Who%? That's the one that ate my hat.", "I had a bet on %who%. Good luck telling that to my wife.", "They'll be selling the teeth by market day. Mind you, there were only ever about six.",
    "I always said %who% was misunderstood. Then I understood it.", "%name% walked past here covered in mud, smiling. I shut the door." },
  death = { "Saw %name% walk by yesterday, see-through as a window. Very polite about it.", "The spirit healer asked %name% if it wanted the usual.", "Fell down again, did they? There's a dent up there with that name on it.",
    "You'd think they'd learn. You'd think I'd learn. Pass the jug.", "Up and about again by supper. Some people have no respect for a good funeral.", "I'd just got the shovel out, too." },
  dungeon = { "They went into %who% with lanterns and came out with opinions.", "You couldn't pay me to go into %who%. You could try, though.", "My brother went down %who% once. He sells ribbons now.",
    "There's a smell comes up out of %who% of a Tuesday.", "Came back out of there with a wagonload, and not one of them brought back my bucket." },
  friend = { "Those two? Thick as thieves. Might actually be thieves.", "%Who% laughs like a drain. You always know when they're in.", "Never saw one without the other after that. It's sweet. It's also very loud.",
    "They argued over the bill for an hour. Both of them trying to pay it.", "Good to see somebody with a friend. Do you know what I've got? Geese." },
  quest = { "Fetched my letter, saved my goat and wouldn't stay for tea. That's a hero for you.", "I only asked the time of day. Next I knew, the wolves were dealt with.", "Told %name% it was just over the hill. Well, it IS over a hill. It's over several.",
    "Eight pelts, I said. I only need the one. But they looked so keen.", "If you've a job wants doing, stand by the road and look worried. Works every time.", "I gave them a choice of boots or a hat. You should have seen the agony." },
  flight = { "One of them went over my field on a gryphon, screaming. Happy screaming, I think.", "There's a glove in my chimney. Came straight down out of nowhere.", "If folk were meant to fly they'd not make that face.",
    "The beasts don't mind the weight. It's the singing they can't stand." },
  camp = { "Somebody camped in my lower meadow. Left it tidier than they found it. Suspicious.", "I smelled bacon at midnight and followed it two miles. Nice people.", "They were telling the one about the ogre and the bucket. Told it wrong." },
  duel = { "Two grown fighters going at it over nothing at all. We sold out of pies.", "I held the coats. I've still got one of the coats.", "%Who% says it was a draw. %Who% was saying it lying down." },
  craft = { "Hammering till all hours. I went round to complain and came home with a very nice buckle.", "I bought one of the early ones. It's holding a door open.", "Say what you like, that's a proper seam." },
  water = { "Sat there all day and caught a cold.", "The big one's still in there. I've known him forty years. We nod.", "Told me the fish was THIS long. I've seen the fish. It was a bold fish, but it was not long." },
  market = { "Paid twice what I'd have asked. I nearly said something. I didn't, though.", "I sold %name% a thing I found in a ditch. Lovely customer.", "Don't trust the ones who smile. Don't trust the ones who don't, either. Buy from me." },
  home = { "Asleep in the corner, boots and all. We put a blanket on.", "Ate three bowls and asked who made it. I nearly cried. I made it.", "They tip well. I don't ask what's on the coins." },
  wonder = { "I've lived by %who% all my life. You stop noticing. Then somebody like that turns up and gasps, and you look again.", "They all stand on the same spot. We've put a bench there.", "\"What's it for?\" they asked me. I said, \"Looking at.\"" },
  road = { "Tall one, muddy boots, said good morning. That was the whole of it.", "Went by whistling. Been stuck in my head ever since. I'd like a word.", "Petted my dog for a quarter of an hour, then asked me if I'd seen any danger.",
    "Asked me the way to somewhere. I pointed. I've no idea. I didn't like to say.", "You can tell the ones who'll be somebody. They always forget their hat.", "Nothing ever happens round here. Except for the thing with the well." },
}
for kind, list in pairs({
  boss = { "I'd just finished carving \"Beware of %who%\" on a very large sign. Three days, that took me.", "They came up out of there, asked for soup, and said it was \"sorted\". Sorted!" },
  foe = { "You could hear %who% from here, most nights. It's so quiet now I can't sleep.", "I'm not saying I was scared of %who%. I'm saying I moved house twice." },
  dungeon = { "Whole party of them at dawn, very brave. Whole party of them at dusk, very hungry.", "They asked me the way to %who%. I said, \"Down.\"" },
  quest = { "I've got three more jobs saved up for the next one with a kind face.", "Did it for a handful of copper and a hat that doesn't fit. I felt bad about the hat." },
  flight = { "Someone waved at me from up there. I waved back. Then I walked into the pond.", "The gryphons have favorites, you know. They remember who brings the ham." },
  camp = { "You can always tell a good camp. Somebody's left you a bit of dry wood.", "They'd one blanket between four and were laughing like kings.", "Sat down for a warm, got the whole life story. I'd only gone out for the cow." },
  duel = { "One of them bowed. The other one bowed lower. It went on like that until somebody lost patience.", "I had a copper on the short one.", "Never get between two people being polite with swords." },
  craft = { "It's the smell that gets me. Glue, smoke and something that used to be a turnip.", "They gave me one for nothing. \"It's a practice one,\" they said. It leans.", "My lad wants to learn a trade now. I said, \"Pick a quiet one.\"" },
  water = { "Best fishing in these parts is just past the sign that says No Fishing.", "They asked what I use for bait. As if I'd tell them. It's cheese.", "Hadn't caught a thing, and was the happiest person I'd met all week." },
  market = { "I watched two of them bid each other up for an hour. It was my old kettle.", "\"Rare,\" he told them. There's a barn full of the things.", "You want to see courage? Try telling a goblin the price is too high." },
  home = { "Asked for the quiet room. We haven't got a quiet room. We've got a room.", "Left the place tidier than they found it, and the dog twice as fat.", "Told us all about the dragon. It got bigger with every mug." },
  wonder = { "They asked who built %who%. I said it was before my time. Most things are.", "I tell visitors it's lucky to throw a coin. I go round in the evenings with a bucket.", "I'd forgotten it was beautiful. Somebody had to come and stare at it." },
  road = { "Mended my gate on the way past. Never said a word about it. Best sort of person.", "Swapped me an apple for directions. It was a good apple. They weren't good directions." },
}) do
  for _, line in ipairs(list) do table.insert(Fa.GOSSIP[kind], line) end
end
Fa.SPEAKERS = { "a stablehand", "a guard coming off the night watch", "a fishwife, to anyone who would listen", "an innkeeper who had it from a cousin", "a farmer, leaning on a gate", "a dwarf at the next table",
  "a gnome with singed eyebrows", "an old soldier, unasked", "two washerwomen, more or less together", "a peddler of doubtful maps", "a goblin, for a small fee", "the cook, through a hatch", "a retired adventurer with one good story",
  "a child who should have been in bed", "a gravedigger on his supper break", "a drover, stuck behind his own cattle", "a miller, shouting over the wheel", "somebody's grandmother", "a tinker, not looking up from his work",
  "a ferryman between passengers", "a scribe who was supposed to be working", "a baker, elbow-deep in dough", "a night-soil man, from downwind", "a troll who may have been joking",
  "a beekeeper, from inside the veil", "a tax collector, off duty", "a pair of bored sentries", "a carter with one wheel off", "the oldest person in the village",
  "a butcher, pointing with the cleaver", "a tauren who had thought about it first", "someone behind you in the queue" }
local GOSSIP_OF = { deathBy = "death", close = "death", lode = "craft" }
function Fa.gossip(l, events, n)
  local out, used = {}, {}
  -- the tale's own kind first, then the next best things that happened
  local list = {}
  for _, e in ipairs(events or {}) do
    local kind, who = Fa.kindOf(e)
    if kind then
      kind = GOSSIP_OF[kind] or kind
      if not used[kind] then
        used[kind] = true
        list[#list + 1] = { kind = kind, who = who, w = (WORTH[kind] or 1) + hash("gossip" .. tostring(l) .. kind) % 7 }
      end
    end
  end
  if not used.road then list[#list + 1] = { kind = "road", w = 2 + hash("gossip" .. tostring(l)) % 6 } end
  table.sort(list, function(a, b) if a.w ~= b.w then return a.w > b.w end return a.kind < b.kind end)
  local name = (J.voice.names())
  for i = 1, math.min(n or 2, #list) do
    local g = list[i]
    local who = g.who and (g.kind == "friend" and g.who or mid(g.who)) or nil
    local pool = {}
    for _, line in ipairs(Fa.GOSSIP[g.kind]) do if who or not line:lower():find("%who%", 1, true) then pool[#pool + 1] = line end end
    local text = J.rotate(pool, "gossip" .. g.kind, n0(l) + math.floor(n0(l) / 3))
    if text then
      out[#out + 1] = { text = J.fill(text, { name = name, who = who, Who = who and capital(who) }), by = J.rotate(Fa.SPEAKERS, "speaker", n0(l) * 2 + i) }
    end
  end
  return out
end

----------------------------------------------------------------------------
-- Drawing (a column view, y -> y)
----------------------------------------------------------------------------
-- The tale's own picture, when its moment has one: scene, moment.
function Fa.scene(l, events, before)
  local _, _, e = Fa.tale(l, events, before)
  local scene = e and To.SCENE[e.k]
  if scene then return To.drawn(scene, e), e end
end
function Fa.about(e)
  local line = e and type(e.s) == "string" and plain(e.s):gsub("%.$", "") or ""
  if line == "" then return nil end
  return "The true part, day " .. J.draw.dayOf(J.data(), e.t) .. ": " .. line .. (line:find("[!?]$") and "" or ".")
end
function Fa.taleCard(CV, y, l, events, before)
  local U, C, W = CV.U, CV.C, CV.W
  local head, text, e = Fa.tale(l, events, before)
  if not text or text == "" then return y end
  y = y + 8
  y = y + U.T("A TALE OF THE ROAD", 0, y, W, "label", C.inkSoft, "CENTER") + 3
  y = y + U.T(head, 10, y, W - 20, "head", C.gold, "CENTER") + 4
  local bh = To.border(U, C, nil, y, W, "stars")
  y = y + (bh > 0 and bh + 8 or 6)
  y = y + J.draw.initialed(U, C, text, 0, y, W, "body", C.ink) + 8
  -- which moment of the chapter the tale is about, as the journal has it
  local about = Fa.about(e)
  if about then y = y + U.T(about, 16, y, W - 32, "small", C.inkSoft, "CENTER") + 8 end
  return y + 10
end
function Fa.gossipCard(CV, y, l, events, n)
  local U, C, W = CV.U, CV.C, CV.W
  local list = Fa.gossip(l, events, n or 2)
  if #list == 0 then return y end
  y = y + U.T("OVERHEARD", 0, y, W, "label", C.gold, "CENTER") + 6
  for i, g in ipairs(list) do
    -- one leans left and the next right, like talk across a table
    local x = i % 2 == 1 and 8 or 40
    local w = W - 48
    U.rect(i % 2 == 1 and x - 8 or x + w + 5, y, 2, 30, { C.gold[1], C.gold[2], C.gold[3], 0.55 }, "border", 3)
    local side = i % 2 == 1 and "LEFT" or "RIGHT"
    y = y + U.T('"' .. g.text:gsub('"', "'") .. '"', x, y, w, "body", C.ink, side) + 2
    y = y + U.T("- " .. g.by, x, y, w, "small", C.inkSoft, side) + 10
  end
  return y + 6
end
-- Blank paper at the foot of a sheet: the part's emblem between two rules, like a printer's flower.
function Fa.tailpiece(CV, y, l, room)
  local U, C, W = CV.U, CV.C, CV.W
  local size = math.min(110, room - 20)
  if size < 56 then return y end
  if not To.crest(U, C, To.EMBLEM[To.partOf(l)], math.floor((W - size) / 2), y + 6, size, 0.55) then return y end
  for _, x in ipairs({ 30, math.floor((W + size) / 2) + 14 }) do
    U.rect(x, y + 6 + math.floor(size / 2), math.floor((W - size) / 2) - 44, 1, { C.gold[1], C.gold[2], C.gold[3], 0.6 }, "border", 3)
  end
  return y + size + 14
end

----------------------------------------------------------------------------
-- Captions for the new woodcuts
----------------------------------------------------------------------------
for scene, voices in pairs({
  wyrm = { chronicle = { "The old fire, and %name% standing in its light.", "Dragonkind does not forget a face. Neither does this book." },
    fireside = { "Wings, teeth, fire. You picked a fight with all three.", "Stop, drop and roll. You did two of those." },
    bard = { "Fire drew breath, and the hero drew steel.", "Scale and smoke, and one bright edge between." } },
  lich = { chronicle = { "That which had died once already, and took it badly the second time.", "Cold hands on an old crown, as %name% found them." },
    fireside = { "Dead people should lie down. You explained this firmly.", "I didn't like the way it looked at you with no eyes." },
    bard = { "Grave-cold the lord of the bones, and warm the hero's blood.", "Lie still, said the living to the dead." } },
  packlord = { chronicle = { "The master of the pack, a moment before it learned better.", "Teeth in a ring, and %name% in the middle of it." },
    fireside = { "Good dog. GOOD dog. Oh no.", "It had friends. They all have friends." },
    bard = { "Howl and hackle, and a ring of yellow eyes.", "The pack came singing, and went home hoarse." } },
  weaver = { chronicle = { "Eight legs, and patience on every one of them.", "%name% cut a way through the web, and met the owner." },
    fireside = { "Nope. Nope. Nope. And yet in you went.", "You still check your boots in the morning because of this." },
    bard = { "Silk on the dark, and a hunger at the heart of it.", "She span and she waited, and the wrong guest came." } },
  colossus = { chronicle = { "A thing of stone and stubbornness, met by another of flesh.", "It had stood there an age. %name% needed an afternoon." },
    fireside = { "How do you fight a hill? From the ankles, it turns out.", "You hit it. You hurt your hand. You hit it again." },
    bard = { "The mountain got up, and the hero did not sit down.", "Stone has no heart to break, so they broke the rest." } },
  captain = { chronicle = { "An outlaw of some reputation, on the last day of it.", "%name% crosses swords with a captain and spoils the crew's evening." },
    fireside = { "Fancy hat. Terrible manners. Quick with a blade, though.", "\"Surrender!\" said both of you at once. Awkward." },
    bard = { "A plume, a laugh, and a wicked bright cutlass.", "Boldly the captain swore it, and briefly." } },
  sorcerer = { chronicle = { "A scholar gone wrong, in the middle of an experiment.", "The air smelled of tin, and %name% did not wait to learn why." },
    fireside = { "Never let them finish the sentence. That's the trick with wizards.", "Lots of glowing. Glowing's never good." },
    bard = { "Word upon word the dark art climbed, till the hero cut the sentence short.", "Sparks for a crown and spite for a sceptre." } },
  fiend = { chronicle = { "A visitor from somewhere worse, shown the way back.", "Horn and wing and an old malice. %name% stood before it." },
    fireside = { "It said it would eat your soul. You said it'd have to queue.", "It smelled of matches and bad ideas." },
    bard = { "Out of the burning dark it came, and into it went home.", "Hoof upon stone, and the candles leaned away." } },
  chasm = { chronicle = { "A narrow way, and a long way down on either hand.", "%name% crossed here without looking, and later wished to have looked." },
    fireside = { "Don't look down. You looked down. I told you.", "That bridge was old when bridges were new." },
    bard = { "One plank for the brave, and the deep for the rest.", "Over the gulf like a thought went the hero." } },
  doors = { chronicle = { "The great doors, which had been shut for a reason.", "%name% at the threshold, where the light gives up." },
    fireside = { "It said KEEP OUT. You read it aloud. Then you pushed.", "Who builds doors that size? What needs doors that size?" },
    bard = { "Open, old doors, for the bold and the foolish.", "Knock, and be sorry; knock again, and be sung." } },
  healer = { chronicle = { "The quiet one who waits by the graves, and asks no questions.", "Here %name% was given another chance, and did not ask the price." },
    fireside = { "Oh, it's you again. That's what the look means.", "She knows you by name. That's not a compliment." },
    bard = { "White were the wings, and grey the world about them.", "Not yet, said the still one; and the hero went back up." } },
  marchers = { chronicle = { "The company on the road, in the order they walked it.", "Seen from far off, %name% was simply one of them, and glad to be." },
    fireside = { "There you all go. Nobody in step, nobody caring.", "Somebody at the back is asking how much further." },
    bard = { "Boot and banner over the hill, and a song to keep them going.", "Long the line and light the load, for all of them had a hand to it." } },
  bridge = { chronicle = { "A bridge, a brook, and an errand on the far side.", "%name% crossed here more than once, and always on somebody's behalf." },
    fireside = { "Over the bridge, back over the bridge. That was most of the day.", "You stopped halfway and dropped a stick in. Everybody does." },
    bard = { "Water under and wayfarer over, and neither of them stopping.", "On the far side, somebody needed something." } },
  maptable = { chronicle = { "The map as it was laid out, with the candle holding down one corner.", "All the threads of the matter, and %name% drawing them together." },
    fireside = { "You put a mug on the map. The ring's still there. It's a lake now.", "So THAT'S where it all was going." },
    bard = { "Ink for the rivers and wax for the towns, and a finger to follow the tale.", "Here on the table the whole long story lay flat." } },
  gavel = { chronicle = { "The gavel, at the moment somebody became poorer.", "Going, going: the shortest tragedy in Azeroth." },
    fireside = { "You put your hand up to scratch your ear. That's how it started.", "SOLD! You both looked surprised." },
    bard = { "Down came the hammer, and up went a groan.", "Once, and twice, and gone, like all fair things." } },
  eyrie = { chronicle = { "The high perch, where the roads of the air begin.", "%name% and a beast with better balance." },
    fireside = { "It bit the flight master. It liked you, though.", "Long way up. Longer way down. Let's not think about it." },
    bard = { "Feather and claw on the edge of the world.", "Whistle it down, and be off with the morning." } },
  portal = { chronicle = { "The Dark Portal. The world's worst wound, and its oldest door.", "%name% stood before it and was, for once, in no hurry to go in." },
    fireside = { "The Dark Portal. Your hair stood on end. All of it.", "\"It's just a big door,\" you said. In a very small voice." },
    bard = { "Green burned the gate, and the green looked back.", "Through here came the war, and all our songs after it." } },
  span = { chronicle = { "The Thandol Span, which the dwarves built to last, and which nearly has.", "Two lands, one bridge, and a gap that %name% took note of." },
    fireside = { "Mind the hole in the middle. No, the big hole.", "Whoever built it was a genius. Whoever's looking after it isn't." },
    bard = { "Stone hand to stone hand across the salt water.", "Long runs the bridge, and longer the fall from it." } },
  bay = { chronicle = { "Booty Bay, where everything is for sale and most of it was somebody else's.", "%name% came in through the shark's jaws, as everyone must." },
    fireside = { "Count your fingers after you shake hands.", "You went in for a drink and came out with a parrot. Nearly." },
    bard = { "Lamps on the water and lies on the wind, and rum for the asking.", "In at the jaws, and hold to your purse!" } },
  oldtower = { chronicle = { "Karazhan. Nobody is known to live there, and the lights are on.", "%name% looked up at the tower, and had the feeling it was mutual." },
    fireside = { "There's somebody at the window. There isn't. There is.", "We are not going in. Tell me we're not going in." },
    bard = { "Tall on its hill stands the tower, and tells no one the hour.", "Music, faint, where no music should be." } },
  firemount = { chronicle = { "Blackrock Mountain, which has been angry for longer than there have been records.", "%name% went in under the mountain, where the chains are." },
    fireside = { "It's a volcano. With people in it. Who does that?", "Warm, though. You've got to give it that." },
    bard = { "Black was the rock, and red its heart.", "Under the mountain another mountain burns." } },
  lift = { chronicle = { "The Great Lift, which carries tauren, wagons and the occasional hero.", "Up or down, it is the same long moment with nothing under the boards." },
    fireside = { "It creaked. You asked if it always creaked. Nobody answered.", "Don't jump on it. Why would you jump on it?" },
    bard = { "Down through the cliff by rope and by prayer.", "The grass went up, and the salt came to meet them." } },
  chapel = { chronicle = { "Light's Hope, the last lamp in a dark country.", "A small chapel, and what it holds back is not small." },
    fireside = { "It's not much to look at. That's what makes it so brave.", "Everyone there looked tired, and everyone there got up again." },
    bard = { "One candle more than the dark could count.", "Ring, little bell, for the whole land is listening." } },
  crater = { chronicle = { "Fire Plume Ridge, at the hot heart of the crater.", "Here the land is still being made, and does not care to be watched." },
    fireside = { "Your boots were melting. You said \"ooh, look\" and went closer.", "Big lizards, big plants, big fire. Nothing here is a sensible size." },
    bard = { "The world was young there, and had not learned its manners.", "Red ran the ridge like a vein of the morning of things." } },
  heroes = { chronicle = { "The Valley of Heroes, where those who did not come home stand guard for those who did.", "%name% passed under the statues of Stormwind and did not feel entitled to whistle." },
    fireside = { "You stood up straighter. Everybody does, under that lot.", "There's room for one more statue. I'm only saying." },
    bard = { "Stone are the brave ones, and never at rest.", "Walk softly under the names of the great." } },
  greatforge = { chronicle = { "The Great Forge of Ironforge, which has not been let go out in living memory.", "%name% felt the heat of it from two streets away." },
    fireside = { "It's a city with a fireplace. Dwarves have their priorities right.", "You could toast bread at forty paces. Somebody was." },
    bard = { "Heart of the mountain, hammered and glad.", "Iron runs there like a river, and the river sings." } },
  moonwell = { chronicle = { "The Temple of the Moon, where even the water speaks quietly.", "%name% took off the muddy boots. It seemed the least one could do." },
    fireside = { "Shh. Even you noticed it was a \"shh\" sort of place.", "Lovely spot. You felt very loud in it." },
    bard = { "Silver the water, and silver the hush.", "Older than sorrow, the well keeps its light." } },
  harbor = { chronicle = { "Theramore, all walls and masts, with one eye on the marsh.", "%name% came to the harbour, where every rope smells of somewhere else." },
    fireside = { "Fish, tar and seagulls. You loved it.", "Boats! You counted them. You got a different number each time." },
    bard = { "Mast upon mast, and the tide at the stair.", "Lamps for the late ones, and ropes for the wild." } },
  warcity = { chronicle = { "Orgrimmar, which was built in anger and has been lived in with pride.", "%name% walked in under the red walls, and the noise closed over." },
    fireside = { "Loud, hot, smells of roast boar. Perfect.", "Everyone's shouting. They're not cross. That's just talking, here." },
    bard = { "Red rise the walls, and the drums underneath them.", "Iron and hide and a hundred fires: strength has an address." } },
  bluffs = { chronicle = { "Thunder Bluff, where a people who wandered for ages finally sat down.", "%name% crossed the high bridges with great care and no dignity." },
    fireside = { "Rope bridges. At THAT height. For tauren.", "Nicest folk in the world. Don't lean on the railing. There's no railing." },
    bard = { "High on the mesa the totems stand talking.", "Earth lifted up its children to see far." } },
  ruins = { chronicle = { "The ruins of Lordaeron. The bells are down, and yet one hears them.", "Above, a dead city. Below it, another that has declined to be." },
    fireside = { "It was a throne room once. You could still tell, and wished you couldn't.", "Quietest place on the whole road, and you didn't like it." },
    bard = { "Petals on stone, and a crown nobody picked up.", "Once there were bells. Now there is only the one who remembers." } },
  crossroads = { chronicle = { "The Crossroads, where everyone in the Barrens ends up, usually at once.", "Four roads meet here, and all of them had an errand on them." },
    fireside = { "Everybody's here. Everybody's shouting. Nobody knows where the wolves are.", "You came through for one thing and stayed for nine." },
    bard = { "Four roads kiss in the yellow grass.", "Meet me, meet me, where all the ways meet." } },
}) do To.CAPTIONS[scene] = To.CAPTIONS[scene] or voices end

-- one more caption a voice, so a picture seen twice isn't captioned the same
for scene, voices in pairs({
  wyrm = { chronicle = "It had slept through three kingdoms, and was not pleased to be woken for this.", fireside = "Pretty scales. Shame about the rest of it.", bard = "Wide went the wings, and the whole hall was smaller." },
  lich = { chronicle = "A scholar of death, about to be examined in the subject.", fireside = "Cold in here, isn't it? That's him doing that.", bard = "A crown of frost on a brow of bone, and a word that chilled the candles." },
  packlord = { chronicle = "First among the hunters, on the day the hunt went the other way.", fireside = "Never look the big one in the eye. You looked it in the eye.", bard = "Grey was the muzzle, and proud was the neck, and the last howl long." },
  weaver = { chronicle = "The lady of the threads at home to a caller.", fireside = "That's not a pile of laundry. Back away from it slowly.", bard = "Soft as a curtain, strong as a chain, and hung there for somebody's coming." },
  colossus = { chronicle = "It took a step, and the map had to be corrected.", fireside = "I thought it was a cliff. So did you, until it turned round.", bard = "Slow as an age came the great stone hand, and the hero was under and gone." },
  captain = { chronicle = "A person of many aliases, meeting %name%, who needed only the one.", fireside = "You liked that coat. You said so. During the fight.", bard = "Bold was the bow, and bolder the boast, and neither was made again." },
  sorcerer = { chronicle = "The robes were very fine, and the reasoning was not.", fireside = "He'd clearly practiced that laugh in front of a mirror.", bard = "Ink on the fingers and flame in the palm, and a door that should have stayed shut." },
  fiend = { chronicle = "It had been promised a world, and was given %name% instead.", fireside = "Big horns. Low doorway. It did not make a good entrance.", bard = "It spoke with a voice like a closing gate, and the hero spoke back." },
  chasm = { chronicle = "A place to be crossed quickly and remembered slowly.", fireside = "You dropped a pebble in. We're still waiting.", bard = "Rope and a prayer and a very long dark, and one small step, then another." },
  doors = { chronicle = "There was a knocker. %name% elected not to use it.", fireside = "If a door's that big, whoever lives there isn't small.", bard = "Hinge and shadow, iron and oak, and a crack of the dark between them." },
  healer = { chronicle = "She has seen every hero of the age, and most of them more than once.", fireside = "Same time next week? Don't answer that.", bard = "Pale was the hand that pointed the way, and kinder than it seemed." },
  marchers = { chronicle = "Companions of the road, before any of them knew how the chapter would end.", fireside = "That's you, third from the left, eating something.", bard = "Different banners, different boots, and one road under them all." },
  bridge = { chronicle = "The far bank, as seen by someone carrying a parcel.", fireside = "There's a troll under there. There isn't. You checked, though.", bard = "Plank after plank to the other side, with a promise tucked under the arm." },
  maptable = { chronicle = "What had looked like many errands turned out to be one long one.", fireside = "You pointed at the map and said \"aha\". I think you'd wanted to for ages.", bard = "Pin to pin ran the scarlet thread, and the end of it here in the lamplight." },
  gavel = { chronicle = "%name% studies the lots, and the lots appear to study %name%.", fireside = "You didn't need it. You didn't even know what it was.", bard = "One more copper, one more breath, and a hush before the hammer." },
  eyrie = { chronicle = "The flight master's perch, from which most journeys begin with a deep breath.", fireside = "You packed a sandwich for the flight. The gryphon knew.", bard = "Saddle the storm-colored bird, and be gone where the long roads look like ribbon." },
  portal = { chronicle = "Two carved figures guard it, and neither looks as if it had been enough.", fireside = "You threw a stone at it. Nothing came back out. Thankfully.", bard = "Tall stand the hooded ones, holding their swords, at the door that was opened once." },
  span = { chronicle = "Dwarven work: generations old, and still arguing with the sea.", fireside = "You ran across the narrow bit. Everybody runs across the narrow bit.", bard = "High over water the old stones hold, and a wind goes singing beneath them." },
  bay = { chronicle = "A town with one law, which is that the goblins are paid first.", fireside = "All those walkways, and you still managed to fall in.", bard = "Rope and lantern, plank and sail, and nobody's name their own." },
  oldtower = { chronicle = "The birds do not nest there, and nobody has thought to ask them why.", fireside = "I counted the windows twice. It was one more the second time.", bard = "A stair for the guest who is long since dead, and a table still set for the dancing." },
  firemount = { chronicle = "Dwarf, orc and dragon have all called it home, and none would share it.", fireside = "Try not to touch the walls. Or the floor. Or anything.", bard = "Chain and ember, forge and throne, and the whole of it hung over fire." },
  lift = { chronicle = "%name% kept to the exact middle of the platform, and is not ashamed to have it written.", fireside = "You waited ages for it, then nearly missed it.", bard = "Between the gold and the white of the land hung the hero, on four good ropes." },
  chapel = { chronicle = "They keep a list of those who came to help. %name% is on it.", fireside = "Somebody handed you soup without asking who you were.", bard = "Worn were the shields along that wall, and none of them hung for show." },
  crater = { chronicle = "%name% beside the ridge, for scale. The ridge was not impressed.", fireside = "You found a footprint and lay down in it. You both fitted.", bard = "Green to the rim and fire at the root, and great slow shapes in the fern." },
  heroes = { chronicle = "The faces are of stone, and are kept cleaner than most of the living.", fireside = "You read every name. You didn't say anything for a bit.", bard = "Hammer and bow and a lifted hand, and the river of folk going under." },
  greatforge = { chronicle = "The city was built around the fire, and not the fire for the city.", fireside = "Everyone in here is shouting, and everyone in here is happy.", bard = "Bright runs the metal and black stands the stone, and a hundred hammers keep time." },
  moonwell = { chronicle = "The priestesses said nothing about the mud. They did look at it.", fireside = "You whispered the whole time, and tiptoed all the way out.", bard = "Still is the pool where the old songs sleep, and the hero went by it softly." },
  harbor = { chronicle = "Proud walls on a poor shore, and a tower that watches both ways.", fireside = "A sailor told you a story. Not one word of it was true. Lovely story.", bard = "Salt on the stone and a bell on the pier, and the tall ships leaning homeward." },
  warcity = { chronicle = "A city of hide, iron and memory, with its gate standing open.", fireside = "Somebody thumped you on the back. I think it meant hello.", bard = "Spike on the wall and smoke on the wind, and a drum for each beat of its heart." },
  bluffs = { chronicle = "They wandered long, and chose at last a home with a view of everywhere they had been.", fireside = "A very large person made you a very large lunch.", bard = "Windmill and totem and long low drum, and the plains laid out like a blanket." },
  ruins = { chronicle = "The throne is empty. The dust on it has been left alone.", fireside = "I kept expecting somebody to say \"mind the step\". Nobody did.", bard = "Broken the gate where the king came home, and the hush has never been mended." },
  crossroads = { chronicle = "A well, an inn, a wind rider, and everyone asking the same three questions.", fireside = "You asked for directions. Everybody pointed. All different ways.", bard = "Dust from the north and dust from the south, and a drink for whoever is thirsty." },
}) do
  for voice, line in pairs(voices) do table.insert(To.CAPTIONS[scene][voice], line) end
end
