# The late rules, tried in the Lab

> Safe to read before playing. The people, places and names here are invented for Given Lab. None of them is in the game.

The first ninety minutes need four trades, two levels and four kinds of foe. The rest of the game needs eight trades, ten levels, four schools of craft, Salt, spoken names, bosses and two harder depths. All of those rules go through the Lab first, so that they are known to work before a page is written for them. The code is in `engine/`, shared by both apps, and the game does not show any of it until its time.

## Trades

Each trade has a first blow, two workings of its own, and a breaker for a full Swell. The first four are in the game.

| Trade | Leans on | First blow | Workings | Breaker |
| --- | --- | --- | --- | --- |
| Breakwater | Brawn, Nerve | Strike | Stand, Ram | No |
| Harpooner | Brawn, Grace | Throw | Haul, Pin | All the line |
| Lampwright | Wits, Grace | Lamp | Set light, Night light | Broad day |
| Bellringer | Voice, Nerve | Bell | Toll, Steady | The long peal |
| Wrecker | Grace, Wits | Knife: 4 harm beside, and three times that from hiding | Hide: foes cannot choose you until you strike or speak. Lie: once each foe, a foe goes for its own side next turn | Lights out: all of you are hidden, and no foe finds anybody |
| Tidecaller | Wits, Nerve | Douse: 4 harm from 3 squares, and it leaves brine | Flood: brine on five squares. Borrow: 8 life to a friend, and somebody else pays 4 of it | High water: brine everywhere for two rounds, and every foe is swept back |
| Bonesetter | Brawn, Wits | Crack: 4 harm, and the foe hits less hard | Set: a friend beside you is whole again, and limps. Ox: a friend’s blows do 3 more until your next turn | All the bones: 10 harm, no roll, and nothing they have works any more |
| Pilot | Wits, Voice | Boathook: 4 harm from 2 squares, and the next friend to try finds it easier | Order: give a friend one of your actions. Belay: spoil what a foe means to do | All hands: one more action each, and easier throws |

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

Josh found The False Light harder than the bots do, so on the Ebb nothing new was made harder than that. On the Flood, The Thing Under the Sheet is. The Low Landing is the old fight: it is won 91 times in 100 at level 3, and gets hard at levels 6 and 10 for somebody who only presses the first button. A bot that plans wins all six at both depths. It leaves somebody behind on The Last Stair about every second time.

## Room

Everything an app is made of is held in the reader's memory at once, code and all, and there is about 1 MB of it. The late rules are a fifth more code. Measured on the PC as a 32 bit chip holds it:

| Build | Code held | The most in use in a fight, 64 bit |
| --- | --- | --- |
| Given Lab 0.3.9, which Josh played | 572 KB | 1,083 KB |
| The Given Name 0.4.4, which he is playing | 639 KB | 1,195 KB |
| Given Lab with the day and the drill hall both in it | 731 KB | 1,444 KB |
| Given Lab 0.6.0 as it is installed, without the day | 567 KB | 1,182 KB |

So the day out is left out of 0.6.0, and the late rules are left out of the game until they are needed. The whole game will not fit this way: Act Two needs all eight trades and the days as well. The way round it is to load code a piece at a time, or to strip what is only there for error messages, which is a fifth of it. Whether the reader allows either is not known, so 0.6.0 asks: the Results page has a line that begins with Code, and a button, Room, that finds out how much is left.

## Still to be tried on the reader

* What the Code line on the Results page says, and the number that comes up after Room is pressed.

* Whether the list of craft under More is quick enough to use with ten things in it.
* Whether typing a name in the middle of a fight is fun or a chore.
* Whether each boss's rule is understood in the first two rounds.
* How long a board takes to draw when everybody on it moves at once. On the PC it is up to 480,000 steps, against 385,000 for the dearest tap before, and that one took 826 ms on the reader.
