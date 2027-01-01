-- Act One, as far as it goes: its places, what is sold there, and what is said of them. The pages are in ../scenes,
-- what people know in asks.txt, the journal in journal.txt. prebuild.py copies this in as day.lua.
local F, T, B, C = require('gear'), require('trip'), require('book'), require('cast')
local D = {}
D.party = { 'you', 'hedra' }
D.first = { 'you', 'hedra' }                   -- others join as they are met
D.faces = { hedra = 'fhedra', jory = 'fjory', jorybare = 'fjorybare', merrin = 'fmerrin' }     -- yours is drawn by hand: L.face
-- Jory has nothing over his face until he is given his brother's spare (TO17, RD08). Until then he is seen looking the other way
function D.mask(n) return n == 'jory' and B.value('jory_mask') == 0 and 'jorybare' or n end
B.hook.face = function(f) return 'f' .. D.mask(f:sub(2)) end
D.hour, D.dusk, D.dark, D.at = 9, 18, 21, 'town'
-- what the clock says on pages that are not read at the hour the day has got to: on the road (S.left is when you set out), and in the night.
-- The second number is for a night that has been slept already when its page is opened
function D.way(S, at)
  local a, n = at:sub(1, 2), tonumber(at:sub(3))
  if a == '1B' then return 8
  elseif a == 'RD' then
    local out = S.left or S.hour
    if n < 10 or n == 19 then return out elseif n < 30 then return math.max(out, math.min(S.hour, (out + S.hour + 1) // 2)) end
  elseif a == 'NI' then
    if n == 1 or n == 4 or n == 5 then return 22, -1 elseif n ~= 2 and n ~= 9 and n ~= 12 then return 2 end
  elseif a == 'RB' then
    if n >= 41 and n <= 48 then return math.max(S.hour, 22) elseif n >= 49 and n <= 59 or n >= 75 and n <= 80 then return 3, 1 end
  end
end
-- the look of pages that do not go by the hour: d by day, n after dark. A whole scene, or a page of one
D.sky = { ['0A'] = 'n', ['0A15'] = 'd', ['0A16'] = 'd', ['0B'] = 'd', ['1A'] = 'n', NI = 'n', NI02 = 'd', NI09 = 'd', ['1Z'] = 'n', ['1Z02'] = 'd', ['1Z03'] = 'd' }
D.cycle, D.bare, D.parched = true, true, 2
D.water = { 20, 14, 8 }
D.tide = { false, false, false }
D.knacks = {}
D.helps = {}
D.KNACKS = {
  { 'haul', 'Haul', 'Getting heavy things to move.' }, { 'menace', 'Menace', 'People finding that they have somewhere else to be.' }, { 'sneak', 'Sneak', 'Not having been there.' },
  { 'tinker', 'Tinker', 'What is wrong with it.' }, { 'notice', 'Notice', 'What is wrong with this room.' }, { 'lore', 'Lore', 'What it says at the front of the book.' },
  { 'endure', 'Endure', 'Still being there.' }, { 'handle', 'Handle', 'Animals, and people who used to be one.' }, { 'persuade', 'Persuade', 'Yes, but.' }, { 'deceive', 'Deceive', 'It was like that when you got here.' },
}
-- the people as they are now: from what was said to the Reeve, and the level
function D.make(S)
  local me = S.me
  C.made = S.made
  C.make(me, S.level or 1)
  D.kit.you = { arm = C.TRADE[me.trade].arm, worn = 'coat1' }
  D.knacks = {}
  for _i, k in ipairs(C.TRADE[me.trade].knows) do D.knacks[k] = 1 end
  for _i, k in ipairs(me.knacks or {}) do D.knacks[k] = (D.knacks[k] or 0) + 2 end
end

function D.born() if B.value('button') ~= 0 then T.give('hornbutton') end end

------------------------------------------------------------------ the chart
D.chart, D.chart_wet, D.chart_title = 'chart', 'chart', 'The Shelf'
D.chart_text = 'Tap a place to see how far it is, and what it costs to walk there.'
D.order = { 'town', 'hollow', 'cart', 'patience', 'sow', 'anchors', 'ribs' }
D.places = {
  town = { name = 'Tolcarrow', pic = 'town', x = 66, y = 196, side = 'right', roof = true, first = 'TO01', hub = 'TO02', text = 'Nine hundred people and a tin. You could go home.', here = 'You are in Tolcarrow, where you have always been.' },
  hollow = { name = 'The Hollow', pic = 'hollow', x = 134, y = 284, side = 'right', when = 'know_hollow', first = 'HO01', hub = 'HO20', text = 'Where everything washed to that ever went off the end of the quay.', here = 'You are at the Hollow. You can hear it.' },
  -- two that do not wait: which page they begin with depends on the day
  cart = { name = 'The water cart', pic = 'ct', x = 150, y = 132, side = 'right', when = 'know_cart&!know_line', first = function(S) return S.day < 3 and 'CT01' or 'CT20' end, hub = 'CT30', text = 'It is two days late, and it comes this way. Loveday would like to know.', here = 'You are at the cart.' },
  patience = { name = 'The Patience', pic = 'lb', x = 236, y = 326, side = 'right', when = 'know_patience&!know_line', first = function(S) return S.day < 5 and 'LB01' or 'LB30' end, hub = 'LB40', text = 'The wreck that the lifeboat was going out to, on the night that Jory was lost.', here = 'You are at the wreck of the Patience.' },
  sow = { name = 'Farther Sow', pic = 'sow', x = 216, y = 164, side = 'right', first = function(S) return B.value('sow_missed') ~= 0 and 'FS40' or S.day < 3 and 'FS01' or 'FS50' end, hub = 'FS40', text = function() return T.with('merrin') and 'A lighthouse on a rock. Merrin kept the light there for eleven years.' or 'A lighthouse on a rock. Hedra says there is somebody still up there.' end, here = 'You are at Farther Sow.' },
  anchors = { name = 'The Anchors', pic = 'anchors', x = 288, y = 226, side = 'right', first = 'AN01', hub = 'AN03', text = 'Three hundred of them, and a chain to each. It is slow going.', here = 'You are in among the anchors.' },
  ribs = { name = 'The Ribs', pic = 'ribs', x = 352, y = 118, side = 'right', roof = true, first = 'RB01', hub = 'RB10', text = 'A market town with a gate, a toll, and a book with everybody in it.', here = 'You are at the Ribs.' },
}
D.legs = { ['town hollow'] = 2, ['town sow'] = 4, ['hollow sow'] = 3, ['sow anchors'] = 4, ['anchors ribs'] = 4, ['hollow anchors'] = 7, ['town anchors'] = 8, ['sow ribs'] = 14, ['hollow ribs'] = 16, ['town ribs'] = 18,
  ['town cart'] = 2, ['hollow cart'] = 3, ['cart sow'] = 3, ['cart anchors'] = 6, ['cart ribs'] = 16, ['cart patience'] = 5,
  ['town patience'] = 5, ['hollow patience'] = 4, ['sow patience'] = 6, ['anchors patience'] = 4, ['patience ribs'] = 6 }
function D.dry(S)                              -- not the same page every time
  S.dried = (S.dried or 0) + 1
  local page = S.dried < 2 and 'RD40' or S.dried < 3 and 'RD42' or 'RD43'
  if B.value('rd_drip') == 0 then B.S.flags.rd_drip = 1; return page, 'RD41' end      -- the first time there is a tin under a rock
  return page
end
-- what is met on the way. Each only once
local function once(k) if B.value(k) == 0 then B.S.flags[k] = 1; return true end return false end
function D.road(S, from, to)
  if B.value('jory_mask') == 0 then B.S.flags.rd_first = 1; return 'RD08' end
  if not T.with('merrin') and to ~= 'town' and to ~= 'sow' and (to == 'ribs' or S.day > 2) then return 'FS70' end      -- you have gone past her, and she has come after you
  if once('rd_first') then return 'RD01' end
  if S.hour >= 17 and once('rd_dusk') then return 'RD30' end
  if not S.short and S.water > 0 and S.water < 2 * T.heads() and once('rd_drip') then return 'RD41' end      -- nearly dry. When it is quite dry D.dry says so first
  if once('rd_pillar') then return 'RD10' end
  if B.value('sow_done') ~= 0 and once('rd_wardrobe') then return 'RD20' end
  if S.hour >= 15 and once('rd_dusk') then S.hour = math.max(S.hour, 18); return 'RD30' end
  return nil
end
function D.camp(S)                              -- the place is said once a night
  local f, k = B.S.flags, S.day * 10 + #S.at
  f.camp_back = f.camp_was == k and 1 or 0; f.camp_was = k
  return T.with('merrin') and 'CA02' or 'CA01'
end
function D.night(S)
  if B.value('night_a') == 0 then return T.with('merrin') and 'NI05' or 'NI01' end
  if T.with('merrin') and B.value('night_lit') + B.value('night_dark') + B.value('night_half') == 0 then return 'NI05' end
  return 'NI12'
end

------------------------------------------------------------------ things
local G = setmetatable({}, { __index = function(t, k) local b = type(k) == 'string' and k:match('^(%w+)_of_%w+$'); return b and rawget(t, b) end })      -- a second handbell, for somebody who has changed their trade
D.goods = G
function C.wait(n) return n == 'hedra' and B.S.at:sub(1, 2) == '1B' and B.value('join_hedra') == 0 end      -- not until she says so, on 1B05
D.grows = C                                    -- who can be changed, and to what: turn.lua
G.bell = { name = 'The fog bell', low = 'the fog bell', kind = 'Bell', slot = 'arm', price = 8, pic = 'lbell', skill = 'bell', about = 'Bell: {bell} harm, a shove, and a friend mends {chime}.', short = '{bell} harm, and a shove', facts = { '{bell} harm', 'Reach 1', 'Voice' },
  text = { 'It hung on a nail by the harbor lamp so long that people had stopped seeing it.', 'A blow with it shoves a foe one square, and whichever of you needs it most hears it, and mends {chime}.' } }
G.bell2 = { name = 'A handbell', low = 'the handbell', kind = 'Bell', slot = 'arm', price = 8, pic = 'lbell', skill = 'bell', about = 'Bell: {bell} harm, a shove, and a friend mends {chime}.', short = '{bell} harm, and a shove', facts = { '{bell} harm', 'Reach 1', 'Voice' },
  text = { 'Tolcarrow gave it to you when you were twelve. There was a meeting first, and a vote.', 'A blow with it shoves a foe one square, and whichever of you needs it most hears it, and mends {chime}.' } }
G.harpoon = { name = 'Hedra’s harpoon', low = 'the harpoon', kind = 'Harpoon', slot = 'arm', price = 12, pic = 'lharpoon', skill = 'throw', about = 'Throw: {throw} harm from 3 squares, then pull or rip.', short = '{throw} harm, pull or rip', facts = { '{throw} harm', 'Reach 3', 'Brawn' },
  text = { 'She had four of them. One is in the hall, over the door, and one is in the Reeve’s umbrella stand. She does not say where the fourth is.', 'When it lands you have the line. Pull, and they come one square nearer. Or rip it out, for {rip} more harm.' } }
G.harpoon2 = { name = 'A harpoon', low = 'the harpoon', kind = 'Harpoon', slot = 'arm', price = 10, pic = 'lharpoon', skill = 'throw', about = 'Throw: {throw} harm from 3 squares, then pull or rip.', short = '{throw} harm, pull or rip', facts = { '{throw} harm', 'Reach 3', 'Brawn' },
  text = { 'Hedra had it made for you when you were fifteen. She said it had been lying about.', 'When it lands you have the line. Pull, and they come one square nearer. Or rip it out, for {rip} more harm.' } }
G.staff = { name = 'A lamp staff', low = 'the lamp staff', kind = 'Lamp', slot = 'arm', price = 8, pic = 'lstaff', skill = 'lamp', about = 'Lamp: {lamp} harm from 2 squares, and they burn.', short = '{lamp} harm, and burns', facts = { '{lamp} harm', 'Reach 2', 'Wits' },
  text = { 'You made it yourself. The Reeve has asked you to keep it away from the curtains.', 'Whoever it hits goes on burning for 2 rounds. If they are standing in oil, the oil goes up.' } }
G.staff2 = { name = 'The boathook lamp', low = 'the boathook lamp', kind = 'Lamp', slot = 'arm', price = 8, pic = 'lstaff', skill = 'lamp', about = 'Lamp: {lamp} harm from 2 squares, and they burn.', short = '{lamp} harm, and burns', facts = { '{lamp} harm', 'Reach 2', 'Wits' },
  text = { 'A small brass lamp on the end of a boathook. Merrin keeps the glass so clean that you have to look for it.', 'Whoever it hits goes on burning for 2 rounds. If they are standing in oil, the oil goes up.' } }
G.lead = { name = 'Lead and shield', low = 'the shield', kind = 'Shield', slot = 'arm', price = 8, pic = 'llead', skill = 'lead', guard = 2, about = 'Strike: {lead} harm.', short = '{lead} harm, Guard 2', facts = { '{lead} harm', 'Reach 1', 'Guard 2' },
  text = { 'The lead is off a sounding line. The shield is the lid of the old school desk, and it has your name on it, spelled wrong.' } }
-- what the later trades carry
G.knife2 = { name = 'A short knife', low = 'the short knife', kind = 'Knife', slot = 'arm', price = 6, pic = 'lknife', skill = 'knife', about = 'Knife: {knife} harm, or {sneak} from hiding.', short = '{knife} harm, more hidden', facts = { '{knife} harm', 'Reach 1', 'Grace' },
  text = { 'You found it. It was in somebody’s belt at the time.', 'From hiding it does {sneak}, and cannot miss.' } }
G.bucket = { name = 'A bucket', low = 'the bucket', kind = 'Bucket', slot = 'arm', price = 6, pic = 'lbucket', skill = 'douse', about = 'Douse: {douse} harm from 3 squares, and it leaves brine.', short = '{douse} harm, and leaves brine', facts = { '{douse} harm', 'Reach 3', 'Wits' },
  text = { 'It is empty until you ask it. It is only ever brine, or there would be a queue.', 'Whoever it hits is standing in brine afterward.' } }
G.mallet = { name = 'A mallet', low = 'the mallet', kind = 'Mallet', slot = 'arm', price = 8, pic = 'lmallet', skill = 'crack', about = 'Crack: {crack} harm, then the arm or the leg.', short = '{crack} harm, arm or leg', facts = { '{crack} harm', 'Reach 1', 'Brawn' },
  text = { 'It is for putting things back in. The other thing is the same movement.', 'When it lands you choose. The arm, and they hit 3 less hard. The leg, and they walk 1 square at a time.' } }
G.boathook = { name = 'A boathook', low = 'the boathook', kind = 'Pole', slot = 'arm', price = 6, pic = 'lboathook', skill = 'hook', about = 'Boathook: {hook} harm from 2 squares, and it is easier for a friend.', short = '{hook} harm, and hooks them', facts = { '{hook} harm', 'Reach 2', 'Wits' },
  text = { 'You have used it mainly for pointing.', 'The next friend to try anything on whoever it hits finds it 3 easier.' } }
G.vane = { name = 'A weathervane', low = 'the weathervane', kind = 'Weathervane', slot = 'arm', price = 8, pic = 'lvane', skill = 'spark', about = 'Spark: {spark} harm from 3 squares, and {jump} to whoever is beside them.', short = '{spark} harm, and it jumps', facts = { '{spark} harm', 'Reach 3', 'Nerve' },
  text = { 'It was struck off the roof of the school. You had only gone up to ask it something.', 'It jumps to every foe beside the one it hits. When it has done the most that it can do, it does it again.' } }
G.wraps = { name = 'Two rolls of sailcloth', low = 'the sailcloth', kind = 'For the hands', slot = 'arm', price = 4, pic = 'lwraps', skill = 'fist', about = 'Fist: {fist} harm, and harder each time.', short = '{fist} harm, then more', facts = { '{fist} harm', 'Reach 1', 'Brawn' },
  text = { 'They go round the knuckles. It is the other person you are thinking of.', 'Each blow on the same foe does 2 more than the last, for three of them.' } }
G.axe = { name = 'A boarding axe', low = 'the axe', kind = 'Axe', slot = 'arm', price = 8, pic = 'laxe', skill = 'hew', about = 'Hew: {hew} harm, and they are 2 easier to hit from then on.', short = '{hew} harm, and opens them', facts = { '{hew} harm', 'Reach 1', 'Brawn' },
  text = { 'For getting on to other people’s ships, and explaining yourself there.', 'Whoever it hits is 2 easier to hit for the rest of the fight, and it can be done twice.' } }
G.gaff = { name = 'A gaff', low = 'the gaff', kind = 'Pole', slot = 'arm', price = 6, pic = 'lgaff', skill = 'trip', about = 'Trip: {trip} harm from 2 squares, and they cannot walk.', short = '{trip} harm, and trips', facts = { '{trip} harm', 'Reach 2', 'Grace' },
  text = { 'It is for fish, who have never been asked.', 'Whoever it hits cannot walk on their next turn.' } }
G.knife = { name = 'A flensing knife', low = 'the knife', kind = 'Knife', slot = 'arm', price = 6, pic = 'lknife', skill = 'cut', about = 'Cut: {cut} harm, and once a turn a hit gives the action back.', short = '{cut} harm, twice', facts = { '{cut} harm', 'Reach 1', 'Grace' },
  text = { 'It has been sharpened so often that it is mostly handle.', 'Once a turn, when it hits, that blow costs no action.' } }
local function oilcloth(whose) return { name = 'Oilcloth', low = 'the oilcloth', kind = 'A coat', slot = 'worn', price = 4, pic = 'loilcloth', guard = 2, burns = true, short = 'Guard 2. It burns', facts = { 'Guard 2', 'It burns' },
  text = { whose, 'It keeps out the wind and most knives. Fire does 1 more harm to anybody inside it.' } } end
G.coat1 = oilcloth('It was on the peg next to the empty one. The Reeve has sewn your name in it, twice.')
G.coat2 = oilcloth('It has been to the ice and back nine times. It is a good deal stiffer than Hedra is.')
G.coat3 = oilcloth('It is the one that he went out in.')
G.coat4 = oilcloth('It was on the back of the door at Farther Sow, under a man’s one.')
G.stays = { name = 'Whalebone stays', low = 'the stays', kind = 'Armor', slot = 'worn', price = 10, pic = 'lstays', guard = 3, short = 'Guard 3', facts = { 'Guard 3', 'Does not burn' },
  text = { 'You cannot slouch in them, or be stabbed in them to speak of.', 'Hedra will not have them near her. She does not say why.' } }
G.brass = { name = 'Diver’s brass', low = 'the brass', kind = 'Armor', slot = 'worn', price = 16, pic = 'lbrass', guard = 6, move = 2, short = 'Guard 6. Two squares a walk', facts = { 'Guard 6', 'Two squares a walk' },
  text = { 'Everything that is said to you in it sounds like good news from a long way off.', 'Whoever wears it walks two squares, and not three.' } }
G.cork = { name = 'A net cork', low = 'the cork', kind = 'For the cord', slot = 'cord', price = 4, pic = 'lcork', light = true, short = 'Up again, the first time', facts = { 'Once a fight' },
  text = { 'There used to be two gross of these in any shop. They were for holding up a net.', 'The first time its owner goes under in a fight, they come straight up again with 1 life.' } }
G.whistle = { name = 'A bosun’s whistle', low = 'the whistle', kind = 'For the cord', slot = 'cord', price = 6, pic = 'lwhistle', quick = true, short = 'One more action at the start', facts = { 'Once a fight' },
  text = { 'You jump when you hear it, and you have never been in a navy.', 'Its owner has one more action in the first round of every fight.' } }
G.rope = { name = 'A good rope', low = 'the rope', kind = 'A useful thing', price = 4, pic = 'lrope', facts = { 'Helps' },
  text = { 'Sixty feet of it. Hedra has been over it, and has found nothing to say.', 'It is 1 more on the die when a rope would help.' } }
G.hornbutton = { name = 'A horn button', low = 'the horn button', kind = 'For the cord', slot = 'cord', price = 0, pic = 'lbutton', short = 'It does nothing', facts = { 'It does nothing' },
  text = { 'You pulled it off your mother’s good coat when you were ten, or a little before. You have never told her.', 'It does nothing. Keep it.' } }
G.egg = { name = 'An egg', low = 'the egg', kind = 'In your hat', price = 2, facts = { 'Brown' }, text = { 'It is still warm. That may be you.', 'You keep on forgetting that it is there.' } }
G.ring_pask = { name = 'Mrs Pask’s ring', low = 'the ring', kind = 'Not yours', price = 0, facts = { 'Thrown hard' }, text = { '“J. to T. I will be late.” It is done on the inside, with a nail.', 'She said she did not want it back.' } }
G.letter = { name = 'Your mother’s letter', low = 'the letter', kind = 'Not yours', price = 0, facts = { 'Sealed' }, text = { 'It is for the woman at the gate of the Ribs. It has been sealed with the parish seal, which has a fish on it.', 'She said that it says you are expected.' } }
G.bun = { name = 'Half a bun', low = 'the bun', kind = 'Food', price = 0, facts = { 'Three currants' }, text = { 'It was Dot’s. A Caller would not take it.', 'It is getting harder. It would still be kind of you to offer it to somebody.' } }
G.lastrain = { name = 'The last of the rain', low = 'the last of the rain', kind = 'Tied shut', price = 0, facts = { 'Eight drams' }, text = { 'It is the last rain that ever fell on Tolcarrow, in a jar, in a sock.', 'It is not for drinking. It is only that you could.' } }
G.hedra_ring = { name = 'Hedra’s ring', low = 'Hedra’s ring', kind = 'Not yours', price = 0, facts = { 'Nine days' }, text = { '“Dropped,” said the label. “From a height. On purpose.”', 'She does not know that you have it.' } }
G.fish = { name = 'A fish', low = 'the fish', kind = 'In a cup', price = 0, facts = { 'It goes around' }, text = { 'It is as long as a fingernail. As far as anybody knows there is not another in the world.', 'Jory is carrying it. His hands are cold in any case.' } }
G.bandage = { name = 'A bandage', kind = 'For the bag', price = 3, bag = 'bandage', facts = { '{bandage} life' }, text = { 'A sheet, once. It has somebody’s initials on it.', '{bandage} life back in a fight, or 9 out of one, and it closes a wound. No use to anybody made of oak.' } }
G.pitch = { name = 'Nails and pitch', kind = 'For the bag', price = 3, bag = 'pitch', facts = { '{pitch} life' }, text = { 'For boats, and for people who used to be the front of one.', '{pitch} life back in a fight, or 12 out of one, for anybody made of oak.' } }
G.oil = { name = 'A flask of oil', kind = 'For the bag', price = 3, bag = 'oil', facts = { 'Reach 3' }, text = { 'Throw it, and five squares are slippery. Put a light to it, and five squares are on fire.' } }
G.salt = { name = 'A bag of salt', kind = 'For the bag', price = 2, bag = 'salt', facts = { 'Reach 3' }, text = { 'You are standing on forty miles of it. This is the clean kind.', 'The drowned will not cross it, and it puts out fire.' } }
D.kit = { you = { arm = 'bell2', worn = 'coat1' }, hedra = { arm = 'harpoon', worn = 'coat2' }, jory = { arm = 'bell', worn = 'coat3' }, merrin = { arm = 'staff2', worn = 'coat4' } }
D.bag = { bandage = 2, pitch = 0, oil = 0, salt = 0 }
D.bagged = { bandage = { 'one bandage', '% bandages' }, pitch = { 'nails and pitch, enough for once', 'nails and pitch, enough for %' }, oil = { 'one flask of oil', '% flasks of oil' }, salt = { 'one bag of salt', '% bags of salt' } }
-- a picture that is no longer true
B.hook.plate = function(p)
  if p == 'hollow' and B.S and (B.S.flags.killed_ho or 0) ~= 0 then return 'hollow0' end
  local f = B.S and B.S.flags or {}
  if p == 'anchors' and T.S and not T.with('merrin') then return 'anchors3' end
  if p == 'lantern' and (f.glass_gone or 0) ~= 0 then return '' end      -- there is no beam without the glass
  if p == 'sow' and ((f.glass_gone or 0) ~= 0 or B.S and B.S.at == 'FS50') then return 'sow0' end
  if p == 'ct' and (f.bess_out or f.bess_dead) then return f.bess_dead and 'ct0' or 'ct1' end      -- the cart and the wreck, as you left them
  if p == 'ct' and T.S and T.S.day > 2 and not f.robbed_bess then return 'ct0' end
  if p == 'lb' and (f.patience_down or f.patience_missed or T.S and T.S.day > 4 and not f.patience_done and not f.patience_left) then return 'lb0' end
  if p == 'lb' and f.patience_done then return 'lb1' end
  if T.S and T.with('merrin') then             -- as many people in the picture as there are on the road
    if p == 'road3' then return 'road4' elseif p == 'pillar' then return 'pillar4' end
  end
end
D.they = { hedra = 'she', jory = 'he', merrin = 'she', ruan = 'he', tull = 'he', intent = 'she' }
D.known = { reeve = 'The Reeve', pask = 'Mrs Pask', ott = 'Mrs Ott', tull = 'Captain Tull' }      -- whoever does not walk with you, or not yet
D.who = { bailiff = 'The Bailiff' }             -- people who can be asked, and have no mask to show
D.shops = {
  tidy = { title = 'Tidy and Son', goods = { 'bandage', 'pitch', 'oil', 'salt', 'rope', 'cork', 'knife', 'gaff' },
    says = '“Take your time,” says Mr Tidy, keeping an eye on the lane.', buys = '“I could give you half,” says Mr Tidy. He is sorry about it, but he could.', nothing = 'You have nothing loose to sell. What people have on is theirs until they take it off.' },
  bole = { title = 'Mrs Bole’s stall', goods = { 'bandage', 'pitch', 'oil', 'salt', 'whistle', 'axe', 'stays', 'brass' },
    says = 'It is eggs at the front, and other things at the back. “You buy it, it’s yours,” says Mrs Bole.', buys = '“Half,” says Mrs Bole. She does not say half of what.', nothing = 'You have nothing loose to sell. What people have on is theirs until they take it off.' },
}

------------------------------------------------------------------ things that are said aloud
D.says = { ott = { { '*', 'TO47' } } }
D.names = { constance = 'The Constance. Hedra said it in her sleep, at camp. It is a ship.' }
D.names_none = 'Some things out here answer to a name and to nothing else. When you hear one, it is kept on this page.'
D.names_not = 'On the Flood nobody writes them down for you. You will have to remember, like everybody else.'
D.fights = C.fights

------------------------------------------------------------------ how it is done
local L = {}
D.lessons = L
D.lesson_order = { 'water', 'place', 'walking', 'odds', 'stats', 'penny', 'asking', 'shop', 'party', 'camp', 'names', 'fights' }
L.water = { title = 'Water', words = 'water,dram,drams,money,drink,thirst', text = 'Water is what you walk on, and what you pay with. The chart says how much a walk takes. If the jar runs dry on the way, each of you loses life.', more = 'A night’s sleep takes a dram for each of you. Without it you get much less life back, and no wound closes. Thirst never kills, but it can leave you with one life. There is always more water somewhere. Places tell you, and so do people, if you ask how they manage.' }
L.place = { title = 'Reading a place', words = 'place,picture,number,numbers,look', text = 'The numbers on a picture are the numbers in the list. Tap either.', more = 'Party and Chart are always at the foot, and so is Camp, where there is room to put one. The heading of any page opens the rest.' }
L.walking = { title = 'Walking', words = 'walk,walking,chart,map,distance,hour,hours', text = 'Tap a place to see how far it is and what it costs. Nothing is spent until you walk.' }
L.odds = { title = 'Odds, and the die', words = 'odds,die,dice,roll,throw,check,number,chance', text = 'What you are good at is added to the die, and so is anybody or anything that helps. The black squares are the numbers that will do.', more = 'A 20 always does, and brings a penny with it. A 1 never does, and costs you 2 Life. No failure is the end of anything. It takes longer, or it costs something, or another door opens.' }
L.stats = { title = 'What you are good at', words = 'stat,stats,good,five,dots,skill,strong', show = 'stats', text = 'There are five things, and nobody has all of them. The dots on somebody’s page say how much they have of each.', more = 'Tap the dots, on anybody’s page, to read what the five are like. A trade leans on two of them.' }
L.penny = { title = 'Pennies', words = 'penny,pennies,again,luck', text = 'A penny buys one more throw of the die, after a bad one. You can carry three.' }
L.asking = { title = 'Asking about a word', words = 'ask,asking,word,words,type,question', text = 'Anybody who lets you can be asked about anything. Type one word, or a name. Small slips are forgiven, but not on the Flood.', more = 'What one person will not say, another one might.' }
L.shop = { title = 'Buying and selling', words = 'shop,buy,sell,stall,price,gear', text = 'Tap a thing to see what it does. Things go in the bag. Hand them out from the Party page.' }
L.party = { title = 'Who has what', words = 'party,gear,weapon,armor,wear,hand,bag,life,guard', text = 'Tap somebody to see what they are good at, and to change what they carry. What is in the hand decides the first blow in a fight.' }
L.camp = { title = 'Making camp', words = 'camp,sleep,night,rest,mend,wound,wounds,bandage,heal', text = 'Talk to people, mend them, and sleep once it is getting dark. If it is not, you can wait.', more = 'Sleep gives 12 life back to each of you, and Breath, and closes wounds. Without a dram each it gives 4.' }
L.names = { title = 'Saying a name', words = 'name,names,say,call,calling', text = 'Some things answer to a name, and to nothing else. You will hear it said once. When you may say something, type it.' }
L.fights = { title = 'Fighting', words = 'fight,fighting,harm,swell,action,actions,brine,oil,fire,foe', text = 'Life and Breath are carried from one fight to the next, and so is an empty bag. Whoever goes under comes out of it with a wound.', more = 'Under the heading of every fight is a page of how it is done. Hold a finger on anything at all to read about it. How hard a blow lands is thrown too, and leans on what somebody is good at. The question mark beside a name shows how far it can go.' }
D.depths = { 'For the story. Water goes twice as far, and foes are gentler. One throw in every scene may be thrown again.', 'The game as meant. Everybody needs water, foes press hard, and whoever goes under is hurt by it.', 'For people who like the board. Less water, harder foes, and no names written down for you.' }

------------------------------------------------------------------ coming back to it
function D.aim(S)                              -- what for, in a line
  if not S.seen.town then return 'It is the morning after you were written in the parish book.' end
  if B.value('met_s') ~= 0 then return 'There is no Sorrel Hythe in the book at the Ribs. There is somebody here with no name, in a coat that you know.' end
  if S.seen.ribs then return 'You are asking after Sorrel Hythe at the Ribs, where everybody is written down.' end
  return 'You are on your way to the Ribs, to look in the toll book for Sorrel Hythe.'
end
local TENS = { 'ten', 'twenty', 'thirty', 'forty' }
function D.left(S) return D.count(41 - S.day) end      -- days to the longest night, in words
function D.count(n)
  if n <= 12 then return T.number(math.max(0, n)) end
  local TEENS = { 'thirteen', 'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen' }
  if n < 20 then return TEENS[n - 12] end
  return TENS[n // 10] .. (n % 10 > 0 and ' ' .. T.WORD[n % 10] or '')
end
function D.journal(S) return 'Kept by you, in pencil. ' .. D.aim(S) .. (S.seen.town and ' It is ' or '') .. (not S.seen.town and '' or S.day == 1 and 'forty' or tostring(41 - S.day)) .. (S.seen.town and ' days to the longest night.' or '') end
D.within = { town = 'in Tolcarrow', hollow = 'at the Hollow', cart = 'at the water cart', patience = 'at the wreck of the Patience', sow = 'at Farther Sow', anchors = 'at the Anchors', ribs = 'at the Ribs' }
local ON_THE_WAY = { RD = true, R2 = true, LA = true }          -- the walk has begun, and S.at is where it leads
function D.recap(S)
  local o, p = {}, B.page()
  local with = {}
  for i = 2, #D.party do with[#with + 1] = T.name(D.party[i]) end
  local s = 'It is ' .. T.clock() .. ' on day ' .. T.number(select(2, T.now())) .. ', and you are ' .. (p.kind == 'camp' and 'camped ' or '') .. ((ON_THE_WAY[B.S.at:sub(1, 2)] or B.S.at == 'CB70' or B.S.at == 'CB71') and 'on the road to ' .. D.places[S.at].name:gsub('^The ', 'the ') or D.within[S.at]) .. ' with ' .. (#with > 1 and table.concat(with, ', ', 1, #with - 1) .. ' and ' or '') .. with[#with] .. '.'
  if p.who then s = s .. ' You were talking to ' .. p.who:gsub('^The ', 'the ') .. '.' end
  o[1] = s
  o[2] = T.cap(D.aim(S))
  o[3] = (S.water == 0 and 'You have no water, and walking without any costs each of you life.' or 'You have ' .. T.number(S.water) .. (S.water == 1 and ' dram' or ' drams') .. ' of water.') .. (T.late() and not D.places[S.at].roof and ' It is dark enough to sleep, once you have camped.' or '')
  return o
end
-- said on the chart when there is not enough left for two hours: one of your own thinks of the nearest that has not been found
function D.thirst(S)
  local n = T.heads()
  if S.depth == 3 or S.water >= 3 * n then return nil end
  local left = '“' .. T.cap(S.water == 0 and 'nothing' or T.number(S.water)) .. ' left,” says '
  local v = B.value
  if S.at == 'town' then
    if v('cist_share') == 0 then return left .. 'Hedra. “You haven’t drawn your share. Loveday will have it down in the book.”' end
    if v('cist_pump') == 0 then return left .. 'Hedra. “That pump sounded wrong to me.”' end
  elseif S.at == 'hollow' then
    if v('rows_done') == 0 then return left .. 'Hedra. “People throw all sorts off a quay. Have a walk along the rows.”' end
  elseif S.at == 'sow' then
    if v('dew2') == 0 then return left .. 'Merrin. “There are still my jars, up there. I shall have to read you the dates.”' end
  elseif S.at == 'anchors' then
    if v('an_water') == 0 then return left .. 'Jory, with his head on one side. “I can hear some.”' end
  end
  if not D.places[S.at].roof then return left .. 'Hedra, and holds the jar up. “If we sleep here there’ll be some in the blankets by morning. There always is, lately.”' end
  if #S.own > 0 then return left .. 'Hedra. “There’s always somebody who will buy a thing, if we sell it.”' end
end
T.D = D
return D
