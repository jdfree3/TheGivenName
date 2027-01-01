# What the reader told us

The game was called The Given Name until 27 December 2026. Josh changed it to A Given Name in 0.6.1, and to A Name Given in 0.6.2. Builds have the name here that they had then.

Josh's X4 Pro, 24 December 2026, Given Lab 0.0.1 and The Given Name 0.1.0. Times in ms.

| What | Result | What it means |
| --- | --- | --- |
| Page turn, same picture | 15 to 19 to draw | Free |
| Page turn, new picture | 178 to 200 | Fine. He called pages quick |
| Board, a walk | 456 to 465, and 704 the first time | He called it quick. Do not go above this |
| Read one plate as hex, unpacked in Lua | 65 + 114 + 124 | The old way |
| Hex unpacked by the host | 75 + 4 + 76 | `ctx.hex:decode` works |
| Base64 by the host | 31 + 5 + 121 | `ctx.base64:decode` works. Smaller and quicker, so pictures are kept this way from 0.2.0 |
| Zlib and base64 by the host | 43 + 9 + 120 | `ctx.zlib:decompress` works, for when the package gets large |
| End of a 240 KB file | 204 + 121 + 77 | Works. Seeking far into a file costs time, so files stay small |
| `ctx.package:read_text` | not offered | Never rely on it |
| Taps | 12 hit, none too early, 1,064 apart | The guard is not in anyone's way |
| Finger movement | 60 to 77 apart, worst 194 | About 15 points a second. Enough for marks, coarse for writing |
| Ink that follows the finger | 52 frames for 12 lines | He preferred ink that comes when the finger lifts. Now the default |
| The host's thick lines against ours | Different | Finished ink is always painted by us |
| Three portraits with ink bent onto them | 386 | Fine |
| Widths of `Morale` and a 32 character line | small 71 and 290, medium 84 and 342, large 104 and 417 | The harness fonts are within 4 percent |
| Curly quotes | 11, 11, against 15 for a missing letter | The font has them |
| Letters he would read for ten hours | medium | Now the default |
| The opening and the mask | 6 min 16 s | 1,150 words, a roll, a name and a drawing |

`ctx.perf:info()` gives asset_hit, asset_miss, cmd_count, draw_frame, draw_us, image_count and tick_us, and nothing about memory.

## Given Lab 0.2.0, the first fights

| What Josh saw | What changed in 0.2.1 |
| --- | --- |
| The shading on the figures is a little too intense | Drawn again with more light on cloth and softer shadows, 5 to 21 percent less ink and few solid blacks. Settings are in the art archive, `art/figures.py` |
| The rings for walking are not very clear | Thick rings with white round them, moved up when a head is in the way. People to choose from have the ring at their feet |

## The fights, while Stage 2 was being played (25 December 2026)

| What Josh saw | What changed in 0.3.1 |
| --- | --- |
| His side faced left and some of the enemies right, so they had their backs to each other | Everybody turns to the nearest of the other side, and turns again when somebody walks past. Every figure is drawn facing both ways, with the light always from the left |
| The board was flat and the figures were not | The board is a slab seen from a corner. A column goes up to the right and a row down to the right, so his side starts along the near left edge. Squares are 86 across and 60 deep. The rules did not change |
| He wants a die on the page for every check, small enough not to hide the board | From 0.3.2 your throw is a white die beside the words under the board, and each of theirs a black one beside its line. The last blow of a fight has a page of its own, so its die is seen too |
| Friend, neutral and foe should be told apart at a glance | Everybody stands on a base: white is yours, black is theirs, gray is somebody who is nobody's, and things have none |

## Given Lab 0.2.1, the results of Stage 2 (25 December 2026)

Both on the Ebb, with medium letters. **Stage 2 passes:** a fight is fun, and takes 5 to 7 minutes.

| Fight | Rounds | Time | Taps | Foes | His people under | Said to foes | Fun | Length |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| The False Light | 10 | 7 min 24 s | 109 | 4 killed, 1 left | 3 | 0 | Yes | Right |
| The Low Landing | 7 | 6 min 46 s | 83 | 5 killed | 0 | 0 | Yes | Right |

| What | Result | What it means |
| --- | --- | --- |
| Board, ms | 95, 124, 78, 117, 133, 119, 68, 68, 107 | A quarter of what he already called quick |
| Taps | 217, none too early | The guard is still in nobody's way |
| Frames, pictures | 568 and 327, by seek and host | No trouble noted |
| The False Light | 3 went under, against 0 or 1 for the bots that play well | It is harder than the bots say. Do not make fights harder than these |
| Said to foes | 0 in both | He did not find it, or did not need it. From 0.3.3 the button says Talk when somebody can be spoken to |

| What Josh saw | What changed in 0.3.3 |
| --- | --- |
| Should fog be in front of the people in it? | Yes. Wisps of it are drawn over whoever stands there, up to the chest, and the head stays clear |
| Somebody's head came through the tent in the camp picture | The sheet hangs higher. The other pictures of the Practice Shore were looked at for the same fault |
| He wants to read more about each ability in a fight, with the terms explained, as in Marginalia | Hold a skill, a foe, a friend or a square, or tap the question mark by a name. Every term is explained on the same page, and there is a list of them all |

## What Josh asked for in 0.3.4 (25 December 2026)

| What | What changed |
| --- | --- |
| Turn the board a little, so it can be a touch bigger | It is turned to about 20 degrees from 45. A column is 61 across and 17 up, a row is 22 across and 47 down. A square covers about a quarter more of the page than before, and the figures are 7 percent bigger |
| Rings nearer to circles | Rings to walk to are 30 by 26, from 34 by 16. The bases underfoot and the arc round a foe are rounder too. Nobody stands straight in front of anybody now, so there is room |

## What Josh asked for in 0.3.5 (25 December 2026)

He was shown the interface in four styles and chose A, Whalebone, with life as tally marks in fives, and only the etched moon from C. It is on trial in one fight and one conversation, under The new look. Nothing else in the Lab has changed.

| What | What was built |
| --- | --- |
| Bone lashed with rope | Panels, buttons, answers and the reading page are cut from bone. What lies behind the words is stored ready drawn, so only the marks and letters are made on the reader |
| Tally marks | Life is a stroke for each point, the fifth across the other four, and a scratch where one is gone. The number stands beside it |
| The moon etching | At the top left after dark, and a sun in the same place by day. In a conversation it stands behind whoever is talking, and lies on the water below |
| Day and night | Sand and pale water by day, black after dark. The hour can be changed in the middle of the fight |
| Is there ghosting? | Not known until he has seen it. He can have an empty white or black frame before each new page, or none, and five questions ask what he saw. Results lists the draw times for the plain, day and dark pages apart |

On the PC a tap in the bone look takes about a tenth more steps than in the plain one.

## What Josh asked for in 0.3.6 (25 December 2026)

He sent a photo of page BU04 in the day out and asked what it meant. The remark about the knee was not clear, and he asked for context clues wherever a line is ambiguous.

| What | What changed |
| --- | --- |
| Clues for ambiguous lines | Rules 11 and 12 in `house-style.md`. All the pages of the day, the typed answers and the trial conversation were read again, and about thirty lines were reworded |
| Whose signature, on what | The page says so when it is your ticket that is signed |
| “You has it”, on the page for changing what somebody carries | It says “You have it”. It was the only place. Every page that a test looks at is now read for the player with somebody else's verb |
| Found on the way | At the far gate Miss Crake said that Rudge had written walked, whichever way he had signed. She now says what fits. The journal also tells the three ways apart |

The first photo shows a portrait, letters at medium and the heading of a page drawn as they should be. The second shows very faint marks of the page before on a plain white page, so a little shadow is there without any bone look. Compare what he says of the bone look with that.

## What Josh asked for in 0.3.7 (25 December 2026)

After Toll he saw the dotted line between Tam and a foe, and took it for a throw of Tam's. It was the foe's: the line had no direction to it, and the one sentence about it is behind the heading, where nobody looks in the middle of a fight. He also asked for a sign that an attack will cause somebody to move.

| What | What was built |
| --- | --- |
| Which way the dotted line goes | An arrowhead at the one who will be hurt, also when the two stand side by side. If somebody is standing in the way, it points at them, and the words say so |
| Reading about it | Dotted line is an entry in Every word, and on the page of any foe that is aiming at somebody |
| An attack that walks first | The button says Walk first. The first tap shows footprints, the square they end on and what will happen, and spends nothing. The second tap does it. A tap on any other square leaves it |
| An attack that moves the other one | Shoves or drags on the button, only when they would really move. While a walk or a Haul is being chosen, a solid arrow shows where they would end up |
| Found on the way | With a rock picked, a skill walked up to it and did nothing. It now says that it is not a foe |

`F.would` says who would be moved and where to, `F.first_to` where somebody would walk first. `tests/lab_test.py` holds both against what the rules then do.

## The results of Stage 3 (25 December 2026, Given Lab 0.3.5)

**Stage 3 passes:** he stopped and came back five times, and was not lost.

| What | Result | What it means |
| --- | --- | --- |
| The day, on the Ebb | 21 min in 5 sittings, 4 names, 4 walks, 3 of 4 throws, nobody under | Shorter than the 45 minutes planned. He never went to the village, and bought nothing. The home page now says 20 to 40 minutes |
| Come back without being lost | Yes | The gate for Stage 3 |
| Length | Right | Days of 20 to 25 minutes are good |
| Counting water | Fine, and none left at five in the morning | It bites at the end, as it should. Do not make it tighter |
| Another day | Maybe | Not a yes. Ask what was missing |
| The rent | Won in 5 rounds, 7 min 25 s, 63 taps, 3 killed, nothing said | Fits the 5 to 7 minutes. He still does not talk to foes |
| Words he typed | ledger, signature, ticket. The first two had no answer | Everybody now has something to say about the ticket and about signing, and the ledger is known |
| A plain fight, from tap to page | 294 usual, 826 worst | The measure for the bone look, which he has not tried yet |
| Board, ms | 266, 135, 79, 367 | Below the 465 that he called quick |
| Taps, frames, pictures | 39 with none too early, 101, 73 by seek and host | No trouble |

| What Josh saw | What changed in 0.3.7 |
| --- | --- |
| The text on GB05 is a mess | Miss Crake's remarks were notes with nobody in them, such as Knocked. She now reads them out as whole sentences to you. GB06 says what Tam is asking about |

## Water, mended in 0.3.8 (25 December 2026)

He could not find any water after the pump, and came to the end of the day with none. There were six drams in the barrel at the wreck, where he had been, and it was never pointed at: the label said only that it was a barrel, and the slate on it says BRINE. The rest was in the village, where he did not go, or behind a fight that he talked his way out of.

| Where | What says so now |
| --- | --- |
| The notice on the pump | Sell something to Mrs Nance, or find the rain |
| The wreck | Something is dripping under the stern, and Mrs Tallow stops to listen. The label says that the barrel drips |
| The chart, with 8 drams or less on the first day | Tam or Mrs Tallow names the nearest water that has not been found. Not on the Flood |
| Asking about water | Miss Crake, Mrs Nance, Rudge and Mr Toller each know of some |

The amounts are the same. The rule for the whole game is in `design.md`, under Water is money.

## The bone look, chosen (25 December 2026)

After trying it in the Lab he wrote: “I like the bone look. Add it in.” He did not say anything about shadows of the page before, so whether there are any is still open.

| In The Given Name 0.4.1 | How |
| --- | --- |
| Where | Everywhere: pages, conversations, answers, places, camp, the chart, the stall, the party, the journal, your own mask, the parish book, the yard, the fights and the title page |
| Day and dark | By the hour of the telling, dark from six in the evening. Pages from before the first morning say for themselves which they are. The title page is always dark |
| Answers | Each one hangs from the bone above it, with the water under the last. A place keeps its list on one piece |
| Life | Tally marks in the party and at the mending too, not only in fights |
| Your own mask | The small one under a fight has the mark that he drew |
| The code of a page | At the right end of the lowest piece of bone |
| If shadows bother him | Settings has two new lines. Between pages puts an empty white or black frame before each new page. Pages goes back to the plain look |
| Times | The page called Report gives tap to page, usual to worst, for day, dark and plain apart |

Made on the PC, and so not known yet for the reader: how long a whole page of bone takes to draw, and what shadows it leaves. A plain fight took 294 ms as a rule and 826 at worst, which is what to compare with.

* Drawing letters takes half the steps it did, so every screen is quicker on the PC than in 0.4.0, bone and all. The stall was 157,900 steps and is 121,500. The dearest page is 141,300.
* A tall piece of bone is made in two halves, so that less is open in memory at once. On the PC the most that is held at one time is 1,262 KB, against 1,249 KB for the Lab he played without trouble.
* A page that is a line or two over is set a little closer. All 282 pages from the first morning on now fit on one leaf at both sizes of letter. A few words were cut on ten of them.

## A read through all the text, for 0.4.2 (26 December 2026)

Before playing he asked for a read of all the text for saliency and clarity, to an award standard. Mystery is fine, he said, as long as it is intentional.

Every page was read in play order, with the answers, the journal, the goods, the lessons and the words of the fights. What was unclear by accident was mended, and what is hidden on purpose was written down as such in the sealed folder. 120 of the 314 pages changed, most of them by a line or less.

| Kind of fault | What was done |
| --- | --- |
| The stakes, and the way there, were only implied | Said plainly, once, on three early pages |
| Creatures were named as though the reader knew them | Shown when they are first seen |
| “It” and “they” that could mean two things | Named |
| Pages that remembered something this player had not done | They depend on it now |
| Sums, dates and counts that did not agree | They agree |
| One number used for too many things | Kept for what matters |
| Stiff sentences | Loosened, more than a hundred of them |
| Lines in fights about sand and sun, in places with neither | Changed |
| A button in the yard that ran off its piece of bone, in 0.4.1 | Shorter, and a test looks at every page of the yard |

## The first pages on bone, and The Given Name 0.4.3 (26 December 2026)

Two photos, of 0A15 and 0B01. The bone is clean and the letters are sharp on both. No shadow of the page before can be seen in either.

| What he wrote | What it was | In 0.4.3 |
| --- | --- | --- |
| “I've noticed many models have the same poses in the pictures” | Everybody in the plates was one figure, standing or sitting, turned and dressed differently | About fifty poses, and each figure asks for its own. 156 figures in 31 pictures, and no pose twice in any of them. On the board, foes who come in numbers are drawn three ways, so is a hand where somebody has gone under, and the small masks are each held at their own angle. Tests stop on a repeat |
| “Why is this page so blank?” (0A15) | The picture was one line across white, on purpose. It looked like a picture that had not loaded | A real picture of the empty floor. The one other page that used the bare line has a real picture too |
| “Can you add 6 prop options for the player” | Only the eyes could be chosen | A starfish, a whelk, coral, bone hooks, an urchin and a fork, on 0B01 beside the eyes. They are seen wherever the mask is, and lie over the ink |

There is a small dark speck in the same place in both photos, at about 412, 270, on different pages. The game does not draw it. It is dust or a mark on the screen.

## The cold read, and The Given Name 0.4.4 (26 December 2026)

A bot played Stage 4 three times, as three different people with different trades and choices, and wrote down everything the paper showed. Each telling went to a fresh reader who knew nothing about the game, with the same questions. Nothing here gives anything away.

| What tripped more than one of them | In 0.4.4 |
| --- | --- |
| The hour in the headings and the recap did not move with the pages | Every page has an hour that is true: the road by when you set out, the night in the night |
| Who stood where, in the first big scene | Said before it matters |
| The player was given no way to say what the player had already seen | New choices and new pages where that hurt most |
| People named before they were introduced | Introduced |
| Pages that spoke of something this player had not done, or of somebody else’s people or trade | They look first |
| Places that said the same words on every visit | Shorter, different words the second time |
| Pictures with three travelers when there were four, or with the lamp lit at noon | Six new pictures |
| The die: “You need 11 or better,” then “10 and 1 is 11. That will not do” | It says what the die has to show, and afterward what was wanted |
| Everybody was kind, and every page ended neatly | Some are not, and some do not |

172 of the 333 pages changed or are new. The tool also found a fault in 0.4.3: a page that was opened again after a break could run off the paper at the foot. That is mended, and tested for.

## What the reader has room for, and Given Lab 0.6.0 (26 December 2026)

Two photos and a message. 0.6.0 installed over 0.3.9 and opened, with two files of code in it.

| What the Results page said | What it means |
| --- | --- |
| Room: 2000 KB or more | It took 2 MB more than it was using and did not close. The test stops there, so there may be more. The 1 MB in our notes was wrong |
| gc collect() count(), gc count 1126594 | `ctx.gc.count` gives the memory in use, in bytes: 1.1 MB on that page. The Lab now writes it on the Results page, with the most it has seen in a fight |
| load no, strip no | Code cannot be made out of text, so all of it has to be in the package as code |
| second file yes | `require('name')` finds `name.lua` in the package. Code can be fetched when it is wanted |
| globals | utf8 is there. load, dofile, print, io, os, debug and collectgarbage are not |

He could not find Room at first. The message had not said that it is a button at the foot of the Results page.

## Given Lab 0.6.1, as big as the finished game

Made on the PC, and not known yet for the reader. 211,190 words in 2,376 pages, 1,586 pictures, 459 KB of code, 92 files of data and 9.9 MB in all. The words are nonsense, and the pictures are the Lab's own, turned about.

Making it found one real limit. A package holds 128 files of data, and at 30 KB a file the finished game would have needed about 290. Pictures are now 118 KB a file, and scenes up to 120 KB. The reader goes straight to the byte that is wanted, so a page should open as quickly from a large file as from a small one. The page called The full size measures that: it opens 48 pages from all over, one after another by itself, and says how long the words, the picture and the whole page took. Then it fetches 177 KB more code, looks for an answer in a list of 1,300, and writes and reads a save of 11 KB.

What to compare with: a page turn with a new picture took 178 to 200 ms on 24 December, and he called that quick.

Josh was playing 0.6.1 at 11:25 on 26 December. So a package of 9.9 MB installs and opens.

He asked for a way to step through the foes' turn. It is in Given Lab 0.6.3 and The Given Name 0.4.5: see Their turn: the exchange, in the [design](design.md). On the PC the dearest step costs 325,000 Lua steps, less than the dearest tap of his own turn.

## Three photos of Given Lab 0.6.1, and Given Lab 0.6.4 (26 December 2026, 13:41 to 13:53)

**The full size closed the app at the end.** The box said: index.lua:3076: attempt to concatenate a nil value (local 'u'). XT Licorice 26122601, Given Lab 0.6.1. The fault was ours, and the same message now comes on the PC when the old build is run the way the reader ran it.

| Question | Answer |
| --- | --- |
| What went wrong | The packer (`xtpack.py`) takes a file for records when nine lines in ten have one length, and leaves out every line that has another. `full.txt` was 48 such lines under a first line with three numbers in it. The numbers never reached the reader, and the page that adds them up at the end fell over |
| Why the PC did not see it | The tests read the files as we wrote them. They now read them as the packer leaves them (`packer.kept`), and a build stops if a line would be lost (`packer.whole`) |
| Was anything else hurt | No. Every other file in both apps was compared with what is in its package, and all are whole |
| What we learned all the same | 47 pages from all over a 9.9 MB package opened one after another. It opened 47 and not 48, for the same reason |
| What was lost | The times. They were only kept in memory. 0.6.4 writes them down before it tries anything else |
| What a fault in a timer does | It closes the app. Now it is caught and written at the foot of the page, as faults elsewhere always were (`H.after` in `engine/host.lua`) |

**What was said in a fight was cut off after three lines.** Two faults in one: a long line lost its end, and when there was more than one thing to say the last ones were left out without a word. Everything that can be said is now said by a test, with the longest names, in three sizes of letters. What does not fit under a name gets the whole piece of bone under the board, with one button, and a second leaf if it needs one. That is about one action in twenty.

**He asked for two things on the fight screen.** The portrait of whoever is to act now stands at the lower left, over the water, and can be tapped to read about them. The names of the others are in the letters of the book, 24 px. In the same photo "No actions" ran over the edge of its button, so 27 of the small lines on the buttons have a shorter form for when the reader's letters make them too wide.

**He finished 0.6.1 at 14:06 and sent the Results page.**

| What it said | What it means |
| --- | --- |
| Under the Sheet, Tidecaller level 3, Ebb: won in 7 rounds, 11 min 22 s, 106 taps, 5 things said, nobody under. Fun, and the right length | The first of the late fights passes. It is twice as long as the others, and he did not find it too long |
| The Low Landing, 7 rounds, 5 min 7 s. The False Light, 5 rounds, 4 min 4 s, two went under. Fun, and the right length | Both are quicker than the first time (7 min 24 s and 6 min 46 s). He knows them now |
| Memory: 1965 KB in use, 3129 at most in a fight, room for 2000 KB more | The finished game has room. The reader has given more than 5 MB in all |
| Plain fight 248 ms as a rule, 953 at worst | In the small Lab it was 294 and 826. So the size of the package does not slow the reader |
| Fight on bone by day 485 ms, 1747 at worst. After dark, one page only, 1618 | The bone look is what costs time. The worst is the first page of a fight |

Half of what a change of person cost on bone was the card: 17 small pieces read again at every tap, each looked up in a list of 47 KB. From 0.6.4 a name is looked up once, and small pieces are kept in memory, 80 KB at most. On the PC a change of person now reads nothing from the card after the first time. The reader has still to say what that is worth. The first page of a fight opens 14 files, and is the next thing to look at if it still feels slow.

## Three photos of Given Lab 0.6.4, and Given Lab 0.6.5 (26 December 2026, 14:41)

0.6.4 is 10.3 MB, and it installed. The full size ran to its end.

| What it said | What it means |
| --- | --- |
| 48 of 48 pages opened. All of a page 377 ms as a rule, 673 at worst: words 115 to 141, picture 203 to 352 | Every one of these is a page from a scene that was not open, with a picture that was not there, which is the worst case. In a real scene the words are there already |
| More code: 179 KB in 661 ms | Once, when an act begins. That can be hidden behind a title page |
| Memory 1265 KB, then 1918 | The second code file costs 650 KB. This is how much the finished game holds before a fight |
| An answer out of 1,300 in 362 ms | Good enough. It is asked for by typing, and nobody is waiting on the beat |
| A save of 11 KB in 69 ms, and back in 24 | No trouble |
| Most in a fight 3996 KB. Trouble: 578;124;0;ud not enough memory | **A panel of a fight was not drawn, once, for want of memory.** See below |
| The Stone Guests, Pilot level 6, Ebb: won in 6 rounds, 3 min 33 s, 69 taps, 1 killed, 3 left, nobody under | His answers about it were not on the page: the page only knew of the first six fights. Mended in 0.6.5, and they are still in his save |
| "From the top" ran over its button | Now "Page 1". Every label is measured by the tests |

**Memory has a ceiling after all, near 4 MB.** The finished game itself needs about half of that. The rest was waste: Lua lets what is no longer wanted grow to about twice what is wanted before it clears it. And a long string, which every picture is made of, is refused at the ceiling without anything being cleared first. With a ceiling set, the PC loses a panel in the same way, with the same words.

From 0.6.5 and The Given Name 0.4.7 the host clears up by itself (`H.tidy` in `engine/host.lua`): when a page is out and is being read, before a picture is made when little is left, and once more, with a second try, if there was still not enough. On the PC, in fights at the size of the finished game with all its code, the most ever held went from 6,014 KB to about 3,000, and nothing is lost with a ceiling of 3,000. (The PC counts about a fifth higher than the reader.) Clearing now happens while he reads and not while a page is drawn, so fights may also feel quicker. The Results page says how often it was done and how long it took at most.

**What is slow now is reading the card.** A picture of 24 KB takes about 200 ms, in lines of 245 letters. The first page of a fight reads 700 such lines. The page called Room in 0.6.5 (Results, then Room) times other ways of reading, and finds the ceiling.

## Three photos of Given Lab 0.6.5, and Given Lab 0.6.6 (26 December 2026, 16:45)

| What it said | What it means |
| --- | --- |
| The ceiling is near 5194 KB | Not 4 MB, as was guessed above. An app has about 5 MB |
| Most in a fight 2647 KB, where it was 3996. Cleared 9 times, 131 ms at most. No trouble | Clearing up while he reads works, and nobody notices 131 ms after the page is out |
| Fight on bone by day: 306 ms as a rule, 827 at worst | It was 485 and 1747 in 0.6.1 |
| First page of a fight: 1941 and 1914 ms | Now the slowest thing in the game by far |
| Open and close a file of 118 KB: 77 ms. The same, and 98 lines read: 81 and 85 | **Reading lines costs next to nothing. Opening a file is what costs, and it costs as much as having all of it.** The guess above, that the lines were slow, was wrong |
| 24 KB in a small file: 25 ms, whether in lines of 2 KB or of 8 | So opening takes about 12 ms, and half a millisecond more for every KB in the file |
| `ctx.package:read(name)`: all 115 KB in 72 ms. An offset and a length are ignored. `read_text` does not work on it | A file can be taken whole and kept |
| Unpacking 24 KB: 6 ms | Nothing to win there |
| The False Light in the hall, Tidecaller level 6, Ebb: won in 5 rounds, 5 min 33 s, 85 taps, one under. Fun, and the right length. The Stone Guests: fun, and the right length | Every fight he has played so far has passed |

The first page of a fight opened 14 to 19 files, one after another and some of them three times: more than a second of the 1.9. From 0.6.6 and The Given Name 0.4.8:

* files are taken whole, and the last five are kept in memory (600 KB of the 5 MB)
* what is wanted together lies together: the bone under a fight, what every fight has, the foes, the ground, the bone of a page, and the pictures of the story in the order they come
* what the next page will want is fetched while this one is being read, one file at a time (`app.ahead`, `P.ahead`)

On the PC the first page of every one of the twelve fights now opens nothing, if the page before it was up for three seconds. In the story, 16 turns in 145 still had to wait for a file. If the sum is right the first page should come down to about a second. The reader has still to say so.

## While he plays Stage 4 (26 December 2026, 22:18)

No photo. In his words: he is going through Stage 4 and really enjoying it so far. He asked for hard play tests of every class and race, and for balance; for one more mage who hits areas and one more brawler; for all of them in the game; and for critical hits and misses, successes and failures. All of that is in Given Lab 0.7.0 and The Given Name 0.5.0, tested only on the PC. What the bots found is in [late rules](late-rules.md), under Balance.

## A photo of HO01, and more to tell the trades apart (27 December 2026, 10:28)

The Given Name 0.5.0, still in Stage 4. He says it is awesome, and sent a photo of a page where a tall cut Y stood beside "Then the ground drops away". He asked what had happened to it, and for four more things: more difference between the trades, a second choice for the Harpooner when a Throw lands (pull them in, or rip it out for a little more harm), numbers that are thrown for harm, healing and Guard, and attributes that count in them.

**The letter.** Two faults at once. The letter was written by hand in the page, and the scene format let a line with a condition swallow the plain line under it. So on HO01 the opening paragraph was left out for everybody who had not done one thing first, and its letter stood beside the second paragraph. Three more pages had something of the kind: 0A01 and FS10 the wrong letter, HO33 some words missing in one case. From 0.6.0 the letter is taken from the words that are really shown, the checker refuses a plain line straight under a condition, and `tests/shelf_test.py` compares every cut letter with the words beside it, with eight different sets of flags.

**The rest** is in Given Lab 0.8.0 and The Given Name 0.6.0, tested only on the PC. The rules are in [design](design.md) under Trades and Numbers, and in [late rules](late-rules.md).

## A photo of RD40, and the writing again (28 December 2026, 13:19)

A Name Given 0.8.1, on the road, by day, medium letters. He still does not feel that the writing is clear, wants it much stronger, and says that RD40 does not make sense. He took the _tk_ on RD41 for a misprint, and asks for italics for sounds.

What the photo shows besides:

* Water stands at 9 at the top of the page where the jar runs dry. RD41 fills the jar, and it came before RD40. From 0.9.0 the empty jar comes first, and the drip after it.
* The reader's own letters are Bitter, about 25 px high at medium. That is the face the slanted words are taken from.

In 0.9.0 every page of the book is rewritten (house style, rule 20), pages may run to two leaves, everything that changes a number says so in a box, and sounds and ships are in italics. Tested only on the PC.

## How thirst is shown (28 December 2026, 15:28)

He asked how it could be made clearer that people take harm by moving without water. What 0.9.0 did: the chart said “You would get there. You would not be at your best.”, the life was taken before the first page of the walk, something else on the road could come in between, and only the box on the page of the empty jar gave the number.

From 0.9.1 the chart gives the price before anybody sets out, the button says “Go thirsty”, the life goes on the page that says so, and that page shows what each of them had and has left. The heading says “No water” in place of “Water 0”. A night without a dram each says that it gave four life and not twelve. Tested only on the PC.

## How much choice there is (28 December 2026, 16:13)

In his words: “So far, the game feels pretty railroaded without a lot of authentic choice in action.” Asked what he would like done about it, he said to work on all six suggestions.

What was counted in 0.9.1: about three quarters of the pages had one button. Of 167 pages with an answer to choose, 20 were lists of questions, on 80 the answers differed by one page at the most, and 44 left no trace at all. No answer depended on a trade, 4 on a people, 14 on a thing in the bag. What companions think of you was moved in 91 places and read in one. In twelve tellings by bots the first half was the same places in the same order.

What 0.10.0 did is under Choices in [design](design.md). Counted the same way: no page is left where the answers come to the same thing, 61 answers are only for somebody who can, every trade and every people has at least two, and eight bots that go to whatever is nearest took seven different roads through the first half. Tested only on the PC.

## The picture on the second leaf (28 December 2026, 22:44)

In his words: “When pages span multiple leafs, can we keep the same picture visible instead of going to a blank page?” Until 0.10.0 the picture was on the first leaf only, and a page with the same picture as the one before gave it up when that saved a leaf. So about half of the pages with a picture did not show it.

From 0.10.1 it stays, on every leaf and from page to page, and so do the masks. That costs about 7 taps in 100 over a whole telling. Fourteen pages did not fit, and lost a line or two; one became two pages.

## On the nose (29 December 2026, 08:25)

In his words: “The game now reads on the nose from a textual perspective. Can you split the difference between this and what it was before?”

“Before” is 0.8.1. The rewrite for 0.9.0 had answered “I still don’t feel like the writing is clear” by saying what happened, and then also why, and what everybody felt about it. Compared page by page, about one sentence in nine did nothing but explain the one in front of it: what a gesture meant, what a joke rested on, what somebody wanted, what had already been said on the page before.

What 0.11.0 did: every page that has both versions was read side by side. The plain facts stayed (where, who, what a thing is the first time, what it cost, who joins). The explanations went, and where the older words were better they came back, except where they had been the unclear ones. Pages that came with 0.10.0 were held to the same rule. The small lines that began with “Because” went from 97 places to 12, and they no longer begin with it. Rule 20 in the [house style](house-style.md) is rewritten. The rules, the lessons and what is said in a fight stayed as plain as they were.

## The name that did not seem to take (29 December 2026, 18:34)

Two photos of 0A08, and in his words: “Feedback from a player, they thought their name wasn't taking.” She had written Winnie. The page ran to two leaves: the name on the first, and on the second the lesson, “If you leave it alone, your name is Wyn.” The name had been kept all along.

It came with 0.10.1, when the picture was put on every leaf and the page no longer fitted on one. He wrote as well: “Any time there's interaction with the player, you can override the instruction to have the image show on the leaf if necessary.”

What 0.11.1 did: the lesson is gone, and a small line under the name says “Tap the name to write your own”, or “Tap the name to change it” once there is one. All of it is on one leaf, with the picture. Where answers stood on a leaf with no word of the story, the picture now gives way so that words and answers are together: HO07, HO23 and RD11 with medium letters, and 1C11 when it has all of its answers. Pages where a paragraph stands with the answers keep the picture.

The photos also answer an old question. After a turn with the picture left standing, the words of the leaf before can be seen faintly in the paper (“your name is Wyn” under Winnie, which cannot have helped). The picture itself shows no ghost.

## A word under the mask (29 December 2026, 18:44)

A photo of 0B02, and “Cut off at the top.” The sentence over the mask took three lines on the reader and two on the PC, and the drawing lay on the third.

Measured on the three photos of that evening, straightened: the letters are Bitter at about 22 px (small) and 26 px (medium), with whole pixels between them. On the average a line is as long as in DejaVu Serif at 19 and 23 px, which the tests use. One line by itself may be up to 4 in 100 longer or shorter. This one had 8 px to spare in 424, which is 2 in 100.

From 0.11.1 the tests of the game run a second time with every line 4 in 100 longer (`WIDER=1.04`, in `tests/pc.py`). That found the word at once, and six more places with too little room, none of them seen by him so far: the trades on 1A04, the words over the fire where you choose who comes, two callings, a camp, and two places that ran to a second leaf. All have room now. In a fight nothing needed it: what does not fit there ends in “more” and can be tapped.

## Aboard the Resolve (31 December 2026, 15:30)

“I just finished the resolve and got captain tull. The writing was very unclear and confusing for that whole section. There has also only been one fight so far this game. There needs to be more smaller encounters when traveling.”

What was wrong with the chapter: each page could be read, and the chapter could not be followed. What everybody aboard goes by was never said outright, three of the facts it rests on stood each on a page that one player in three opens, and the person who asks for something did not say what she knew already. It was written again, given to a fresh reader, and mended from their list. House style rule 23 came out of it.

What was done about the fights: see On the road in the [design](design.md#on-the-road). Most of those before that point can be talked away before they begin, and the later ones are in places that he has not been to yet.
