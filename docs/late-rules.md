# The late rules, tried in the Lab

> Safe to read before playing. The people, places and names here are invented for Given Lab. None of them is in the game.

The first ninety minutes need four trades, two levels and four kinds of foe. The rest of the game needs ten trades, ten levels, four schools of craft, Salt, spoken names, bosses and two harder depths. All of those rules go through the Lab first, so that they are known to work before a page is written for them. The code is in `engine/`, shared by both apps, and the game does not show any of it until its time. All ten trades came into the game with 0.5.0, up to level 2. The callings and everything after them wait for Stage 5.

## Trades

Each trade has a first blow, two workings of its own, and a breaker for a full Swell.

| Trade | Leans on | First blow | Workings | Breaker |
| --- | --- | --- | --- | --- |
| Breakwater | Brawn, Nerve | Strike: 4 to 6 harm. The shield takes 1 to 3 off every blow that lands | Stand: 1 to 3 more Guard, and it takes the blows meant for whoever is beside. Ram: 3 to 5 harm, and shoves 2 squares | No: nothing hurts anybody until your next turn |
| Harpooner | Brawn, Grace | Throw: 3 to 7 harm from 3 squares, and then a choice. Pull them 1 square nearer, for 1 Swell, or rip it out for 2 to 4 more | Haul: anybody comes 2 squares nearer. Pin: 3 to 5 harm, and they cannot walk | All the line: 13 to 19 harm, no roll, and they are dragged the whole way |
| Lampwright | Wits, Nerve | Lamp: 4 to 6 harm from 2 squares, and 2 to 4 at the end of each of 2 rounds, unless they get wet | Set light: burns oil, and turns brine to fog. Night light: the next time they would go under, they do not | Broad day: 3 to 5 harm to every foe, and none of them act |
| Bellringer | Voice, Nerve | Bell: 3 to 5 harm, a shove, and whoever needs it most within 3 squares mends 1 to 3 | Toll: foes in brine lose their turn. Steady: 4 to 8 life back, or up from under | The long peal: everybody up, with 6 to 10 life back |
| Wrecker | Grace, Wits | Knife: 4 to 8 harm beside, critical on an 18, and on a 15 if a friend is beside them too. 9 to 15 from hiding | Hide: foes cannot choose you until you strike or speak. Lie: once each foe, a foe goes for its own side next turn | Lights out: all of you are hidden, and no foe finds anybody |
| Tidecaller | Wits, Nerve | Douse: 3 to 5 harm from 3 squares, 2 more while the tide is in, and it leaves brine | Flood: brine on five squares. Borrow: 6 to 10 life to a friend, 3 more while the tide is out, and somebody else pays 3 to 5 of it | High water: brine everywhere for two rounds, and every foe is swept back |
| Bonesetter | Brawn, Wits | Crack: 3 to 7 harm, and then a choice. The arm, and they hit 3 less hard, or the leg, and they walk 1 square | Set: a friend beside you is whole again, and limps. Ox: a friend’s blows do 3 more until your next turn | All the bones: 7 to 13 harm, no roll, and nothing they have works any more |
| Pilot | Wits, Voice | Sees the first die of the round. Boathook: 5 to 7 harm from 2 squares, and the next friend to try finds it easier | Order: give a friend one of your actions. Belay: spoil what a foe means to do | All hands: one more action each, and easier throws |
| Rainmaker | Nerve, Grace | Spark: 1 to 7 harm from 3 squares, and again if it was 7. It jumps to every foe beside, for 1 to 3. Brine carries it to anybody | Hail: 3 to 7 harm on five squares, friends too. Squall: every foe within 2 squares is blown back 2 | All but rain: 4 to 10 harm to every foe |
| Stevedore | Brawn, Voice | Fist: 4 to 6 harm beside, then 6 to 8, then 8 to 10, while it is the same foe | Heave: 3 to 5 harm, and they come down behind you, pinned. Come on: every foe within 3 squares goes for you, does you 3 less harm, and takes 3 to 5 back | Unload: six blows of 3 to 5, shared out among whoever is near |

The ranges are those of somebody with 4 in what the skill leans on. Every point more raises first the most it can do, and then the least. The middle, the spread and the attribute of each are on the skill (`harm`, `wide`, `attr`) or in `F.ROLLS` in `engine/fight.lua`, and `{throw}` in any text is filled in for whoever is reading.

A hit that asks something waits for the answer, and is kept that way if the reader is put down. A skill's `choice` is a list of names, small lines, conditions and acts, so any other skill can have one.

## Callings

At level 3 a trade turns one of two ways, for good. The way gives something you always have, and a working. A second working comes at level 6.

| Trade | One way | The other |
| --- | --- | --- |
| Breakwater | Seawall: Stand covers two squares. Brace, Gate | Battering Ram: shoves go one farther. Charge, Crush |
| Harpooner | Lineman: drags go one farther. Tie, Sweep | Widowmaker: 2 more harm from 3 squares or more. Aim, Barb |
| Wrecker | Lamplighter: a flask of oil of your own in every fight. Grease, False light | Cutpurse: a hit from hiding finds something. Lift, Switch |
| Lampwright | Keeper: Night light costs 1 Breath. Ward, Home | Arsonist: fire does 2 more to foes. Brand, Keg |
| Bellringer | Sexton: the drowned roll 2 worse near you. Knell, Wake | Town Crier: talk is 2 easier for all of you. Cry, Call out |
| Tidecaller | Spring Tide: Flood covers nine squares. Wave, Hold under | Neap: you walk brine as if it were dry. Ebb, Dry |
| Bonesetter | Surgeon: what you mend, you mend for 3 more. Stitch, Graft | Butcher: 2 more harm to anybody already hurt. Joint, Cleave |
| Rainmaker | Lightning Rod: a Spark jumps for 4. Fork, Kite | Weatherglass: Squall reaches 3 squares. Cold snap, Fish |
| Stevedore | Bare Knuckle: every Fist does 2 more. Haymaker, Headbutt | Crane: anybody can be heaved, and 1 square farther. Swing, Hoist |
| Pilot | Navigator: everybody walks one farther in the first round. Change places, Weather eye | Press Gang: Order may be given twice to the same friend. Press, Volley |

## Levels

| Level | What it brings |
| --- | --- |
| 1 | The trade: a blow, two workings, a breaker |
| 2 | A working from a school of craft, or a knack |
| 3 | The calling, its first working, and 1 on an attribute |
| 4 | A working or a knack |
| 5 | A second trade: its first blow |
| 6 | The second working of the calling, and 1 on an attribute |
| 7, 8 | A working or a knack each |
| 9 | 1 on an attribute |
| 10 | The breaker, twice a fight |

Each level is 2 life, and every second level is 1 on every throw.

## A 20 and a 1

| | Yours | A foe’s |
| --- | --- | --- |
| 20, critical hit | Twice the harm and 1 Swell. If there is no harm in it, the action comes back | Half as much harm again |
| 1, critical miss | 3 less Guard until the foes have had their turn | 3 less Guard until yours is over |
| 20 in talk | It works, and costs no action | |
| 1 in talk | It is 6 harder to say to them again, and not 3 | |

The die shines on a 20 and has a crack in it on a 1, and each has a line about what it looked like.

## Craft and Salt

There are four schools, with eight workings each. The last two of each are deep, and a deep working costs 1 Salt.

| School | Workings | Deep |
| --- | --- | --- |
| Lamp | Set light, Night light, Glare, Show, Candle, Warm | Truth, Noon |
| Bell | Toll, Steady, Hush, Hurry, Fear, All clear | Passing bell, Backward |
| Brine | Flood, Borrow, Swim, Fog bank, Undertow, Rust | Wear away, Slack water |
| Bone | Set, Ox, Hare, Shell, Knit, Splint | Wear the bear, Same bone |

What each does, to the number, is in `engine/terms.txt`. In a fight, hold a finger on it to read it.

Salt is 0 to 10. It goes up by one for a deep working, and by one each time you go under. At 4 all your craft is 1 better, and at 8 it is 2 better. It also shows: there is a crust along the edge of the mask at 4, and over most of it at 8. Nothing takes it off again but one thing in each act, and the pages can ask how much there is.

## Saying a name

In a fight, under More, you can say a name aloud. You type it on the reader's own keyboard. If something answers to it, it comes, once a fight in the Lab and once between sleeps in the game. That costs an action. A name that nobody answers to costs nothing.

| In the Lab | What it does | Where it is said |
| --- | --- | --- |
| Cold Harriet | Foes standing in brine are frozen into it: nothing this turn, and no walking for two. Yours lose what is left of their turn | The page before The Slipway |
| Nineteen Men | 19 harm, shared out among the foes, the nearest first | The page before The Low Landing |
| Mother Thrift | 3 Breath back to everybody who uses it, and a bandage | The page before The False Light |

On Slack Water a name is kept for you as soon as it has been said to you. On the Ebb it is kept once you have used it. On the Flood and on Drowned it is never kept, and has to be spelled right. Capitals never matter.

## Bosses

A boss is a fight with a rule of its own, and a way through that kills nobody.

| In the Lab | Its rule | Without killing anybody |
| --- | --- | --- |
| The Thing Under the Sheet | Nothing hurts it until one of you says aloud what it is. It hits harder every time it strikes. Asking it, or lifting a corner, tells you more | Once it is named it can be stopped by hand |
| The Understudies | Four players, and each is one of you. Whatever one of you does last, theirs does next: a blow is a blow, help is help, and talk is nothing at all | The one it is playing can applaud it off, for a whole turn |
| The Last Stair | The water takes a row of squares every round, and Callers come in with it. The row that goes next is marked | You do not have to win. Get to the stair, one at a time, and go up. Whoever is still under is left behind |

### Four more, in Given Lab 0.6.2

They are in the drill hall, on the second page. The rules are in `engine/boss.lua`, with no names in it.

| In the Lab | Its rule | Without killing anybody |
| --- | --- | --- |
| The Night Shift | Four porters, and each has come to relieve one of you and nobody else. Whoever is touched is off the board for a turn, and the porter stands in and hits for your side. Then they change back. All four of you off at once is a loss | Report to the porter who came for you, from 2 squares. It has to be true (somebody is hurt, the barrel is over, there is a fire, somebody has gone off), and each thing is only news once. Make things true in order to say them |
| Lend and Sons | What Mr Lend hits comes off. One of your three buttons is hung on a post, and cannot be used until somebody beside the post takes it down. He hits 3 harder for each thing that is hanging | Buy it all back with three things from the bag. Or ask what he would give for himself, which gets easier each time you take something down |
| The Treasurer | Nothing hurts him. Harm goes into his book, and when there is 10 in it he charges 10 to whichever of you has the most life and still owes. Whoever is standing after that has settled | Settle all four accounts. He also takes a bandage or a bag of salt, twice |
| The Stone Guests | What is looked at does not move. Each of you looks at the nearest one you can see, and nobody sees round a house or through fog. A dotted line shows who is looking where | Finish three turns with all four of them looked at. Or kill them, slowly |

### Five more, in Given Lab 0.9.0

The same page, under Six more places. They are the rules that Act One uses, with other people in them.

| In the Lab | Its rule | Without killing anybody |
| --- | --- | --- |
| The Awning | Mr Lend again. Now he hangs things on the four corners of an awning. A corner with nothing on it can be cut | Cut all four in one turn, and it comes down on him. What you cut one at a time he ties up again |
| The Sleepwalkers | They take whoever is by themselves for a walk, two squares off, into the fog | Stand so that each of you has two others beside them, for a turn or two. A square of four will do it |
| Lost Property | Two men want what is hanging on the pegs, and not you. Whoever has one makes for the cart. Any harm at all, and he drops it | Ask to see the ticket |
| The Overflow | It runs along one row a turn, and takes whoever stands there two squares to the right. Three people who are not fighting have to be tied on. If it gets all three you have lost | Tie them on. That is the whole of it |
| The Collector | It does no harm. It takes things: from the bag, then Swell, then Breath. With three of them it goes home. Strike it, and it gives the last one back | Everybody sits down on what they have, in the same turn |

The Treasurer was changed after the bots had played him. At first he charged whoever had the most life, settled or not, and a player who did not plan could be charged for ever.

## The fire

Seven people, and three come with you. The others look after the camp, and each does something for the fight: one more bandage, a flask of oil, a bag of salt, nails and pitch, 1 more Breath each, 3 more life each, or 1 more square a walk in the first round. Tap anybody to talk to them, and to ask them along. Whoever has been coming longest sits down to make room. It is on the second page of the drill hall, under the depths: tap the line that says who is with you.

## Buildings, and boards of other shapes

What they do is in the [design](design.md), under The ground. Lend and Sons has houses, The Treasurer stands on a jetty, and The Stone Guests have a summer house in a garden with the corners cut off.

## The harder depths, and the walk home

* **The Flood** has less water, harder foes, and nobody writes the names down for you.
* **Drowned** is the Flood with one save, kept as you go. It opens after the first telling. In the Lab it can be picked at once.
* On Drowned, whoever is under for three rounds is taken, and is gone from the party. On the third evening they walk home, wet. There is a crack in the mask, and the mark has washed off it. They have left one thing behind, and you choose which of three.

| What was left behind | What it does from then on |
| --- | --- |
| What they were out there for | Nothing in a fight. In the game, their quest changes or closes |
| Their trade | Their three buttons stay. The calling, the craft and the second trade go |
| You | They do not know you. Nothing you do for a friend can be done for them. The others still can |

They are Drowned as well: they walk brine as if it were dry, mend in it, will not cross salt, and the sea's own think twice, once a fight, before they strike them.

## How hard it is

Bots played every trade, both ways it can turn, at levels 1, 3, 6 and 10, with `python3 tests/halls.py`. The bot called novice presses the first button and does not plan. These are its results over all of that, 280 fights a place.

| Place | Won on the Ebb | Won on the Flood | Went under, on the Ebb |
| --- | --- | --- | --- |
| The Slipway | 99 in 100 | 77 in 100 | 1.8 |
| The Low Landing | 52 in 100 | 13 in 100 | 4.0 |
| The False Light | 94 in 100 | 90 in 100 | 1.6 |
| The Thing Under the Sheet | 99 in 100 | 66 in 100 | 1.4 |
| The Understudies | 100 in 100 | 95 in 100 | 0.9 |
| The Last Stair | 99 in 100 | 85 in 100 | 2.9, and 1.6 left behind |

And for the four in 0.6.2, 2,240 fights each for The Treasurer and 560 for the others:

| Place | Won on the Ebb | Won on the Flood | Went under, on the Ebb |
| --- | --- | --- | --- |
| The Night Shift | 100 in 100 | 98 in 100 | 0.1 |
| Lend and Sons | 93 in 100 | 66 in 100 | 1.5 |
| The Treasurer | 100 in 100 | 99 in 100 | 0.7 |
| The Stone Guests | 100 in 100 | 100 in 100 | 0.9 |

Josh found The False Light harder than the bots do, so on the Ebb nothing new was made harder than that. On the Flood, The Thing Under the Sheet is. The Low Landing is the old fight: it is won 91 times in 100 at level 3, and gets hard at levels 6 and 10 for somebody who only presses the first button. A bot that plans wins all six at both depths. It leaves somebody behind on The Last Stair about every second time.

## Balance

On 26 December 2026 Josh asked for every trade and people to be tried hard against the rest. `python3 tests/tourney.py` gives each of them the same party, the same places and the same dice, and lets two bots play: one that weighs everything it could do, against foes who hit nearly twice as hard as they should, and one that presses the first button. About 60,000 fights were played before and after the changes. The score is 100 for a win, up to 30 for the life that is left, and 4 less for everybody who went under.

| Trade | Before | After | What changed |
| --- | --- | --- | --- |
| Bonesetter | +0.8 | +2.1 | Crack 5 harm, not 4. 3 more life |
| Harpooner | +4.1 | +1.8 | Throw 6 harm, not 7 |
| Bellringer | +2.4 | +1.4 | Steady 6 life, not 7 |
| Rainmaker | | +0.7 | New |
| Stevedore | | −0.1 | New |
| Tidecaller | −2.6 | −0.2 | Douse 5 harm, not 4 |
| Lampwright | −2.1 | −0.3 | Lamp 6 harm, not 5 |
| Breakwater | +1.0 | −0.6 | Strike 6 harm, not 5. Ram 4, not 3 |
| Pilot | −1.9 | −1.9 | Boathook 5 harm, not 4 |
| Wrecker | −1.6 | −3.0 | Knife 6 harm, not 4, and critical on an 18. From hiding it is still 12. 3 more life |

The numbers are points from the middle of all of them, so somebody can fall behind only because the rest have caught up. At level 10 the best and the worst were 12.6 points apart, and are 7.1 now. The callings are between +3.1 (Butcher) and −3.2 (Cutpurse).

**After the numbers were thrown, and each trade had a thing of its own (27 December 2026).** Every trade was played again, 19,200 fights in the last count and 25,000 on the way to it:

| Trade | 0.7.0 | 0.8.0 | What changed |
| --- | --- | --- | --- |
| Bellringer | +1.4 | +1.9 | Bell 4 in the middle, not 5, and whoever needs it most mends |
| Rainmaker | +0.7 | +1.3 | Spark from 1 to 7, and again when it does the most it can |
| Harpooner | +1.8 | +1.3 | Throw 5 in the middle, not 6, and then pull or rip for 3 more |
| Breakwater | −0.6 | +0.8 | Strike 5, not 6. The shield takes about 2 off every blow |
| Stevedore | −0.1 | −0.7 | Nothing but the ranges |
| Tidecaller | −0.2 | −0.7 | Douse 4, not 5. The tide |
| Bonesetter | +2.1 | −0.9 | Crack 5 as before, and then the arm or the leg, where it was always the arm |
| Wrecker | −3.0 | −1.0 | Critical on a 15 beside a friend |
| Lampwright | −0.3 | −1.1 | Lamp 5, not 6, and they go on burning |
| Pilot | −1.9 | −1.1 | Boathook 6, not 5. Sees the first die |

The best and the worst are 3.0 points apart, where it was 5.1, and the callings are between +2.7 (Weatherglass) and −1.9 (Crane). Foes throw a little higher on average than they used to hit, which makes up for what the attributes give, so the fights are as hard as they were: somebody who only presses the first button wins 87 in 100 on the Flood in the Lab, against 84 before.

The six peoples were never far apart: Drowned +2.3, Coastfolk +0.4, Benthe −0.6, Selk −0.6, Figurehead −0.7, Hermit −0.8. They stay as they are. On 27 December, with the new rules: Drowned +1.4, Figurehead +0.4, Coastfolk +0.2, Benthe −0.5, Hermit −0.5, Selk −1.0.

In the four fights of Stage 4, with foes as strong as they really are, whoever only presses the first button wins between 95 and 100 times in 100 on the Flood, whatever they are. Against foes made stronger the Tidecaller does best there, because one of the four is fought among oil and fire.

## Room

On 26 December the late rules were left out of the game, and the day out was left out of Given Lab 0.6.0, because the notes said that an app has about 1 MB of memory. The notes were wrong. The reader had 1.1 MB in use on the Results page and took 2 MB more without trouble. It is all back in 0.6.1. What does limit the game is in the [build process](build-process.md), under Budgets.

## Still to be tried on the reader

* Whether the list of craft under More is quick enough to use with ten things in it.
* Whether typing a name in the middle of a fight is fun or a chore.
* Whether each boss's rule is understood in the first two rounds, the four new ones most of all.
* Whether anybody misses a square behind a house. Its ring is drawn a little higher than usual.
* Whether it is worth going to the fire before every fight, or only sometimes.
* The five in 0.9.0: whether it is clear what to do without reading the page about it.
* Twelve taps on the bigger board.
* How long a board takes to draw when everybody on it moves at once. On the PC it is up to 535,000 steps, on The Last Stair, against 385,000 for the dearest tap before, and that one took 826 ms on the reader.
