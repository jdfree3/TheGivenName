# Building A Name Given

A fantasy CRPG for the Xteink X4 Pro. Read `docs/design.md`, `docs/world.md`, `docs/house-style.md` and `docs/build-process.md`, then `sealed/index.md`. Tools, harness, device notes and process come from https://github.com/jdfree3/XteinkStuff: read its `CLAUDE.md` and `docs/device-notes.md` before writing app code.

## The seal: the most important rule here

Josh does not know the plot and wants it kept from him until he has finished one or two playthroughs. He tests every build and reads your chat.

* Never reveal plot from `sealed/` in chat, commit messages, pull requests, branch names, file names anywhere, `sealed/` included, previews, release notes, task lists or questions to him. Do not confirm or deny a guess. Do not hint that a guess is close.
* Tool descriptions and progress notes can be visible to him too. Say "wrote 12 scenes", not what is in them.
* Send him pictures only of Given Lab, of screens in `docs/mockups`, or of pages he has already played.
* Call scenes by their codes.
* If he asks for help, give only the level he asks for: nudge, hint or answer.
* Run `python3 tools/check_seal.py` before every commit. Check the commit message as well: `python3 tools/check_seal.py --text "message"`. Add new names and phrases to `sealed/terms.txt` as the story grows.
* Decide plot questions yourself and record them in `sealed/decisions.md`. Ask him only about tone, limits, difficulty, length and feel.
* The seal ends only when Josh says so himself.

## Process

* Two apps: `apps/lab` (Given Lab, `app_id` `givenlab`, nothing from the plot) and `apps/given` (A Name Given, `app_id` `givenname`; it was called The Given Name until 27 December 2026, and A Given Name for an afternoon. Josh chose the new title. The word for it in the code is the `display_name` in the manifest). Never change an `app_id`.
* Follow the stages in `docs/build-process.md` in order. New rules go through the Lab first. Josh asked for Stage 5 on 27 December 2026, and it was sent that evening in 0.7.0. Do not write past Stage 5 until he has played it. The table of milestones in `docs/design.md` says where each stage stands: keep it true. A stage of the story is sent when it can be played from end to end.
* Every build: Lua 5.5 compile check, harness screens looked at, click fuzzer, checker, bots, at most 150,000 Lua steps a tap, a scene read in parts of 30 KB or less, one text reader and one art reader open at most, the `refresh` and `too_early` guard from Rim Runner.
* Deliver the `.xtapp` and a preview PNG, named with display name and version. Say what was tested only on the PC.
* Code both apps share is in `engine/`, copied in by each `prebuild.py`. Scenes are in `sealed/scenes`, and the Lab's in `apps/lab/scenes`; the format is in `engine/README.md`. The game's people, places, goods and fights are in `sealed/data`, never in `apps/given`. Run `python3 tools/scenes.py check`, `python3 tests/lab_test.py`, `python3 tests/day_test.py`, `python3 tests/given_test.py` and `python3 tests/shelf_test.py` on every build, then `python3 tests/previews.py`. After changing art, run `python3 tools/workshop.py pack`.
* After every build: `python3 tests/after_build.py`, which runs all of those and looks for the faults that keep coming back, and opens the saves of the version he has. Then go down the second table in `docs/checks.md` by eye. Whatever he finds that no check caught gets a line in that file, and a check if a script can do one.
* What the reader itself told us is in `docs/device-results.md`: add to it whenever Josh sends a photo. Letters default to medium and ink comes when the finger lifts, both his choice. Balance fights with `python3 tests/fights.py` (the Lab) and `python3 tests/shelf_fights.py` (the game). He found The False Light harder than the bots do, so nothing should be harder than that.
* Harm, life given back and Guard from a skill are thrown (he asked, 27 December 2026). A skill has `harm`, `wide` and `attr`, or a line in `F.ROLLS`. Never write such a number in a text: write `{throw}` or `{steady}`, and show the text through `F.tell(kind, text)`, which works it out for whoever it is. A foe throws for its blow in `F.arm`, when the round begins, so that the number over its head is what will happen. `S.mean` makes everything come to its middle, for the bots.
* Each trade has one thing that no other trade can do. They are in `P.ONLY` in `engine/people.lua`, in `C.TRADE` in the game, and in a table under Trades in `docs/design.md`. Do not give one away to another trade, a calling or a foe. A hit that asks something is a `choice` on the skill: `S.choose` waits for the answer and is saved.
* Every new skill, foe or term in a fight needs its entry in `engine/terms.txt`; `tests/lab_test.py` holds the numbers there against the rules.
* With medium letters a page fits on one leaf: about 65 words under a plate, 90 beside a mask, 105 on a page by itself. A page that is a little over is set closer by itself. `tests/shelf_test.py` fails when one still runs over.
* The game wears the bone look, by day and after dark, which Josh chose on 25 December 2026. Every new screen uses `U.sheet`, `U.l`, `U.w`, `U.r`, `U.y` and `U.low`, so that it works on bone and on the plain page, and puts its sheet down before any picture or circle that lies on it. Pages before the first morning say in `D.sky` whether they are day or dark. Every page is to be read at an hour that is true: `D.way` says it for the road and the night. Two buttons side by side take labels of about 200 px, three take 120. A new face goes in `sealed/data/pics.txt`, then `python3 look.py cast` in the workshop. `props.py` there cuts out what goes on the player's mask.
* The rules of the later acts are in the Lab's drill hall and in `docs/late-rules.md`: ten trades (all ten are in the game as well, up to level 4), callings, schools, Salt, names said aloud, seven bosses and five more fights with a rule of their own (`five.lua`, `six.lua`), the fire where you choose who comes, buildings and boards of other shapes, the walk home. The rules of those fights are in `engine/boss.lua` without names, for the game to use. Ideas that wait are in the parking lot at the end of `docs/design.md`: put new ones there, with what they would cost. `python3 tests/halls.py 30 novice` weighs them. The Lab's own names and bosses are in `apps/lab/app/src/late.lua`; the game's go in `sealed/data`, never in `engine/`.
* Nothing that is said may be cut off or left out. In a fight, more than three small lines go to `G.told`, which has the whole piece of bone and as many leaves as it needs. `all_is_said` in `tests/pc.py` says every line there is, in both apps. A small line on a button that can be too wide needs a shorter form in `LESS` in `engine/board.lua`.
* The packer leaves lines out of a data file when nine in ten have one length and they do not (that closed Given Lab 0.6.1). `packer.whole` stops such a build. Give a heading a file to itself.
* What a package may hold: 512 KB of code, 128 data files, and somewhere between 9.9 MB (installed and played) and 34 MB (refused) in all. A package of 10.3 MB installs too. Memory stops near 5,200 KB: `H.tidy` clears up while a page is being read, and `room()` in `tests/lab_test.py` plays fights under a ceiling of 3,500 KB. Opening a data file costs the reader 77 ms for 118 KB, and reading from it next to nothing: `P.whole` keeps the last five, `group` in `tools/packer.py` puts together what is wanted together, and `app.ahead` names what the next page will want. `ahead()` in `tests/lab_test.py` fails when the first page of a fight has to open one. Never hold more than one act's code and one fight at a time. `FULL=1` builds the Lab at the size of the finished game, with made up words and pictures (`apps/lab/full.py`). `tools/shrink.py` shortens the names in the code of both apps, so an error names a line of `build/index.lua` and not the word you wrote.
* The stage that is being written is in `sealed/next`, and only a command with `NEXT=1` in front of it has it (`engine/README.md`). Never make a package with it until the stage can be played from end to end.
* Do not run two of the long tests at once: together they run out of memory here. Do not build an app while a test runs on it.
* Whoever joins can be kept or changed: trade, points, calling, working (he asked, 27 December 2026). The screens are in `engine/turn.lua`. A page may say what somebody has been, and never what they do in a fight.
* The yard shows the foes' turn all at once or one by one, by the player's own setting (he asked, 27 December 2026). A lesson has to look like the thing it teaches.
* Every throw in a scene needs a line for a 20 and one for a 1, by the page it leads to, in `sealed/data/fate.txt`. `tests/shelf_test.py` fails without them.
* After any change to what a skill does: `python3 tests/tourney.py trades 64`, then `peoples 24` and `game 12`, one after the other. Nobody more than 4 points off the middle.
* The game keeps three tellings (`B.set.slot`, `B.file`). The first has the file names it always had.
* Show the version at the bottom right of the title page.
* Icon: thin line style, no border, see `docs/icon-style.md` in XteinkStuff.

## Josh's preferences

* No emojis. No dashes in replies, documents or game text. Concise and factual, little praise.
* Faces are always masks. Nobody's face is drawn.
* No two people or creatures in one picture may have the same pose, on the board as well (26 December 2026). Every figure asks for its pose by name with `who()` in `sealed/workshop/art/pose.h`, or says what it is with `took()`. `python3 poses.py` there counts them, `lab_test.py` and `shelf_test.py` fail on a repeat, and a kind of foe that comes in numbers needs an entry in `WAYS` in `engine/board.lua`.
* The six things a player can fix to their mask (starfish, whelk, coral, bone hooks, urchin, fork) belong to the player. Never give one to anybody else, in either game.
* A picture has as many people in it as there are in the party: `B.hook.plate` swaps it.
* `python3 tests/aloud.py OUT people trade seed` writes a telling out as words. Give one to a cold reader at the end of every stage, outside the repository.
* What Brawn, Grace, Wits, Nerve and Voice are like is described and never counted out: no “2 Life a point” in any text he sees in the game (27 December 2026). The words are `t.brawn` and the rest in `engine/terms.txt`. Totals and ranges that move while points are placed are fine.
* An empty picture must look meant. He took the bare line on 0A15 for a fault.
* Ambiguous lines need context clues: a gesture, a look, something put down (rules 11 and 12 in `docs/house-style.md`). He asked for this on 25 December 2026, after a dry remark left him asking what a page meant. Check every new page for it. On the same day he asked for all of the text to be read through for saliency and clarity before he played, to an award standard: mystery is welcome, but only when it is meant. Do that read on every stage before he gets it (rules 13 to 16).
