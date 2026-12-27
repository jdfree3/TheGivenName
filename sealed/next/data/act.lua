-- What Stage 5 adds: places, people, things and fights. Only a build made with NEXT=1 has it. prebuild.py copies it in as act.lua,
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

------------------------------------------------------------------ who walks with you now
local make = C.make
function C.make(me, level)
  make(me, level)
  C.person('tull', { name = 'Tull', title = 'Tull', trade = 'pilot', fig = 11, a = { 2, 2, 5, 3, 4 } }, level)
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
  return n > 4 and T.with('jory') and n - 1 or n
end
D.kit.tull = { arm = 'boathook2', worn = 'coat5' }
-- before a fight, when there are more than four: what they do if they stay, and what they say either way
D.stays = {
  hedra = { text = 'Keeps watch. 3 more life each.', does = function(S) for _i, u in ipairs(S.units) do if u.side == 1 then u.max, u.hp = u.max + 3, u.hp + 3 end end end,
    comes = 'Hedra has been standing for some time. “I was coming anyway,” she says.', stays = '“I shall hear it if you shout,” says Hedra, and goes and sits where she would.' },
  jory = { text = 'Lends a blanket. 1 more Breath.', does = function(S) for _i, u in ipairs(S.units) do if u.side == 1 and u.breath then u.breath = u.breath + 1 end end end,
    comes = 'Jory gets up, and most of the wet gets up with him.', stays = '“I will wait here,” says Jory. “I am quite good at it.”' },
  merrin = { text = 'Fills a flask. 1 more oil.', does = function(S) S.bag.oil = (S.bag.oil or 0) + 1 end,
    comes = 'Merrin already has the lamp lit. She had been hoping you would say so.', stays = 'Merrin puts a light on a stone, on the side that you will be coming back from.' },
  tull = { text = 'Draws a chart. You start faster.', does = function(S) S.fair = true end,
    comes = 'Captain Tull does up all of his buttons, and asks which of you is in charge.', stays = '“Somebody ought to have the watch,” says Captain Tull, and turns his chair to face the road.' },
}

------------------------------------------------------------------ the chart
table.insert(D.order, 'resolve')
D.places.resolve = { name = 'The Resolve', pic = 'rs', x = 420, y = 44, side = 'left', roof = true, when = 'know_line', first = 'RS01',
  hub = function() return T.with('tull') and 'RS95' or 'RS10' end,
  text = 'A warship, standing on the bottom. She has a glass, and is glad of somebody for dinner.', here = 'You are aboard the Resolve. She leans.' }
table.insert(D.order, 'light2')
D.places.light2 = { name = 'The Second Light', pic = 'li', x = 404, y = 286, side = 'left', roof = true, when = 'know_line', first = 'LA01', hub = 'LI10',
  text = 'A lighthouse, in the middle of forty miles of black weed. The keeper used to write to Merrin.', here = 'You are at the Second Light. It is warm in here.' }
D.legs['ribs light2'], D.legs['anchors light2'], D.legs['resolve light2'], D.legs['sow light2'] = 6, 6, 8, 10
D.legs['ribs resolve'] = 5
D.legs['anchors resolve'] = 9
D.places.ribs.hub = function() return B.value('know_line') ~= 0 and '2A30' or 'RB10' end
D.within.resolve, D.within.light2 = 'aboard the Resolve', 'at the Second Light'
local way = D.way
function D.way(S, at)
  local a, n = at:sub(1, 2), tonumber(at:sub(3))
  if a == '2A' then if n == 33 then return 22, -1 end return nil end
  if a == 'LA' then return math.max(S.left or 5, S.hour - 2) end      -- it is on the way there
  if a == 'LI' then
    if n == 58 then return 2, 0 elseif n == 36 or n == 37 then return S.hour >= 22 and 2 or nil, S.hour >= 22 and 1 or 0
    elseif n == 48 or n == 55 then return 1, 1 elseif n == 54 then return 23 end
    return nil
  end
  if a == 'RS' then
    if n == 58 or n == 61 then return 1, n == 61 and 1 or 0
    elseif n >= 62 and n <= 64 then return 2, 1
    elseif n == 70 or n == 72 or n == 74 then return 3, 1
    elseif n == 76 then return 4
    elseif n == 77 then return 7 end
    return nil
  end
  return way(S, at)
end
local road = D.road
function D.road(S, from, to)
  if #D.party > 4 then return nil end          -- the meetings of the first stage are drawn for four
  return road(S, from, to)
end
local plate = B.hook.plate
function B.hook.plate(p)
  if p == 'road3' and #D.party > 4 then return 'floor' end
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
D.shops.hobb = { title = 'Mr Hobb’s stores', goods = { 'bandage', 'pitch', 'oil', 'salt', 'rope', 'cork', 'whistle', 'axe' },
  says = '“Sign for it there,” says Mr Hobb, “and there, and then I shall want the water.”', buys = '“We do not need one,” says Mr Hobb. “But I could write it in. It would be something to write.” It comes to half.', nothing = D.shops.bole.nothing }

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
local function done(S)                         -- the Bosun is satisfied. Whoever had gone below comes up again, and they all go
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
        if S.looks >= LOOKS[S.depth] then done(S) end
      end, yes = function(S) return S.looks >= LOOKS[S.depth] and 'looked' or 'look' .. math.min(3, S.looks) end },
    { text = 'Report: she struck an hour before the water went.', near = 3, when = function(S) return S.known end, pass = function(S) S.blown = true; done(S) end, yes = 'struck' },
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
K.verger = { side = 2, fig = 37, name = 'the Verger', family = 'parsons', life = 30, guard = 14, atk = 9, move = 3, flies = true, he = true,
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

------------------------------------------------------------------ what for, and what is missing
local aim, thirst = D.aim, D.thirst
function D.aim(S)
  local v = B.value
  if v('line_true') ~= 0 then return 'The line is the sea. It is standing up, it has stopped, and it is waiting for something.' end
  if v('know_line') ~= 0 then return 'There is a line on the horizon, all the way across. You are looking for somebody who knows what it is.' end
  if v('line_said') ~= 0 then return 'The one with no name went off before it was light. There is a line on the horizon, all the way across.' end
  return aim(S)
end
function D.thirst(S)
  if S.at == 'ribs' and S.depth < 3 and S.water < 3 * T.heads() and B.value('know_line') ~= 0 and B.value('rib_water') == 0 then
    return '“' .. T.cap(S.water == 0 and 'nothing' or T.number(S.water)) .. ' left,” says Hedra. “There are buckets out, all down the market. Go and see what they are for.”'
  end
  if S.at == 'resolve' and S.depth < 3 and S.water < 3 * T.heads() and B.value('rs_water') == 0 then
    return '“' .. T.cap(S.water == 0 and 'nothing' or T.number(S.water)) .. ' left,” says Hedra. “Everything on this ship runs down to the one side. I should go and see where it stops.”'
  end
  return thirst(S)
end
end
