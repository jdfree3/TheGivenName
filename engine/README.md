# Engine

Shared by both apps. `apps/*/prebuild.py` copies these modules into the build, so a fix here reaches both.

| Module | What it does |
|---|---|
| `host.lua` | Redraws, the tap guard, timers, keys, times for the Report page |
| `pics.lua` | Reads pictures and text files from the package. One reader open at most, pictures kept in slots |
| `raster.lua` | One bit pictures made in Lua: rows, frames, round pens, figures, our own letters |
| `ui.lua` | Headings, buttons, notes, body text, tap places. Every band of our letters is one picture |
| `ink.lua` | Drawing on a mask, and the same ink bent onto a head held another way |
| `book.lua` | The scene player, the save, and laying pages out on leaves |
| `maker.lua` | Cutting, drawing and naming a mask |
| `trip.lua` | The rules of a day: water, hours, the tide, who carries what, mending, sleeping, what is added to a die, typed words |
| `land.lua` | The screens of a day: the die, chart, people, gear, stall, camp, journal, and where you were when you put it down |
| `gear.lua` | What a thing in the hand, on the back or on the cord does in a fight |
| `fight.lua` | The rules of a fight. No drawing and no words, so bots can play it. A fight is a plain table that can be saved as it stands |
| `foes.lua` | What each kind of foe means to do, does, and can be told |
| `fate.lua` | The story's own throws: what will do, and what a 20 or a 1 does. The lines are in `fate.txt`, and the game's own, by page, in `sealed/data/fate.txt` |
| `trades.lua` | All ten trades, the twenty callings and the four schools: every working, and what belongs to whom |
| `people.lua` | Puts a fighter together from a trade, a level, a calling, a school, Salt, and what was left behind on the walk home |
| `boss.lua` | Four rules that a fight can have of its own, for whoever has the name for them, and the square of building. Not in the game yet |
| `aloud.lua` | Names said aloud: what was typed, whether slips are forgiven, and what answers. Each app fills in its own names |
| `teach.lua` | The yard where fighting is learned, and the pages behind the heading of a fight. The words of the yard come from the app |
| `words.lua` | What happened, as sentences. The foes' own lines come from a `words.txt` |
| `board.lua` | The board, your turn, and theirs as a numbered plate |
| `look.lua` | The bone look: headings with a tag as wide as its note, sheets, answers, feet, tally marks. `U.set_look('d')`, `'n'` or `nil` for the plain page is called before every draw and sets where words go (`U.l`, `U.r`, `U.w`, `U.y`, `U.low`). `U.sheet(y, top)` gives the band under a page in either look. A fight keeps its own in `S.look`. `L.long` is set when something is too long for its piece, and the tests stop on it |
| `read.lua` | Reading about a skill, a foe or a term in the middle of a fight. The words are in `terms.txt`, and a test holds their numbers against the rules |

`tools/packer.py` packs pictures and letters, `tools/scenes.py` packs and checks the scenes.

## Scene files

The game's live in `sealed/scenes`, and its people, places and goods in `sealed/data`. All of it is packed at build time, so none of its text is in
the open part of the repo.
The Lab's invented day is in `apps/lab/scenes`.

```
.scene 9Z Title of the heading | Note at its right
.plate name of a picture, or none

.page 01 T                     a page; the letter is a cut initial
First paragraph, on one line or several.

?flag A paragraph that is only there when the flag is set. Also ?!flag, ?flag>2, ?one&two
.set flag 1                    on arriving. +1 adds
.item A thing | What it does.  a boxed find
.lesson How something is done. hidden when lessons are off
.name                          the line where the player's name is written. It says under itself how: no lesson is needed
.turn 02 Turn the page         where to go, and what the button says

* What you might say. | 03 | if flag | set other 1
* Something risky. (Grace, fair) | 04 | check grace 12 3 05
```

A check gives the skill, the number to reach, what is added to the die, and the page for failing.

With `trip.lua` a scene can do more:

```
.face pell Mr Pell             a portrait at the left, with the name, on the pages that follow
.page 02 kind=hub              a place: its choices are a numbered list, with Party, Camp and Chart under it
* The barrel | 09 | if !barrel_done | at 388 242          the number is put on the picture as well
* Carry him. | 04 | check brawn haul 15 05 | help tam.rope    attribute, knack, number, page for failing.
                               What is added is worked out on the day. help: people, things, or flags
* Pick it up. | 42 | by fist    only for somebody who can: a trade (you, or one of your people), a people (you), somebody by name, a thing
                               you have, or a flag. `by bess_hat Her hat` gives the words in front of it when they are not the name
                               On the pages after it: {by} {By} {bys} {Bys} {he} {He} {him} {himself} {his} {His}, and [take|takes] for you or them
.since flag | A few words       a small line over the paragraphs that are there because of it, for when they do not show it by themselves. `since.txt` in the data does it for every scene but the flag's own; a `-` there means no line
.set re_hedra +1               what she thinks of you, from minus 5 to 5. The page it leads to says so at its foot. `apart_hedra 1`: she will not fight beside you
.set water +4 hour +1 own_rope 1 note_pell 1 life_tam -4    not flags, but the real thing. `till 17` waits for an hour that has not come yet. See trip.lua
```

Ways on that are not pages: `ON` (whatever is due next, or the place itself), `chart`, `camp`, `ask:who`, `say:where`,
`shop:whose`, `fight:which`. Conditions can use `water>7`, `hour>17`, `late`, `flooded`, `poorly`, `own_rope`, `at_gate`,
`been_wreck`, `with_who`, `heard_name`, `can_fist` (somebody can), `trusts_who` and `cross_who` (3 and minus 3), and `apart_who`. `again` is true when the page was open before since the last walk or sleep, so that a place
need not say the same words each time you come back to it. After a line with a condition there has to be an empty line, or the checker refuses the page. The letter after a page's code only asks for a cut initial: which one it is comes from the first words that are shown. A page may have several `.set` lines, and all of them count. `.covered` says that the conditions on a page's choices leave nobody out.

An app gives `T.D`: places, legs, goods, shops, fights and lessons, as in `apps/lab/app/src/day.lua`. It may also give `first` (who is there at
the start; the rest come with `.set join_who 1`), `make(S)` (builds the people from the save and the level), `cycle` (days come round), `parched`
(life lost for each hour without water; `T.dearth` works out what a walk would cost, and `T.parch` takes it as the page of `D.dry` comes up, never before), `way(S, page)` (the hour a page is about, when that is not the hour the day has got to, and a
number to add to the day), and functions for `road`, `camp` and `night`. A place may have `when` (a condition for being on the chart), its `first` may be a function of the save, for a place that does not wait for you,
and `roof` (no camp there), and its `hub` may be a function of the save, for a place that is no longer what it was. `left(S)` gives the word for `{left}`.
Four fight. When more than that are walking, `T.S.four` says which three come with you, and the screen `fire` in `land.lua` asks before every fight.
`T.D.stays` says what each of them does if they stay, and what they say either way. `heads(S)` says how many drink, when that is not everybody, and `never_drinks` who is never thirsty besides the drowned.
A fight with `small = true` has room for fewer: its own list says who stands in it, and nobody is asked. `guests` are people who are in that fight and in no other. What people know is in
`asks.txt` (who, words, what it sets, text), and the journal is in `journal.txt`. The first line that fits is the answer, so a line with a
condition goes above those without one. The packer splits the list into three files by who is asked.

`turn.lua` holds the screens for whoever joins: keep or change, the trade, the points, the calling at level 3 and the working at level 4. They come as the page is left that set `join_who 1`, before whatever it leads to (`L.hold`), and its button says so (`B.hook.label`). `T.D.grows.wait(n)` puts off somebody who is there from the start until a page has said so.
`trip.lua` keeps what is still to be asked in `T.S.pend`, and what was chosen in `T.S.made`. `L.asks()` puts the next of them on the page after
the one that made it due. An app that wants them gives `T.D.grows` (trades, attributes, base). `T.D.fire()` says from when on every place has a
Fire button, `T.D.knows(k)` answers a condition that no page sets, and `T.D.count(n)` writes a number out. A line `-- also wanted: a b c` in
the data names pictures that only code asks for.

What companions think of you is in `trip.lua`, under regard: `T.regard`, `T.TRUST` (3), `T.apart`, `T.friend` (whoever gets in the way of a blow, once a fight: `S.stood` in `fight.lua`), and `T.thinks`, which puts it into words. `B.page` keeps three answers with `by` at the most, yours first. `python3 tools/choices.py` finds pages where the answers come to the same thing, `show CODE` says why, and `sealed/data/free.txt` names those that may.

A picture that was on the page before gives way to the words when there is not room for both, so a scene shows its plate once and then reads
as text. `B.hook.plate` can swap a plate for one that is still true.

`{name}` and `{mark}` are filled in, and so is `{said}`, the last thing typed at a `say:`. Pages with `kind=` are drawn by code and take their words from `.tag` lines.
A page code is the scene and the page together: `9Z01`. Codes never change once a build has shipped, because
saves and notes point at them.

Words that are to be slanted are written `_so_`, full stop or comma inside: `the _Resolve_`, `_tk._` Each one is measured and drawn as a small picture by itself (`SLANT` in `engine/ui.lua`), so they are for sounds and ships. Titles, buttons and headings have no slant.

A page that does not fit runs on to another leaf by itself, with the same picture or mask on it, and the last paragraph goes with it when next to nothing would be left for that leaf. `python3 tools/scenes.py check` finds ways that lead
nowhere, pages nobody can reach, missing pictures, dashes, straight quotes and exclamation marks. It prints codes only.

## The stage that is being written

Pages in `sealed/next` and tables in `sealed/next/data` are only read when `NEXT=1` stands in front of a command: `NEXT=1 python3 tools/scenes.py check`,
`NEXT=1 python3 tests/shelf_test.py`, and the same for a build. A page there with the code of an old one takes its place. `act.lua` is
handed the tables of the day and the cast and adds to them. `test.txt` says what the tests need to know. A build without it is the game that
Josh has, so nothing unfinished can reach him. When the stage is done, everything moves into `sealed/scenes` and `sealed/data`.

## Fights

A fight may have `stays(S)` (called once, when it begins), `after(S)` (called when it is over, to carry something back to the pages), and
`talked` may be a function of the save. Somebody on the board who is on no side is a kind with `side = 0`, `person` and `there`, which is what is said of them.

`F.hand(S, t)` says what can be done to somebody by hand, from beside them (Take down, Cut, Tie on), and `take` on the kind does it. A kind may
have `struck` (it has been hurt) and `yields` (it sits down and does not die). In `boss.lua`, besides those of the Lab: `B.led` takes whoever is by
themselves for a walk, `B.carry` wants the things that stand about (a kind with `carried`), `B.current` runs along a row and takes whoever is not
tied on (`B.folk`, `B.tie`), `B.distrain` takes things and does no harm (`B.sit` is everybody's answer to it), and a line with four `corner`s
comes down when all of them are cut in one turn. `words = 'words2.txt'` on a fight reads a second file of captions for as long as it lasts (`W.more`).

`soft` may be a table, one number for each level, for a fight that can come early or late; with three of you it is a little less. `mild` is how much of their harm there is, and not of their life. A kind with `den` is that much harder to hit until it `has` come out (`figs` is its picture then). Several can be `held` by one foe: they are free when it goes. `road` in the tables of an app may give two pages for one walk, one after the other.

A place can leave squares out: `shape` is five rows of six, with `#` for floor, and `slab` is the name of its picture (`SHAPES` in `boards.py` in the workshop, and `packer.boards`). A building is a unit called `wall`, one for each square.

A fight is a list of units and some ground, as in `apps/lab/app/src/cast.lua`. A foe is an entry in `foes.lua`: `plan` says
what it means to do, `do_<what>` does it, and `says` holds the lines that can be tried on it. The word over its head comes
from the same `plan`, so it cannot be wrong. Captions go in `words.txt` under `kind.what`, with `.hit` and `.miss` where there
is a roll. `tests/lab_test.py` fails if a caption is missing.

The board is painted again only when somebody moves or the ground changes. Bars, words, rings and numbers are drawn by the
host on top, so a blow costs almost nothing.

`python3 tests/fights.py 200 novice` plays bots straight on the rules: `novice` presses the first button, `plain` thinks one
step ahead, `good` uses everything, `talker` never strikes, `random` is random. Add `low`, `light`, `butts`, `hole`, `rent`, `1`, `2` or `3` to narrow it.

A fight can also have `out` (the foot of a stair, where a hero can leave by a whole turn), `rise` (the next column to go under water, one a round), `more`
(who comes in later: round, kind, column, row) and `called` (names already used since the last sleep). A kind with `wrapped` cannot be hurt until
`truth` is said aloud, and then `named` is run. A kind with `boss` is refused by the Passing bell. `apps/lab/app/src/late.lua` has one of each, and
`apps/lab/terms.txt` explains them: an app's own terms are added to the shared ones.

`python3 tests/tourney.py trades 64` plays every trade and calling against one another, the same party, places and dice for each, by a bot that thinks (`able`, against foes 1.9 times as strong) and one that presses the first button. `peoples` does the same for the six peoples, and `game` in the game's own fights. A trade more than 4 points off the middle wants mending. Ten minutes each, and one at a time.

`python3 tests/halls.py 30 novice` plays bots through the Lab's drill hall, every trade and calling at four levels. Add trades, places (`sheet`, `under`, `stair`)
or `depth3` to narrow it. The verb in `[have|has]` goes with whoever was named last before it.

## Tests

`python3 tests/given_test.py`, `python3 tests/lab_test.py` and `python3 tests/day_test.py` run on `tests/pc.py`, a pretend reader with the
device's font sizes, one reader at a time, at most eight pictures, and a panel that can be slow and lose redraws.
Text that leaves the paper, lies on other text or lies under a picture stops the test.
`python3 tests/aloud.py OUT people trade seed` plays one telling and writes down everything the paper shows, for a cold reader. `6 home` after it makes six parts of it, and goes by way of the first town. It is all plot: write it
outside the repository.
`python3 tests/shelf_test.py` does the same for the game from the first morning on, and plays whole tellings. `python3 tests/shelf_fights.py 200` plays
bots through its fights with whoever would be there by then. Both print codes and numbers only.
`python3 tests/previews.py` makes the preview pictures from safe screens only.

## Building

```
git clone https://github.com/jdfree3/XteinkStuff ../xteinkstuff
python3 ../xteinkstuff/tools/build_app.py apps/lab
python3 ../xteinkstuff/tools/build_app.py apps/given
```
