-- The rules of a fight, and nothing else: no drawing, no words except short reasons. The board screen and
-- the test bots both play through this module. A state is a plain table, so it can be saved as it stands.
--
-- The board is six squares by five. Distances are counted along the lines, never across a corner.
-- One rule for a roll: a d20, what the hero adds, against the foe's Guard. 5 over is half as much again,
-- a 20 is double.
local F = { W = 6, H = 5, KIND = {}, SKILL = {}, ITEM = {} }
local floor, abs, max, min = math.floor, math.abs, math.max, math.min
local DIR = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }
F.DEPTH = {
  { name = 'Slack Water', atk = -2, life = 0.8, harm = 0.8, waits = 2 },
  { name = 'The Ebb', atk = 0, life = 1, harm = 1, waits = 3 },
  { name = 'The Flood', atk = 2, life = 1.2, harm = 1.2, waits = 4, gang = true },
}

------------------------------------------------------------------ chance: small numbers only, kept in the state
function F.rand(S)
  local r = S.rnd
  r[1] = r[1] * 171 % 30269; r[2] = r[2] * 172 % 30307; r[3] = r[3] * 170 % 30323
  return (r[1] / 30269 + r[2] / 30307 + r[3] / 30323) % 1
end
function F.d20(S)
  if S.force then local v = table.remove(S.force, 1); if #S.force == 0 then S.force = nil end return v end
  return floor(F.rand(S) * 20) + 1
end
local function pick(S, l) return l[floor(F.rand(S) * #l) + 1] end

------------------------------------------------------------------ the board
local function key(c, r) return r * F.W + c + 1 end
local function on(c, r) return c >= 0 and c < F.W and r >= 0 and r < F.H end
local function dist(a, b) return abs(a.c - b.c) + abs(a.r - b.r) end
F.key, F.on, F.dist = key, on, dist
function F.here(u) return not u.gone end
function F.up(u) return not u.gone and not u.under end
local up = F.up
function F.at(S, c, r) for _i, u in ipairs(S.units) do if not u.gone and u.c == c and u.r == r then return u end end end
local at = F.at
function F.ground(S, c, r) local g = S.ground[key(c, r)]; return g and g.k or nil end
local ground = F.ground
function F.lay(S, c, r, k, t)
  if not on(c, r) then return end
  S.ground[key(c, r)] = k and { k = k, t = t } or nil
  S.gver = (S.gver or 0) + 1
end
function F.kind(u) return F.KIND[u.kind] end
function F.foes(S) local o = {}; for _i, u in ipairs(S.units) do if u.side == 2 and up(u) then o[#o + 1] = u end end return o end
function F.heroes(S) local o = {}; for _i, u in ipairs(S.units) do if u.side == 1 and up(u) then o[#o + 1] = u end end return o end
function F.unit(S, id) return S.units[id] end
-- every square of the same stuff joined to this one
local function pool(S, c, r)
  local k, out, seen, todo = ground(S, c, r), {}, {}, { { c, r } }
  if not k then return out end
  seen[key(c, r)] = true
  while #todo > 0 do
    local q = table.remove(todo)
    out[#out + 1] = q
    for _i, d in ipairs(DIR) do
      local a, b = q[1] + d[1], q[2] + d[2]
      if on(a, b) and not seen[key(a, b)] and ground(S, a, b) == k then seen[key(a, b)] = true; todo[#todo + 1] = { a, b } end
    end
  end
  return out
end
F.pool = pool

------------------------------------------------------------------ what happened: a list the screens put into words
local function note(S, what, a, b, n) local l = S.log; l[#l + 1] = { what = what, a = a and a.id, b = b and b.id, n = n } end
F.note = note
function F.take_log(S) local l = S.log; S.log = {}; return l end

------------------------------------------------------------------ harm and its consequences
local function let_go(S, u)                    -- whatever u holds, and whatever holds u
  if u.holds then local t = S.units[u.holds]; if t then t.held = nil end u.holds = nil end
end
local function freed(S, t)
  if t.held then local h = S.units[t.held]; if h then h.holds = nil end t.held = nil; return true end
end
F.freed = freed
function F.swell(S, u, n) if u and u.side == 1 and not u.used then u.swell = min(6, (u.swell or 0) + n) end end
local function check_over(S)
  if S.over then return end
  local h, f = false, false
  for _i, u in ipairs(S.units) do
    if up(u) then if u.side == 1 then h = true elseif u.side == 2 then f = true end end
  end
  if not h then S.over = 'lost' elseif not f and not S.lesson then S.over = 'won' end
end
F.check_over = check_over
function F.leave(S, u, how)                    -- how: dead, left
  if u.gone then return end
  let_go(S, u); freed(S, u)
  u.gone = how
  S.ended = S.ended or {}
  S.ended[#S.ended + 1] = { u.id, how, S.round }
  check_over(S)
end
function F.hurt(S, t, n, from, sort)
  if not up(t) or n <= 0 then return 0 end
  local k = F.kind(t)
  if sort == 'blade' and k.oak then n = max(1, n - 2) end
  if sort == 'fire' and k.oak then n = n + 4 end
  if sort == 'fire' and k.burns then n = n + 1 end
  if t.side == 1 and S.shield and S.shield == S.round then note(S, 'spared', t); return 0 end
  t.hp = t.hp - n
  S.harm = S.harm or { 0, 0 }
  if t.side > 0 then S.harm[t.side] = S.harm[t.side] + min(n, n + t.hp) end
  if t.hp > 0 then F.swell(S, t, 1); return n end
  t.hp = 0
  if t.side == 1 then
    let_go(S, t); freed(S, t)
    if t.light then t.light = nil; t.hp = 1; note(S, 'lit', t); return n end
    t.under = 3
    S.fell = (S.fell or 0) + 1
    note(S, 'under', t)
    for _i, u in ipairs(F.heroes(S)) do F.swell(S, u, 2) end
    check_over(S)
  elseif t.side == 2 then note(S, 'dead', t, from); F.leave(S, t, 'dead')
  else t.gone = 'dead' end
  return n
end
local hurt = F.hurt
function F.heal(S, t, n, wood)
  if t.held then return 0, 'Held' end
  local k = F.kind(t)
  if k.oak and not wood then return 0, 'Oak' end
  if not k.oak and wood then return 0, 'Not oak' end
  local rose = t.under
  t.under = nil
  local was = t.hp
  t.hp = min(t.max, t.hp + n)
  if rose then t.acts = 0; note(S, 'rose', t) end
  return t.hp - was
end

------------------------------------------------------------------ fire and water
local function burn_unit(S, u)
  if not up(u) or u.side == 0 then return end
  note(S, 'burned', u, nil, hurt(S, u, 4, nil, 'fire'))
end
-- a flame touches a square: oil goes up, brine turns to fog. True if anything came of it
function F.flame(S, c, r, by)
  local k = ground(S, c, r)
  if k == 'oil' then
    local l = pool(S, c, r)
    for _i, q in ipairs(l) do F.lay(S, q[1], q[2], 'fire', 2) end
    note(S, 'alight', by, nil, #l)
    for _i, q in ipairs(l) do local u = at(S, q[1], q[2]); if u then burn_unit(S, u) end end
    return true
  elseif k == 'brine' then
    local l = pool(S, c, r)
    for _i, q in ipairs(l) do F.lay(S, q[1], q[2], 'fog', 2) end
    S.brine = S.brine or {}
    for _i, q in ipairs(l) do S.brine[#S.brine + 1] = key(q[1], q[2]) end
    note(S, 'fogged', by, nil, #l)
    return true
  end
  return false
end
local function douse(S, u)                     -- a light that meets the water
  if F.kind(u).link and not u.doused then u.doused = true; note(S, 'doused', u) end
end
local function arrive(S, u)                    -- on a new square
  local k = ground(S, u.c, u.r)
  if k == 'fire' then burn_unit(S, u) elseif k == 'brine' and u.side == 2 then douse(S, u) end
end

------------------------------------------------------------------ walking
-- squares u can stop on: list of { c, r, steps, harm }, the way with the least harm within the steps allowed
function F.reach(S, u, steps)
  if u.held or u.trip then return {} end
  local K = F.kind(u)
  steps = steps or K.move
  local W, HH, gr = F.W, F.H, S.ground
  local occ = {}
  for _i, o in ipairs(S.units) do if not o.gone then occ[o.r * W + o.c + 1] = (o.side == u.side and o.side > 0) and 1 or 2 end end
  local start = u.r * W + u.c + 1
  local best, found = { [0] = { [start] = 0 } }, {}
  for s = 0, steps - 1 do
    local row = best[s]
    if row then
      for i, h in pairs(row) do
        local c = (i - 1) % W
        for d = 1, 4 do
          local j = d == 1 and i - W or d == 2 and c < W - 1 and i + 1 or d == 3 and i + W or d == 4 and c > 0 and i - 1 or 0
          if j >= 1 and j <= W * HH then
            local o, g = occ[j], gr[j]
            local k = g and g.k
            if (not o or o == 1 or K.flies) and not (k == 'salt' and K.drowned) then
              local n = s + ((k == 'brine' and not K.swims and not K.flies) and 2 or 1)
              if n <= steps then
                local harm = h + ((k == 'fire' and not K.flies) and 4 or 0)
                local bn = best[n]
                if not bn then bn = {}; best[n] = bn end
                if not bn[j] or harm < bn[j] then bn[j] = harm end
                if not o then
                  local f = found[j]
                  if not f then found[j] = { c = (j - 1) % W, r = (j - 1) // W, steps = n, harm = harm }
                  elseif harm < f.harm or (harm == f.harm and n < f.steps) then f.steps, f.harm = n, harm end
                end
              end
            end
          end
        end
      end
    end
  end
  found[start] = nil
  local out = {}
  for i = 1, W * HH do if found[i] then out[#out + 1] = found[i] end end
  return out
end
local function step_to(S, u, c, r)
  if u.holds then let_go(S, u) end
  u.c, u.r = c, r
end
function F.move(S, u, q)
  if u.acts < 1 then return false end
  u.acts = u.acts - 1
  step_to(S, u, q.c, q.r)
  if q.harm > 0 then note(S, 'burned', u, nil, hurt(S, u, q.harm, nil, 'fire')) end
  S.again = nil
  return true
end
-- the best square from which t is within n: fewest steps, no fire
function F.approach(S, u, t, n)
  local best
  for _i, q in ipairs(F.reach(S, u)) do
    if q.harm == 0 and dist(q, t) <= n and F.sees(S, q, t, n) and (not best or q.steps < best.steps or (q.steps == best.steps and dist(q, t) > dist(best, t))) then best = q end
  end
  return best
end
-- where u would have to walk first for this skill to work on t, if a walk is what is wanting and there are actions for both
function F.first_to(S, u, name, t)
  local s = F.SKILL[name]
  if s.on ~= 'foe' or not t or t.side ~= 2 or u.acts < s.cost + 1 then return nil end
  local ok, why = F.can(S, u, name, t)
  if ok or why ~= 'Too far' and why ~= 'Fog' then return nil end
  return F.approach(S, u, t, s.reach)
end
-- the squares u steps on to get to q, which came from F.reach: round friends if it is no farther, past them if it is
function F.way(S, u, q)
  local k, l, past = F.kind(u), {}, false
  local function go(c, r, s, h)
    if c == q.c and r == q.r and s == q.steps and h == q.harm then return true end
    if s >= q.steps then return false end
    for d = 1, 4 do
      local x, y = c + (d == 2 and 1 or d == 4 and -1 or 0), r + (d == 3 and 1 or d == 1 and -1 or 0)
      if on(x, y) then
        local o, g = at(S, x, y), ground(S, x, y)
        if (not o or past and o.side == u.side and o.side > 0 or k.flies) and not (g == 'salt' and k.drowned) then
          local n = s + ((g == 'brine' and not k.swims and not k.flies) and 2 or 1)
          local hh = h + ((g == 'fire' and not k.flies) and 4 or 0)
          if n <= q.steps and hh <= q.harm then
            l[#l + 1] = { c = x, r = y }
            if go(x, y, n, hh) then return true end
            l[#l] = nil
          end
        end
      end
    end
    return false
  end
  if go(u.c, u.r, 0, 0) then return l end
  past = true
  return go(u.c, u.r, 0, 0) and l or {}
end
-- nobody can aim past one square into fog or out of it
function F.sees(S, a, b, _n)
  if a.kind and F.kind(a).deep then return true end          -- used to the dark, and to worse
  if dist(a, b) <= 1 then return true end
  return ground(S, a.c, a.r) ~= 'fog' and ground(S, b.c, b.r) ~= 'fog'
end

------------------------------------------------------------------ being moved by somebody else
-- t goes n squares along dc, dr. It stops at anything solid, and both are bruised. Oil carries it one further
function F.slide(S, t, dc, dr, n, by)
  if F.kind(t).heavy then n = n - 1 end
  local went, slid = 0, false
  while n > 0 do
    local c, r = t.c + dc, t.r + dr
    if not on(c, r) then break end
    local o = at(S, c, r)
    if o then
      if went > 0 or n > 0 then
        note(S, 'struck', t, o, hurt(S, t, 3, by))
        if o.side > 0 then hurt(S, o, 3, by) elseif o.kind == 'barrel' then F.spill(S, o, dc, dr) end
      end
      break
    end
    if went == 0 then freed(S, t); let_go(S, t) end
    t.c, t.r = c, r
    went = went + 1; n = n - 1
    arrive(S, t)
    if not up(t) then break end
    if n == 0 and not slid and ground(S, c, r) == 'oil' then slid = true; n = 1; note(S, 'slipped', t) end
  end
  return went
end
-- a barrel goes over: it rolls a square if it can, and what was in it spreads
function F.spill(S, b, dc, dr)
  if b.empty then return end
  b.empty = true; b.kind = 'hull'
  local cells = { { b.c, b.r } }
  local c, r = b.c + dc, b.r + dr
  if on(c, r) and not at(S, c, r) then b.c, b.r = c, r; cells[2] = { c, r } end
  for _i, d in ipairs({ { dr, dc }, { -dr, -dc } }) do
    local x, y = b.c + d[1], b.r + d[2]
    local o = on(x, y) and at(S, x, y)
    if on(x, y) and #cells < 3 and not (o and o.side == 0) then cells[#cells + 1] = { x, y } end
  end
  local fire = false
  for _i, q in ipairs(cells) do
    local k = ground(S, q[1], q[2])
    if k == 'fire' then fire = true elseif k ~= 'brine' then F.lay(S, q[1], q[2], 'oil') end
  end
  note(S, 'spilled', b)
  if fire then for _i, q in ipairs(cells) do if ground(S, q[1], q[2]) == 'oil' then F.flame(S, q[1], q[2]) end end end
end
local function away(a, b)                      -- the way from a to b, as one step along a line
  local x, y = b.c - a.c, b.r - a.r
  if abs(x) >= abs(y) then return x > 0 and 1 or -1, 0 end
  return 0, y > 0 and 1 or -1
end
F.away = away
function F.can_push(S, u, t)
  if u.acts < 1 then return false, 'No actions' end
  if dist(u, t) ~= 1 then return false, 'Too far' end
  if F.kind(t).heavy then return false, 'Too heavy' end
  if t.side == 0 and not F.kind(t).push then return false, 'It stays' end
  if t.under then return false, 'Gone under' end
  local dc, dr = away(u, t)
  if t.kind ~= 'barrel' and not on(t.c + dc, t.r + dr) then return false, 'The edge' end
  return true
end
function F.push(S, u, t)
  if not F.can_push(S, u, t) then return false end
  u.acts = u.acts - 1
  S.again = nil
  local dc, dr = away(u, t)
  note(S, 'pushed', u, t)
  if t.kind == 'barrel' then F.spill(S, t, dc, dr) else F.slide(S, t, dc, dr, 1, u) end
  return true
end

------------------------------------------------------------------ rolling to hit
function F.adds(u, attr) return (F.kind(u)[attr] or 0) + (F.kind(u).level or 0) // 2 end
function F.guard(S, t)
  local g = F.kind(t).guard + (t.stand == S.round and 2 or 0) - (t.cracked or 0)
  return g
end
function F.need(S, u, t, attr) return max(2, min(20, F.guard(S, t) - F.adds(u, attr))) end
function F.odds(S, u, t, attr) return 21 - F.need(S, u, t, attr) end
-- rolls, and gives the harm: 0 for a miss
local function roll(S, u, t, attr, harm)
  local d, a, g = F.d20(S), F.adds(u, attr), F.guard(S, t)
  local hit = d == 20 or (d > 1 and d + a >= g)
  local n = 0
  if hit then n = d == 20 and harm * 2 or (d + a >= g + 5 and floor(harm * 1.5) or harm) end
  S.roll = { d = d, a = a, need = g, hit = hit, n = n, twenty = d == 20 }
  return n
end

------------------------------------------------------------------ what heroes can do
-- a skill: name, cost (actions), breath, reach, on ('foe', 'friend', 'self', 'square'), attr (rolls if set),
-- harm, sort, and after(S, u, t, n): what else it does. swell: 1 if it is the trade doing its work
local K = F.SKILL
local function nearer(S, u, t)                 -- the next square on the way from t to u, or nothing
  if dist(u, t) <= 1 then return nil end
  local dc, dr = away(t, u)
  local c, r = t.c + dc, t.r + dr
  if at(S, c, r) then
    if dc ~= 0 and t.r ~= u.r then dc, dr = 0, u.r > t.r and 1 or -1 elseif dr ~= 0 and t.c ~= u.c then dc, dr = u.c > t.c and 1 or -1, 0 end
    c, r = t.c + dc, t.r + dr
  end
  if not on(c, r) or at(S, c, r) then return nil end
  return c, r
end
local function drag(S, u, t, n)
  local went = 0
  for _i = 1, n do
    local c, r = nearer(S, u, t)
    if not c then break end
    if went == 0 then freed(S, t); let_go(S, t) end
    t.c, t.r = c, r; went = went + 1
    arrive(S, t)
    if not up(t) then break end
  end
  if went > 0 then note(S, 'dragged', t, u, went) end
  return went
end
F.drag = drag
-- would this skill move t, if it lands? How many squares, where to, and 'shoves' or 'drags'. Nothing is changed.
-- from: the square u would have walked to first
function F.would(S, u, name, t, from)
  local m = name == 'push' and { 'shoves', 1 } or K[name] and K[name].moves
  if not m or not t or not t.side then return nil end
  local n = m[2] - ((F.kind(t).heavy and name ~= 'line') and 1 or 0)
  local uc, ur, tc, tr = u.c, u.r, t.c, t.r
  if from then u.c, u.r = from.c, from.r end
  local went, slid = 0, false
  if m[1] == 'shoves' then
    local dc, dr = away(u, t)
    while n > 0 do
      local c, r = t.c + dc, t.r + dr
      if not on(c, r) or at(S, c, r) then break end
      t.c, t.r = c, r; went = went + 1; n = n - 1
      if n == 0 and not slid and ground(S, c, r) == 'oil' then slid = true; n = 1 end
    end
  else
    for _i = 1, n do
      local c, r = nearer(S, u, t)
      if not c then break end
      t.c, t.r = c, r; went = went + 1
    end
  end
  local land = { c = t.c, r = t.r }
  u.c, u.r, t.c, t.r = uc, ur, tc, tr
  if went == 0 then return nil end
  return went, land, m[1]
end
K.lead = { name = 'Strike', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 5, sort = 'blunt' }
K.stand = { name = 'Stand', cost = 1, on = 'self', sub = 'Guard 2', after = function(S, u) u.stand = S.round; F.swell(S, u, 1); note(S, 'stands', u) end }
K.ram = { name = 'Ram', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 3, sort = 'blunt', moves = { 'shoves', 2 }, after = function(S, u, t, n)
  if n > 0 and up(t) then local dc, dr = away(u, t); if F.slide(S, t, dc, dr, 2, u) > 0 then F.swell(S, u, 1) end end end }
K.throw = { name = 'Throw', cost = 1, reach = 3, on = 'foe', attr = 'brawn', harm = 7, sort = 'blade', moves = { 'drags', 1 }, after = function(S, u, t, n)
  if n > 0 and up(t) and not F.kind(t).heavy and drag(S, u, t, 1) > 0 then F.swell(S, u, 1) end end }
K.haul = { name = 'Haul', cost = 1, reach = 3, on = 'any', sub = 'No roll', moves = { 'drags', 2 }, after = function(S, u, t)
  if drag(S, u, t, F.kind(t).heavy and 1 or 2) > 0 then F.swell(S, u, 1) end end }
K.pin = { name = 'Pin', cost = 1, reach = 2, on = 'foe', attr = 'grace', harm = 4, sort = 'blade', after = function(S, _u, t, n)
  if n > 0 and up(t) then t.trip = true; note(S, 'pinned', t) end end }
K.lamp = { name = 'Lamp', cost = 1, reach = 2, on = 'foe', attr = 'wits', harm = 5, sort = 'fire', after = function(S, u, t, n)
  if n > 0 and not u.dark and ground(S, t.c, t.r) == 'oil' and F.flame(S, t.c, t.r, u) then F.swell(S, u, 1) end end }
K.flare = { name = 'Set light', lit = true, cost = 1, breath = 1, reach = 4, on = 'square', sub = 'Breath 1', after = function(S, u, q)
  if F.flame(S, q.c, q.r, u) then F.swell(S, u, 2) end end }
K.leave = { name = 'Night light', fits = function(t) return not t.light end, cost = 1, breath = 2, reach = 3, on = 'friend', sub = 'Breath 2', after = function(S, u, t) t.light = true; F.swell(S, u, 1); note(S, 'light', u, t) end }
K.bell = { name = 'Bell', cost = 1, reach = 1, on = 'foe', attr = 'voice', harm = 5, sort = 'blunt', moves = { 'shoves', 1 }, after = function(S, u, t, n)
  if n > 0 and up(t) then local dc, dr = away(u, t); if F.slide(S, t, dc, dr, 1, u) > 0 then F.swell(S, u, 1) end end end }
K.toll = { name = 'Toll', cost = 1, breath = 2, on = 'self', sub = 'Breath 2', after = function(S, u)
  local n = 0
  for _i, t in ipairs(S.units) do
    if up(t) and t.side == 2 and ground(S, t.c, t.r) == 'brine' then t.stun = true; n = n + 1 end
  end
  for i = 1, F.W * F.H do local g = S.ground[i]; if g and g.k == 'fog' then S.ground[i] = nil; S.gver = (S.gver or 0) + 1 end end
  if S.brine then for _i, i in ipairs(S.brine) do if not S.ground[i] then S.ground[i] = { k = 'brine' } end end S.brine = nil end
  u.rang = S.round
  if n > 0 then F.swell(S, u, 1) end
  note(S, 'tolled', u, nil, n)
end }
K.steady = { name = 'Steady', fits = function(t) return t.under or t.held or t.hp < t.max end, cost = 1, breath = 2, reach = 3, on = 'friend', sub = 'Breath 2', under = true, after = function(S, u, t)
  freed(S, t)
  local rose, was = t.under, t.hp
  t.under = nil; t.hp = min(t.max, t.hp + 7)
  if rose then note(S, 'rose', t) end
  F.swell(S, u, 1); note(S, 'steadied', u, t, t.hp - was) end }
-- breakers: once a fight, with a full Swell
K.no = { name = 'No', gives = 'nothing hurts any of you until your next turn', cost = 1, breaker = true, on = 'self', after = function(S, u) S.shield = S.round; note(S, 'b_no', u) end }
K.line = { name = 'All the line', gives = '16 harm to any one foe, with no roll', cost = 1, breaker = true, reach = 9, on = 'foe', moves = { 'drags', 9 }, after = function(S, u, t)
  note(S, 'b_line', u, t, hurt(S, t, 16, u, 'blade')); if up(t) then drag(S, u, t, 9); t.trip = true end end }
K.day = { name = 'Broad day', gives = '4 harm to every foe, and none of them act', lit = true, cost = 1, breaker = true, on = 'self', after = function(S, u)
  note(S, 'b_day', u); for _i, t in ipairs(F.foes(S)) do t.stun = true; t.trip = true; hurt(S, t, 4, u, 'fire') end end }
K.peal = { name = 'The long peal', gives = 'everybody gets up, with 8 life back', cost = 1, breaker = true, on = 'self', after = function(S, u)
  note(S, 'b_peal', u)
  for _i, t in ipairs(S.units) do
    if t.side == 1 and not t.gone then freed(S, t); if t.under then t.under = nil; note(S, 'rose', t) end t.hp = min(t.max, t.hp + 8) end
    if up(t) and t.side == 2 and F.kind(t).drowned then t.stun = true end
  end end }

-- things in the bag, one action each
F.ITEM = {
  bandage = { name = 'Bandage', reach = 1, on = 'friend', under = true, act = function(S, u, t) return F.heal(S, t, 9) end },
  pitch = { name = 'Nails and pitch', reach = 1, on = 'friend', under = true, act = function(S, u, t) return F.heal(S, t, 12, true) end },
  oil = { name = 'Flask of oil', reach = 3, on = 'square', act = function(S, _u, q)
    local fire = false
    for _i, d in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local c, r = q.c + d[1], q.r + d[2]
      if on(c, r) then local k = ground(S, c, r); if k == 'fire' then fire = true elseif k ~= 'brine' then F.lay(S, c, r, 'oil') end end
    end
    if fire then F.flame(S, q.c, q.r) end
  end },
  salt = { name = 'Bag of salt', reach = 3, on = 'square', act = function(S, _u, q)
    for _i, d in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local c, r = q.c + d[1], q.r + d[2]
      if on(c, r) and ground(S, c, r) ~= 'brine' then F.lay(S, c, r, 'salt') end
    end
  end },
}

-- can u do this to t (a unit, or a square { c, r })? true, or false and a reason
function F.can(S, u, name, t)
  local s = K[name]
  if not up(u) then return false, 'Gone under' end
  if u.acts < s.cost then return false, 'No actions' end
  if s.breaker and (u.used or (u.swell or 0) < 6) then return false, 'Swell ' .. (u.swell or 0) .. ' of 6' end
  if s.breath and (u.breath or 0) < s.breath then return false, 'No Breath' end
  if s.lit and u.dark then return false, 'Covered' end
  if s.on == 'self' then return true end
  if not t then return false, 'Nobody' end
  if s.on == 'foe' and (t.side ~= 2 or not up(t)) then return false, 'Not a foe' end
  if s.on == 'friend' and (t.side ~= 1 or t.gone or (t.under and not s.under)) then return false, 'Not a friend' end
  if s.on == 'any' and (t.id == u.id or t.gone or t.under or not t.side or (t.side == 0 and not F.kind(t).push)) then return false, 'Not that' end
  if s.fits and not s.fits(t) then return false, 'No need' end
  if s.reach and dist(u, t) > s.reach then return false, 'Too far' end
  if s.reach and not F.sees(S, u, t) then return false, 'Fog' end
  if s.on == 'any' and dist(u, t) <= 1 then return false, 'Beside you' end
  return true
end
-- u does it. S.roll says how the die fell, the log says the rest
function F.act(S, u, name, t)
  local s = K[name]
  if not F.can(S, u, name, t) then return false end
  u.acts = u.acts - s.cost
  if s.breath then u.breath = u.breath - s.breath end
  if s.breaker then u.used = true; u.swell = 0 end
  S.roll = nil
  local n = 0
  if s.attr then
    n = roll(S, u, t, s.attr, s.harm)
    if S.roll.hit then S.roll.n = hurt(S, t, n, u, u.dark and 'blunt' or s.sort); S.again = nil
    else S.again = (S.gift or {})[u.id] and { u = u.id, name = name, t = t.id } or nil end
  else S.again = nil end
  if s.after and (not s.attr or n > 0) then s.after(S, u, t, n) end
  u.done = name
  check_over(S)
  return true
end
-- throw a failed roll again, for those who may
function F.again(S)
  local a = S.again
  if not a then return false end
  S.gift[a.u] = nil; S.again = nil
  local u = S.units[a.u]
  u.acts = u.acts + K[a.name].cost
  return F.act(S, u, a.name, S.units[a.t])
end
function F.can_use(S, u, item, t)
  local i = F.ITEM[item]
  if (S.bag[item] or 0) < 1 then return false, 'None left' end
  if u.acts < 1 then return false, 'No actions' end
  if not t then return false, 'Nobody' end
  if i.on == 'friend' then
    if t.side ~= 1 or t.gone then return false, 'Not a friend' end
    if t.held then return false, 'Held' end
    if (F.kind(t).oak and true or false) ~= (item == 'pitch') then return false, F.kind(t).oak and 'Oak' or 'Not oak' end
    if t.hp >= t.max then return false, 'Unhurt' end
  end
  if dist(u, t) > i.reach then return false, 'Too far' end
  return true
end
function F.use(S, u, item, t)
  if not F.can_use(S, u, item, t) then return false end
  S.bag[item] = S.bag[item] - 1
  u.acts = u.acts - 1
  S.roll = nil; S.again = nil
  note(S, 'used_' .. item, u, t.id and t or nil, F.ITEM[item].act(S, u, t))
  check_over(S)
  return true
end

------------------------------------------------------------------ talking
-- a line belongs to the foe's kind: { text, attr, dc, pass, fail, when(S, u, t), cost } and pass or fail are
-- functions of (S, u, t). No attr: no roll
function F.lines(S, u, t)
  local out = {}
  if not t or t.side ~= 2 or not up(t) then return out end
  for i, l in ipairs(F.kind(t).says or {}) do
    if dist(u, t) <= (l.near or 3) and u.acts >= (l.cost or 1) and (not l.when or l.when(S, u, t)) then
      out[#out + 1] = { n = i, l = l, need = l.attr and max(2, min(20, (type(l.dc) == 'function' and l.dc(S, u, t) or l.dc) + 3 * ((t.heard or {})[i] or 0) - F.adds(u, l.attr))) or nil }
    end
  end
  return out
end
function F.can_speak(S, u, t)
  if u.acts < 1 then return false, 'No actions' end
  if dist(u, t) > 3 then return false, 'Too far' end
  if #F.lines(S, u, t) == 0 then return false, 'No words' end
  return true
end
function F.speak(S, u, t, line)
  local l = line.l
  if u.acts < (l.cost or 1) then return false end
  u.acts = u.acts - (l.cost or 1)
  S.again = nil
  local ok = true
  t.heard = t.heard or {}                      -- the same line is harder to swallow each time
  t.heard[line.n] = (t.heard[line.n] or 0) + 1
  if line.need then
    local d = F.d20(S)
    ok = d == 20 or d >= line.need
    S.roll = { d = d, a = F.adds(u, l.attr), need = line.need + F.adds(u, l.attr), hit = ok, n = 0, talk = true }
  else S.roll = nil end
  local f = ok and l.pass or l.fail
  if f then f(S, u, t) end
  S.talked = (S.talked or 0) + (ok and 1 or 0)
  check_over(S)
  return true, ok, ok and l.yes or l.no
end

------------------------------------------------------------------ what a foe means to do: shown over its head, and then done
-- { what, t (unit id), n (harm), to (square) }. Kinds give plan(S, f)
function F.intent(S, f)
  if f.stun then return { what = 'dazed' } end
  return F.kind(f).plan(S, f)
end
-- the nearest square from which a foe can touch t; or the one that brings it closest
function F.close_in(S, f, t, n)
  n = n or 1
  if dist(f, t) <= n then return nil, true end
  local best, bd, far, fd
  for _i, q in ipairs(F.reach(S, f)) do
    if q.harm == 0 or f.hp > 8 then
      local d = dist(q, t)
      if d <= n and (not best or q.harm < best.harm or (q.harm == best.harm and q.steps < bd)) then best, bd = q, q.steps end
      if not far or d + q.harm < fd then far, fd = q, d + q.harm end
    end
  end
  if best then return best, true end
  if far and fd < dist(f, t) then return far, false end
  return nil, false
end
-- blows meant for somebody beside a hero who stands fall on that hero
function F.stands_for(S, t)
  if t.stand == S.round then return t end
  for _i, h in ipairs(F.heroes(S)) do if h.stand == S.round and h.id ~= t.id and dist(h, t) == 1 then return h end end
  return t
end
F.BLOW = { grip = true, grasp = true, attends = true, cuts = true, throws = true, bites = true }   -- what somebody else can take for you
function F.lands_on(S, it)                     -- who an intent will really hurt
  local t = it.t and S.units[it.t]
  return t and F.BLOW[it.what] and F.stands_for(S, t) or t
end
function F.atk(S, f) return F.kind(f).atk + F.DEPTH[S.depth].atk - (S.ease or 0) end
function F.blow(S, f, t, n, sort)              -- a foe strikes. Harm done, who took it, whether it was meant for them
  local w = F.stands_for(S, t)
  local d = F.d20(S)
  local a = F.atk(S, f)
  S.thrown = d                                 -- shown beside what came of it
  if F.kind(w).hush and not F.kind(f).person and not w.hushed then w.hushed = true return 0, w, w ~= t end   -- the sea's own think twice, once
  if d == 1 or (d < 20 and d + a < F.guard(S, w)) then return 0, w, w ~= t end
  if w ~= t then F.swell(S, w, 1) end
  return hurt(S, w, d == 20 and floor(n * 1.5) or n, f, sort), w, w ~= t
end
function F.nearest(S, f, l)
  local best, bd
  for _i, t in ipairs(l) do
    local d = dist(f, t) * 10 + t.hp / 10
    if not best or d < bd then best, bd = t, d end
  end
  return best
end

-- the foes' whole turn: a list of { f, what, t, n, from, to, more } in the order it happened
function F.their_turn(S)
  local out = {}
  local function add(e) out[#out + 1] = e; return e end
  S.log = {}
  for _i, f in ipairs(S.units) do
    if f.side == 2 and up(f) and not S.over then
      local from = { c = f.c, r = f.r }
      local it = F.intent(S, f)
      local e = { f = f.id, what = it.what, t = it.t, n = 0, from = from }
      if it.to and not f.held then
        step_to(S, f, it.to.c, it.to.r)
        if it.to.harm and it.to.harm > 0 then note(S, 'burned', f, nil, hurt(S, f, it.to.harm, nil, 'fire')) end
        arrive(S, f)
      end
      if up(f) then
        local d = F.kind(f)['do_' .. it.what]
        S.thrown = nil
        if d then d(S, f, it, e) end
        e.d, S.thrown = S.thrown, nil
      end
      e.to = { c = f.c, r = f.r }
      e.more = F.take_log(S)
      if up(f) or f.gone == 'left' or #e.more > 0 then add(e) end
      f.stun = nil; f.trip = nil
    end
  end
  -- the ground, and those who are under it
  if not S.over then
    for _i, u in ipairs(S.units) do if up(u) and ground(S, u.c, u.r) == 'fire' then burn_unit(S, u) end end
    for _i, u in ipairs(S.units) do
      if up(u) and (F.kind(u).drowned or F.kind(u).mends) and ground(S, u.c, u.r) == 'brine' then u.hp = min(u.max, u.hp + 2) end
      if u.side == 1 and u.under and not u.gone then
        u.under = u.under - 1
        if u.under <= 0 then u.gone = 'taken'; note(S, 'taken', u) end
      end
    end
    for i = 1, F.W * F.H do
      local g = S.ground[i]
      if g and g.t then
        g.t = g.t - 1
        if g.t <= 0 then S.ground[i] = nil; S.gver = (S.gver or 0) + 1 end
      end
    end
    if S.brine then                            -- fog settles back into brine
      local any = false
      for _i, i in ipairs(S.brine) do if S.ground[i] and S.ground[i].k == 'fog' then any = true end end
      if not any then for _i, i in ipairs(S.brine) do if not S.ground[i] then S.ground[i] = { k = 'brine' } end end S.brine = nil; S.gver = (S.gver or 0) + 1 end
    end
    local l = F.take_log(S)
    if #l > 0 then add({ what = 'ground', more = l, n = 0 }) end
  end
  check_over(S)
  S.round = S.round + 1
  F.your_turn(S)
  return out
end
function F.your_turn(S)
  for _i, u in ipairs(S.units) do if u.side == 1 then u.acts = up(u) and 2 or 0; u.done = nil end end
  S.log = {}; S.roll = nil; S.again = nil
end

------------------------------------------------------------------ starting
-- party: { kind = { hp, max, breath } } for heroes who come as they are
-- def: units = { { kind, c, r, life = .. } }, ground = { brine = { c, r, c, r .. } }, bag, gift
function F.new(def, depth, seed, party)
  seed = floor(seed or 1)
  local S = { v = 1, id = def.id, depth = depth or 2, round = 1, units = {}, ground = {}, log = {}, gver = 1,
    rnd = { seed % 30000 + 1, seed // 7 % 30000 + 1, seed // 49 % 30000 + 1 }, bag = {}, gift = {}, lesson = def.lesson }
  for k, v in pairs(def.bag or {}) do S.bag[k] = v end
  local d = F.DEPTH[S.depth]
  S.soft, S.ease, S.all_for = def.soft, def.ease, def.all_for         -- soft: how much of their life and harm foes have here. ease: less on their rolls
  local i = 0
  for _i, q in ipairs(def.units) do
    local k = F.KIND[q[1]]
    if k and not (party and k.side == 1 and not party[q[1]]) then     -- somebody who is not with you is not there
    i = i + 1
    local life = q.life or k.life or 1
    if k.side == 2 then life = floor(life * d.life * (S.soft or 1) + 0.5) end
    S.units[i] = { id = i, kind = q[1], side = k.side or 0, c = q[2], r = q[3], hp = life, max = life, acts = 0, breath = k.breath, swell = k.side == 1 and 0 or nil }
    if k.gift or (k.side == 1 and S.depth == 1) then S.gift[i] = true end
    local p = party and party[q[1]]
    if p then local u = S.units[i]; u.hp, u.max, u.breath = p.hp, p.max, p.breath; u.light = k.lit end
    end
  end
  for k, l in pairs(def.ground or {}) do for i = 1, #l, 2 do S.ground[key(l[i], l[i + 1])] = { k = k } end end
  for _i = 1, 5 do F.rand(S) end
  for _i, f in ipairs(S.units) do local s = F.kind(f).start; if s then s(S, f) end end
  F.your_turn(S)
  for _i, u in ipairs(S.units) do if u.side == 1 and F.kind(u).quick then u.acts = u.acts + 1 end end
  return S
end
F.pick = pick

------------------------------------------------------------------ keeping a fight: plain tables to text and back
function F.pack(v)
  local t = type(v)
  if t == 'number' then return v == floor(v) and string.format('%d', v) or string.format('%.4f', v)
  elseif t == 'boolean' then return v and 'T' or 'F'
  elseif t == 'string' then return '"' .. v:gsub('[%c"]', ' ') .. '"'
  elseif t == 'table' then
    local o, ks = {}, {}
    for k in pairs(v) do ks[#ks + 1] = k end
    table.sort(ks, function(a, b) if type(a) == type(b) then return a < b end return type(a) == 'number' end)
    for _i, k in ipairs(ks) do
      if type(v[k]) ~= 'function' then o[#o + 1] = (type(k) == 'number' and '#' .. string.format('%d', k) or k) .. '=' .. F.pack(v[k]) end
    end
    return '{' .. table.concat(o, ';') .. '}'
  end
  return 'F'
end
function F.unpack(s)
  local at1 = 1
  local function value()
    local c = s:sub(at1, at1)
    if c == '{' then
      at1 = at1 + 1
      local t = {}
      while s:sub(at1, at1) ~= '}' do
        local h, k, e = s:match('^(#?)([%w_%.]+)=()', at1)
        if not k then error('bad save') end
        at1 = e
        t[h == '#' and tonumber(k) or k] = value()
        if s:sub(at1, at1) == ';' then at1 = at1 + 1 end
      end
      at1 = at1 + 1
      return t
    elseif c == '"' then local v, e = s:match('^"([^"]*)"()', at1); at1 = e; return v
    elseif c == 'T' then at1 = at1 + 1; return true
    elseif c == 'F' then at1 = at1 + 1; return false end
    local n, e = s:match('^(%-?[%d%.]+)()', at1)
    if not n then error('bad save') end
    at1 = e
    return tonumber(n)
  end
  local ok, v = pcall(value)
  return ok and type(v) == 'table' and v or nil
end
return F
