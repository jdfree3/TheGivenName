# Faults we keep finding, and how each build is checked for them

> Safe to read before playing.

Written on 27 December 2026, because the same kinds of fault came back. Every one of these has happened at least once. After a build:

```
python3 tests/after_build.py            both apps: every check below that a script can do, one after the other
python3 tests/after_build.py given      one app only
python3 tests/after_build.py quick      the short checks, without the long tests
```

Then go down the last table by eye. When Josh finds something that no check caught, it gets a line here, and a check if a script can do one.

## What a script looks for

| Fault | When it happened | What finds it now |
| --- | --- | --- |
| Words left out of a page, because a line with a condition took the plain line under it with it | HO01 and HO33, 0.4.0 to 0.5.0 | `tools/scenes.py check` wants an empty line after a condition |
| A cut letter that does not belong to the words beside it | HO01, 0A01, FS10 | The letter comes from the words that are shown. `shelf_test.py` compares the two on every page, with eight sets of flags |
| A way that leads nowhere, a page nobody can reach, a choice that is never open | While writing | `tools/scenes.py check` |
| A straight quote, a dash, an exclamation mark | While writing | The same |
| “You has it”: the verb of somebody else | Lab 0.3.5 | Every page a test looks at is read for it |
| Text cut off at the end of a panel | Lab 0.6.1 | `all_is_said` says every line there is, with the longest names |
| A word too wide for its button, or over the edge of the bone | 0.4.1, Lab 0.6.1 | Every shot measures it. A shorter form goes in `LESS` in `engine/board.lua` |
| Words on the dark, on other words, or under a picture | 0.4.1 | Every shot |
| A page that runs on to a third leaf, has next to nothing on its last one, or loses its picture on the way | 0.4.3, and the picture on 28 December 2026 | `shelf_test.py`, at both sizes of letter |
| A place whose answers go over to a second leaf, and lie on each other | AN03, in 0.10.0: only with a Tidecaller and a Rainmaker there together, found while the pictures were being kept | `crowd` in `shelf_test.py`, which now holds a place to one leaf |
| The line under a thrown die runs off the bone. On Slack Water a page about a 1 also says that the throw may be tried again, and four lines are all there is room for | 0.6.0, found by a bot before he met it | `falls` in `shelf_test.py` throws a 20 and a 1 at every page at both depths |
| A list that has no entry for something the player has heard, been given or written down | While writing Stage 5: the page of names stopped | `every_screen` in `shelf_test.py` opens every list with everything in it |
| Two places with no distance between them on the chart. It says one hour | While writing Stage 5 | `explained` in `shelf_test.py` wants a distance for every two places |
| Somebody or something on a board with no entry to read, or a hand that can do something nobody explains. Holding a finger on it closed the app | The same, twice | The same, and it holds a finger on everybody on every board |
| Somebody who has answers and can never be asked | The same: three answers of one person | `asking` in `shelf_test.py` asks everybody in the list, at the page where they are |
| An answer that belongs to what has just happened, hidden under an older one for the same word | The same | The same. Lines with a condition go first |
| More things of one kind than there is room for on the screen, once seven people carry some | The same | `every_screen`, with everybody walking and everything in the bag |
| The road brings a page that only makes sense after another one. The code of the second page was in the list where the first should have been | R203, the first thing that everybody met on the road in Act One, 0.7.0 to 0.8.1. Found by two readers of 0.9.0 | `begins` in `shelf_test.py` |
| A condition on the journal, `note_x`, that is never true | HA14, 0.7.0 to 0.8.1: somebody found out the same thing twice | `trip.lua` answers it now |
| Answers that go over to the second leaf by themselves, under an empty piece of bone | RS20, while writing 0.9.0, before it was sent | `every_page`, and `B.layout` takes the last paragraph along |
| Harm that is taken in one place and explained in another, or not at all | Thirst, until 0.9.0: the life was gone before the road had said anything, and the chart only said “You would not be at your best”. Josh asked on 28 December 2026 | `thirsty` in `shelf_test.py` |
| A lesson that shows something one way when the player has it set to the other | The yard, their turn all at once. Josh asked on 27 December 2026 | `theirs` in `tests/pc.py` plays that page both ways, in both apps |
| Two people in the same pose | 0.4.2 | `poses` in both tests, and `poses.py` in the workshop |
| The board says one thing and the rules do another: who is moved, where to, who is hurt, how hard | Lab 0.3.6 | `moved` and `asks` in `lab_test.py` hold what is shown against what happens |
| A number in a text that the rules no longer agree with | When harm began to be thrown | Texts name the skill and not the number, and `terms` works out every one of them |
| Two functions with the same name in one file. The second quietly takes the place of the first | Lab 0.8.0, before it was sent: nothing could be aimed at any more | `after_build.py` |
| One class far better or worse than the rest | 0.5.0 | `tourney.py`, after any change to what a skill does |
| A “she” or a “he” in what is said, and nobody on the page for it to be | RB42, 31 December 2026 | `python3 tools/whom.py`, in `after_build.py`. Read what it lists with `show`, mend it, then `seen` |
| A picture that says something else than the words: a mask on somebody who has none | 1C41, 30 December 2026 | `bareheaded` in `shelf_test.py` for Jory. For anybody else by eye: search the scenes for “mask”, and look at the `.face` of that page |
| Something in a figure's hand that the ring on the next square wipes out | 0.13.0, before it was sent | By eye. On clear ground beside the player a ring is a line with nothing in it: `ring` in `engine/board.lua` |
| A tap that costs too much, so that the page comes late | Lab 0.7.0, before it was sent | Every test counts steps. 150,000 for a tap inside a screen |
| A second tap that lands on a screen he has not seen yet | From Rim Runner | A slow panel that loses redraws, in every test |
| Lines dropped from a data file by the packer, and a crash much later | Lab 0.6.1 | `packer.whole` stops the build |
| Memory runs out in the middle of a fight, and a picture is missing | Lab 0.6.4 | `room` plays fights under a lower ceiling than the reader has |
| The first page of a fight opens a dozen files | Lab 0.6.5 | `ahead` |
| Too much code, too many files, a package too large | Lab 0.6.1 | `after_build.py` |
| A choice that changes nothing: its answers lead to the same words, and nothing is different afterward | He found the game railroaded, 28 December 2026. Eighty pages of 167 had one | `tools/choices.py`, in `after_build.py`, and `choosing` in `shelf_test.py` |
| More answers than there is room for, once trades, people and things open some of their own | HO07 and SK04, while writing 0.10.0, found by bots | `crowd` in `shelf_test.py` draws every such page with everybody who could be there, and a page has three of those answers at most |
| A picture that takes the place of another and is not in the package | CT30, while writing 0.10.0: an empty frame | The prebuild takes every name from `B.hook.plate`, and every page in `shelf_test.py` fails when a picture is missing |
| Somebody who does not come along, and is counted, chosen or spoken to all the same | The page “Who comes?”, while writing 0.10.0. It closed the app | The tellings, and `choosing` |
| A telling begun in the last version that does not open in this one | Has not happened yet | `after_build.py` builds the last version he has, and opens its saves in the new one: on a page, on the road and in a fight |
| A name from the plot outside the sealed folder | Has not happened yet | `tools/check_seal.py`, on the files and on the message |

## What only an eye finds

| Look for | Because |
| --- | --- |
| A picture that could be taken for one that did not load | 0A15 was a line across a white page |
| Somebody's head through a tent, a ring behind a head, fog behind the people in it | Lab 0.2.1 and 0.3.2 |
| As many people in the picture as there are in the party, and the right hour in it | A lamp was lit at noon |
| Four short sentences in a row, or one strung along on “and”. `tools/rhythm.py` counts them, and only reading aloud says whether they are meant | He asked if the writing was stunted, and it was. Rule 19 |
| Something that happens to the player with no page to say so: a screen that comes up by itself has to be announced by the page before it | The screens for whoever joined came up after a fight, and Hedra's after the yard, with nothing said. `joining` in `tests/shelf_test.py` |
| A place that runs to a second leaf, and has no button to go there: its answers cannot be reached, and at night nor can the chart | TO02 in 0.10.0 and 0.10.1, when two of its paragraphs came together. A bot stood in it for 1,800 taps, 29 December 2026. A camp with five or six people had the same fault in small: a line of words under the first name | `places` in `shelf_test.py` tries every way that the paragraphs and the answers of a place can come together. And a place with two leaves now has “Turn the page” |
| Something the player has done looks as if it had not been taken, because the words about it are on another leaf, or say what is so when it is not done | 0A08: Winnie on the first leaf, “your name is Wyn” on the second, from 0.10.1 to 0.11.0. A player told him, 29 December 2026 | `named` in `given_test.py`. By eye: do whatever a page asks for, and read the page again to its end as if you had only just come |
| Words that fit on the PC and not on the reader, because one line there may be 4 in 100 longer | 0B02: the last word of the sentence lay under the mask, 29 December 2026 | `given_test.py` and `shelf_test.py` run a second time with `WIDER=1.04`. A new screen with a fixed place for its words needs 5 in 100 to spare, or works out how many lines there are |
| A page that a casual reader cannot say back in one sentence. Give a telling to a fresh reader (`tests/aloud.py`) and have them do it for every page | RD40 did not say that the water had run out. Rule 20. He had asked three times for clearer writing, and the passes before that looked at rhythm |
| A chapter where every page is clear and the whole is not. Give a fresh reader three ways through it, and ask what each person wants, why anybody comes, what is being asked, and which of these they had to guess. A fact that the rest hangs on has to be on every way through, and not on a page that one player in three opens | The chapter aboard the Resolve, 31 December 2026. Three facts were each on one way through only, and somebody asked for one thing in private and for another in public |
| A page that explains itself: what a gesture meant, why a joke is one, what somebody feels, or a last sentence that sums the paragraph up. `tools/rhythm.py` points at the words that give it away, but most of it only a reader hears. Ask the fresh reader for two lists, what was unclear and what was explained, and which pages are wrong for somebody who skipped a place | The rewrite for clearness went too far, and he said it read on the nose. Rule 20 again, from the other side |
| A thing that has been given away, broken, stolen or put right, and is still there on a later page. Go through `sealed/data/since.txt` and the flags of every new choice, and read each later page of that place with the flag set | Two readers of 0.10.0 found thirty of them before it was sent, most where a new way through met an old page |
| Two pages that follow each other and do not agree about a number at the top | Water stood at 9 on the page where the jar ran dry, because the page that fills it came first |
| An hour at the top of a page that is later than the hour on the next one | RD43 before LA01, found by a reader |
| An answer that has been put on the wrong button. After any large rewrite, compare every line with its old version | 1C32 and SK04, while loosening the text for 0.8.0 |
| A line that could mean two things, or a remark nobody could follow | BU04 and GB05. Rules 11 and 12 of the [house style](house-style.md) |
| A page that remembers something this player has not done, or speaks of a trade or people that this player is not | The cold read before 0.4.4 |
| The same words on every visit to a place | The same |
| Four people counted on a page when five or six are walking | While writing Stage 5 |
| Bright day on a page that says it is not light yet | The same. `D.way` gives a page its hour |
| A thing the player needs and was never pointed at | Water, in Lab 0.3.5 |
| A button that he cannot find. Say in the message where it is | Room, in Lab 0.6.0 |
| The new screens in both looks, by day and after dark, at both sizes of letter | Most faults of layout were in the look that was not being looked at |

## What only the reader can say

Ask for a photo of the page called Report in the game, or Results in the Lab, after anything that changes one of these.

* How long the first page of a fight takes, and a page with a new picture.
* The most memory held in a fight, and whether anything was drawn a second time.
* Shadows of the page before, on bone and on the plain page.
* Whether a square, a button or a small letter can be hit with a finger.
* Whether it is fun, and the right length.
