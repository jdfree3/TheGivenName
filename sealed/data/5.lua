-- Short fights between one place and the next: who is met, when, and what they do. prebuild.py copies it in as road.lua.
-- Each has a page of its own first (RF, RH), where it can go another way, or begin well or badly (rf_how)
local F, T, B, Bo = require('fight'), require('trip'), require('book'), require('boss')
local K, MOVES = F.KIND, require('read').MOVES
local dist, up = F.dist, F.up
return function(D, C)
local v = B.value
local function strike(sort) return function(S, f, it, e) local t; e.n, t, e.instead = F.blow(S, f, S.units[it.t], it.n, sort); e.t = t.id; e.meant = it.t end end
local function nothing() end
local function goes(S, f) F.leave(S, f, 'left') end
local function count(S, kind) local n, left = 0, 0; for _i, u in ipairs(S.units) do if u.kind == kind then n = n + 1; if up(u) then left = left + 1 end end end return n, left end
local function bandage(text, near, yes, after)
  return { text = text .. ' (A bandage)', near = near, when = function(S) return (S.bag.bandage or 0) > 0 end, pass = function(S, _u, t) S.bag.bandage = S.bag.bandage - 1; (after or goes)(S, t) end, yes = yes }
end
for _i, k in ipairs({ 'snaps', 'nips', 'settles', 'drags' }) do F.BLOW[k] = true end
local W = require('words')
W.PLAIN.holed = '{A} [get|gets] out through the hole.'
W.PLAIN.netted = 'It has come down over {A} as well.'
W.PLAIN.tight = 'It pulls tight on {A} too: {n}.'

------------------------------------------------------------------ dogfish: three of them, and they can smell who is hurt
local function bleeding(S, f)
  local best, bv
  for _i, h in ipairs(F.marks(S, f)) do local n = (h.max - h.hp) * 10 - dist(f, h); if h.hp < h.max and (not bv or n > bv) then best, bv = h, n end end
  return best or F.nearest(S, f, F.marks(S, f))
end
K.dogfish = { side = 2, fig = 55, low = true, name = 'a Dogfish', family = 'strays', life = 15, guard = 12, atk = 8, move = 4, hits = 6,
  plan = function(S, f)
    local n, left = count(S, 'dogfish')
    local kept, there = count(S, 'keeper')
    if kept > 0 and there == 0 then return { what = 'sits' } end      -- nobody is telling them to, any more
    if kept == 0 and n > 1 and left == 1 then return { what = 'runs' } end
    local t = S.sic and S.units[S.sic]
    if not (t and up(t) and not t.hid) then t = bleeding(S, f) end
    if not t then return { what = 'waits' } end
    local to, can = F.close_in(S, f, t)
    return { what = can and 'snaps' or 'comes', t = t.id, n = can and F.hard(S, K.dogfish.hits) or nil, to = to }
  end,
  do_snaps = strike('blade'), do_comes = nothing, do_runs = goes, do_sits = goes,
  says = {
    { text = 'Tell it to sit.', near = 3, attr = 'voice', dc = 13, pass = function(S, _u, t) t.stun = true; t.sat = (t.sat or 0) + 1; if t.sat > 1 then goes(S, t) end end, yes = 'sit', no = 'nosit' },
    bandage('Throw it something to chew.', 3, 'chew'),
  } }
MOVES.dogfish = 'snaps,sits,runs'

------------------------------------------------------------------ apprentices: small, and they all go for whoever hurt one of them last
K.apprentice = { side = 2, fig = 56, low = true, name = 'an Apprentice', family = 'bailiffs', life = 10, guard = 12, atk = 8, move = 3, hits = 4,
  struck = function(S, _f, from) if from and from.side == 1 then S.trod = from.id end end,
  plan = function(S, f)
    local t = S.trod and S.units[S.trod]
    if not (t and up(t) and not t.hid) then t = F.nearest(S, f, F.marks(S, f)) end
    if not t then return { what = 'waits' } end
    local to, can = F.close_in(S, f, t)
    return { what = can and 'nips' or 'comes', t = t.id, n = can and F.hard(S, K.apprentice.hits) or nil, to = to }
  end,
  do_nips = strike('blade'), do_comes = nothing,
  says = {
    { text = 'Ask to see its papers.', near = 3, attr = 'wits', dc = 13, pass = goes, yes = 'papers', no = 'nopapers' },
    { text = 'Tell it that its hat is crooked.', near = 3, attr = 'nerve', dc = 12, pass = function(_S, _u, t) t.stun = true; t.trip = true end, yes = 'hat', no = 'nohat' },
  } }
MOVES.apprentice = 'nips'

------------------------------------------------------------------ a net that has gone on fishing: it comes down over somebody, and whoever is next to them
local function caught(S, f) local o = {}; for _i, u in ipairs(S.units) do if u.held == f.id and up(u) then o[#o + 1] = u end end return o end
K.net = { side = 2, fig = 57, name = 'the Net', family = 'strays', life = 46, guard = 11, atk = 9, move = 3, flies = true, heavy = true, burns = true, deaf = true, hits = 6,
  struck = function(S, f)                      -- every hole lets one of you out
    for _i, u in ipairs(caught(S, f)) do F.freed(S, u); F.note(S, 'holed', u, f); if up(f) then break end end
  end,
  plan = function(S, f)
    local l = caught(S, f)
    if l[1] then return { what = 'tightens', t = l[1].id, n = F.hard(S, K.net.hits) } end
    local t = F.nearest(S, f, F.marks(S, f))
    if not t then return { what = 'waits' } end
    local to, can = F.close_in(S, f, t)
    return { what = can and 'settles' or 'comes', t = t.id, n = can and F.hard(S, K.net.hits) or nil, to = to }
  end,
  do_comes = nothing,
  do_settles = function(S, f, it, e)
    strike('blunt')(S, f, it, e)
    local t = S.units[e.t]
    if e.n < 1 or not up(t) then return end
    F.freed(S, t); t.held = f.id
    for _i, u in ipairs(S.units) do if u.side == 1 and u ~= t and up(u) and dist(u, t) == 1 and not u.held then u.held = f.id; F.note(S, 'netted', u, f) end end
  end,
  do_tightens = function(S, f, it, e)
    for i, u in ipairs(caught(S, f)) do
      if i == 1 then e.t, e.n = u.id, F.hurt(S, u, it.n, f) else F.note(S, 'tight', u, f, F.hurt(S, u, it.n, f)) end
    end
  end,
  says = { { text = 'Take hold of one end of it.', near = 1, when = function(S, u, t) return not (t.end_r == S.round and t.end_u == u.id) end,
    pass = function(S, u, t)
      local o = t.end_r == S.round and S.units[t.end_u]
      if o and o.c + u.c == 2 * t.c and o.r + u.r == 2 * t.r then S.folded = true; goes(S, t) else t.end_u, t.end_r = u.id, S.round end
    end, yes = function(S) return S.folded and 'folded' or 'oneend' end } } }
MOVES.net = 'settles,tightens'

------------------------------------------------------------------ a conger, in a pipe. In there it is hard to hurt, and it comes out for whoever is near
K.conger = { side = 2, fig = 58, figs = 59, name = 'the Conger', family = 'strays', life = 44, guard = 11, atk = 10, move = 0, heavy = true, den = 6, deaf = true, hits = 11,
  plan = function(S, f)
    local b = F.at(S, f.c - 1, f.r)
    if b and F.kind(b).push then return { what = 'corked' } end
    local l = {}
    for _i, h in ipairs(F.marks(S, f)) do if dist(f, h) <= 2 then l[#l + 1] = h end end
    local t = F.nearest(S, f, l)
    if not t then return { what = 'lurks' } end
    return { what = 'drags', t = t.id, n = F.hard(S, K.conger.hits) }
  end,
  do_corked = goes,
  do_lurks = function(S, f) if f.has then f.has = nil; S.gver = S.gver + 1 end end,
  do_drags = function(S, f, it, e)
    if not f.has then f.has = true; S.gver = S.gver + 1 end
    strike('blade')(S, f, it, e)
    local t = S.units[e.t]
    if e.n > 0 and up(t) and dist(f, t) > 1 then e.pulled = F.drag(S, f, t, 1) end
  end,
  says = { { text = 'Knock on the pipe.', near = 3, attr = 'nerve', dc = 12, when = function(_S, _u, t) return not t.has end,
    pass = function(S, _u, t) t.has = true; t.stun = true; S.gver = S.gver + 1 end, yes = 'knock', no = 'noknock' } } }
MOVES.conger = 'drags,lurks'

------------------------------------------------------------------ men who carry other people's water: these have come for the jars
K.jar = { side = 0, fig = 63, figs = 62, name = 'a jar', carried = true, start = function(_S, u) u.has = true end,
  says_of = function(_S, t) return t.has and 'One of your jars. There are six drams in it.' or 'A ring in the salt, where one of your jars was.' end }
K.filcher = Bo.carry({ fig = 38, he = true, name = 'a Water Thief', family = 'thieves', life = 24, guard = 13, atk = 8, move = 3, hits = 8,
  says = {
    { text = 'Say that it is seawater.', near = 4, attr = 'wits', dc = 13, when = function(_S, _u, t) return t.has ~= nil end, pass = function(S, _u, t) Bo.drop(S, t); goes(S, t) end, yes = 'seawater', no = 'noseawater' },
    { text = 'Shout at him to put it down.', near = 4, attr = 'voice', dc = 13, when = function(_S, _u, t) return t.has ~= nil end, pass = function(S, _u, t) Bo.drop(S, t); t.stun = true end, yes = 'down', no = 'nodown' },
    { text = 'Ask him how his back is.', near = 2, attr = 'nerve', dc = 13, when = function(_S, _u, t) return t.has == nil end, pass = function(_S, _u, t) t.stun = true end, yes = 'back', no = 'noback' },
  },
  means = function(S, _f, it, fill)
    local t = it.t and S.units[it.t]
    if it.what == 'unhooks' then return 'He means to pick up that jar.' end
    if it.what == 'after' then return 'He is making for the nearest jar.' end
    if it.what == 'carries' then return 'He has a jar, and is making for the far side. Hit him, and he puts it down.' end
    if it.what == 'loads' then return 'He is nearly away with it. Hit him now, or that one is gone.' end
    if it.what == 'nears' then return fill('Coming to get {T} out of the way.', S, { T = t }) end
    if it.what == 'yokes' then return fill('{T} [are|is] in his way, and it will cost {T} {n}.', S, { T = t, n = it.n }) end
  end })
MOVES.filcher = 'unhooks,loads,yokes'

------------------------------------------------------------------ a man with two dogfish on strings: they go for whoever he whistles at
K.keeper = { side = 2, fig = 12, name = 'the Dog Man', family = 'wreckers', he = true, life = 26, guard = 13, atk = 8, move = 3,
  plan = function(S, f)
    if f.hp * 3 <= f.max then return { what = 'runs' } end
    local best, bv
    for _i, h in ipairs(F.marks(S, f)) do local n = h.hp + F.guard(S, h) + (h.id == S.sic and 6 or 0); if not bv or n < bv then best, bv = h, n end end
    if not best then return { what = 'waits' } end
    local far, fd = nil, dist(f, best)          -- he likes to have some road between himself and it
    if fd < 3 then for _i, q in ipairs(F.reach(S, f)) do local d = dist(q, best); if q.harm == 0 and d > fd then far, fd = q, d end end end
    return { what = 'whistles', t = best.id, to = far }
  end,
  do_whistles = function(S, _f, it) S.sic = it.t end, do_runs = goes,
  means = function(S, _f, it, fill) if it.what == 'whistles' then return fill('He is going to whistle, and look at {T}. The dogs will go for {T}.', S, { T = S.units[it.t] }) end end,
  says = {
    { text = 'Whistle for them yourself.', near = 5, attr = 'voice', dc = 14, pass = function(S) S.sic = nil; for _i, o in ipairs(S.units) do if o.kind == 'dogfish' and up(o) then o.stun = true end end end, yes = 'whistle', no = 'nowhistle' },
    K.wrecker.says[1],
  } }
MOVES.keeper = 'whistles,runs'

------------------------------------------------------------------ how it begins, by what was done on the page before it
-- 1 they are not ready. 2 you are standing well. 4 one of them has gone. 5 a net has you already. 6 so has he. 7 you are nearer than you meant to be
local function begins(S)
  local h, n, you, foe = v('rf_how'), 0, nil, nil
  for _i, u in ipairs(S.units) do if u.kind == 'you' then you = u elseif u.side == 2 then foe, n = foe or u, n + 1 end end
  if h == 1 then for _i, u in ipairs(S.units) do if u.side == 2 then u.stun = true end end
  elseif h == 2 then for _i, u in ipairs(S.units) do if u.side == 1 then u.splint = (u.splint or 0) + 2 end end
  elseif h == 4 and n > 1 then for i = #S.units, 1, -1 do if S.units[i].side == 2 then S.units[i].gone = 'left' break end end
  elseif h == 5 or h == 6 then
    if dist(foe, you) > 1 and not F.at(S, you.c + 1, you.r) then foe.c, foe.r = you.c + 1, you.r end
    you.held = foe.id
    if h == 6 then foe.holds = you.id end
  elseif h == 7 and not F.at(S, 3, 2) then you.c, you.r = 3, 2 end
end
-- soft: how strong they are when you are at level 1, 2, 3 and 4. mild: these are short, and nobody should come to the next place on their knees
local function fight(id, q) q.id, q.stays, q.words, q.mild = id, begins, 'words2.txt', 0.75; C.fights[id] = q end
fight('dogs', { title = 'Off the lead', soft = { .85, 1.15, 1.45, 1.7 }, lost = 'RF09', won = 'RF07', talked = 'RF08',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 1, 3 }, { 'dogfish', 4, 1 }, { 'dogfish', 5, 2 }, { 'dogfish', 4, 4 }, { 'rock', 2, 0 }, { 'rock', 3, 3 } }, ground = {} })
fight('tolls', { title = 'Knee high', soft = { .9, 1.2, 1.5, 1.8 }, lost = 'RF19', won = 'RF17', talked = 'RF18',
  units = { { 'you', 1, 2 }, { 'hedra', 1, 1 }, { 'jory', 0, 3 }, { 'merrin', 0, 2 }, { 'apprentice', 4, 1 }, { 'apprentice', 4, 2 }, { 'apprentice', 4, 3 }, { 'apprentice', 5, 2 }, { 'rock', 3, 0 }, { 'rock', 3, 4 }, { 'rock', 4, 0 } }, ground = {} })
fight('net', { title = 'Still fishing', soft = { 1, 1.4, 1.75, 2.1 }, lost = 'RF27', won = 'RF25', talked = 'RF26',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 1, 4 }, { 'net', 4, 2 }, { 'rock', 3, 0 }, { 'rock', 4, 4 } }, ground = {} })
fight('leg', { title = 'The other leg', soft = { .7, .95, 1.15, 1.35 }, lost = 'RF39', won = 'RF37', talked = 'RF38',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 0, 2 }, { 'wrecker', 2, 2 }, { 'wrecker', 5, 1 }, { 'wrecker', 5, 3 }, { 'rock', 4, 1 }, { 'rock', 4, 3 } }, ground = {} })
fight('sixth', { title = 'Too many', soft = { .75, 1.05, 1.3, 1.5 }, lost = 'RF49', won = 'RF47', talked = 'RF48',
  units = { { 'you', 0, 2 }, { 'hedra', 0, 1 }, { 'jory', 2, 2 }, { 'merrin', 1, 3 }, { 'caller', 4, 2 }, { 'caller', 4, 4 }, { 'caller', 5, 1 }, { 'rock', 2, 0 } }, ground = { brine = { 3, 2, 4, 2, 5, 3, 4, 4 } } })
fight('ridge', { title = 'Visiting', soft = { .85, 1.1, 1.35, 1.55 }, ease = 1, lost = 'RH08', won = 'RH06', talked = 'RH07',
  units = { { 'you', 1, 2 }, { 'hedra', 1, 1 }, { 'jory', 0, 3 }, { 'merrin', 0, 2 }, { 'curate', 5, 1 }, { 'curate', 5, 3 }, { 'rock', 3, 2 }, { 'rock', 2, 4 } }, ground = {} })
fight('jars', { title = 'Ten minutes', soft = { .9, 1.2, 1.5, 1.75 }, lost = 'RH17', won = 'RH15', talked = function() return v('jars_gone') > 0 and 'RH15' or 'RH16' end,
  after = function(S) local n = S.over == 'won' and S.carried or 0; B.S.flags.jars_gone = n; T.S.water = math.max(0, T.S.water - 6 * n) end,
  units = { { 'you', 0, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 1, 4 }, { 'jar', 2, 1 }, { 'jar', 2, 2 }, { 'jar', 2, 3 }, { 'filcher', 3, 1 }, { 'filcher', 3, 3 }, { 'rock', 4, 0 }, { 'rock', 5, 4 } }, ground = {} })
fight('conger', { title = 'Do not sit here', soft = { .9, 1.25, 1.55, 1.85 }, lost = 'RH28', won = 'RH26', talked = 'RH27',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 1, 4 }, { 'conger', 5, 2 }, { 'hull', 2, 1 }, { 'rock', 4, 0 }, { 'rock', 5, 4 } }, ground = { brine = { 4, 2, 4, 3 } } })
fight('queue', { title = 'In a line', soft = { .7, .8, 1, 1.15 }, lost = 'RH37', won = 'RH35', talked = 'RH36',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 1, 3 }, { 'pillar', 4, 0 }, { 'pillar', 4, 2 }, { 'pillar', 4, 4 }, { 'rock', 2, 0 } }, ground = { fog = { 5, 0, 5, 1, 5, 2, 5, 3, 5, 4 } } })
fight('keeper', { title = 'They do not bite', soft = { .9, 1.1, 1.35, 1.6 }, lost = 'RH48', won = 'RH46', talked = 'RH47',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 1, 3 }, { 'keeper', 5, 2 }, { 'dogfish', 4, 1 }, { 'dogfish', 4, 3 }, { 'rock', 2, 0 }, { 'rock', 3, 4 } }, ground = {} })
fight('office', { title = 'Somebody bigger', soft = { .75, .9, 1.1, 1.3 }, lost = 'RH58', won = 'RH56', talked = 'RH57',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 1, 3 }, { 'crabman', 5, 2 }, { 'apprentice', 4, 1 }, { 'apprentice', 4, 3 }, { 'apprentice', 5, 4 }, { 'rock', 3, 0 }, { 'rock', 2, 4 } }, ground = {} })

------------------------------------------------------------------ and when. One on every walk of two hours or more, while there are any left, but not on one that has a fight already
local DAY, DARK = 1, 2
local function later() return v('know_line') ~= 0 end
local MEET = {                                 -- page, when it can be, what has to be so, whether it goes before the rest
  { 'RH01', nil, function() return T.poorly() end, true },
  { 'RF40', DARK, nil, true },
  { 'RF10', DAY },
  { 'RF01', DAY },
  { 'RH10', nil, function() return T.S.water > 17 end },
  { 'RF20', DAY, function() return T.S.walks > 3 end },
  { 'RF30', nil, function() return T.S.walks > 3 end },
  { 'RH20', nil, function() return T.S.walks > 4 end },
  { 'RH50', DAY, function() return later() and v('met_tolls') ~= 0 end },
  { 'RH40', nil, function() return later() and v('met_dogs') ~= 0 end },
  { 'RH30', DAY, function() return later() and (T.S.level or 1) > 1 end },
}
local FULL = { RD08 = true, FS70 = true, R220 = true, R230 = true }      -- there is enough on that road
local function dark(h) h = h % 24; return h >= 19 or h < 5 end
local function spent()                         -- most of you have had enough for one day
  local a, b = 0, 0
  for _i, n in ipairs(D.party) do a, b = a + T.S.hp[n], b + T.max(n) end
  return a * 100 < b * 45
end
local road, way = D.road, D.way
function D.road(S, from, to)
  local e, e2 = road(S, from, to)
  local h = T.leg(from, to)
  if FULL[e] or h < 2 or to == 'light2' and not S.seen.light2 then return e, e2 end
  local first, last, l = S.left + 1, S.hour, {}
  S.met = S.met or {}
  for _i, q in ipairs(MEET) do
    if not S.met[q[1]] and (not q[2] or q[2] == DAY and not dark(first) or q[2] == DARK and (dark(first) or dark(last))) and (not q[3] or q[3]()) and (q[4] or not spent()) then
      if q[4] then l = { q } break end
      l[#l + 1] = q
    end
  end
  if not l[1] then return e, e2 end
  local q = l[1 + (S.walks + #S.me.trade) % math.min(2, #l)]      -- somebody else, on another day, meets them in another order
  S.met[q[1]] = true
  B.S.flags.rf_how = 0
  if q[2] == DARK and not dark(first) then S.meet = last; if e then return e, q[1] end return q[1] end
  S.meet = first
  return q[1], e
end
function D.way(S, at)
  local a = at:sub(1, 2)
  if a == 'RF' or a == 'RH' then return S.meet or S.hour end
  return way(S, at)
end

------------------------------------------------------------------ what is brought away
local G = D.goods
for id, q in pairs({
  comb = { 'A comb', 'the comb', 6, 'Bone', 'It has been in a net since Tuesday.', 'He said that he could let you have it at a special price, and then he would not take anything.' },
  net = { 'A net, folded', 'the net', 8, 'Quiet', 'It is the size of a pillow. It fished the bottom by itself for thirty years.', 'It is well made. Somebody would give good water for it.' },
  yoke = { 'A water yoke', 'the yoke', 6, 'For two buckets', 'It is worn smooth in the middle, by somebody’s neck.', 'You have not got two buckets.' },
}) do G[id] = { name = q[1], low = q[2], kind = 'To sell', price = q[3], facts = { q[4] }, text = { q[5], q[6] } } end
G.receipt = { name = 'A receipt', low = 'the receipt', kind = 'In your coat', price = 0, facts = { 'Stamped' }, text = { 'PAYED, it says, IN FULL. There is a drawing of you, with too many legs.', 'You had better keep it. Somebody might ask.' } }
local words = B.hook.words
function B.hook.words(k) if k == 'gone' then return T.number(6 * v('jars_gone')) end return words(k) end
end
