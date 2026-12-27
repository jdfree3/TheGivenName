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
function B.hung(S) local n, free = 0, nil; for _i, o in ipairs(S.units) do if F.kind(o).pegs then if o.has then n = n + 1 elseif o.cut ~= S.round then free = free or o end end end return n, free end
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
function B.all_down(S) for _i, o in ipairs(S.units) do if F.kind(o).pegs and o.has then B.unpeg(S, nil, o) end end end
K.post = { side = 0, fig = 47, figs = 48, name = 'a post', take = B.unpeg, pegs = true }
-- a line that is tied up at its corners. A corner with nothing on it can be cut, and nothing is hung there while it is. If all of
-- them are cut in one turn the whole of it comes down, and that is the end of the fight. In the dusk of the round he ties them again
function B.down(S)
  S.fallen = true
  B.all_down(S)
  for _i, o in ipairs(S.units) do if o.side == 2 and not o.gone then F.leave(S, o, 'left') end end
end
function B.cut(S, u, post)
  if post.has then return B.unpeg(S, u, post) end
  local n, all = 0, 0
  post.cut = S.round
  for _i, o in ipairs(S.units) do if F.kind(o).corner then all = all + 1; if o.cut == S.round then n = n + 1 end end end
  F.swell(S, u, 1)
  S.gver = S.gver + 1
  if n == all then F.note(S, 'cut_all', u); B.down(S) else F.note(S, 'cut_one', u, nil, all - n) end
end
K.corner = { side = 0, fig = 47, figs = 41, name = 'a corner', take = B.cut, pegs = true, corner = true, term = 's.cutline',
  hand = function(S, t) return t.has and 'Take down' or t.cut ~= S.round and 'Cut' or nil end,
  says_of = function(S, t)
    if t.has then return F.SKILL[t.has].name .. ' is hanging on it. Stand beside it and take it down, and it can be cut after that.' end
    if t.cut == S.round then return 'It is cut. He will tie it up again when he has had his turn.' end
    return 'One of the four corners of the line. Cut all four in one turn, and it comes down.'
  end }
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
        if F.kind(o).watched and not o.gone then
          if o.id < f.id then return nil end   -- the first of them speaks for all
          all = all and (o.kept or (S.seen or {})[o.id])
        end
      end
      for _i, o in ipairs(S.units) do o.kept = nil end
      if not all then return nil end
      S.stills = (S.stills or 0) + 1
      if S.stills < F.DEPTH[S.depth].waits then F.note(S, 'stills', f, nil, S.stills); return { what = 'all' } end
      for _i, o in ipairs(S.units) do if F.kind(o).watched and not o.gone then F.leave(S, o, 'left') end end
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

------------------------------------------------------------------ carried off: they want the things that stand about, and not you
-- A thing is a kind with carried, and is there while it has. Whoever takes one makes for the cart, off the last column, and comes
-- back for another. Any harm at all and he drops it, and it is where it was. When there is none left to take, they go
function B.things(S) local o = {}; for _i, u in ipairs(S.units) do if F.kind(u).carried and u.has then o[#o + 1] = u end end return o end
function B.drop(S, f)
  local p = f.has and S.units[f.has]
  f.has = nil
  if p then p.has = true; S.gver = S.gver + 1; F.note(S, 'dropped', f, p) end
end
function B.carry(k)
  local function cartward(S, f)
    local best, bv
    for _i, q in ipairs(F.reach(S, f)) do local v = q.c * 10 - q.steps - q.harm * 5; if q.c > f.c and (not bv or v > bv) then best, bv = q, v end end
    return best
  end
  with(k, {
    struck = function(S, f) if f.has then B.drop(S, f) end end,
    plan = function(S, f)
      if f.has then return f.c == F.W - 1 and { what = 'loads', t = f.has } or { what = 'carries', t = f.has, to = cartward(S, f) } end
      local p, pd
      for _i, o in ipairs(B.things(S)) do local d = dist(f, o); if not pd or d < pd then p, pd = o, d end end
      local h = nearest(S, f)
      if h and (dist(f, h) == 1 and S.round % 2 == 0 or not p) then      -- every other turn he sees to whoever is in his way
        for _i, o in ipairs(S.units) do if not p and o.side == 2 and up(o) and o.has then p = o end end
        if p then
          local to, can = F.close_in(S, f, h)
          return { what = can and 'yokes' or 'nears', t = h.id, n = can and F.hard(S, k.hits or 8) or nil, to = to }
        end
      end
      if not p or p.side == 2 then return { what = 'runs' } end
      local to, can = F.close_in(S, f, p)
      return { what = can and 'unhooks' or 'after', t = p.id, to = to }
    end,
    do_nears = nothing, do_after = nothing, do_carries = nothing,
    do_runs = function(S, f) F.leave(S, f, 'left') end,
    do_unhooks = function(S, f, it, e)
      local p = S.units[it.t]
      if not p.has then e.what = 'late' return end
      p.has = nil; f.has = p.id; S.gver = S.gver + 1
    end,
    do_loads = function(S, f) f.has = nil; S.carried = (S.carried or 0) + 1; S.gver = S.gver + 1 end,
    do_yokes = function(S, f, it, e) blow(S, f, it, e, 'blunt') end,
    means = function(S, f, it, fill)
      local T = it.t and S.units[it.t]
      local he = k.he == false and 'It' or 'He'
      if it.what == 'unhooks' then return he .. ' means to take what is on that peg.' end
      if it.what == 'after' then return he .. ' is making for the nearest peg.' end
      if it.what == 'carries' then return he .. ' has one, and is making for the cart. Hit him, and he drops it.' end
      if it.what == 'loads' then return he .. ' is at the cart. Hit him now, or that one is gone.' end
      if it.what == 'nears' then return fill('Coming to get {T} out of the way.', S, { T = T }) end
      if it.what == 'yokes' then return fill('{T} [are|is] in his way, and it will cost {T} {n}.', S, { T = T, n = it.n }) end
      return nil
    end })
  k.boss = nil
  return k
end

------------------------------------------------------------------ a current: it runs along one row a turn, and takes along whoever stands there
-- Everybody in that row goes two squares nearer to the last column. Somebody of the place (a kind with folk) who is there already goes
-- over the edge of it. Tie them on, for an action each, and it cannot have them. When it can have nobody it gives up
local function bound(S) local loose, all, lost = {}, 0, 0; for _i, u in ipairs(S.units) do if F.kind(u).folk then all = all + 1; if u.gone then lost = lost + 1 elseif not u.on then loose[#loose + 1] = u end end end return loose, all, lost end
B.loose = bound
function B.tie(S, u, t)
  t.on = true
  F.swell(S, u, 1)
  local n = #bound(S)
  F.note(S, 'roped', u, t, n)
  if n == 0 then S.roped = true; for _i, o in ipairs(S.units) do if o.side == 2 and not o.gone then F.leave(S, o, 'left') end end end
end
function B.folk(k)
  k.side, k.folk, k.person, k.take, k.term = 0, true, true, B.tie, 's.tieon'
  k.hand = function(_S, t) return not t.on and 'Tie on' or nil end
  k.says_of = function(_S, t) return k.name:sub(1, 1):upper() .. k.name:sub(2) .. '. ' .. k.there .. (t.on and ' The rope is on, and it cannot have them.' or ' Stand beside them, and tie them on.') end
  return k
end
function B.current(k)
  return with(k, {
    heavy = true, flies = true,
    plan = function(S, f)
      local best, bv
      for r = 0, F.H - 1 do
        local v, first = 0, nil
        for _i, u in ipairs(S.units) do
          if u.r == r and not u.gone and u ~= f then
            if F.kind(u).folk and not u.on then v = v + 3 + u.c / 4; if not first or not F.kind(first).folk then first = u end
            elseif u.side == 1 and up(u) then v = v + 1; first = first or u end
          end
        end
        if first and (not bv or v > bv) then best, bv = { first, r }, v end
      end
      if not best then return { what = 'waits' } end
      return { what = 'floods', t = best[1].id, row = best[2], n = F.hard(S, k.hits or 6) }
    end,
    do_floods = function(S, f, it, e)
      local l = {}
      for _i, u in ipairs(S.units) do if u.r == it.row and not u.gone and u ~= f and (F.kind(u).folk and not u.on or u.side == 1 and up(u) and u.brace ~= S.round) then l[#l + 1] = u end end
      table.sort(l, function(a, b) return a.c > b.c end)
      e.what = #l > 0 and 'floods' or 'missed'
      e.n = 0
      for _i, u in ipairs(l) do
        F.freed(S, u)
        for _k = 1, F.kind(u).heavy and 1 or 2 do
          if u.c == F.W - 1 then
            if F.kind(u).folk then u.gone = 'well'; F.note(S, 'welled', u) else F.note(S, 'soused', u, nil, F.hurt(S, u, it.n, f, 'water')) end
            break
          end
          if not F.on(u.c + 1, u.r) or F.wall(u.c + 1, u.r) or F.at(S, u.c + 1, u.r) then break end
          u.c = u.c + 1
        end
      end
      for c = 0, F.W - 1 do if F.on(c, it.row) and not F.at(S, c, it.row) and not F.wall(c, it.row) then f.c, f.r = c, it.row break end end      -- and that is where it is now
    end,
    dusk = function(S)
      local loose, all, lost = bound(S)
      if lost == all then S.over = 'lost'; return { what = 'has' } end
      if #loose == 0 then S.roped = true; B.shut(S); return { what = 'gives' } end
    end,
    means = function(S, _f, it, fill)
      if it.what ~= 'floods' then return nil end
      return fill('It is going to run along the row where {T} [are|is]. Whoever is there, and not tied on, goes two squares nearer to the well.', S, { T = S.units[it.t] })
    end })
end

------------------------------------------------------------------ distrained upon: it does no harm, and takes things
-- What is in the bag goes first, then Swell, then Breath. When it has three it goes home with them. Strike it, and it drops the last
function B.distrain(k)
  local function back(S, f)
    local q = table.remove(f.stash or {})
    if not q then return end
    if q[1] == 'bag' then S.bag[q[2]] = (S.bag[q[2]] or 0) + 1
    else local u = S.units[q[2]]; if u then if q[1] == 'swell' then u.swell = math.min(6, (u.swell or 0) + q[3]) else u.breath = (u.breath or 0) + q[3] end end end
    F.note(S, 'gotback', f); S.log[#S.log].s = q[4]
  end
  return with(k, {
    struck = back,
    plan = function(S, f)
      if f.stash and #f.stash >= 3 then return { what = 'homeward' } end
      local t = nearest(S, f)
      if not t then return { what = 'waits' } end
      local to, can = F.close_in(S, f, t)
      return { what = can and 'distrains' or 'comes', t = t.id, to = to }
    end,
    do_comes = nothing,
    do_homeward = function(S, f) S.lost_things = #f.stash; F.leave(S, f, 'left') end,
    do_distrains = function(S, f, it, e)
      local t, d = S.units[it.t], F.d20(S)
      S.thrown = d
      if d == 1 or d < 20 and d + F.atk(S, f) < F.guard(S, t) then e.what = 'fumbles' return end
      f.stash = f.stash or {}
      for _i, i in ipairs({ 'bandage', 'oil', 'salt', 'pitch' }) do
        if (S.bag[i] or 0) > 0 then
          S.bag[i] = S.bag[i] - 1; f.stash[#f.stash + 1] = { 'bag', i, 1, ({ bandage = 'a bandage', oil = 'a flask of oil', salt = 'a bag of salt', pitch = 'nails and pitch' })[i] }
          F.note(S, 'distrained', t); S.log[#S.log].s = f.stash[#f.stash][4]
          return
        end
      end
      local n = t.swell or 0
      if n > 0 then t.swell = 0; f.stash[#f.stash + 1] = { 'swell', t.id, n, 'the Swell' }
      elseif (t.breath or 0) > 0 then n = math.min(2, t.breath); t.breath = t.breath - n; f.stash[#f.stash + 1] = { 'breath', t.id, n, 'the Breath' }
      else f.stash[#f.stash + 1] = { 'swell', t.id, 0, 'a hat' } end
      F.note(S, 'distrained', t); S.log[#S.log].s = f.stash[#f.stash][4]
    end,
    means = function(S, f, it, fill)
      local T, n = it.t and S.units[it.t], f.stash and #f.stash or 0
      if it.what == 'homeward' then return 'It has three things of yours, and it is going home with them.' end
      if it.what == 'comes' then return fill('Coming to see what {T} [have|has] got. It has ' .. n .. ' of 3 already.', S, { T = T }) end
      if it.what == 'distrains' then return fill('It means to take something from {T}. No harm. It has ' .. n .. ' of 3 already.', S, { T = T }) end
    end })
end
-- everybody sits down on what they have, in one turn, and there is nothing that can be done about it
function B.sit(text) return { text = text, cost = 2, near = 9, when = function(S, u) return u.sat ~= S.round end, pass = function(S, u)
  u.sat = S.round
  local all = true
  for _i, h in ipairs(F.heroes(S)) do all = all and h.sat == S.round end
  if all then S.sat = true; B.shut(S) end
end, yes = function(S) return S.sat and 'sat_all' or 'sat' end } end

-- a square of building. Nobody stands on it, and nothing is aimed through it
K.wall = { side = 0, fig = 0, tall = true, name = 'a wall' }
return B
