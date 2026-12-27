-- Four rules that a fight can have of its own. An app gives the name, the figure and the words; what it does is here.
-- Each takes a kind that is half made, and fills in the rest: K.x = B.relief({ name = .., fig = .., says = .. }).
local F = require('fight')
local K = F.KIND
local dist, up, max = F.dist, F.up, math.max
local B = {}
local function with(k, q) for a, b in pairs(q) do if k[a] == nil then k[a] = b end end k.side, k.boss = 2, true; return k end
local function nothing() end
local function nearest(S, f) return F.nearest(S, f, F.marks(S, f)) end
local function blow(S, f, it, e, sort)
  local t
  e.n, t, e.instead = F.blow(S, f, S.units[it.t], it.n, sort); e.t = t.id; e.meant = it.t
  return t
end

------------------------------------------------------------------ relief: each has come for one of you, and for nobody else
-- Whoever is touched goes off the board. The one who touched them stands in their square, and hits what they would have
-- hit, until the end of the next turn. Then they change back. If all of you are off at once it is over
local function room(S, c, r)                   -- the nearest square with nobody on it
  local best, bd
  for a = 0, F.W - 1 do for b = 0, F.H - 1 do
    local d = F.straight({ c = a, r = b }, { c = c, r = r })
    if F.on(a, b) and not F.at(S, a, b) and (not bd or d < bd) then best, bd = { c = a, r = b }, d end
  end end
  return best
end
function B.relieve(S, f, h)
  F.freed(S, h)
  if h.holds then local t = S.units[h.holds]; if t then t.held = nil end h.holds = nil end
  h.gone, h.hid = 'off', nil
  f.side, f.from, f.since = 3, h.id, S.round
  f.c, f.r = h.c, h.r
  S.gver = S.gver + 1
  F.check_over(S)
  if S.over == 'lost' then S.off = true end
end
function B.relief(k)
  return with(k, {
    start = function(S, f)
      local n = 0
      for _i, o in ipairs(S.units) do if o.kind == f.kind then n = n + 1; if o == f then break end end end
      for _i, o in ipairs(S.units) do if o.side == 1 then n = n - 1; if n == 0 then f.want = o.id end end end
      if not f.want then f.gone = 'left' end
    end,
    plan = function(S, f)
      if f.side == 3 then return { what = 'covers', t = f.from } end
      if f.signs then return { what = 'signs' } end
      local h = S.units[f.want]
      if not up(h) then return { what = 'waits', t = h.id } end
      local to, can = F.close_in(S, f, h)
      return { what = can and 'relieves' or 'comes', t = h.id, to = to }
    end,
    do_comes = nothing, do_signs = function(_S, f) f.signs = nil end,
    do_relieves = function(S, f, it, e)
      local h, d = S.units[it.t], F.d20(S)
      if not f.knows then S.thrown = d end
      if not (f.knows or d == 20 or d > 1 and d + F.atk(S, f) >= F.guard(S, h)) then e.what = 'misses' return end
      f.knows = nil
      B.relieve(S, f, h)
    end,
    dusk = function(S, f)
      if f.side ~= 3 or f.since == S.round then return nil end
      local e, h = { what = 'idles' }, S.units[f.from]
      local t = F.nearest(S, f, F.foes(S))
      if t and dist(f, t) <= 3 and F.sees(S, f, t) then e.what, e.t, e.n = 'helps', t.id, F.hurt(S, t, 8, f) end
      if S.over then return e end
      f.side = 2
      local q = room(S, h.c, h.r)              -- back over the line, and the one who was off is on again
      f.c, f.r, f.signs, f.from = q.c, q.r, true, nil
      h.gone = nil
      F.note(S, 'rested', h, nil, h.under and 0 or F.mend(S, h, 4))
      S.gver = S.gver + 1
      return e
    end,
    means = function(S, f, it, fill)
      local T = it.t and S.units[it.t]
      if it.what == 'covers' then return fill('Standing in for {T}, on your side, until the end of their next turn.', S, { T = T }) end
      local it_ = k.he and 'He' or 'It'
      if it.what == 'signs' then return 'Signing the book. ' .. it_ .. ' will do nothing else this turn.' end
      if it.what == 'waits' then return fill(it_ .. ' has come for {T}, and will wait.', S, { T = T }) end
      if it.what == 'comes' then return fill(it_ .. ' has come to relieve {T}, and nobody else.', S, { T = T }) end
      return fill(it_ .. (f.knows and ' is going to relieve {T}, and will not miss.' or ' is going to relieve {T}. No harm is meant.'), S, { T = T })
    end })
end
-- a thing to be reported. It has to be true, and it is only news once. said: what goes into the book; is(S, u, t): whether it is so
function B.report(key, text, is)
  return { text = text, near = 2, when = function(S, u, t) return t.want == u.id and not (S.told and S.told[key]) end,
    pass = function(S, u, t)
      if is(S, u, t) then S.told = S.told or {}; S.told[key] = true; F.leave(S, t, 'left') else t.knows = true end
    end, yes = function(_S, _u, t) return t.gone and 'r_' .. key or 'untrue' end }
end

------------------------------------------------------------------ pegs: what is hit comes off, and is hung up
-- Every blow that lands takes one of three buttons, and hangs it on an empty post. He hits 3 harder for each thing that is
-- hanging. Anybody beside a post can take it down, for an action
function B.hung(S) local n, free = 0, nil; for _i, o in ipairs(S.units) do if o.kind == 'post' then if o.has then n = n + 1 else free = free or o end end end return n, free end
function B.peg(S, t)
  local _n, post = B.hung(S)
  if not post then return false end
  local does, name = F.kind(t).does, nil
  t.lost = t.lost or {}
  for _i, d in ipairs({ does[1], does[2], does[3] }) do if not t.lost[d] and (not name or t.last ~= name) then name = d end end      -- what they did last, or else the last they have
  if not name then return false end
  t.lost[name] = true
  post.has, post.of = name, t.id
  S.gver = S.gver + 1
  F.note(S, 'pegged', t); S.log[#S.log].s = name
  return true
end
function B.unpeg(S, u, post)
  local o = S.units[post.of]
  if o.lost then o.lost[post.has] = nil end
  F.note(S, u and (o.id == u.id and 'mine' or 'redeemed') or 'given', u or o, o); S.log[#S.log].s = post.has
  post.has, post.of = nil, nil
  S.gver = S.gver + 1
  S.fetched = (S.fetched or 0) + 1
end
function B.all_down(S) for _i, o in ipairs(S.units) do if o.kind == 'post' and o.has then B.unpeg(S, nil, o) end end end
K.post = { side = 0, fig = 47, figs = 48, name = 'a post', take = B.unpeg }
function B.pegs(k)
  local function n_of(S) return F.hard(S, (k.hits or 7) + 3 * B.hung(S)) end
  return with(k, {
    plan = function(S, f)
      local t = nearest(S, f)
      if not t then return { what = 'waits' } end
      local to, can = F.close_in(S, f, t)
      return { what = can and 'takes' or 'comes', t = t.id, n = can and n_of(S) or nil, to = to }
    end,
    do_comes = nothing,
    do_takes = function(S, f, it, e) local t = blow(S, f, it, e, 'blunt'); if e.n > 0 and up(t) then B.peg(S, t) end end,
    means = function(S, _f, it, fill)
      if not it.t then return nil end
      local _n, post = B.hung(S)
      if it.what == 'comes' then return fill('Coming for {T}. What he hits comes off, and he hangs it on a post.', S, { T = S.units[it.t] }) end
      return fill(post and 'He means to hit {T} for {n}, and hang up whatever comes off.' or 'He means to hit {T} for {n}. All his posts are full.', S, { T = S.units[it.t], n = it.n })
    end })
end

------------------------------------------------------------------ the account: harm does not hurt him. It is entered, and charged
-- When there is enough in it he charges it, so much at a time, to whichever of you has the most life and has not settled yet.
-- Whoever takes that and is still standing has settled. When everybody's is settled he shuts the book
function B.best_off(S)
  local b
  for _i, h in ipairs(F.heroes(S)) do if not h.settled and (not b or h.hp > b.hp) then b = h end end
  return b
end
local function open_ones(S) local n, all = 0, 0; for _i, u in ipairs(S.units) do if u.side == 1 then all = all + 1; if not u.settled and not u.gone then n = n + 1 end end end return n, all end
function B.settle(S, f, t)
  t.settled = true
  local left, all = open_ones(S)
  F.note(S, 'settled', t, nil, left)
  f.hp = max(0, (f.max * left + all - 1) // all)
  if left == 0 then B.shut(S) end
end
function B.shut(S) for _i, o in ipairs(S.units) do if o.side == 2 and not o.gone then F.leave(S, o, 'left') end end end
function B.account(k)
  local function sum(S) return F.flat(S, k.sum or 10) end
  return with(k, {
    books = true,
    plan = function(S, f)
      if (f.owed or 0) >= sum(S) then local t = B.best_off(S); if t then return { what = 'charges', t = t.id, n = sum(S) } end end
      local t = nearest(S, f)
      if not t then return { what = 'waits' } end
      local to, can = F.close_in(S, f, t)
      return { what = can and 'bills' or 'comes', t = t.id, n = can and F.hard(S, k.hits or 8) or nil, to = to }
    end,
    do_comes = nothing,
    dusk = function(S) if open_ones(S) == 0 then B.shut(S); return { what = 'shuts' } end end,      -- whoever still owed has been taken
    do_bills = function(S, f, it, e) blow(S, f, it, e, 'blunt') end,
    do_charges = function(S, f, it, e)
      local t = S.units[it.t]
      f.owed = f.owed - sum(S)                 -- the rest stays in the book
      e.n = F.hurt(S, t, it.n)
      if not up(t) then return end
      B.settle(S, f, t)
    end,
    means = function(S, f, it, fill)
      local T, owed = it.t and S.units[it.t], f.owed or 0
      if it.what == 'charges' then return fill('He will charge {n} of it to {T}, who [have|has] the most life of those who still owe.', S, { T = T, n = it.n }) .. ' In the book: ' .. owed .. '.' end
      local s = owed > 0 and ' In the book: ' .. owed .. '. He charges at ' .. sum(S) .. '.' or ' Harm does not hurt him. It is entered in the book.'
      if it.what == 'comes' then return fill('Coming for {T}.', S, { T = T }) .. s end
      if it.what == 'bills' then return fill('He means to present {T} with a bill, for {n}.', S, { T = T, n = it.n }) .. s end
      return nil
    end })
end
-- a thing out of the bag, taken instead: it settles the account of whoever hands it over. He takes two in all
function B.in_kind(item, text)
  return { text = text, near = 1, when = function(S, u) return (S.bag[item] or 0) > 0 and not u.settled and (S.in_kind or 0) < 2 end,
    pass = function(S, u, t) S.bag[item] = S.bag[item] - 1; S.in_kind = (S.in_kind or 0) + 1; B.settle(S, t, u) end, yes = 'inkind' }
end

------------------------------------------------------------------ watched: what is looked at does not move
-- Each of you looks at the nearest one you can see. You cannot see round a building, or through fog. Whichever nobody is
-- looking at comes, and strikes. When every one of them has been looked at for a whole turn, so many times, they give it up
function B.sees(S, a, b)                       -- a straight line from the one to the other, with no building across it
  if not F.sees(S, a, b) then return false end
  local dx, dy = b.c - a.c, b.r - a.r
  for r = math.min(a.r, b.r), max(a.r, b.r) do for c = math.min(a.c, b.c), max(a.c, b.c) do
    if F.wall(c, r) then
      local from, to = 0, 1                    -- how much of the line is over this square
      for _i, q in ipairs({ { a.c, dx, c }, { a.r, dy, r } }) do
        local lo, hi = q[3] - 0.49 - q[1], q[3] + 0.49 - q[1]
        if q[2] == 0 then if lo > 0 or hi < 0 then to = -1 end
        else
          lo, hi = lo / q[2], hi / q[2]
          from, to = max(from, math.min(lo, hi)), math.min(to, max(lo, hi))
        end
      end
      if from < to then return false end
    end
  end end
  return true
end
function B.looking(S, h)                       -- the one that this one of yours is looking at
  local best, bd
  if h.side ~= 1 or not up(h) then return nil end
  for _i, f in ipairs(S.units) do
    if f.side == 2 and up(f) and F.kind(f).watched and B.sees(S, h, f) then local d = dist(h, f); if not bd or d < bd then best, bd = f, d end end
  end
  return best
end
function B.seen(S)
  if S.theirs and S.seen then return S.seen end      -- as it was when you had finished. It is not worked out again half way through
  local o = {}
  for _i, h in ipairs(F.heroes(S)) do local f = B.looking(S, h); if f and not o[f.id] then o[f.id] = h.id end end
  if S.theirs then S.seen = o end
  return o
end
F.LOOKS = B.looking
function B.watched(k)
  return with(k, { watched = true,
    plan = function(S, f)
      local by = B.seen(S)[f.id]
      if by then return { what = 'keeps', t = by } end
      local t = nearest(S, f)
      if not t then return { what = 'waits' } end
      local to, can = F.close_in(S, f, t)
      return { what = can and 'falls' or 'comes', t = t.id, n = can and F.hard(S, k.hits or 12) or nil, to = to }
    end,
    do_comes = nothing,
    do_falls = function(S, f, it, e) blow(S, f, it, e, 'blunt') end,
    dusk = function(S, f)
      local all = true
      for _i, o in ipairs(S.units) do
        if o.kind == f.kind and not o.gone then
          if o.id < f.id then return nil end   -- the first of them speaks for all
          all = all and (o.kept or (S.seen or {})[o.id])
        end
      end
      for _i, o in ipairs(S.units) do o.kept = nil end
      if not all then return nil end
      S.stills = (S.stills or 0) + 1
      if S.stills < F.DEPTH[S.depth].waits then F.note(S, 'stills', f, nil, S.stills); return { what = 'all' } end
      for _i, o in ipairs(S.units) do if o.kind == f.kind and not o.gone then F.leave(S, o, 'left') end end
      return { what = 'given' }
    end,
    means = function(S, _f, it, fill)
      local T = it.t and S.units[it.t]
      if it.what == 'keeps' then return fill('{T} [are|is] looking, so it stands still. Turns with all of them looked at: ' .. (S.stills or 0) .. ' of ' .. F.DEPTH[S.depth].waits .. '.', S, { T = T }) end
      if it.what == 'comes' then return fill('Nobody is looking at it. It will come for {T}.', S, { T = T }) end
      if it.what == 'falls' then return fill('Nobody is looking at it. It will fall on {T}, for {n}.', S, { T = T, n = it.n }) end
      return nil
    end })
end

------------------------------------------------------------------ led: they take whoever is by themselves, and walk them off
-- Nobody can be led who has two others beside them (one, if fewer than four are standing). When everybody has been in a ring for
-- so many turns, or somebody holds out a hand, they come along instead. A bank of fog goes to and fro over the board
function B.fast(S, h)
  local n, all = 0, 0
  for _i, o in ipairs(F.heroes(S)) do all = all + 1; if o ~= h and dist(o, h) == 1 then n = n + 1 end end
  return n >= (all > 3 and 2 or 1)
end
function B.ring(S) for _i, h in ipairs(F.heroes(S)) do if not B.fast(S, h) then return false end end return true end
local function walked(S, t)                    -- two squares farther in, if there is room, away from the rest
  local n = 0
  for _i = 1, F.kind(t).heavy and 1 or 2 do
    local best, bv
    for _j, q in ipairs({ { 1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local c, r = t.c + q[1], t.r + q[2]
      if F.on(c, r) and not F.at(S, c, r) then
        local v = c * 4
        for _k, h in ipairs(F.heroes(S)) do if h ~= t then v = v + dist(h, { c = c, r = r }) end end
        if not bv or v > bv then best, bv = { c, r }, v end
      end
    end
    if not best then break end
    t.c, t.r = best[1], best[2]; n = n + 1
  end
  return n
end
function B.led(k)
  return with(k, {
    plan = function(S, f)
      local l = {}
      for _i, h in ipairs(F.marks(S, f)) do if not B.fast(S, h) then l[#l + 1] = h end end
      local t = F.nearest(S, f, l)
      if not t then return { what = 'waits' } end
      local to, can = F.close_in(S, f, t)
      return { what = can and 'leads' or 'comes', t = t.id, n = can and F.hard(S, k.hits or 6) or nil, to = to }
    end,
    do_comes = nothing,
    do_leads = function(S, f, it, e)
      local t = blow(S, f, it, e, 'cold')
      if e.n > 0 and up(t) then F.freed(S, t); e.pulled = walked(S, t) end
    end,
    dusk = function(S, f)
      for _i, o in ipairs(S.units) do if o.kind == f.kind and not o.gone and o.id < f.id then return nil end end      -- the first of them speaks for all
      local c = 5 - (S.round - 1) % 4          -- the bank: two of the squares of a column, then of the next
      for r = 0, F.H - 1 do if (r + S.round) % 3 ~= 0 then F.lay(S, c, r, 'fog', 2) end end
      if not B.ring(S) then S.rings = nil; return nil end
      S.rings = (S.rings or 0) + 1
      if S.rings < F.DEPTH[S.depth].waits - 1 then return { what = 'looks' } end
      for _i, o in ipairs(S.units) do if o.kind == f.kind and not o.gone then F.leave(S, o, 'left') end end
      return { what = 'joins' }
    end,
    means = function(S, _f, it, fill)
      local T = it.t and S.units[it.t]
      if it.what == 'waits' then return 'Nobody here is by themselves, so it has nobody to take. Turns like that: ' .. (S.rings or 0) .. ' of ' .. F.DEPTH[S.depth].waits - 1 .. '.' end
      if it.what == 'comes' then return fill('It is coming for {T}, who [have|has] not got two others beside {T}.', S, { T = T }) end
      if it.what == 'leads' then return fill('It means to take {T} by the hand, and walk {T} off, for {n}.', S, { T = T, n = it.n }) end
      return nil
    end })
end

-- a square of building. Nobody stands on it, and nothing is aimed through it
K.wall = { side = 0, fig = 0, tall = true, name = 'a wall' }
return B
