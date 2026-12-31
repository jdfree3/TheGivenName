-- What Act One adds: places, people, things and fights. prebuild.py copies it in as act.lua,
-- and day.lua ends by handing its own tables to this.
local F, T, B, Bo = require('fight'), require('trip'), require('book'), require('boss')
local K, MOVES = F.KIND, require('read').MOVES
return function(D, C)
D.faces.tull = 'ftull'
D.faces.trewin = 'ftrewin'
D.faces.hobb = 'fhobb'
D.faces.pip = 'fpip'
D.faces.ansty = 'fansty'
D.faces.carlyon = 'fcarlyon'
D.faces.wenna = 'fwenna'
D.faces.ruan = 'fruan'
D.faces.intent = 'fintent'
D.faces.senara = 'fsenara'
D.faces.cam = 'fcam'
D.faces.keir = 'fkeir'
D.faces.sayle = 'fsayle'
D.faces.trice = 'ftrice'
D.faces.bodilly = 'fbodilly'
D.faces.lisk = 'flisk'
D.faces.wilmot = 'fwilmot'
D.faces.shelf = 'fshelf'
D.faces.strangerb = 'fstrangerb'
D.faces.strangerc = 'fstrangerc'

------------------------------------------------------------------ who walks with you now
local make = C.make
function C.make(me, level)
  make(me, level)
  C.person('tull', { name = 'Tull', title = 'Tull', trade = 'pilot', fig = 11, drawn = 'd', a = { 2, 2, 5, 3, 4 } }, level)
  C.person('ruan', { name = 'Ruan', title = 'Ruan', trade = 'bone', fig = 51, drawn = 'e', a = { 4, 3, 4, 3, 2 } }, level)
  C.person('intent', { name = 'Good Intent', title = 'Good Intent', trade = 'lead', people = 'oak', fig = 52, drawn = 'f', a = { 5, 2, 2, 5, 2 } }, level)
  -- somebody who is in one fight and in no other. He does not get up
  C.person('carlyon', { name = 'Mr Carlyon', title = 'Keeper', trade = 'lamp', fig = 49, a = { 1, 1, 4, 4, 5 } }, level)
  local k = K.carlyon
  k.trade, k.move, k.heavy, k.guard, k.breath, k.does, k.life = 'of the Second Light', 0, true, 12, 6, { 'tea', 'list', 'doze' }, 26 + 2 * level
  k.about = 'Tea: a foe sits a turn out, and after two cups it goes home. The list: {list} life for a friend. Doze: {doze} life for himself.'
  k.dusk = function(S, u)                      -- if they get to him he goes with them, and that is the end of it
    if not u.under then return nil end
    S.over = 'lost'
    return { what = 'goes' }
  end
end
function D.heads()                             -- from five on, Jory goes without. He says so himself (RS93)
  local n = #D.party
  return n > 4 and 3 or n                       -- Ruan and the captain bring their own (HA58, RS93), and she who is oak never did
end
D.never_drinks = { intent = true }
D.kit.tull = { arm = 'boathook2', worn = 'coat5' }
D.kit.ruan = { arm = 'mallet2', worn = 'coat6' }
D.kit.intent = { arm = 'lead2', worn = 'coat7' }
-- before a fight, when there are more than four: what they do if they stay, and what they say either way
D.stays = {
  hedra = { text = 'Keeps watch. 3 more life each.', does = function(S) for _i, u in ipairs(S.units) do if u.side == 1 then u.max, u.hp = u.max + 3, u.hp + 3 end end end,
    comes = 'Hedra has been standing for some time. “I was coming anyway,” she says.', stays = '“I shall hear it if you shout,” says Hedra, and goes and sits where she will hear it.' },
  jory = { text = 'Lends a blanket. 1 more Breath.', does = function(S) for _i, u in ipairs(S.units) do if u.side == 1 and u.breath then u.breath = u.breath + 1 end end end,
    comes = 'Jory gets up, and most of the wet gets up with him.', stays = '“I’ll wait here,” says Jory. “I’m quite good at it.”' },
  merrin = { text = 'Fills a flask. 1 more oil.', does = function(S) S.bag.oil = (S.bag.oil or 0) + 1 end,
    comes = 'Merrin already has the lamp lit. She had been hoping you would say so.', stays = 'Merrin puts a light on a stone, on the side that you will be coming back from.' },
  ruan = { text = 'Boils a bandage. 1 more.', does = function(S) S.bag.bandage = (S.bag.bandage or 0) + 1 end,
    comes = '“Is it far?” says Ruan. He has his bag on his shoulder already.', stays = '“I’ll put some water on,” says Ruan. He does not say what for.' },
  intent = { text = 'Looks behind you. 1 more Guard.', does = function(S) for _i, u in ipairs(S.units) do if u.side == 1 then u.splint = (u.splint or 0) + 1 end end end,
    comes = '“I shall go in front,” says Good Intent. “I have had the practice.”', stays = '“Then I will look behind,” says Good Intent, very much pleased.' },
  tull = { text = 'Draws a chart. You start faster.', does = function(S) S.fair = true end,
    comes = 'Captain Tull does up all of his buttons, and asks which of you is in charge.', stays = '“Somebody ought to have the watch,” says Captain Tull, and turns around, to face the road.' },
}

------------------------------------------------------------------ the chart
table.insert(D.order, 'resolve')
D.places.resolve = { name = 'The Resolve', pic = 'rs', x = 420, y = 44, side = 'left', roof = true, when = 'know_line', first = 'RS01',
  hub = function() return T.with('tull') and 'RS95' or 'RS10' end,
  text = 'A warship, standing on the bottom. She has a glass, and is glad of somebody for dinner.', here = 'You are aboard the Resolve. She leans.' }
table.insert(D.order, 'light2')
D.places.light2 = { name = 'The Second Light', pic = 'li', x = 404, y = 286, side = 'left', roof = true, when = 'know_line', first = 'LA01', hub = 'LI10',
  text = 'A lighthouse, in the middle of forty miles of black weed. Merrin has written to the keeper every month for eleven years.', here = 'You are at the Second Light. It is warm in here.' }
table.insert(D.order, 'haul')
D.places.haul = { name = 'The Haul Out', pic = 'ha', x = 150, y = 96, side = 'right', roof = true, when = 'know_line', first = 'HA01', hub = 'HA10',
  text = 'The selk live here. They were in the water until the last minute.', here = 'You are at the Haul Out. There is room in the heap.' }
table.insert(D.order, 'gully')
D.places.gully = { name = 'The Drying Line', pic = 'sk', x = 256, y = 58, side = 'right', when = 'know_gully', first = 'SK01', hub = 'SK45',
  text = 'Two hours along the cart tracks. You will smell soap.', here = 'You are in the gully. It is very clean.' }
table.insert(D.order, 'newbottom')
D.places.newbottom = { name = 'Newbottom', pic = 'nb', x = 120, y = 392, side = 'right', roof = true, when = 'know_line', first = 'NB01',
  hub = function() return B.value('nb_done') ~= 0 and 'NB90' or 'NB10' end,
  text = 'Three hundred people, six streets, and cabbages. It is very nice at this time of year.', here = 'You are in Newbottom.' }
table.insert(D.order, 'drop')
D.places.drop = { name = 'The Drop', pic = 'ed', x = 330, y = 400, side = 'left', roof = true, when = 'know_drop', first = 'ED01', hub = 'ED06',
  text = 'Where the Shelf stops. There is a stair. Once you are on it you do not come back this way for some time.', here = 'You are at the top of the stair.' }
D.legs['hollow newbottom'], D.legs['light2 newbottom'], D.legs['town newbottom'], D.legs['ribs newbottom'], D.legs['anchors newbottom'], D.legs['sow newbottom'], D.legs['haul newbottom'], D.legs['resolve newbottom'], D.legs['gully newbottom'] = 4, 6, 6, 7, 6, 7, 7, 9, 8
D.legs['newbottom drop'], D.legs['light2 drop'], D.legs['ribs drop'], D.legs['town drop'], D.legs['anchors drop'], D.legs['resolve drop'], D.legs['haul drop'], D.legs['sow drop'], D.legs['hollow drop'] = 6, 4, 9, 11, 7, 9, 12, 11, 9
D.legs['haul gully'] = 2
for k, h in pairs({ ['town resolve'] = 16, ['town light2'] = 13, ['town gully'] = 7, ['hollow resolve'] = 13, ['hollow light2'] = 8, ['hollow gully'] = 8, ['sow resolve'] = 12, ['anchors gully'] = 7, ['light2 haul'] = 9, ['light2 gully'] = 8, ['gully drop'] = 13 }) do D.legs[k] = h end
D.legs['ribs gully'], D.legs['sow gully'], D.legs['resolve gully'] = 4, 4, 6
D.legs['ribs haul'], D.legs['sow haul'], D.legs['town haul'], D.legs['resolve haul'], D.legs['hollow haul'], D.legs['anchors haul'] = 5, 3, 5, 7, 6, 6
D.legs['ribs light2'], D.legs['anchors light2'], D.legs['resolve light2'], D.legs['sow light2'] = 6, 6, 7, 10
D.legs['ribs resolve'] = 5
D.legs['anchors resolve'] = 9
D.places.town.hub = function() return B.value('know_line') == 0 and 'TO02' or B.value('tb_seen') == 0 and 'TB01' or 'TB10' end
-- how many of the places of this act are behind you. At two something is said on the road, and the well has turned
local function done() local v, n = B.value, 0; for _i, k in ipairs({ 'rs_done', 'ha_done', 'li_done', 'sk_done' }) do if v(k) ~= 0 then n = n + 1 end end return n end
D.places_done = done
function D.knows(k)
  if k == 'well_ready' then return (done() > 1 or T.S.day > 14) and 1 or 0 end
  if k == 'saw_wardrobe' then return B.value('rd_wardrobe') end
  if k == 'thursday' then return T.S.day % 7 == 1 and 1 or 0 end      -- the first day was one
  if k == 'ho_met' then return B.value('saw_blank') end      -- the Bailiff at the Hollow has written to the one at the Drop
  if k == 'bess_known' then return B.value('bess_home') + B.value('bess_lost') + B.value('bess_alone') end
  if k == 'over_four' then return #T.D.party > 4 and 1 or 0 end
end
function D.fire() return B.value('know_line') ~= 0 end      -- from here on there is a fire everywhere, and everybody is at it
local camp, night = D.camp, D.night
-- their pages in RG, when they have had enough of you, and when they have come to trust you
local ENOUGH = { hedra = 'RG11', jory = 'RG21', merrin = 'RG31', ruan = 'RG41', tull = 'RG51', intent = 'RG61' }
local TRUSTS = { hedra = 'RG71', jory = 'RG72', merrin = 'RG73', ruan = 'RG74', tull = 'RG75', intent = 'RG76' }
function D.camp(S)
  local v = B.value
  for _i, n in ipairs(D.party) do if ENOUGH[n] and T.regard(n) <= -T.TRUST and v('out_' .. n) == 0 then return ENOUGH[n] end end
  if T.late() and S.gave ~= S.day then
    for _i, n in ipairs(D.party) do if TRUSTS[n] and T.regard(n) >= T.TRUST and v('gift_' .. n) == 0 and v('own_hedra_ring') == 0 then S.gave = S.day; return TRUSTS[n] end end
  end
  local where = camp(S)
  return D.fire() and 'CB01' or where
end
-- one thing a night, while there are any. What is missed is missed
function D.night(S)
  if not D.fire() then return night(S) end
  local v = B.value
  if done() > 0 and v('sq_found') == 0 then return 'CB60' end
  if #D.party > 4 and v('night_rota') == 0 then return 'CB68' end
  if v('own_mitten') == 0 and v('night_found') ~= 0 then return 'CB66' end
  if (S.went or 0) > 2 and v('night_dream') == 0 then return 'CB69' end
  return 'NI12'
end
D.places.ribs.hub = function() return B.value('know_line') ~= 0 and '2A30' or 'RB10' end
D.within.resolve, D.within.light2, D.within.haul, D.within.gully, D.within.newbottom, D.within.drop = 'aboard the Resolve', 'at the Second Light', 'at the Haul Out', 'at the Drying Line', 'in Newbottom', 'at the Drop'
local way = D.way
function D.way(S, at)
  local a, n = at:sub(1, 2), tonumber(at:sub(3))
  if a == '2A' then if n == 33 then return 22, -1 end return nil end
  if a == 'LA' or a == 'RD' and n >= 40 and n < 44 and S.at == 'light2' and B.value('weed_water') == 0 then return math.max(S.left or 5, S.hour - 2) end      -- it is on the way there, and so is a jar that gives out before it
  if a == 'LI' then
    if n == 58 then return 2, 0 elseif n == 36 or n == 37 then return S.hour >= 22 and 2 or nil, S.hour >= 22 and 1 or 0
    elseif n == 48 or n == 55 then return 1, 1 elseif n == 54 then return 23 end
    return nil
  end
  if a == 'HA' then
    if n >= 41 and n <= 50 or n == 69 or n == 72 or n == 73 then return 4, 1
    elseif n >= 51 and n <= 53 then return 5, 1
    elseif n == 70 then return 23 end
    return nil
  end
  if a == 'NB' then
    if n == 40 or n == 41 then return 2, 1 elseif n >= 42 and n <= 45 then return 3, 1 elseif n >= 50 and n <= 62 or n == 64 then return 4, 1 end
    return nil
  end
  if a == 'ED' then
    if n == 32 then return 23 elseif n == 40 then return 4 elseif n > 40 and n < 50 or n == 54 then return 6 end
    return nil
  end
  if a == 'CB' and n >= 60 and n < 70 then return 2 end
  if a == 'R2' or a == 'CB' and n >= 70 then local out = S.left or S.hour; return math.max(out, math.min(S.hour, (out + S.hour + 1) // 2)) end
  if a == 'RS' then
    if n == 58 or n == 61 then return 1, n == 61 and 1 or 0
    elseif n >= 62 and n <= 64 or n >= 97 then return 2, 1
    elseif n == 70 or n == 72 or n == 74 then return 3, 1
    elseif n == 76 then return 4
    elseif n == 77 then return 7 end
    return nil
  end
  return way(S, at)
end
local road = D.road
-- once each, and one a walk. { page, how long a walk it wants, whether it may happen yet }
local MEET = {
  { 'R205', 3 }, { 'R220', 3 }, { 'R209', 2, function() return T.S.water > 0 end }, { 'R201', 4, function() return B.value('told_family') == 0 and B.value('nb_done') == 0 end },
  { 'R230', 4 }, { 'R210', 3, function() return B.value('promised_glass') ~= 0 or D.places_done() > 0 end }, { 'R240', 2, function() return D.places_done() > 1 and T.S.water > 0 end }, { 'R242', 2 } }
function D.road(S, from, to)
  if B.value('know_line') == 0 then return road(S, from, to) end
  if D.places_done() > 1 and B.value('called') == 0 then return 'CB70' end
  local h = T.leg(from, to)
  S.met = S.met or {}
  for _i, q in ipairs(MEET) do if not S.met[q[1]] and h >= q[2] and (not q[3] or q[3]()) then S.met[q[1]] = true; return q[1] end end
  return nil
end
local plate = B.hook.plate
-- also wanted: campz campa campb campc campd campe campf campg
function B.hook.plate(p)
  if p == 'road3' and #D.party > 4 then return '' end      -- more than that are not in any picture of the road
  if p == 'li' and B.value('lit_second') ~= 0 then return 'li1' end
  if p == 'campz' then                         -- whoever is at the fire is in the picture of it
    local n = (T.with('tull') and 1 or 0) + (T.with('ruan') and 2 or 0) + (T.with('intent') and 4 or 0)
    return n > 0 and 'camp' .. ('abcdefg'):sub(n, n) or p
  end
  return plate(p)
end

------------------------------------------------------------------ things
local G = D.goods
G.boathook2 = { name = 'The captain’s boathook', low = 'the boathook', kind = 'Pole', slot = 'arm', price = 6, pic = 'lboathook', skill = 'hook', about = G.boathook.about, short = G.boathook.short, facts = G.boathook.facts,
  text = { 'It has a brass end, and the other end is brass as well. He has never been sure which of them is for the boat.', 'The next friend to try anything on whoever it hits finds it 3 easier.' } }
G.coat5 = {}
for k, v in pairs(G.coat4) do G.coat5[k] = v end
G.coat5.name, G.coat5.low, G.coat5.text = 'A dress coat', 'the dress coat', { 'It has twenty four buttons, and every one of them has been done up every morning for eleven years.', 'It keeps out the wind and most knives. Fire does 1 more harm to anybody inside it.' }
G.flags = { name = 'A list of flags', low = 'the list', kind = 'In your coat', price = 0, facts = { 'In colored ink' }, text = { 'It says what each of the flags means. The last one on the list is new. It says, “How are you getting on?”', 'He puts up a lamp at night, and you can answer it.' } }
G.paperboat = { name = 'A paper boat', low = 'the paper boat', kind = 'In your coat', price = 0, facts = { 'The right way up' }, text = { 'It was a page of the log. There is some of a Wednesday on one side of it.', 'It is for if it comes.' } }
G.mallet2 = { name = 'Ruan’s mallet', low = 'the mallet', kind = 'Mallet', slot = 'arm', price = 8, pic = 'lmallet', skill = 'crack', about = G.mallet.about, short = G.mallet.short, facts = G.mallet.facts,
  text = { 'The head is wrapped in flannel, so that it does not sound like anything.', 'When it lands you choose. The arm, and they hit 3 less hard. The leg, and they walk 1 square at a time.' } }
G.lead2 = { name = 'A hatch cover', low = 'the hatch cover', kind = 'Shield', slot = 'arm', price = 8, pic = 'llead', skill = 'lead', guard = 2, about = G.lead.about, short = G.lead.short, facts = G.lead.facts,
  text = { 'It is off the boat that she was on the front of. She says that somebody ought to have it.' } }
for id, q in pairs({ coat6 = { 'A guernsey', 'the guernsey', 'Somebody in Tolcarrow knitted it for him, the first winter. It has been let out twice.' }, coat7 = { 'A coat of varnish', 'the varnish', 'Seven coats, in fact. The last of them was eleven years ago.' } }) do
  G[id] = {}
  for k, v in pairs(G.coat4) do G[id][k] = v end
  G[id].name, G[id].low, G[id].text = q[1], q[2], { q[3], G.coat4.text[2] }
end
for id, q in pairs({
  key = { 'A front door key', 'the key', 'It fits every house in Newbottom. They bought the locks in one lot.', 'You have been told to come in and not to knock.' },
  cabbage = { 'A cabbage', 'the cabbage', 'It was grown on the bottom of the sea. It is the ninth best one.', 'They were quite open about that.' },
  pen = { 'Her second best pen', 'the pen', 'It is in a cork. She has had it since she was made Reeve.', 'It is for writing down what it says.' },
  scarf2 = { 'A scarf with no name in it', 'the scarf', 'It is just like yours. She had it in the cupboard, folded very small.', 'It is for if you should run into them again.' },
  mitten = { 'A blue mitten', 'the mitten', 'It would fit a child of six. It has your name in it, twice.', 'It has been a long way.' },
}) do G[id] = { name = q[1], low = q[2], kind = 'In your coat', price = 0, facts = { 'Not for sale' }, text = { q[3], q[4] } } end
D.shops.hobb = { title = 'Mr Hobb’s stores', goods = { 'bandage', 'pitch', 'oil', 'salt', 'rope', 'cork', 'whistle', 'axe' },
  says = '“Sign for it there,” says Mr Hobb, “and there, and then I shall want the water.”', buys = '“We don’t need one,” says Mr Hobb. “But I could write it in. It would be something to write.” It comes to half.', nothing = D.shops.bole.nothing }

------------------------------------------------------------------ the middle watch: each has come for one of you
local function some(S, fn) for _i, u in ipairs(S.units) do if fn(u) then return true end end return false end
local function is_theirs(_S, u, t) return t.want == u.id end
local function want(n)                         -- the hands have come for the others, in order, and the Bosun for you
  return function(S, f)
    local k, m = 0, 0
    for _i, o in ipairs(S.units) do if o.kind == f.kind then k = k + 1; if o == f then break end end end
    for _i, o in ipairs(S.units) do if o.side == 1 and (o.kind == 'you') == n then m = m + 1; if m == k then f.want = o.id end end end
    if not f.want then f.gone = 'left' end
  end
end
local function quiet(text) return { text = text, near = 2, when = is_theirs, pass = function(_S, _u, t) t.knows = true end, yes = 'untrue_w' } end
MOVES.hand, MOVES.bosun = 'relieves,signs', 'relieves,signs'
K.captain = { side = 0, fig = 11, person = true, name = 'Captain Tull', there = 'He is at the wheel, in his dressing gown. The ship is not going anywhere.' }
K.hand = Bo.relief({ fig = 4, name = 'a Hand', family = 'hands', life = 26, guard = 12, atk = 5, move = 2, drowned = true, start = want(false),
  says = {
    Bo.report('line', 'Report: the line has not moved.', function() return true end),
    Bo.report('hurt', 'Report: somebody is hurt.', function(S) return some(S, function(u) return u.side == 1 and not u.gone and u.hp < u.max end) end),
    Bo.report('below', 'Report: somebody has gone below.', function(S) return some(S, function(u) return u.gone == 'off' end) end),
    Bo.report('sunday', 'Report: one Sunday, it was somebody else.', function() return true end),
    quiet('Report: all is well.'),
  } })
local function satisfied(S)                         -- the Bosun is satisfied. Whoever had gone below comes up again, and they all go
  for _i, u in ipairs(S.units) do if u.side == 1 and u.gone == 'off' then u.gone = nil end end
  for _i, u in ipairs(S.units) do if (u.side == 2 or u.side == 3) and not u.gone then u.side = 2; F.leave(S, u, 'left') end end
end
local LOOKS = { 2, 3, 4 }                      -- how many times he has to be looked at, by depth
K.bosun = Bo.relief({ fig = 30, name = 'the Bosun', family = 'hands', he = true, life = 46, guard = 13, atk = 7, move = 2, drowned = true, start = want(true),
  says = {
    { text = 'Look at the captain, and say nothing.', near = 3, when = function(S, u) return S.looker ~= u.id and S.look_round ~= S.round end,      -- once a round, and somebody else each time
      pass = function(S, u)
        S.looker, S.look_round = u.id, S.round
        S.looks = (S.looks or 0) + 1
        if S.looks >= LOOKS[S.depth] then satisfied(S) end
      end, yes = function(S) return S.looks >= LOOKS[S.depth] and 'looked' or 'look' .. math.min(3, S.looks) end },
    { text = 'Report: she struck an hour before the water went.', near = 3, when = function(S) return S.known end, pass = function(S) S.blown = true; satisfied(S) end, yes = 'struck' },
    { text = 'Report: the line has not moved.', near = 2, when = is_theirs, yes = 'more' },
    quiet('Report: all is well, sir.'),
  } })
C.fights.watch = { id = 'watch', title = 'The middle watch', soft = 0.95, slab = 'cross', shape = { '.####.', '######', '######', '######', '.####.' }, lost = 'RS73', won = 'RS70',
  talked = function(S) return S.blown_w and 'RS74' or 'RS72' end,
  stays = function(S) S.known = B.value('knows_hour') ~= 0 or nil end,
  after = function(S) T.S.blown_w = S.blown or nil end,
  units = { { 'you', 2, 2 }, { 'hedra', 1, 1 }, { 'jory', 1, 3 }, { 'merrin', 0, 2 }, { 'captain', 1, 2 }, { 'bosun', 5, 2 }, { 'hand', 4, 0 }, { 'hand', 4, 4 }, { 'hand', 5, 3 }, { 'barrel', 3, 1 } },
  ground = {} }

D.names.rook = 'The Widow Rook. Captain Tull said it at dinner, once, and moved his glass. It is a storm.'

------------------------------------------------------------------ in the weed: they think that it is deep, and take you by the hand
F.BLOW.leads, F.BLOW.sweeps = true, true
MOVES.wader, MOVES.verger = 'leads', 'sweeps,attends'
K.weed = { side = 0, fig = 50, name = 'Black weed', there = 'It is as high as a church, and it drips.' }
K.wader = Bo.led({ fig = 36, name = 'a Wader', family = 'waders', life = 30, guard = 13, atk = 10, move = 3, hits = 9, swims = true, drowned = true,
  says = {
    { text = 'Hold out a hand.', near = 1, attr = 'voice', dc = function(S, u) return Bo.fast(S, u) and 9 or 15 end, pass = function(S, _u, t) F.leave(S, t, 'left') end, yes = 'hand', no = 'nohand' },
    { text = 'Say that it is not deep.', attr = 'wits', dc = 14, pass = function(_S, _u, t) t.stun = true end, yes = 'shallow', no = 'noshallow' },
  } })
C.fights.wade = { id = 'wade', title = 'Up to the waist', soft = 1.05, lost = 'LA15', won = 'LA14', talked = 'LA13',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 3 }, { 'jory', 2, 3 }, { 'merrin', 1, 1 }, { 'wader', 4, 1 }, { 'wader', 5, 3 }, { 'wader', 4, 4 }, { 'weed', 0, 0 }, { 'weed', 3, 0 }, { 'weed', 5, 1 }, { 'weed', 2, 4 } },
  ground = { fog = { 4, 0, 5, 0, 5, 2, 4, 3, 5, 4 } } }

------------------------------------------------------------------ on the stair: parsons, who have come for somebody, and are early
local SK, N, W = F.SKILL, F.ROLLS, require('words')
N.list, N.doze = { 5, 1, 'voice' }, { 5, 2, 'nerve' }
SK.tea = { name = 'Tea', cost = 1, reach = 2, on = 'foe', attr = 'voice', after = function(S, u, t)
  t.cups = (t.cups or 0) + 1
  F.note(S, t.cups > 1 and 'second' or 'poured', u, t)
  if t.cups > 1 then F.leave(S, t, 'left') else t.stun = true end
end }
SK.list = { name = 'The list', cost = 1, breath = 1, reach = 5, on = 'other', sub = 'Breath 1', fits = function(t) return t.hp < t.max end, after = function(S, u, t) F.note(S, 'listed', u, t, F.mend(S, t, F.number(S, u, 'list'))) end }
SK.doze = { name = 'Doze', cost = 1, on = 'self', sub = 'Himself', ok = function(_S, u) if u.hp >= u.max then return false, 'Unhurt' end return true end,
  after = function(S, u) F.note(S, 'dozed', u, nil, F.mend(S, u, F.number(S, u, 'doze'))) end }
W.PLAIN.poured = '{A} [hold|holds] out a cup to {B}. Nobody has ever done that before. {B} will sit the next turn out, to drink it.'
W.PLAIN.second = '{A} [pour|pours] {B} a second cup. {B} [say|says] that this has been very nice, and that it is a long way, and [go|goes].'
W.PLAIN.listed = '{A} [say|says] {B} over, as if {B} were a light. {n} life back.'
W.PLAIN.dozed = '{A} [shut|shuts] his eyes. It is hard to tell, because they were shut already. {n} life back.'
local function poorly(S, f) for _i, h in ipairs(F.marks(S, f)) do if h.hp * 2 < h.max then return true end end return false end
K.verger = { side = 2, hits = 7, fig = 37, name = 'the Verger', family = 'parsons', life = 30, guard = 14, atk = 9, move = 3, flies = true, he = true,
  plan = function(S, f)
    if not poorly(S, f) then return { what = 'waits', n = (f.wait or 0) + 1 } end
    local t = F.nearest(S, f, F.marks(S, f))      -- he makes room, and the others see to it
    if not t then return { what = 'waits' } end
    local to, can = F.close_in(S, f, t)
    return { what = can and 'sweeps' or 'comes', t = t.id, n = can and F.hard(S, 7) or nil, to = to }
  end,
  do_comes = function() end,
  do_sweeps = function(S, f, it, e)
    local t
    e.n, t, e.instead = F.blow(S, f, S.units[it.t], it.n, 'blunt'); e.t = t.id; e.meant = it.t
    if e.n > 0 and F.up(t) then
      local x, y = t.c - f.c, t.r - f.r
      if math.abs(x) >= math.abs(y) then F.slide(S, t, x > 0 and 1 or -1, 0, 2, f) else F.slide(S, t, 0, y > 0 and 1 or -1, 2, f) end
    end
  end,
  do_waits = function(S, f, _it, e)
    f.wait = (f.wait or 0) + 1
    if f.wait >= F.DEPTH[S.depth].waits then F.leave(S, f, 'left'); e.what = 'kept' end
  end,
  means = function(S, _f, it, fill)
    if it.what == 'sweeps' then return fill('He means to sweep {T} out of the way: {n} harm, and two squares.', S, { T = S.units[it.t], n = it.n }) end
  end,
  says = {
    { text = 'Ask him to come back later.', attr = 'voice', dc = 14, pass = function(S, _u, t) t.wait = (t.wait or 0) + 1; t.stun = true; if t.wait >= F.DEPTH[S.depth].waits then F.leave(S, t, 'left') end end, yes = 'later', no = 'nolater' },
    { text = 'Ask him how she looked, from the road.', near = 3, when = function(S) return not S.asked_road end, pass = function(S, _u, t)
      S.asked_road = true
      for _i, o in ipairs(S.units) do if o.side == 2 and F.up(o) then o.stun = true; if S.lit then o.wait = (o.wait or 0) + 1 end end end
      if S.lit then F.leave(S, t, 'left') end
    end, yes = function(S) return S.lit and 'plain' or 'out' end },
  },
}
C.fights.stair = { id = 'stair', title = 'Early', soft = 0.8, ease = 2, small = true, slab = 'jetty', shape = { '......', '.####.', '######', '######', '......' }, lost = 'LI54', won = 'LI56', talked = 'LI53',
  guests = { carlyon = { hp = 14, max = 30, breath = 6 } },
  stays = function(S) S.lit = B.value('lit_second') ~= 0 or nil end,
  units = { { 'you', 2, 2 }, { 'merrin', 1, 1 }, { 'hedra', 1, 3 }, { 'carlyon', 0, 2 }, { 'curate', 5, 2 }, { 'curate', 5, 3 }, { 'verger', 4, 1 } },
  ground = {} }

------------------------------------------------------------------ at the pegs, before it is light: they want what is hanging there
F.BLOW.yokes = true
MOVES.thief, MOVES.brother, MOVES.skinner = 'unhooks,loads,yokes', 'yokes', 'hangs'
K.skin = { side = 0, fig = 47, figs = 42, name = 'a peg', carried = true, start = function(_S, u) u.has = true end,
  says_of = function(_S, t) return t.has and 'A skin, on a peg. It belongs to somebody in there who is asleep.' or 'A peg, and nothing on it.' end }
local function lines(t) return t end
K.thief = Bo.carry({ fig = 38, he = true, name = 'a Water Thief', family = 'thieves', life = 34, guard = 14, atk = 9, move = 3, hits = 9,
  says = lines({
    { text = 'Bark.', near = 4, attr = 'voice', dc = function(_S, u) return F.kind(u).mends and 8 or 14 end, pass = function(S, _u, t)
      Bo.drop(S, t); t.stun = true; t.barked = (t.barked or 0) + 1
      if t.barked > 1 then F.leave(S, t, 'left') end
    end, yes = 'bark', no = 'nobark' },
    { text = 'Ask him who that is, that he has got.', attr = 'wits', dc = 12, when = function(_S, _u, t) return t.has ~= nil end, pass = function(S, _u, t) Bo.drop(S, t); F.leave(S, t, 'left') end, yes = 'whois', no = 'nowhois' },
  }) })
C.fights.pegs = { id = 'pegs', title = 'Mind the fold', soft = 1.15, lost = 'HA53', won = 'HA51', talked = 'HA52',
  after = function(S) B.S.flags.ha_took = S.carried or 0 end,
  units = { { 'you', 0, 2 }, { 'hedra', 0, 3 }, { 'jory', 1, 4 }, { 'merrin', 0, 1 }, { 'skin', 2, 0 }, { 'skin', 3, 0 }, { 'skin', 4, 0 }, { 'thief', 3, 1 }, { 'thief', 4, 1 }, { 'rock', 2, 4 } },
  ground = { brine = { 1, 2 } } }
D.names.tam = 'Candle Tam. He is in the third verse of a skipping rhyme, at Newbottom. When they got to him the light held still, and so did everything in it.'
D.names.marrable = 'Old Marrable. The widow at the Haul Out calls him in, at four every morning. Something turned over, a long way down.'

------------------------------------------------------------------ the washing line: what he hits comes off, and is hung up
K.brother = { side = 2, fig = 38, he = true, name = 'the Brother', family = 'thieves', life = 26, guard = 13, atk = 8, move = 3, hits = 7, yields = true,
  plan = function(S, f)
    local t = F.nearest(S, f, F.marks(S, f))
    if not t then return { what = 'waits' } end
    local to, can = F.close_in(S, f, t)
    return { what = can and 'yokes' or 'nears', t = t.id, n = can and F.hard(S, 7) or nil, to = to }
  end,
  do_nears = function() end,
  do_yokes = function(S, f, it, e) local t; e.n, t, e.instead = F.blow(S, f, S.units[it.t], it.n, 'blunt'); e.t = t.id; e.meant = it.t end,
  means = function(S, _f, it, fill)
    local t = it.t and S.units[it.t]
    if it.what == 'nears' then return fill('Coming to stand in front of {T}. He does not look as if he wants to.', S, { T = t }) end
    if it.what == 'yokes' then return fill('He is going to push {T} off with the yoke, for {n}.', S, { T = t, n = it.n }) end
  end,
  says = { { text = 'Ask him if they were warm.', attr = 'voice', dc = 12, pass = function(S, _u, t) F.leave(S, t, 'left') end, yes = 'warm', no = 'nowarm' } } }
local function price(S) return math.max(12, 60 - 8 * (S.fetched or 0)) end
K.skinner = Bo.pegs({ fig = 32, he = true, name = 'Mr Sayle', family = 'thieves', life = 58, guard = 14, atk = 9, move = 3, hits = 7,
  dusk = function(S, f) for _i, o in ipairs(S.units) do if F.kind(o).corner and o.cut == S.round then return { what = 'ties' } end end return nil end,
  says = {
    { text = 'Buy the lot, and count it out.', when = function(S) return (S.purse or 0) >= price(S) end, pass = function(S, _u, t) S.purse = S.purse - price(S); S.bought = true; Bo.all_down(S); Bo.shut(S) end, yes = 'counts' },
    { text = 'Ask him to put himself in the book.', attr = 'voice', dc = function(S) return 19 - 2 * (S.fetched or 0) end, pass = function(S) S.signed = true; Bo.all_down(S); Bo.shut(S) end, yes = 'signed', no = 'nosigned' },
  } })
K.skinner.do_hangs, K.skinner.do_takes = K.skinner.do_takes, nil
do local plan = K.skinner.plan; K.skinner.plan = function(S, f) local it = plan(S, f); if it.what == 'takes' then it.what = 'hangs' end return it end end
F.BLOW.hangs = true
C.fights.skinner = { id = 'skinner', title = 'The Skinner', soft = 1.15, lost = 'SK33', won = 'SK30', talked = function() return ({ 'SK32', 'SK16', 'SK20' })[T.S.sold or 1] end,
  stays = function(S) S.purse = T.S.water end,
  after = function(S) if S.bought then T.S.water = S.purse end T.S.sold = S.bought and 2 or S.signed and 3 or 1 end,
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 0, 2 }, { 'skinner', 4, 2 }, { 'brother', 4, 3 }, { 'corner', 1, 0 }, { 'corner', 5, 0 }, { 'corner', 1, 4 }, { 'corner', 5, 4 } },
  ground = {} }
------------------------------------------------------------------ in Cabbage Street: it wants whoever is not tied on
MOVES.rip, MOVES.distrainer, MOVES.bride, MOVES.pillar, MOVES.shelf = 'floods', 'distrains,homeward', 'falls', 'falls', 'bills,charges'
MOVES.crabman = 'grip,squeeze'
K.trice = Bo.folk({ fig = 53, name = 'Mrs Trice', there = 'She has got the bell, and is ringing it.' })
K.bodilly = Bo.folk({ fig = 53, name = 'Mr Bodilly', there = 'He has got the register. He is calling it.' })
K.wilmot = Bo.folk({ fig = 53, name = 'Wilmot', there = 'She has got her drawing, and is holding it up out of the wet.' })
K.cow = Bo.folk({ fig = 40, name = 'the other cow', there = 'She is eating somebody’s hat.' })
K.rip = Bo.current({ fig = 39, name = 'the Rip', family = 'rips', life = 150, guard = 13, atk = 9, move = 0, hits = 8, drowned = true, deaf = true, says = {} })
C.fights.rip = { id = 'rip', title = 'Cabbage Street', soft = 1, lost = 'NB45', won = 'NB42', talked = 'NB43',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 1, 4 }, { 'trice', 2, 1 }, { 'bodilly', 3, 3 }, { 'wilmot', 3, 2 }, { 'cow', 2, 4 }, { 'rip', 0, 2 }, { 'wall', 0, 0 }, { 'wall', 1, 0 }, { 'wall', 4, 0 }, { 'wall', 5, 0 } },
  ground = { brine = { 0, 2, 5, 2, 5, 1, 5, 3 } } }

------------------------------------------------------------------ on the road: it takes things, and does no harm
K.crabman = {}
for k, v in pairs(K.bailiff) do K.crabman[k] = v end
K.crabman.name, K.crabman.life = 'a Bailiff’s Man', 26
K.distrainer = Bo.distrain({ fig = 34, name = 'the Distrainer', family = 'bailiffs', life = 44, guard = 13, atk = 9, move = 3, heavy = true, low = true,
  says = { Bo.sit('Sit down on what you have. (Your whole turn)') } })
K.distrainer.boss = nil
C.fights.chair = { id = 'chair', title = 'Sundries', soft = 0.9, lost = 'R227', won = 'R226', talked = function() return T.S.sat_down and 'R224' or 'R227' end,
  after = function(S) T.S.sat_down = S.sat or nil end,
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 0, 2 }, { 'distrainer', 4, 2 }, { 'crabman', 4, 0 }, { 'crabman', 5, 4 }, { 'rock', 2, 0 }, { 'rock', 3, 4 } },
  ground = { brine = { 3, 1, 3, 2 } } }

------------------------------------------------------------------ and three who only move when nobody is looking
local nobody = { text = 'Tell her that there is nobody there.', attr = 'voice', dc = 14, pass = function(S, _u, t) F.leave(S, t, 'left') end, yes = 'nobody', no = 'nonobody' }
K.bride = Bo.watched({ fig = 33, name = 'the Bride', family = 'pillars', life = 48, guard = 13, atk = 10, move = 3, hits = 12, heavy = true, says = { nobody } })
K.pillar = Bo.watched({ fig = 7, name = 'a Pillar', family = 'pillars', life = 40, guard = 13, atk = 10, move = 3, hits = 11, heavy = true, says = { nobody } })
C.fights.bride = { id = 'bride', title = 'Leaving', soft = 0.95, lost = 'R237', won = 'R235', talked = 'R236',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 0, 2 }, { 'bride', 5, 2 }, { 'pillar', 4, 0 }, { 'pillar', 4, 4 }, { 'rock', 2, 1 }, { 'rock', 3, 3 } },
  ground = { fog = { 3, 0, 5, 3 } } }

------------------------------------------------------------------ at the desk: harm goes down in the book, and somebody is charged
K.shelf = Bo.account({ fig = 35, he = true, name = 'the Bailiff of the Shelf', family = 'bailiffs', life = 80, guard = 13, atk = 9, move = 2, hits = 10, sum = 12, heavy = true,
  says = { { text = 'Hand over something that you never used.', near = 1, when = function(S, u) return not u.settled and (S.in_kind or 0) < 2 end,
    pass = function(S, u, t) S.in_kind = (S.in_kind or 0) + 1; Bo.settle(S, t, u) end, yes = function(S) local key = 'unused' .. S.in_kind; return key end } } })
C.fights.desk = { id = 'desk', title = 'Your account', soft = 1, slab = 'cross', shape = { '.####.', '######', '######', '######', '.####.' }, lost = 'ED27', won = 'ED26', talked = 'ED26',
  after = function(S) local n = 0; for _i, u in ipairs(S.units) do if u.side == 1 and u.settled then n = n + 1 end end B.S.flags.settled = n end,
  units = { { 'you', 1, 2 }, { 'hedra', 1, 1 }, { 'jory', 1, 3 }, { 'merrin', 0, 2 }, { 'shelf', 4, 2 }, { 'crabman', 5, 3 } },
  ground = {} }
B.hook.words = function(k)
  if k == 'ott' then return T.S.told and T.S.told.ott or 'You' end
  if k == 'took' then return T.number(B.value('ha_took')) end
  if k == 'skins' then return D.count(B.value('skins') == 9 and 9 or 34 + B.value('ha_took') - B.value('notch_left')) end
end

------------------------------------------------------------------ what for, and what is missing
local aim, thirst = D.aim, D.thirst
function D.aim(S)
  local v = B.value
  if v('ed_done') ~= 0 then return 'You are at the top of the stairs that go down to the sea.' end
  if v('unsent') ~= 0 then return 'You are going down past the edge, to the sea. Tolcarrow has it written down that you go for them, and so has Newbottom. The stair is at the Drop.' end
  if v('nb_done') ~= 0 then return v('side') < 2 and 'You are going down past the edge, for Tolcarrow, to ask the sea to come home. The stair is at the Drop.' or 'You are going down past the edge, for Newbottom, to ask the sea to stay where it is. The stair is at the Drop.' end
  if D.knows('well_ready') ~= 0 and v('nb_seen') ~= 0 then return 'The line is the sea, and it is waiting for something. ' .. (v('saw_lid') ~= 0 and 'There is a well in Newbottom, with a lid on it, that nobody would talk about.' or 'There is a lane in Newbottom, with a rope across it, that nobody would talk about.') end
  if D.knows('well_ready') ~= 0 then return 'The line is the sea, and it is waiting for something. Everybody says how nice Newbottom is, and nobody asked them.' end
  if v('line_true') ~= 0 then return 'The line is the sea. It is standing up, it has stopped, and it is waiting for something.' end
  if v('know_line') ~= 0 then return 'There is a line on the horizon, all the way across. You are looking for somebody who knows what it is.' end
  if v('line_said') ~= 0 then return 'The one with no name went off before it was light. There is a line on the horizon, all the way across.' end
  return aim(S)
end
function D.thirst(S)
  if S.at == 'ribs' and S.depth < 3 and S.water < 3 * T.heads() and B.value('know_line') ~= 0 and B.value('rib_water') == 0 then
    return '“' .. T.cap(S.water == 0 and 'nothing' or T.number(S.water)) .. ' left,” says Hedra. “There are buckets out, all down the market. Go and see what they’re for.”'
  end
  if S.at == 'resolve' and S.depth < 3 and S.water < 3 * T.heads() and B.value('rs_water') == 0 then
    return '“' .. T.cap(S.water == 0 and 'nothing' or T.number(S.water)) .. ' left,” says Hedra. “Everything on this ship runs down to the one side. I should go and see where it stops.”'
  end
  if S.depth < 3 and S.water < 3 * T.heads() then
    local n = '“' .. T.cap(S.water == 0 and 'nothing' or T.number(S.water)) .. ' left,” says '
    if S.at == 'haul' and B.value('ha_water') == 0 then return n .. 'Hedra. “There’s a boat down in that bay that didn’t use to be on its other side. I should go and look in it.”' end
    if S.at == 'gully' and B.value('sk_water') == 0 then return n .. 'Merrin. “He must have been washing them in something.”' end
    if S.at == 'light2' and B.value('li_water') == 0 then return n .. 'Merrin. “There’s a gutter round the foot of the glass. There always is.”' end
    if S.at == 'newbottom' and B.value('tasted_salt') == 0 and S.water > 9 then return n .. 'Hedra. “They’ve got a pump. I didn’t care for the look of it. But they’ve got one.”' end
  end
  return thirst(S)
end
for id, f in pairs(C.fights) do if not ({ steps = 1, hollow = 1, rock = 1, rafters = 1 })[id] then f.words = 'words2.txt' end end
end
