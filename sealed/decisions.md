# Decisions

Newest first. What was decided, why, and what it closes off.

* 2026-12-27. Each trade has one thing of its own. The people of the story use theirs as well, by trade, so a companion's fights change a little. Nothing in a page mentions a number.
* 2026-12-27. HO01: its opening was missing for everybody without `sow_done`, because of a slip in the format. Back now, as two versions of one paragraph, and one short sentence cut so that it stays on one leaf. HO33 had lost words in the same way. FS10 has no cut letter any more, because it begins with somebody speaking.
* 2026-12-26. Ten trades. The Rainmaker and the Stevedore belong to the player: no companion, foe or stranger is one, so nobody has to be moved about in `02.md`. A player who is a Wrecker says so to the Reeve (1A05), and she writes Salvage. The Wreckers in FS take no notice of it yet: in Act One one of them should.
* 2026-12-26. A 20 or a 1 in the story has a line on the page with the die, before the leaf is turned, and it may say nothing that the next page contradicts. They are in `data/fate.txt`. Write both for every new throw: `tests/shelf_test.py` fails without them.
* 2026-12-26. Stage 5 is planned in `06.md`, scene by scene, with no pages. Decided on the way: Act One ends at the top of the Drop and not at Newbottom. The Resolve and the Haul Out may be done in either order, or one of them left out. Good Intent can join in this act, and says nothing in it about the last passenger. The stranger has asked six of nine questions by the end of it, and has brows.
* 2026-12-26. The lights are a line that tells the sea where to stop. It is the thing the Keepers do not mention, and each one lit is worth a day in Act Three. Nobody ever tells the player that it helped. `lights` counts them.
* 2026-12-26. The Reeve bought the skin to give it back, and did not know how to ask whose it was. She is never found out as a thief: she is found out as somebody who could not say a thing, again.
* 2026-12-26. The ship struck in the last hour of the middle watch. It is the captain who has signed for that watch ever since, by relieving the ones who come up. The player is not told so before Act Three.
* 2026-12-26. The Bailiff of the Shelf shows the player the empty line and the word against it. He says that he was there and did not receive it. That is as near as Act One goes.

* 2026-12-27. LA is the road into LI and is walked once. LI stands in the middle of it. The Bride and her fight wait for R2.
* LA. The three Waders are lost because the second light went out. When it is lit the player sees them go home. They ask for nothing but the way.
* LI. Mr Carlyon has always known. He asks everybody how she looked from the road, loudly, so that the girl on the stair will hear that nobody has found out. If he is told the truth he says “Not so loud.” The page never explains it before LI46.
* LI. Merrin wrote to the other lights every month for eleven years and there was no post. She brings him a hundred and thirty two letters. The girl reads them to him, or to an empty chair.
* LI. The parsons have to tell the truth. That is a rule of the world from now on, and R2 and ED may use it.
* LI. Losing the fight on the stair takes Mr Carlyon (`carlyon_gone`) and the light is lit all the same. Nobody can leave that room with it dark.
* LI14: he counts four lights left and his own is one of them. With Farther Sow out it is fewer. `lights` counts those that the player has seen burning since: +1 here.
* From five on, Jory does not drink. He says so in RS93. A Figurehead will not either.
* Water stands in more places than it did: buckets at the Ribs (2A35), the gutter of the ship (RS37), the weed (LA03), the glass (LI31). Nobody adds them up.
* Rules that came into the game without going through the Lab: the ring, the armchair, looking at somebody. They belong in a Lab build, with other people in them, before Stage 5 is sent.
* 2026-12-27. Josh asked for Stage 5, which is taken as Stage 4 passed. The stage lives in `sealed/next` until it can be played from end to end.
* 2A is a scene of its own and not more pages of 1Z. The hub of the Ribs is 2A30 once `know_line` is set. `line_said` (1 to 5) is what the player told the rib, and Tull asks after it at dinner.
* The little girl says that the line was coming along until the stranger waved to it. Nobody corrects her. It is true.
* RS. The ship struck at ten to four and the water went at 5.14 (Merrin). The first plan had it the other way round, which would have cleared him. `knows_hour` is had only by way of the surgeon’s book and Merrin.
* RS. The stranger stood the middle watch on a Sunday, this month, before they came to the Ribs. Pip found no footprints. Hobb gave up his egg. Trewin did not see anybody in a very good coat. No page adds it up.
* RS. Tull never says why. If the horn button comes to him he counts the buttons on the player’s coat, and that is as far as it goes. If the button is not in the bag he looks at the coat all the same.
* RS. Three ways through the night: he owns to having had the watch (`tull_kept`), the player says the hour for him (`tull_blown`, he stays aboard, and signals), or a fight (`fought_rs`). In the morning he tells it himself (`tull_told`) only if the player knows the hour, has three points of his regard, did not fight, and holds the silence.
* RS. Hobb had four brothers in four ships, and four come up the ladder. Nobody says it.
* The three at sea call the hands “it” and the Bosun “he”, because the Bosun is the one who talks. The board says so as well.
* Eleven stays for years, the choir and the rings. The surgeon has seven saws.
* Four fight. Who comes is asked before every fight once five walk. Hedra keeps watch, Jory lends a blanket, Merrin fills a flask, Tull draws a chart.
* Still to draw for five and more: the camp, the road, the night. Until then no meeting of the first stage happens on the road with five.
* 2026-12-26. Stage 5 pictures. A mask for everybody in it who speaks more than once, and a plate for every place. The marks tell on people a little: Pip has a boat he has never seen float, the Bailiff has no mark, Keir’s rail is empty, Mr Carlyon’s eyes are shut. Nobody has any of the player’s six things. The plate at four in the morning has two people in it who are looking the same way, and no page may say so.
* 2026-12-26. The cold read. Three readers who knew nothing were each given a different telling as text. What they all tripped on is mended in 0.4.4, and what was decided on the way is in the next six lines.
* The message can only be given to somebody who answers yes to the name. Jory says so at the gate (RB62), before he meets anybody: it would not go to a scarecrow. So he may now meet the stranger (RB64, RB67), or only see a back (RB37), or be told later (RB66), and nothing in Act Two is used up. Flags `fetched`, `told_jory`, `hid_stranger`, `said_name`. This replaces the old line that Jory never meets the stranger in this build.
* The player knows the coat (RB63) and may say the name aloud (RB65). The stranger will not take it, in case it is somebody's. The text stops at "you know whose the coat is".
* The peg (TO07) has been empty for eleven years, not always. 0A09 says there was a coat on it, and the page must not call the player a liar.
* Pages have an hour of their own (`D.way` in `2.lua`): the road by the hour you set out, the night at ten and at two, the market at three. The day starts at nine.
* TO60: one person in Tolcarrow says it to your face, and nothing on the page makes up for it. The Linkman (FS37) leaves with a threat, not a bow. If he dies he is buried where it happened (FS31, FS24).
* The drowned boat that keeps the light had nine in it (FS29), so that somebody is always up. That answers who keeps the wreckers out. Newbottom held a meeting and decided not to know (RD25).
* 2026-12-26. HO08: what is paid to the Bailiff is gone. The player cannot call the advice to mind any more (`gave_advice`). If the Reeve ever says it again, it is new.
* 2026-12-26. 0A15 and 1Z02 were a bare line, to answer each other. Josh took the first for a fault. They are pictures now, and still answer each other: 0A15 is the view from the quay with the last of the water going out and a boat lying over; 1Z02 is from the top of the rib, with nothing in it but the floor and one dark line where the sky begins. Page 0A15 stands where the plate of 1C stands, so the same buoy is on its side in both.
* 2026-12-26. The nine who stand far off in the night plate do not all stand alike any more. One shades its eyes (NI08), one has its hands together (the hat, NI06), one holds its arms out. The pillars far off in RD are each a different person, for whoever looks.
* 2026-12-26. The player may fix one of six things to the mask: starfish, whelk, coral, bone hooks, urchin, fork. Kept as `prop` in the save, 0 for none. It changes nothing. No companion, foe, shopkeeper or Sorrel may ever wear one, and a page may only mention it as the player's.
* 2026-12-26. The read for clarity before 0.4.2. Now said plainly: what the covenant is (0A11), that it is the sea which is coming back, and how many live where it will be (1C27), what a Caller and a Curate are the first time one is seen (1C10, the yard), the way to the Ribs (1C37), who Bram and his wife are to Jory for a player who never went to number nine (RD19). Left dark on purpose: why the Callers ask you, whose line the Reeve looks at, the peg, the corks, the empty line, the bass, Out: two, and who the stranger is.
* 2026-12-26. Eleven is kept for years, for the rings (eleven hundred and four) and for the choir. Hedra was married nine days. Mrs Pask's ring went fourteen yards. Hedra had four harpoons, and the fourth is the one she does not talk about.
* 2026-12-26. The toll at the Ribs is a dram a head and one over, which comes to five whoever you are. FS21: the drowned answer like a school answering the register. That is the first sound of the roll in Act Four.
* 2026-12-25. Stage 4 was written to `05.md`, with these changes. A fifth place, AN, lies between the light and the Ribs, so that there is always one night with four people at the fire. Jory gets his mask at number nine, or from Bram at the steps if the player never went there. The Ribs can only be reached by way of FS and AN, so Merrin is always there for RB11.
* 2026-12-25. AN04: one small fish. The sea is nearer than anybody says, and the reader sees it before the people do: scratches in a gutter (RD06), jars that fill faster (FS12), a cistern that has gone up (asked), wet blankets (NI02), wet boots (AN05), a well (RD24), a line (1Z02). Nobody adds them up in this build.
* 2026-12-25. Net corks: Mrs Pask and Mr Tidy each say half of it, and only if they are asked. The stranger has a bit of one in a pocket (RB29). The Bailiff wrote "it" (asked: coat).
* 2026-12-25. TO43 to TO48: a baby with no name, and the player may give one. It is kept in the save as `told.ott`. It has to matter in Act Three.
* 2026-12-25. FS22: the glass would make water for a school. If the player promises an answer (`promised_glass`), the Linkman comes back for it on the longest night.
* 2026-12-25. FS29: Mrs Ferris is the first of the Company, though nobody uses the word yet.
* 2026-12-25. `sq_mind`, `sq_coat`, `sq_kin` hold 1, 2 or 3 in the order the answers stand on the page. 1 leans to an echo, 2 (mind) and 3 (coat, kin) lean to their own person.
* 2026-12-25. If the player is Drowned, the bell at the Ribs is for them as well, and RB44 is not offered.
* 2026-12-25. The horn button cannot be sold, lost or paid with. HO24 and HO26: it fits the empty line. No page says why.
* 2026-12-25. The plate at the Ribs after dark shows three gulls from sundown on, before any page mentions them. The night plate shows people standing far off, and no page mentions them at all until NI06.
* 2026-12-24. Josh: dark is fine, and playing each act through while it is built is fine. Held to: grief and dread, little gore, the tent flap closed.
* 2026-12-24. 0A07 is new: the fail page of the first roll. She has already burned the paper by the time you can see her hand, so all three ways through the scene leave the same thing unexplained.
* 2026-12-24. Page codes are scene and page (0A07) and never change after a build has shipped.
* 2026-12-24. The third way for the mark in `01.md`, and the condition it adds to one ending. It ties the drawing rule to the theme.
