# Decisions

Newest first. What was decided, why, and what it closes off.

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
