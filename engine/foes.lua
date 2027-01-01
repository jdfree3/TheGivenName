-- The foes' own rules. Every kind has something it always does, and a way past it that is not a fight.
-- plan(S, f) says what it means to do, do_<what>(S, f, it, e) does it. The board shows the first and never lies.
local F = require('fight')
local K = F.KIND
local dist, up = F.dist, F.up
-- how hard each of them hits. F.now is whoever is at it, and swing what they rolled when the round began
local N = { grip = 13, squeeze = 10, grasp = 11, calls = 5, attends = 13, cuts = 11, throws = 8, lights = 4, bites = 17 }
local function H(S, what) return math.floor(N[what] * F.DEPTH[S.depth].harm * (S.soft or 1) * (S.mild or 1) * (1 + .07 * (S.rank or 0)) * (F.now and F.now.swing or 1) + 0.5) end
F.force = H
function F.flat(S, n) return math.floor(n * F.DEPTH[S.depth].harm * (S.soft or 1) * (S.mild or 1) * (1 + .07 * (S.rank or 0)) + 0.5) end      -- the same every round: a debt, say
function F.hard(S, n) return math.floor(n * F.DEPTH[S.depth].harm * (S.soft or 1) * (S.mild or 1) * (1 + .07 * (S.rank or 0)) * (F.now and F.now.swing or 1) + 0.5) end      -- the same, for a blow with no name

local function find(l, fn) local b, bv; for _i, t in ipairs(l) do local v = fn(t); if v and (not b or v < bv) then b, bv = t, v end end return b end
local function strike(n, sort) return function(S, f, it, e) local t; e.n, t, e.instead = F.blow(S, f, S.units[it.t], type(n) == 'string' and H(S, n) or n, sort); e.t = t.id; e.meant = it.t end end
local function nothing() end
local function goes(S, f) F.leave(S, f, 'left') end

-- things that stand about
K.rock = { side = 0, fig = 17, name = 'A rock' }
K.barrel = { side = 0, fig = 16, name = 'A barrel', push = true, oilcask = true }
K.hull = { side = 0, fig = 21, name = 'An empty barrel', push = true }

------------------------------------------------------------------ crabs who collect: they take hold first
K.bailiff = { side = 2, fig = 5, low = true, name = 'the Bailiff', family = 'bailiffs', life = 42, guard = 15, atk = 9, move = 3, heavy = true,
  plan = function(S, f)
    if f.holds then local t = S.units[f.holds]; if up(t) and dist(f, t) == 1 then return { what = 'squeeze', t = t.id, n = H(S, 'squeeze') } end end
    local l = F.marks(S, f)
    local t = find(l, function(h) return h.stand == S.round and dist(f, h) <= 3 and dist(f, h) end) or F.nearest(S, f, l)
    if not t then return { what = 'waits' } end
    local to, can = F.close_in(S, f, t)
    return { what = can and 'grip' or 'comes', t = t.id, n = can and H(S, 'grip') or nil, to = to }
  end,
  do_grip = function(S, f, it, e)
    strike('grip')(S, f, it, e)
    local t = S.units[e.t]
    if e.n > 0 and up(t) then F.freed(S, t); t.held = f.id; f.holds = t.id; e.held = true end
  end,
  do_squeeze = function(S, f, it, e) e.n = F.hurt(S, S.units[it.t], H(S, 'squeeze'), f) end,
  do_comes = nothing,
  says = {
    { text = 'Pay it. (A bandage)', near = 1, when = function(S) return (S.bag.bandage or 0) > 0 end,
      pass = function(S, _u, t) S.bag.bandage = S.bag.bandage - 1; K.bailiff.paid(S, t) end, yes = 'bandage' },
    { text = 'Pay it. (All your Swell)', near = 1, when = function(_S, u) return (u.swell or 0) >= 3 end,
      pass = function(S, u, t) u.swell = 0; K.bailiff.paid(S, t) end, yes = 'swell' },
    { text = 'Ask what the charge is.', attr = 'wits', dc = 16, pass = function(S, _u, t) K.bailiff.paid(S, t) end, yes = 'charge', no = 'nocharge' },
  },
  -- it takes three payments. After each it lets go and writes something down
  paid = function(S, t)
    if t.holds then local h = S.units[t.holds]; h.held = nil; t.holds = nil end
    t.paid = (t.paid or 0) + 1; t.stun = true
    if t.paid >= 3 then F.leave(S, t, 'left') end
  end,
}

------------------------------------------------------------------ the drowned, sent ahead: each has come for one person
local function wanted(S, f)
  local c = f.cried and S.units[f.cried]
  if c and up(c) then return c end
  local w = f.want and S.units[f.want]
  if w and up(w) and not w.hid then return w end
  if w and up(w) then return F.nearest(S, f, F.marks(S, f)) end      -- it has lost them for now, and will settle for somebody else
  w = F.nearest(S, f, F.marks(S, f))
  f.want = w and w.id
  return w
end
K.caller = { side = 2, fig = 4, name = 'a Caller', family = 'callers', life = 20, guard = 13, atk = 8, move = 3, swims = true, drowned = true,
  start = function(S, f)                       -- no two for the same person while there are people to go round
    if S.all_for then for _i, u in ipairs(S.units) do if u.kind == S.all_for then f.want = u.id return end end end
    local l, taken = F.marks(S, f), {}
    for _i, o in ipairs(S.units) do if o.want then taken[o.want] = true end end
    local free = {}
    for _i, h in ipairs(l) do if not taken[h.id] and not F.kind(h).oak then free[#free + 1] = h end end
    if #l == 0 then return end                 -- everybody is hidden: it will find somebody when it can see them
    f.want = F.pick(S, #free > 0 and free or l).id
  end,
  plan = function(S, f)
    local t = wanted(S, f)
    if not t then return { what = 'waits' } end
    local to, can = F.close_in(S, f, t)
    if can then return { what = 'grasp', t = t.id, n = H(S, 'grasp'), to = to } end
    if F.ground(S, f.c, f.r) == 'brine' and dist(f, t) >= 2 and not t.held then return { what = 'calls', t = t.id, n = H(S, 'calls') } end
    return { what = 'comes', t = t.id, to = to }
  end,
  do_grasp = strike('grasp'),
  do_calls = function(S, f, it, e)              -- it says the name, and the name hurts, and they come
    local t = S.units[it.t]
    e.n = F.hurt(S, t, H(S, 'calls'), f)
    if up(t) then e.pulled = F.drag(S, f, t, 2) end
  end,
  do_comes = nothing,
  says = {
    -- it works once for each of you, takes the whole turn, and has to be said to its face
    { text = 'Answer it. (Your whole turn)', near = 1, cost = 2, when = function(_S, u, t) return t.want == u.id and not u.answered end,
      pass = function(S, u, t) u.answered = true; F.leave(S, t, 'left') end, yes = 'answered' },
    { text = 'Say that it is you.', attr = 'voice', dc = 13, when = function(_S, u, t) return t.want ~= u.id end,
      pass = function(_S, u, t) t.want = u.id end, yes = 'itsme', no = 'notyou' },
    { text = 'Say that they have moved.', attr = 'wits', dc = 15, pass = function(_S, _u, t) t.stun = true end, yes = 'moved', no = 'notmoved' },
  },
}

------------------------------------------------------------------ gulls the height of a man: they will not touch the healthy
local function poorly(S, f) return find(F.marks(S, f), function(h) return h.hp * 2 < h.max and h.hp / h.max end) end
K.curate = { side = 2, fig = 6, name = 'the Curate', family = 'parsons', life = 22, guard = 14, atk = 9, move = 4, flies = true,
  plan = function(S, f)
    local t = poorly(S, f)
    if not t then return { what = 'waits', n = (f.wait or 0) + 1 } end
    local to, can = F.close_in(S, f, t)
    return { what = can and 'attends' or 'comes', t = t.id, n = can and H(S, 'attends') or nil, to = to }
  end,
  do_attends = strike('attends', 'blade'), do_comes = nothing,
  do_waits = function(S, f, _it, e)
    f.wait = (f.wait or 0) + 1
    if f.wait >= F.DEPTH[S.depth].waits then goes(S, f); e.what = 'kept' end
  end,
  says = {
    { text = 'Say that everyone here is quite well.', attr = 'voice', dc = function(S) return poorly(S) and 17 or 11 end,
      pass = function(S, _u, t) t.wait = (t.wait or 0) + 1; t.stun = true; if t.wait >= F.DEPTH[S.depth].waits then goes(S, t) end end, yes = 'well', no = 'notwell' },
    { text = 'Ask it to take a seat.', attr = 'nerve', dc = 14, pass = function(_S, _u, t) t.stun = true end, yes = 'seat', no = 'noseat' },
  },
}

------------------------------------------------------------------ people: they fight for profit and run at a loss
local function crew(S) local n, left = 0, 0; for _i, u in ipairs(S.units) do if u.side == 2 and F.kind(u).family == 'wreckers' then n = n + 1; if up(u) then left = left + 1 end end end return n, left end
local function loss(S, f)
  local n, left = crew(S)
  return f.hp * 4 <= f.max or (n > 2 and left == 1)
end
local function price(S, _u, t)
  local n, left = crew(S)
  return 20 - 2 * (n - left) - (t.hp * 2 < t.max and 3 or 0) - math.min(4, 2 * (t.haggled or 0))
end
local bribe = { text = 'Offer him a better price.', attr = 'voice', dc = price, pass = function(S, _u, t) goes(S, t) end,
  fail = function(_S, _u, t) t.haggled = (t.haggled or 0) + 1 end, yes = 'price', no = 'noprice' }
K.wrecker = { side = 2, fig = 12, name = 'a Wrecker', family = 'wreckers', life = 28, guard = 14, atk = 9, move = 3,
  plan = function(S, f)
    if loss(S, f) then return { what = 'runs' } end
    local best = find(F.marks(S, f), function(h)
      local _q, can = F.close_in(S, f, h)
      return (can and 0 or 100) + dist(f, h) + F.guard(S, h) + h.hp * 0.7
    end)
    if not best then return { what = 'waits' } end
    local to, can = F.close_in(S, f, best)
    return { what = can and 'cuts' or 'comes', t = best.id, n = can and H(S, 'cuts') or nil, to = to }
  end,
  do_cuts = function(S, f, it, e)
    local n, t = H(S, 'cuts'), S.units[it.t]
    if F.DEPTH[S.depth].gang then for _i, o in ipairs(F.foes(S)) do if o.id ~= f.id and dist(o, t) == 1 then n = H(S, 'cuts') + 2 end end end
    strike(n, 'blade')(S, f, it, e)
  end,
  do_comes = nothing, do_runs = function(S, f) goes(S, f) end,
  says = { bribe,
    { text = 'Ask what his mother thinks he does.', attr = 'nerve', dc = 15, pass = function(_S, _u, t) t.stun = true; t.trip = true end, yes = 'mother', no = 'nomother' } },
}
K.linkman = { side = 2, fig = 13, name = 'the Linkman', family = 'wreckers', life = 24, guard = 14, atk = 8, move = 3, link = true,
  plan = function(S, f)
    if f.doused then return { what = 'home' } end
    if loss(S, f) then return { what = 'runs' } end
    local l = F.marks(S, f)
    if #l == 0 then return { what = 'waits' } end
    local function seen(a, n) return find(l, function(h) return dist(a, h) <= n and F.sees(S, a, h) and dist(a, h) end) end
    local function oiled(a) return find(l, function(h) return dist(a, h) <= 4 and F.sees(S, a, h) and F.ground(S, h.c, h.r) == 'oil' and F.kind(h).guard end) end
    -- where he likes to stand: three away, dry, and out of the oil
    local best, bv = nil, 1e9
    local here = { c = f.c, r = f.r, steps = 0, harm = 0 }
    local opts = F.reach(S, f); opts[#opts + 1] = here
    for _i, q in ipairs(opts) do
      local g = F.ground(S, q.c, q.r)
      local d = dist(q, F.nearest(S, q, l))
      local v = math.abs(d - 3) * 3 + q.steps / 4 + (g == 'brine' and 40 or g == 'oil' and 12 or 0) + q.harm * 5 - (oiled(q) and 8 or 0) - (seen(q, 3) and 3 or 0)
      if v < bv then best, bv = q, v end
    end
    local to = best.steps > 0 and best or nil
    local o = oiled(best)
    if o then return { what = 'lights', t = o.id, n = 4, to = to } end
    local t = seen(best, 3)
    if t then return { what = 'throws', t = t.id, n = H(S, 'throws'), to = to } end
    return { what = 'comes', to = to }
  end,
  do_lights = function(S, f, it) local t = S.units[it.t]; F.flame(S, t.c, t.r, f) end,
  do_throws = strike('throws', 'fire'), do_comes = nothing, do_runs = function(S, f) goes(S, f) end, do_home = function(S, f) goes(S, f) end,
  says = {
    { text = 'Point out what he is standing in.', when = function(S, _u, t) return F.ground(S, t.c, t.r) == 'oil' end,
      pass = function(_S, _u, t) t.stun = true end, yes = 'standing' },
    bribe,
    { text = 'Ask him to hold the light still.', attr = 'wits', dc = 14, pass = function(_S, _u, t) t.stun = true end, yes = 'still', no = 'nostill' },
  },
}

------------------------------------------------------------------ what lived below: it finds you by light, and has no loyalties
function F.lit(S, u)
  if not up(u) or u.side == 0 then return false end
  local k = F.kind(u)
  if (k.lamp and not u.dark) or (k.link and not u.doused) then return true end
  for _i, d in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do if F.ground(S, u.c + d[1], u.r + d[2]) == 'fire' and F.on(u.c + d[1], u.r + d[2]) then return true end end
  return false
end
K.lanternmouth = { deaf = true, side = 2, fig = 14, low = true, name = 'the Lanternmouth', family = 'below', life = 48, guard = 14, atk = 10, move = 3, heavy = true,
  plan = function(S, f)
    local t = find(S.units, function(u) return u.id ~= f.id and not u.hid and F.lit(S, u) and dist(f, u) + (u.side == 2 and 2.5 or 0) + u.hp / 100 end)
    if not t then return { what = 'drifts', n = (f.dark or 0) + 1 } end
    local to, can = F.close_in(S, f, t)
    return { what = can and 'bites' or 'comes', t = t.id, n = can and H(S, 'bites') or nil, to = to }
  end,
  do_bites = function(S, f, it, e) f.dark = 0; strike('bites')(S, f, it, e) end,
  do_comes = function(_S, f) f.dark = 0 end,
  do_drifts = function(S, f, _it, e) f.dark = (f.dark or 0) + 1; if f.dark >= 2 then goes(S, f); e.what = 'gone' end end,
}
-- a lamp can be covered, for an action: no light, and no lamp craft until it is uncovered
function F.cover(S, u)
  if u.acts < 1 or not F.kind(u).lamp then return false end
  u.acts = u.acts - 1; u.dark = not u.dark or nil
  F.note(S, u.dark and 'covered' or 'uncovered', u)
  return true
end
return K
