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

`tools/packer.py` packs pictures and letters, `tools/scenes.py` packs and checks the scenes.

## Scene files

They live in `sealed/scenes` and are packed at build time, so no page text is in the open part of the repo.

```
.scene 9Z Title of the heading | Note at its right
.plate name of a picture, or blank, or none

.page 01 T                     a page; the letter is a cut initial
First paragraph, on one line or several.

?flag A paragraph that is only there when the flag is set. Also ?!flag, ?flag>2, ?one&two
.set flag 1                    on arriving. +1 adds
.item A thing | What it does.  a boxed find
.lesson How something is done. hidden when lessons are off
.name                          the line where the player's name is written
.turn 02 Turn the page         where to go, and what the button says

* What you might say. | 03 | if flag | set other 1
* Something risky. (Grace, fair) | 04 | check grace 12 3 05
```

A check gives the skill, the number to reach, what is added to the die, and the page for failing.
`{name}` and `{mark}` are filled in. Pages with `kind=` are drawn by code and take their words from `.tag` lines.
A page code is the scene and the page together: `9Z01`. Codes never change once a build has shipped, because
saves and notes point at them.

A page that does not fit runs on to another leaf by itself. `python3 tools/scenes.py check` finds ways that lead
nowhere, pages nobody can reach, missing pictures, dashes, straight quotes and exclamation marks. It prints codes only.

## Tests

`python3 tests/given_test.py` and `python3 tests/lab_test.py` run on `tests/pc.py`, a pretend reader with the
device's font sizes, one reader at a time, at most eight pictures, and a panel that can be slow and lose redraws.
Text that leaves the paper, lies on other text or lies under a picture stops the test.
`python3 tests/previews.py` makes the preview pictures from safe screens only.

## Building

```
git clone https://github.com/jdfree3/XteinkStuff ../xteinkstuff
python3 ../xteinkstuff/tools/build_app.py apps/lab
python3 ../xteinkstuff/tools/build_app.py apps/given
```
