# What is in here

* `01.md` the story: what happened, acts, quests, endings, and what each community hides
* `02.md` the companions and their quests
* `03.md` the script: house style, the opening, samples, one ending
* `04.md` the first build plan, with plot in it. `docs/build-process.md` replaces its milestones. Its table of lessons from earlier apps, scene file format and content counts still stand
* `scenes/` the pages of the game as they are played, one file a scene, named by scene code. The format is in `engine/README.md`
* `05.md` the plan for Stage 4, scene by scene, and what hurts on a second reading
* `data/` what the game is made of besides its pages: `1.lua` who goes and the fights, `2.lua` places, goods, roads, camp, lessons and what the recap says, `3.lua` the yard, `asks.txt` what people know, `journal.txt`, `pics.txt` which picture is which, `test.txt` what the open tests must not say themselves
* `06.md` the plan for Stage 5, scene by scene, and what the Lab has to try first. No pages
* `07.md` the plan for choices that matter (28 December 2026): what a choice has to do, the two roads of the first half, and the names that were made up for it
* `terms.txt` words that must not appear outside this folder, read by `tools/check_seal.py`
* `decisions.md` plot decisions made without Josh, with reasons
* pictures used by these files are in `workshop/images` once the archive is open
* `workshop.zip` sources for the art and the mockups. `python3 tools/workshop.py open` unpacks it to `workshop/`, which git ignores, and `pack` puts it back

## Workshop

* `art/` C ray marcher (`eng.h`) that prints true one bit wood engravings. `cast.c` masks, `plates.c` places, `spr.c` board figures, `title.c`, `board.py` and `yard.py` battle boards, `map.py`, `initials.py`, `sheet.py` for contact sheets. Build with `gcc -O3 -march=native -ffast-math -fopenmp cast.c -o cast -lm`, run as `K=0 ./cast out.pgm 3`
* `art/boards.py` draws boards of other shapes and the squares of building, and `art/bigger.py` the board of eight by six. Figures 43 to 48 are the Lab’s
* `art/iso.py` draws the fighting board, the ground on it, and every figure turned both ways
* `art/lab.c`, `art/things.c` and `art/labart.py` draw the Practice Shore for Given Lab. Nothing in them is plot
* `art/shelf.c`, `art/folk.h` and `art/shelf.py` draw the plates of Stage 4. Its four new masks are K 19 to 22 in `cast.c`
* `art/half.c` and `art/half.py` draw the two places added to the first half, and how they look afterward
* `art/five.c` and `art/five.py` draw the plates of Stage 5, named by scene code. `art/places.h` holds what stands in more than one plate. Its masks are K 27 to 43 in `cast.c`, and its board figures 30 to 42, 5b and 7b in `spr.c`. The list of who is who is at the foot of `06.md`
* `canvas/` `mk.py` and `ink.py` write every mockup into `canvas/project`. `prev.py NAME` draws one, `play.py` runs one with real clicks
* `img/` finished pictures. `out/d/*.json` are the maps that bend a drawing onto a tilted mask (`GRID=file ./cast x`)
* `canvas/ids.txt` picture names and their ids on the live canvas

Name every new file in this folder with a number or a scene code. GitHub lists changed file names on every commit page, and Josh reads those.
