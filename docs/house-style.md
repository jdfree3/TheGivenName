# House style

> Safe to read before playing.

Second person, present tense, dry, and kind underneath. The reader should want to read a line out to somebody in the next room.

1. **Say the thing.** Nouns before adjectives. If a detail could be drawn, it is doing its job.

2. **Report the strange as if it were ordinary,** and the ordinary as if someone had only just noticed it.

3. **Jokes come from people who do not think they are joking.**

4. **Nobody explains the theme.** If a character says what the story is about, cut the line and trust the reader.

5. **The swap test.** Change the proper nouns. If the sentence would still work in another fantasy game, it goes.

6. **A page is as long as it needs, up to two leaves,** and ends on something to want. The picture or the mask is on both (Josh asked, 28 December 2026), so that is about 130 words under a picture, 180 beside a mask and 200 with neither. When it is over by a line, take out a line. When it is over by a paragraph, make it two pages. It was 60 to 95 words until 28 December 2026, and what was cut to keep to it was usually the thing the reader needed.

7. **Choices are things a person would say or do.** No choice is labeled good, evil or sarcastic.

8. **Failure gets as many words as success.**

9. **No prophecy, no chosen one, no ancient evil.**

10. No dashes, no exclamation marks.

11. **Dry, but never unclear.** When a line could be read two ways, or rests on how it is said, show the reader what is meant by it: what the hands do, what somebody looks at, what they put down, or what they stop doing. Faces are masks, so the clue is never in a face. The clue goes beside the line and does not explain the joke. One clue is enough.

    Unclear: “Fourteen years,” says the one with the sandwich. “I have a knee from this.”

    Clear: The one with the sandwich puts it down. He looks from Rudge to the paper, and rubs his bad knee with both hands. “Fourteen years,” he says. “I could have just lain down.”

12. **Say what changed.** If somebody signs, gives, takes or agrees to something, the page names the thing. “He”, “she” and “it” point at one person only, and that person is on the page. Somebody from another place, or from many pages back, is called by a name, or by what they are to whoever speaks: “my wife’s kitchen” and not “her kitchen” (he asked who was meant, on 31 December 2026). `python3 tools/whom.py` finds the others.

13. **Name a thing the first time it is seen.** People in the book know what a Caller is. The reader does not, until somebody says the word and the page shows one.

14. **What is at stake is said once, plainly, and early.** After that it can be left out of a room for as long as the scene likes.

15. **A number that means something is not used for anything else.** If a count matters in one place, it is not also the count of the spoons.

16. **Speech drops what a mouth would drop.** “I thought it was only me,” and not “I thought that it was only me.” Plain people shorten their words as well, and so does the player: “It’s for me,” and not “It is for me.” Officials, officers, the sea’s people and anybody who learned to speak out of a book do not, and that is how a reader can tell them apart with the names covered. The telling itself never does. Who does which is in `sealed/voices.txt`, and `python3 tools/rhythm.py` holds every line to it.

17. **True in any order.** Before a page is finished, ask what has not happened yet when somebody comes to it first, and what already has when they come last. Nobody is introduced twice, and nobody is in two places on one day.

18. **Say a thing once in a place.** A joke about the bell is for the first visit. And watch the words that this book is too fond of: “nobody”, “you can see”, “for some time”, “a good many”, “as you would”. One to a page.

19. **Let a sentence run.** Josh asked on 27 December 2026 whether the writing felt short and stunted, and it did. What belongs together goes into one sentence, a description is given its length, and the short line is kept for the end, where it lands. Four short ones in a row are only right when somebody is counting, or frightened. The other fault is as bad: a sentence strung along on “and”. Use “which”, “while”, “until”, “where”, “so that” and “because”, and let some sentences begin with something other than he, she, it or you.

20. **Say what happened once, and leave what it means to the reader.** This rule has been wrong both ways. On 28 December 2026 Josh said that the writing was not clear, and sent a page to show it: the water had run out, and the page only said that the jar gave out, that some cuffs were salt, and that there was less of each of you. The whole book was made plainer. The day after he said that it now read on the nose, and asked for the middle. This is the middle.

    What a page says in plain words, once:
    * Where we are, and who is here.
    * What somebody does, so that a reader who was not paying close attention could say it back in one sentence.
    * What a thing is, the first time.
    * What it has cost. If a number moves, an `.item` box says so.

    What a page never says, because the reader is already there:
    * What a gesture means. “He does up his top button, though it was done up” is the whole line. “He was afraid” is not added to it.
    * What a joke rests on. If it needs its reason to land, tell the joke differently.
    * What somebody feels, wants or is hiding, when a hand, a cup or a silence shows it.
    * What has been said a page ago, or in this place already. One word is enough of a reminder: “the sandwich”, “his bad knee”.
    * Why it matters, a second time.
    * Which of two things is true, when the book means to leave it open.

    The words that give it away are “because”, “that is why”, “you can tell”, “you can see that”, “as if to”, “it means”, “he wants”, “she does not want to say”, and a short sentence at the end of a paragraph that sums it up. Read the paragraph without it. If nothing is lost, it goes.

    On the nose: Rudge puts down the sandwich, because he is too ashamed to eat it. He turns over the paper. He had hoped that nobody would ever read it.

    Opaque: Rudge looks at the sandwich.

    The middle: Rudge puts down the sandwich, and turns the paper over, so that the writing is underneath.

21. **Sounds and the names of ships are in italics**: `_tk,_`, `_slap,_`, `the _Resolve_`. A sound that is written out is also named: the reader took the _tk_ of a drip for a misprint.

    Stunted: Then the ground drops away, and there they are, in rows. The wind goes along the rows and lifts them, and lets them fall.

    Loosened: Then the ground drops away and there they are, row below row, lifting together as the wind goes along them and settling again behind it.

22. **A choice is a thing to do, and it changes something.** Three answers that come to the same page with the same words are one answer. Before a scene is written, write down its problem, and at least three ways to deal with it that end differently. Then write where each of them comes back later, by name: in what somebody does, says or will not say. At least one way belongs to a trade, a people or a thing in the bag. An answer says what will be done, so that nobody is surprised by their own choice. When a paragraph is there because of an earlier choice, the paragraph shows it: somebody says “You said”, or is still wearing the thing. Only where that cannot be done does `.since` put a small line over it, like a note in a margin and never beginning with “Because”.

23. **What a scene rests on is on every way through it.** List the three or four facts that a reader needs for the last page of a scene to land. Each has to be said, plainly and once, on a page that nobody can miss. A page that is only found by asking may add to them, and may never be the only place for one. When somebody wants something of the player, they say what they know, what they do not, and what will come of it (31 December 2026).

A secret may stay a secret. The reader should always be able to tell that something has been left out, and how the people in the room feel about it.

### How a scene gets written

Outline in five lines. Draft. Cut what is not needed, and then read it aloud: if it limps, join it (rule 19). Read it as each speaker in turn, with the names covered, and rewrite any line that could belong to someone else. Read it once more as somebody who has not seen the outline, and mark every line that could mean two things: each of those gets a clue, or goes. Then a script checks facts, flags, length, repeated phrases and dashes. When a stage is finished, all of it is read through once more in the order a player meets it, and every doubt is sorted into two heaps: left out on purpose, or left out by accident. Rim Runner showed the cost of skipping this: text assembled from templates was varied on paper and felt the same in the hand. Here every scene is written out, and conditions choose between written lines.
