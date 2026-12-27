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

------------------------------------------------------------------ who walks with you now
local make = C.make
function C.make(me, level)
  make(me, level)
  C.person('tull', { name = 'Tull', title = 'Tull', trade = 'pilot', fig = 11, a = { 2, 2, 5, 3, 4 } }, level)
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
D.legs['ribs resolve'] = 5
D.legs['anchors resolve'] = 9
D.places.ribs.hub = function() return B.value('know_line') ~= 0 and '2A30' or 'RB10' end
D.within.resolve = 'aboard the Resolve'
local way = D.way
function D.way(S, at)
  local a, n = at:sub(1, 2), tonumber(at:sub(3))
  if a == '2A' then if n == 33 then return 22, -1 end return nil end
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
  if S.at == 'ribs' and S.depth < 3 and S.water < 3 * #D.party and B.value('know_line') ~= 0 and B.value('rib_water') == 0 then
    return '“' .. T.cap(S.water == 0 and 'nothing' or T.number(S.water)) .. ' left,” says Hedra. “There are buckets out, all down the market. Go and see what they are for.”'
  end
  if S.at == 'resolve' and S.depth < 3 and S.water < 3 * #D.party and B.value('rs_water') == 0 then
    return '“' .. T.cap(S.water == 0 and 'nothing' or T.number(S.water)) .. ' left,” says Hedra. “Everything on this ship runs down to the one side. I should go and see where it stops.”'
  end
  return thirst(S)
end
end
