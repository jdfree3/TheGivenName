# Build process

> Safe to read before playing.

You are the only person who tests this on a real X4 Pro, and you are also the audience. So the work is split: you test everything about how it plays, and the plot is tested without you.

## Two apps

| App | What it is for | What is in it |
| --- | --- | --- |
| **Given Lab** | Speed, rules, fights, water, camp | A stand in place called the Practice Shore, with people and quests that are not in the game |
| **A Name Given** | The real thing | Only parts that are finished and ready for you to play for the first time |

They install side by side and keep separate saves. Anything can be broken, photographed and talked about in the Lab, because none of it is the story. Every new rule is tried there first.

## Stages

The version number of a build matches its stage, so 0.3.8 is the ninth build of Stage 3. The Lab goes from 0.3.9 to 0.6.0, because Stages 4 and 5 belong to the game.

| Stage | App | What gets built | What you do | It passes when |
| --- | --- | --- | --- | --- |
| 0 Probe | Lab | One picture, one page turn, one battle board, the keyboard, the tap guard, drawing with a finger. Times shown on screen | Tap through it once and send a photo of the results page. About 10 minutes | Page turns and taps feel quick, or we know what to change |
| 1 First pages | Game | Title, the opening, cutting and drawing your mask. 2,500 words you have already seen | Read it, draw a few masks | You want the next page |
| 2 Fights | Lab | The yard, then two invented fights with four heroes and six foes | Win one, lose one, talk your way out of one | A fight is fun and takes 5 to 7 minutes |
| 3 Practice Shore | Lab | A whole day: chart, walking, water, talk, checks, gear, shop, camp, saving | Play about 45 minutes, in two sittings | You can stop and come back without being lost |
| 4 First ninety minutes | Game | The true start: Tolcarrow and the first places, three companions. 16,000 words | Play it once, as you would at home | **The gate.** You would show it to somebody |
| 5 Act One | Game | The rest of the act, levels 1 to 4. 45,000 words | Play it once, carrying your save on from Stage 4 | You carry on without being asked |
| 6 Late rules | Lab | Every rule the later acts need, tried on the Practice Shore | Two or three short sessions | Nothing about the rules is new to test later |
| 7 Act Two | Game | 85,000 words | Play it once | Same as Stage 5 |
| 8 Acts Three and Four | Game | 50,000 words and eight endings | Finish the game | You reach an ending. Do not tell me which one you wanted |
| 9 The whole book | Game | Balance, the deepest setting, the lock screen, the second telling. 10,000 words, for 210,000 in all | Your second playthrough, start to finish | Version 1.0 |

**Where things stand (27 December 2026):** Stages 0, 1, 2 and 3 have passed on the reader. What it told us is in [device results](device-results.md). Both fights were fun and the right length, at 7 min 24 s and 6 min 46 s, so the numbers stay as they are. The day out took him 21 minutes in 5 sittings, and he could come back to it each time. Given Lab 0.3.8 answered what he found on the way, and 0.3.9 has only new pictures. Josh has seen the bone look on the reader and likes it. Stage 4 is built: A Name Given 0.6.2 has 14 scenes, days, fights and ten trades, all of it on bone. He began on 26 December, and says that he is really enjoying it so far. At his request all of its text was read through for clarity before he began. While he plays, Stage 6 has been built ahead of its turn, because it needs nothing from the story: Given Lab 0.6.0 has a drill hall with the late rules in it, and 0.6.1 is filled up to the size of the finished game, to see whether the reader minds. 0.6.2 has the last five rules that Stage 5 needs, and buildings and boards of other shapes, which Josh asked for. 0.6.3 and 0.4.5 can show the foes' turn one by one, which he also asked for. 0.6.4 and 0.4.6 have the portrait of whoever is to act beside the board and never cut off what is said, and 0.6.4 is again as big as the finished game, with the test that closed 0.6.1 mended. That test found the reader's ceiling for memory, near 5 MB, and 0.6.5 and 0.4.7 stay well under it. 0.6.6 and 0.4.8 fetch what a fight needs while the page before it is read. 0.7.0 and 0.5.0 have what he asked for that evening: every trade and people played against the rest and balanced, two new trades, all ten in the game, and a 20 and a 1 that count for something. 0.8.0 and 0.6.0 have what he asked for the next morning: harm, life and Guard that are thrown and lean on the attributes, a hit that asks a Harpooner what to do next, and one thing for each trade that no other trade can do. The game keeps three tellings now, so that he can try another trade without ending his own. Boards with more squares are in the parking lot of the [design](design.md). On 27 December he asked for the next stage, and that evening for the whole of it. Stage 5, the rest of Act One, is in 0.7.0: 25 scenes and about 65,000 words with what was there before. Whoever joins can be kept or changed, which he asked for the same day. Given Lab 0.9.0 has the rules of its fights, under other names. The table of [milestones](design.md#milestones) is in the design.

The sealed folder opens after your first or second playthrough, whenever you say.

## How the plot gets tested without you

1. **A checker** walks every path in every scene file. It finds dead ends, missing pages, broken conditions, text that runs too long and facts that contradict each other.
2. **Bots** play whole games, thousands of them, at every depth and with every people and trade. They report endings nobody can reach, fights nobody can win and water that runs out.
3. **Cold readers.** A fresh Claude session gets only the pages, in the order a player would see them, with no plan and no notes. It answers fixed questions: what do you think is going on, who do you trust, where did you stop caring. The answers are compared with what the plan wanted at that point.
4. **Screens** are drawn on the PC and looked at, all of them. You are sent only the ones you have already played.

A cold reader is a weaker judge than a person. If somebody you trust would like to know the plot before you do, one human reader per act would be worth more than all of the above.

## How a stage is kept apart while it is written

The game that Josh has must stay buildable at any time, with its saves, in case something in it needs mending. So the stage that is being written lives in `sealed/next`, and only a build made with `NEXT=1` has it. No package is ever made that way until the stage can be played from end to end.

## What you get with each build

* The package, named like `A Name Given 0.14.0.xtapp`, and a preview picture of safe screens only.
* What to try, and how long it should take.
* What changed, in words that give nothing away: "31 scenes added, 4 rewritten after the cold read."
* What was only tested on the PC.

## How to report a problem without describing it

* **Every page has a code** at the bottom while the game is being built, such as `4C17`. Send the code and what bothered you: "4C17 is confusing", "4C17 made me laugh", "stuck after 4C17".
* **The Report page** in the menu shows the version, the page code, your last choices, page turn times and memory in one screen. Send a photo of it. It is numbers only, so it cannot spoil anything for you either.
* **The save file** is on the card in `XTApps/givenname/files`. Send that if something breaks, and the same moment can be rebuilt on the PC.

After each act, six questions:

1. Where did you put it down, and why there?
2. Which page codes did you have to read twice?
3. Who would you sit next to at camp?
4. Which fight went on too long?
5. Did anything feel unfair?
6. What do you think happens next?

The last one matters most. The answer to it will always be "noted", whether you are right or wrong.

If you are stuck, ask for a **nudge**, a **hint** or the **answer**. You get only the one you ask for.

## Rules for keeping the seal

* Chat, commit messages, file names, previews and release notes give nothing away. Scenes are called by their codes.
* Sealed text is never quoted in chat, even to show that a bug is fixed.
* `tools/check_seal.py` looks for sealed names and phrases in everything outside the folder, and it runs before every commit.
* When a decision about the plot is needed, it is made and written down in the sealed folder with the reasons, so that you can argue with it later.
* You are asked only about things a player could be asked about: tone, limits, difficulty, length and feel.

## Each stage, step by step

1. Write or build the part.
2. Run the checker and the bots, and look at every screen.
3. Cold read, for anything with story in it. Rewrite what fails and read again.
4. Measure tap cost and memory against the budgets.
5. Package it, run `python3 tests/after_build.py`, go down the list in [checks](checks.md) by eye, check the seal and commit.
6. You play. Codes, photos and the six questions come back.
7. Fix, and send the next build. A stage usually takes a few builds.

## Budgets

| Item | Plan | Limit |
| --- | --- | --- |
| Code | 314 KB at Stage 4 with all ten trades, 332 KB in the Lab, about 460 KB when finished | 512 KB in one package. `tools/shrink.py` makes the names in it short, which saves a fifth |
| Story text | 210,000 words, about 1.4 MB in 12 files | A scene is read in parts of 30 KB at most, straight from the byte it begins at |
| Pictures | About 8 MB in 70 files | One plate and two masks open at once |
| Files of data | About 90 | 128 in one package |
| Package | About 10 MB | 10.3 MB installs. 34 MB was refused by the installer |
| Memory | 3.8 MB at most in a fight on the PC, at the size of the finished game and with all its code (0.6.6). The reader counts about a fifth less | 5.2 MB |
| A tap inside a screen | Under 150,000 Lua steps | Our own rule |
| Draw commands | Under 400 a frame | About 1,024 |
| Save | Under 8 KB | 128 MB in total |

## Risks

| Risk | What we do about it |
| --- | --- |
| The finished game is too big for something | Given Lab 0.6.1 is as big as the finished game will be, and times itself |
| Page turns are slow enough to spoil the reading | Stage 0 measures it before anything else is built |
| Drawing lags behind the finger | Stage 0 tests it. If the ink trails too far, only finished strokes are drawn |
| The writing sags in the middle | The Stage 4 gate, cold readers for every act, and cutting places before cutting quality |
| A fix to an early act spoils a later one for you | You are told only that your save carries on, or that it does not |
| You guess the plot | You may well. It is built to be worth playing anyway |
