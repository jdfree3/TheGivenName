-- The rules of a fight, and nothing else: no drawing, no words except short reasons. The board screen and
-- the test bots both play through this module. A state is a plain table, so it can be saved as it stands.
--
-- The board is six squares by five, or as much of that as there is: a place may leave squares out, and put buildings on
-- others. Distances are counted along the lines, never across a corner, and round a building, never through it.
-- One rule for a roll: a d20, what the hero adds, against the foe's Guard. 5 over is half as much again.
-- How much it does is rolled as well (F.ROLLS, and harm and wide on a skill): a middle, so far to either side, and what it leans on.
-- 4 in that is the middle. Every point more or less counts: at 5 the most it can do goes up by 1, at 6 the least as well, and so on. Foes roll for theirs when the round begins, so that
-- the number over a head is still what will happen.
-- A 20 is a critical hit: twice the harm, or the action back if there is no harm in it, and 1 Swell. A foe's is half as much again.
-- A 1 is a critical miss, for anybody: 3 less Guard, until they have had their next turn (t.open is the round it counts in).
local F = { W = 6, H = 5, KIND = {}, SKILL = {}, ITEM = {} }
local floor, abs, max, min = math.floor, math.abs, math.max, math.min
local DIR = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }
F.DEPTH = {
  { name = 'Slack Water', atk = -2, life = 0.8, harm = 0.8, waits = 2 },
  { name = 'The Ebb', atk = 0, life = 1, harm = 1, waits = 3 },
  { name = 'The Flood', atk = 2, life = 1.2, harm = 1.2, waits = 4, gang = true, strict = true },       -- strict: no slip in a name is forgiven, and none are kept
  { name = 'Drowned', atk = 2, life = 1.2, harm = 1.2, waits = 4, gang = true, strict = true, walk = true },      -- walk: whoever is taken walks home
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
-- anything from lo to hi, one as likely as another. S.mean: the bots weigh things by what they come to on average
function F.fall(S, lo, hi) if S.mean then return (lo + hi) / 2 end return lo + floor(F.rand(S) * (hi - lo + 1)) end
-- everything that is rolled besides the harm of a skill that strikes: the middle, how far to either side, what it leans on
F.ROLLS = {
  soak = { 2, 1, 'brawn' }, stand = { 2, 1, 'brawn' }, rip = { 3, 1, 'grace' }, chime = { 2, 1, 'voice' }, burn = { 3, 1, 'wits' },
  steady = { 6, 2, 'voice' }, peal = { 8, 2, 'voice' }, line = { 16, 3, 'brawn' }, day = { 4, 1, 'wits' }, bandage = { 9, 2, 'wits' }, pitch = { 12, 3, 'wits' },
}
function F.better(k, attr)                     -- how much more the least of it is, and the most
  if not k or not attr then return 0, 0 end
  local a = k[attr] or 4
  return a // 2 - 2, (a + 1) // 2 - 2
end
-- the least and the most: k is a KIND, or nothing for somebody with 4 in everything
function F.limits(k, q) local a, z = F.better(k, q[3]); return max(1, q[1] + a - q[2]), max(1, q[1] + z + q[2]) end
function F.number(S, u, name) return F.fall(S, F.limits(u and F.KIND[u.kind], F.ROLLS[name])) end
-- words with numbers in them, for somebody: {throw} is what a Throw of theirs does, {steady} what Steady gives back
local function span(lo, hi) return lo == hi and tostring(lo) or lo .. ' to ' .. hi end
F.span = span
function F.tell(k, s)
  return (s:gsub('{(%l[%w_]+)}', function(n)
    local r, q = F.ROLLS[n], F.SKILL[n]
    if not r and q and q.harm then r = { q.harm, q.wide or 1, q.attr } end
    return r and span(F.limits(k, r)) or nil
  end))
end
function F.says(k) return F.tell(k, k.about) end
local function pick(S, l) return l[floor(F.rand(S) * #l) + 1] end

------------------------------------------------------------------ the board
local function key(c, r) return r * F.W + c + 1 end
local GAP, WALL, FAR, mapped                 -- squares that are not there, squares with a building on them, and how far it is round those
local function on(c, r) return c >= 0 and c < F.W and r >= 0 and r < F.H and not (GAP and GAP[key(c, r)]) end
local function straight(a, b) return abs(a.c - b.c) + abs(a.r - b.r) end
local function dist(a, b)
  local q = FAR and FAR[key(a.c, a.r)]
  return q and q[key(b.c, b.r)] or straight(a, b)
end
F.key, F.on, F.dist, F.straight = key, on, dist, straight
function F.wall(c, r) return WALL and c >= 0 and c < F.W and r >= 0 and r < F.H and WALL[key(c, r)] or false end
-- the place this fight is in. Worked out once, when it begins or is picked up again
function F.map(S)
  if mapped == S then return end
  mapped, GAP, WALL, FAR, F.walls = S, nil, nil, nil, ''
  for i = 1, #(S.gaps or '') do if S.gaps:sub(i, i) ~= '#' then GAP = GAP or {}; GAP[i] = true end end
  for _i, u in ipairs(S.units) do if F.KIND[u.kind].tall then WALL = WALL or {}; WALL[key(u.c, u.r)] = true; F.walls = F.walls .. key(u.c, u.r) .. ',' end end
  if not WALL then return end
  FAR = {}
  local W, n = F.W, F.W * F.H
  for i = 1, n do
    if not WALL[i] then                        -- how far from here to everywhere. A gap can be thrown across, and a building cannot
      local d, todo, at1 = { [i] = 0 }, { i }, 1
      while todo[at1] do
        local j = todo[at1]
        local c, far = (j - 1) % W, d[j] + 1
        at1 = at1 + 1
        for k = 1, 4 do
          local m = k == 1 and j - W or k == 2 and j + W or k == 3 and c > 0 and j - 1 or k == 4 and c < W - 1 and j + 1 or 0
          if m >= 1 and m <= n and not d[m] and not WALL[m] then d[m] = far; todo[#todo + 1] = m end
        end
      end
      for j = 1, n do if not d[j] and not WALL[j] then d[j] = 99 end end
      FAR[i] = d
    end
  end
end
function F.here(u) return not u.gone end
function F.up(u) return not u.gone and not u.under end
local up = F.up
function F.at(S, c, r) for _i, u in ipairs(S.units) do if not u.gone and u.c == c and u.r == r then return u end end end
local at = F.at
function F.ground(S, c, r) local g = S.ground[key(c, r)]; return g and g.k or nil end
local ground = F.ground
function F.lay(S, c, r, k, t)
  if not on(c, r) or F.wall(c, r) or S.out and S.out.c == c and S.out.r == r then return end      -- nothing lies on a stair, or under a house
  S.ground[key(c, r)] = k and { k = k, t = t } or nil
  S.gver = (S.gver or 0) + 1
end
function F.kind(u) return F.KIND[u.kind] end
function F.foes(S) local o = {}; for _i, u in ipairs(S.units) do if u.side == 2 and up(u) then o[#o + 1] = u end end return o end
function F.heroes(S) local o = {}; for _i, u in ipairs(S.units) do if u.side == 1 and up(u) then o[#o + 1] = u end end return o end
function F.unit(S, id) return S.units[id] end
-- a turn somebody's calling has taken, or a second trade. Kept with who they are, not with the fight
function F.has(u, way) local w = F.kind(u).ways; return w and w[way] or false end
-- those of yours that a foe knows of: not whoever is hiding, and only whoever has shouted at it
function F.marks(S, f)
  local c = f and f.cried and S.units[f.cried]
  if c and up(c) then return { c } end
  local o = {}
  for _i, u in ipairs(S.units) do if u.side == 1 and up(u) and not u.hid then o[#o + 1] = u end end
  return o
end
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
local function note(S, what, a, b, n) local l = S.log; l[#l + 1] = { what = what, a = a and a.id, b = b and b.id, n = n }; return l[#l] end
F.note = note
function F.take_log(S) local l = S.log; S.log = {}; return l end

------------------------------------------------------------------ harm and its consequences
local function let_go(S, u)                    -- whatever u holds, and whatever holds u
  if u.holds then local t = S.units[u.holds]; if t then t.held = nil end u.holds = nil end
  if u.side == 2 then for _i, t in ipairs(S.units) do if t.held == u.id then t.held = nil end end end      -- a net can have several of you
end
local function freed(S, t)
  if t.held then local h = S.units[t.held]; if h then h.holds = nil end t.held = nil; return true end
end
F.freed = freed
local function spent(u) return u.used == true or (u.used or 0) >= (F.kind(u).twice and 2 or 1) end   -- true: a fight kept by an older version
F.spent = spent
function F.swell(S, u, n) if u and u.side == 1 and not spent(u) then u.swell = min(6, (u.swell or 0) + n) end end
local function check_over(S)
  if S.over then return end
  local h, f, out = false, false, false
  for _i, u in ipairs(S.units) do
    if up(u) then if u.side == 1 then h = true elseif u.side == 2 then f = true end elseif u.gone == 'out' then out = true end
  end
  if not h and out then                        -- everybody who could is up the stair. Whoever is under is left
    S.over = 'won'
    for _i, u in ipairs(S.units) do if u.side == 1 and not u.gone then u.gone = 'taken'; S.left = (S.left or 0) + 1 end end
  elseif not h then S.over = 'lost' elseif not f and not S.lesson and not (S.more and #S.more > 0) then S.over = 'won' end
  if S.over then for _i, u in ipairs(S.units) do if u.gone == 'off' then u.gone = nil end end end      -- whoever was off comes back to hear about it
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
local hurt_
function F.hurt(S, t, n, from, sort)
  if not up(t) or n <= 0 or t.side == 3 then return 0 end      -- 3: somebody who is standing in for one of yours
  local k = F.kind(t)
  if sort == 'blade' and k.oak then n = max(1, n - 2) end
  if sort == 'fire' and k.oak then n = n + 4 end
  if sort == 'fire' and k.burns then n = n + 1 end
  if t.side == 1 and S.shield and S.shield == S.round then note(S, 'spared', t); return 0 end
  if k.wrapped then note(S, 'wrapped', t); return 0 end      -- nothing hurts it until somebody says what it is
  if k.books then t.owed = (t.owed or 0) + n; note(S, 'entered', t, nil, n); return n end      -- it does not hurt him. It goes in the book
  if t.ward then                               -- a ward takes the first of it
    local w = min(n, t.ward)
    t.ward = t.ward > w and t.ward - w or nil
    n = n - w
    note(S, 'warded', t, nil, w)
    if n <= 0 then return 0 end
  end
  t.hid = nil
  local o = t.bond and S.units[t.bond]         -- the same bone
  if o and up(o) and from ~= t then t.bond = nil; note(S, 'bonded', o, t, hurt_(S, o, n, t)); t.bond = up(o) and o.id or nil end
  t.hp = t.hp - n
  S.harm = S.harm or { 0, 0 }
  if t.side > 0 then S.harm[t.side] = S.harm[t.side] + min(n, n + t.hp) end
  if S.tally and from then S.tally[from.id] = (S.tally[from.id] or 0) + min(n, n + t.hp) end      -- for the tests: who did it
  if k.struck then k.struck(S, t, from) end    -- he drops what he was carrying, say
  if t.hp > 0 then F.swell(S, t, 1); return n end
  t.hp = 0
  if t.side == 1 then
    let_go(S, t); freed(S, t)
    if t.light then t.light = nil; t.hp = 1; note(S, 'lit', t); return n end
    if t.friend and not S.stood then             -- once a fight, somebody who thinks a good deal of you gets in the way
      for _i, u in ipairs(S.units) do if u.kind == t.friend and up(u) and not u.held and u.hp > 1 then S.stood = true; t.hp = 1; u.hp = max(1, u.hp - 3); note(S, 'stood', t, u); return n end end
    end
    t.under = 3
    t.fell = (t.fell or 0) + 1
    S.fell = (S.fell or 0) + 1
    note(S, 'under', t)
    for _i, u in ipairs(F.heroes(S)) do F.swell(S, u, 2) end
    check_over(S)
  elseif t.side == 2 and k.yields then t.hp = 1; note(S, 'yields', t, from); F.leave(S, t, 'left')      -- somebody who gives it up before it comes to that
  elseif t.side == 2 then note(S, 'dead', t, from); F.leave(S, t, 'dead')
  else t.gone = 'dead' end
  return n
end
local hurt = F.hurt
hurt_ = hurt
function F.heal(S, t, n, wood)
  if t.held then return 0, 'Held' end
  local k = F.kind(t)
  if k.oak and not wood then return 0, 'Oak' end
  if not k.oak and wood then return 0, 'Not oak' end
  return F.mend(S, t, n)
end
-- life back, whoever they are made of. It gets them up. Fewer checks than F.heal, for craft
function F.mend(S, t, n)
  local rose, was = t.under, t.hp
  t.under = nil
  t.hp = min(t.max, t.hp + n)
  if rose then t.acts = 0; note(S, 'rose', t) end
  return t.hp - was
end

------------------------------------------------------------------ fire and water
local function burn_unit(S, u)
  if not up(u) or u.side == 0 then return end
  note(S, 'burned', u, nil, hurt(S, u, u.side == 2 and S.hot and 6 or 4, nil, 'fire'))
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
local function douse(S, u)                     -- a light that meets the water, and anybody who is on fire
  if u.alight then u.alight = nil; note(S, 'quenched', u) end
  if F.kind(u).link and not u.doused then u.doused = true; note(S, 'doused', u) end
end
-- a square is made wet, for so many rounds or for good. Fire goes out, and so does a link
function F.wet(S, c, r, t)
  if not on(c, r) then return false end
  local k, o = ground(S, c, r), at(S, c, r)
  if o and o.side == 0 then return false end
  local new = k ~= 'brine'
  if new then F.lay(S, c, r, 'brine', t) end
  if o and o.side == 2 and up(o) then douse(S, o) end
  return new
end
local function arrive(S, u)                    -- on a new square
  local k = ground(S, u.c, u.r)
  if k == 'fire' then burn_unit(S, u) elseif k == 'brine' and u.side == 2 then douse(S, u) end
end

------------------------------------------------------------------ walking
-- squares u can stop on: list of { c, r, steps, harm }, the way with the least harm within the steps allowed
function F.paces(S, u)                         -- how far they walk for an action
  if u.limp then return 1 end
  return F.kind(u).move + (u.swim and u.swim >= S.round and 2 or 0) + (u.hare == S.round and 3 or 0) + (S.fair and S.round == 1 and u.side == 1 and 1 or 0)
end
local function swims(S, u) return F.kind(u).swims or u.swim and u.swim >= S.round or F.has(u, 'neap') end
local function passes(S, u) return F.kind(u).flies or u.hare == S.round end
function F.reach(S, u, steps)
  if u.held or u.trip then return {} end
  local K = F.kind(u)
  steps = steps or F.paces(S, u)
  local wades, flies = not swims(S, u) and not K.flies, passes(S, u)
  local W, HH, gr = F.W, F.H, S.ground
  local occ = {}
  if u.side == 2 then for _i, h in ipairs(S.units) do if h.gate == S.round and up(h) then      -- nobody steps in beside somebody who holds the gate
    for d = 1, 4 do local c, r = h.c + DIR[d][1], h.r + DIR[d][2]; if on(c, r) then occ[r * W + c + 1] = 3 end end
  end end end
  for _i, o in ipairs(S.units) do if not o.gone then occ[o.r * W + o.c + 1] = (o.side == u.side and o.side > 0) and 1 or 2 end end
  for i in pairs(GAP or {}) do occ[i] = 3 end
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
            if (not o or o == 1 or flies) and o ~= 3 and not (k == 'salt' and K.drowned) then
              local n = s + ((k == 'brine' and wades) and 2 or 1)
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
  local k, l, past, dead = F.kind(u), {}, false, {}      -- dead: where it has been found that there is no way on
  local function go(c, r, s, h)
    if c == q.c and r == q.r and s == q.steps and h == q.harm then return true end
    if s >= q.steps then return false end
    for d = 1, 4 do
      local x, y = c + (d == 2 and 1 or d == 4 and -1 or 0), r + (d == 3 and 1 or d == 1 and -1 or 0)
      if on(x, y) then
        local o, g = at(S, x, y), ground(S, x, y)
        if (not o or past and o.side == u.side and o.side > 0 or passes(S, u)) and not (g == 'salt' and k.drowned) then
          local n = s + ((g == 'brine' and not swims(S, u) and not k.flies) and 2 or 1)
          local hh = h + ((g == 'fire' and not k.flies) and 4 or 0)
          local id = x + 8 * (y + 8 * (n + 64 * hh))
          if n + abs(x - q.c) + abs(y - q.r) <= q.steps and hh <= q.harm and not dead[id] then
            l[#l + 1] = { c = x, r = y }
            if go(x, y, n, hh) then return true end
            l[#l] = nil; dead[id] = true
          end
        end
      end
    end
    return false
  end
  if go(u.c, u.r, 0, 0) then return l end
  past, dead = true, {}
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
  if by and F.has(by, 'rammer') then n = n + 1 end
  if t.brace == S.round then return 0 end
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
F.arrive = arrive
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
-- what somebody can do with their hands to a thing that stands about: the word for it, or nothing. A kind may say so itself (hand)
function F.hand(S, t)
  local k = F.kind(t)
  if t.side ~= 0 then return nil end
  if k.hand then return k.hand(S, t) end
  return k.take and t.has and 'Take down' or k.push and 'Push' or nil
end
function F.can_push(S, u, t)
  if u.acts < 1 then return false, 'No actions' end
  if dist(u, t) ~= 1 then return false, 'Too far' end
  if F.kind(t).heavy then return false, 'Too heavy' end
  if F.kind(t).take then return F.hand(S, t) ~= nil, 'Nothing on it' end      -- not to be pushed. What hangs on it can be taken down
  if t.side == 0 and not F.kind(t).push then return false, 'It stays' end
  if t.under then return false, 'Gone under' end
  if t.side == 3 then return false, 'On your side' end
  local dc, dr = away(u, t)
  if t.kind ~= 'barrel' and not on(t.c + dc, t.r + dr) then return false, 'The edge' end
  return true
end
function F.push(S, u, t)
  if not F.can_push(S, u, t) then return false end
  u.acts = u.acts - 1
  S.again = nil
  u.hid = nil
  if F.kind(t).take then F.kind(t).take(S, u, t); return true end
  local dc, dr = away(u, t)
  note(S, 'pushed', u, t)
  if t.kind == 'barrel' then F.spill(S, t, dc, dr) else F.slide(S, t, dc, dr, 1, u) end
  return true
end

------------------------------------------------------------------ rolling to hit
function F.adds(u, attr) return (F.kind(u)[attr] or 0) + (F.kind(u).level or 0) // 2 end
function F.guard(S, t)
  local r = S.round
  return F.kind(t).guard + (F.kind(t).den and not t.has and F.kind(t).den or 0) + (t.stand == r and (t.stands or 2) or 0) + (t.brace == r and (t.braces or 2) or 0) + (t.shell == r and (t.shells or 4) or 0) + (t.candle == r and (t.candles or 2) or 0) + (t.splint or 0)
    - (t.cracked or 0) - (t.rust or 0) - (t.side == 2 and S.shown == r and 3 or 0) - (t.open == r and 3 or 0)
end
-- what is added besides what they are good at. s: the skill
function F.extra(S, u, t, s)
  local n = (S.eager == S.round and 3 or 0) + (t and t.marked and t.marked ~= u.id and 3 or 0)
  if s then n = n + (s.craft and F.kind(u).craft or 0) - (s.more and t and s.more(t) or 0) end
  return n
end
function F.sure(_S, u, s) return u.hid and s and s.sneak or u.aimed and s and s.attr and s.harm and not s.craft or false end      -- cannot miss
function F.need(S, u, t, attr, s) return F.sure(S, u, s) and 1 or max(2, min(20, F.guard(S, t) - F.adds(u, attr) - F.extra(S, u, t, s))) end
function F.odds(S, u, t, attr, s) return 21 - F.need(S, u, t, attr, s) end
-- the tide comes in one round and goes out the next: what brine does is 2 more while it is in, and what it mends 3 more while it is out
function F.tide(S) return S.round % 2 == 1 end
-- the least and the most a skill does if it lands, with everything that bears on it
function F.range(S, u, s, t)
  local n = s.harm
  if not n then return 0, 0 end
  local hid = s.sneak and u.hid
  if s.harm_at then n = s.harm_at(S, u, t) end
  if hid then n = s.sneak end
  local a, z = F.better(F.kind(u), s.attr)
  if s.craft == 'brine' and F.tide(S) then n = n + 2 end
  if u.aimed and not s.craft then n = n + 4 end
  if u.ox == S.round then n = n + 3 end
  if u.bear and u.bear >= S.round then n = n + 5 end
  if t and F.has(u, 'widow') and dist(u, t) >= 3 then n = n + 2 end
  if t and F.has(u, 'butcher') and t.hp < t.max then n = n + 2 end
  local w = hid and 3 or s.wide or 1
  return max(1, n + a - w), max(1, n + z + w)
end
-- the least that is a critical hit with this skill
function F.crit(S, u, s, t)
  if s and s.flank and t then for _i, h in ipairs(S.units) do if h.side == 1 and h.id ~= u.id and up(h) and dist(h, t) == 1 then return s.flank end end end
  return s and s.crit or 20
end
-- your next die. Somebody who reads the water has seen the first of the round already
local function yours(S)
  if S.next and not S.force and not S.theirs then local d = S.next; S.next = nil; return d end
  return F.d20(S)
end
-- what the die that has been seen would come to with this, in a word. Nothing if it has not been seen
function F.foretold(S, u, name, t)
  local s, d = F.SKILL[name], S.next
  if not d or not s.attr then return nil end
  if d >= F.crit(S, u, s, t) then return 'Critical' end
  return (F.sure(S, u, s) or d > 1 and d + F.adds(u, s.attr) + F.extra(S, u, t, s) >= F.guard(S, t)) and 'Will hit' or 'Will miss'
end
-- somebody has thrown a 1. Yours are open while the foes have their turn, and a foe while you have yours
function F.trips(S, u) u.open = S.round + (u.side == 2 and 1 or 0); note(S, 'open', u) end
-- rolls, and gives the harm: 0 for a miss
local function roll(S, u, t, s)
  local attr, lo, hi = s.attr, F.range(S, u, s, t)
  local d, a, g = yours(S), F.adds(u, attr) + F.extra(S, u, t, s), F.guard(S, t)
  local sure = F.sure(S, u, s)
  local great = d >= F.crit(S, u, s, t)
  local hit = sure or great or (d > 1 and d + a >= g)
  if t.marked and t.marked ~= u.id then F.swell(S, S.units[t.marked], 1); t.marked = nil end
  local n, leapt, hid = 0, 0, s.sneak and u.hid or nil
  if hit and hi > 0 then
    local one = F.fall(S, lo, hi)
    n = one
    while s.leaps and one == hi and leapt < 3 and not S.mean do leapt = leapt + 1; one = F.fall(S, lo, hi); n = n + one end      -- the most it can do, so it does it again
    if s.leaps and S.mean then n = n * (1 + 1 / (hi - lo + 1)) end
    n = great and n * 2 or (d + a >= g + 5 and floor(n * 1.5) or n)
  end
  S.roll = { d = d, a = a, need = g, hit = hit, n = n, twenty = great, sure = sure or nil, bare = not s.harm or nil, one = d == 1 and not hit or nil, sort = s.sort, u = u.id, t = t.id, hid = hid, leapt = leapt > 0 and leapt or nil }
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
  if t.brace == S.round then return 0 end
  if F.has(u, 'lineman') then n = n + 1 end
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
  if K[name] and K[name].would and t and t.side == 2 then return K[name].would(S, u, t, from) end
  local m = name == 'push' and { 'shoves', 1 } or K[name] and K[name].moves
  if not m or not t or not t.side or F.kind(t).take then return nil end
  if t.brace == S.round then return nil end
  local n = m[2] - ((F.kind(t).heavy and name ~= 'line') and 1 or 0) + (F.has(u, m[1] == 'shoves' and 'rammer' or 'lineman') and 1 or 0)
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
K.stand = { name = 'Stand', cost = 1, on = 'self', sub = 'More Guard', after = function(S, u) u.stand, u.stands = S.round, F.number(S, u, 'stand'); F.swell(S, u, 1); note(S, 'stands', u, nil, u.stands) end }
K.ram = { name = 'Ram', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 4, sort = 'blunt', moves = { 'shoves', 2 }, after = function(S, u, t, n)
  if n > 0 and up(t) then local dc, dr = away(u, t); if F.slide(S, t, dc, dr, 2, u) > 0 then F.swell(S, u, 1) end end end }
K.throw = { name = 'Throw', cost = 1, reach = 3, on = 'foe', attr = 'brawn', harm = 5, wide = 2, sort = 'blade', moves = { 'drags', 1 }, ask = 'It is in, and the line is tight.', choice = {
  { name = 'Pull', sub = 'Pull: they come a square nearer. It is worth 1 Swell.', can = function(S, u, t) return F.would(S, u, 'throw', t) ~= nil end, act = function(S, u, t) if drag(S, u, t, F.kind(t).heavy and 0 or 1) > 0 then F.swell(S, u, 1) end end },
  { name = 'Rip it out', sub = 'Rip it out: {rip} more harm.', act = function(S, u, t) local n = F.number(S, u, 'rip'); note(S, 'ripped', u, t, n); hurt(S, t, n, u, 'blade') end } } }
K.haul = { name = 'Haul', cost = 1, reach = 3, on = 'any', sub = 'No roll', moves = { 'drags', 2 }, after = function(S, u, t)
  if drag(S, u, t, F.kind(t).heavy and 1 or 2) > 0 then F.swell(S, u, 1) end end }
K.pin = { name = 'Pin', cost = 1, reach = 2, on = 'foe', attr = 'grace', harm = 4, sort = 'blade', after = function(S, _u, t, n)
  if n > 0 and up(t) then t.trip = true; note(S, 'pinned', t) end end }
K.lamp = { name = 'Lamp', cost = 1, reach = 2, on = 'foe', attr = 'wits', harm = 5, sort = 'fire', after = function(S, u, t, n)
  if n > 0 and not u.dark and up(t) and ground(S, t.c, t.r) ~= 'brine' then      -- and it goes on burning, unless they are wet
    if not t.alight then note(S, 'catches', t) end
    t.alight, t.flame, t.blaze = 2, F.better(F.kind(u), 'wits')
  end
  if n > 0 and not u.dark and ground(S, t.c, t.r) == 'oil' and F.flame(S, t.c, t.r, u) then F.swell(S, u, 1) end end }
K.flare = { name = 'Set light', craft = 'lamp', lit = true, cost = 1, breath = 1, reach = 4, on = 'square', sub = 'Breath 1', none = 'There is no oil or brine near enough to light.', ask = 'Light which square? Oil burns. Brine turns to fog.',
  where = function(S, q) local g = ground(S, q.c, q.r) return g == 'oil' or g == 'brine' end, after = function(S, u, q)
  if F.flame(S, q.c, q.r, u) then F.swell(S, u, 2) end end }
K.leave = { name = 'Night light', craft = 'lamp', less = 'keeper', fits = function(t) return not t.light end, cost = 1, breath = 2, reach = 3, on = 'friend', sub = 'Breath 2', after = function(S, u, t) t.light = true; F.swell(S, u, 1); note(S, 'light', u, t) end }
K.bell = { name = 'Bell', cost = 1, reach = 1, on = 'foe', attr = 'voice', harm = 4, sort = 'blunt', moves = { 'shoves', 1 }, after = function(S, u, t, n)
  if n > 0 then                                -- anybody of yours who can hear it is the better for it. The one who needs it most, most
    local best
    for _i, h in ipairs(F.heroes(S)) do if h.hp < h.max and dist(u, h) <= 3 and (not best or h.hp / h.max < best.hp / best.max) then best = h end end
    if best then note(S, 'chimed', best, nil, F.mend(S, best, F.number(S, u, 'chime'))) end
  end
  if n > 0 and up(t) then local dc, dr = away(u, t); if F.slide(S, t, dc, dr, 1, u) > 0 then F.swell(S, u, 1) end end end }
K.toll = { name = 'Toll', craft = 'bell', cost = 1, breath = 2, on = 'self', sub = 'Breath 2', after = function(S, u)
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
K.steady = { name = 'Steady', craft = 'bell', fits = function(t) return t.under or t.held or t.hp < t.max end, cost = 1, breath = 2, reach = 3, on = 'friend', sub = 'Breath 2', under = true, after = function(S, u, t)
  freed(S, t)
  local rose, was = t.under, t.hp
  t.under = nil; t.hp = min(t.max, t.hp + F.number(S, u, 'steady'))
  if rose then note(S, 'rose', t) end
  F.swell(S, u, 1); note(S, 'steadied', u, t, t.hp - was) end }
-- breakers: once a fight, with a full Swell
K.no = { name = 'No', gives = 'nothing hurts any of you until your next turn', cost = 1, breaker = true, on = 'self', after = function(S, u) S.shield = S.round; note(S, 'b_no', u) end }
K.line = { name = 'All the line', gives = '{line} harm to any one foe, with no roll', cost = 1, breaker = true, reach = 9, on = 'foe', moves = { 'drags', 9 }, after = function(S, u, t)
  note(S, 'b_line', u, t, hurt(S, t, F.number(S, u, 'line'), u, 'blade')); if up(t) then drag(S, u, t, 9); t.trip = true end end }
K.day = { name = 'Broad day', gives = '{day} harm to every foe, and none of them act', lit = true, cost = 1, breaker = true, on = 'self', after = function(S, u)
  note(S, 'b_day', u); for _i, t in ipairs(F.foes(S)) do t.stun = true; t.trip = true; hurt(S, t, F.number(S, u, 'day'), u, 'fire') end end }
K.peal = { name = 'The long peal', gives = 'everybody gets up, with {peal} life back', cost = 1, breaker = true, on = 'self', after = function(S, u)
  note(S, 'b_peal', u)
  for _i, t in ipairs(S.units) do
    if t.side == 1 and not t.gone then freed(S, t); if t.under then t.under = nil; note(S, 'rose', t) end t.hp = min(t.max, t.hp + F.number(S, u, 'peal')) end
    if up(t) and t.side == 2 and F.kind(t).drowned then t.stun = true end
  end end }

-- things in the bag, one action each
F.ITEM = {
  bandage = { name = 'Bandage', reach = 1, on = 'friend', under = true, act = function(S, u, t) return F.heal(S, t, F.number(S, u, 'bandage')) end },
  pitch = { name = 'Nails and pitch', reach = 1, on = 'friend', under = true, act = function(S, u, t) return F.heal(S, t, F.number(S, u, 'pitch'), true) end },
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

-- what it costs this one. Less for somebody whose calling it is
function F.breath(u, s) return s.breath and s.breath - (s.less and F.has(u, s.less) and 1 or 0) or nil end
function F.swell_full(u) return (u.swell or 0) >= 6 and not spent(u) end
-- can u do this to t (a unit, or a square { c, r })? true, or false and a reason
function F.can(S, u, name, t)
  local s = K[name]
  if not up(u) then return false, 'Gone under' end
  if u.lost and u.lost[name] then return false, 'Taken' end
  if u.acts < s.cost then return false, 'No actions' end
  if s.breaker and not F.swell_full(u) then return false, 'Swell ' .. (u.swell or 0) .. ' of 6' end
  if s.breath and (u.breath or 0) < F.breath(u, s) then return false, 'No Breath' end
  if s.lit and u.dark then return false, 'Covered' end
  if s.once and u.once and u.once[name] then return false, 'Once a fight' end
  if s.on == 'self' then if s.ok then return s.ok(S, u) end return true end
  if not t then return false, 'Nobody' end
  if s.on == 'foe' and (t.side ~= 2 or not up(t)) then return false, 'Not a foe' end
  if s.on == 'friend' and (t.side ~= 1 or t.gone or (t.under and not s.under)) then return false, 'Not a friend' end
  if s.on == 'other' and (t.side ~= 1 or t.id == u.id or not up(t)) then return false, 'Not a friend' end
  if (s.on == 'friend' or s.on == 'other') and u.kind == 'you' and t.id ~= u.id and F.kind(t).strange then return false, 'A stranger' end      -- they came back, and do not know you
  if s.on == 'square' and s.where and not s.where(S, t, u) then return false, 'Not there' end
  if s.on == 'any' and (t.id == u.id or t.gone or t.under or not t.side or (t.side == 0 and not F.kind(t).push)) then return false, 'Not that' end
  if s.fits and not s.fits(t, u, S) then return false, s.unfit or 'No need' end
  if s.reach and dist(u, t) > s.reach then return false, 'Too far' end
  if s.reach and not F.sees(S, u, t) then return false, 'Fog' end
  if s.on == 'any' and dist(u, t) <= 1 then return false, 'Beside you' end
  if s.ok then return s.ok(S, u, t) end
  return true
end
-- some skills ask a second thing once they have landed: S.choose is who, whom and with what, until F.choose has the answer.
-- A skill's choice is a list of { name, sub, can(S, u, t), act(S, u, t) }
function F.choices(S)
  local a, o = S.choose, {}
  if not a then return o end
  for i, c in ipairs(K[a.name].choice) do if not c.can or c.can(S, S.units[a.u], S.units[a.t]) then o[#o + 1] = { i, c } end end
  return o
end
function F.choose(S, i)
  local a = S.choose
  if not a then return false end
  S.choose = nil
  K[a.name].choice[i].act(S, S.units[a.u], S.units[a.t])
  check_over(S)
  return true
end
-- u does it. S.roll says how the die fell, the log says the rest
function F.act(S, u, name, t)
  local s = K[name]
  if not F.can(S, u, name, t) then return false end
  u.acts = u.acts - s.cost
  if s.breath then u.breath = u.breath - F.breath(u, s) end
  if s.breaker then u.used = (u.used or 0) + 1; u.swell = 0 end
  if s.once then u.once = u.once or {}; u.once[name] = true end
  if s.deep then u.salt = (u.salt or 0) + 1; note(S, 'salted', u) end
  if s.before then s.before(S, u, t) end
  S.roll, S.choose = nil, nil
  local n = 0
  if s.attr then
    n = roll(S, u, t, s)
    if S.roll.hit then S.roll.n = n > 0 and hurt(S, t, n, u, u.dark and 'blunt' or s.sort) or 0; S.again = nil
    else S.again = (S.gift or {})[u.id] and { u = u.id, name = name, t = t.id } or nil end
    if S.roll.twenty then F.swell(S, u, 1); if not s.harm then u.acts = u.acts + s.cost end end
    if S.roll.one then F.trips(S, u) end
  else S.again = nil end
  if s.on == 'foe' then u.hid = nil; if s.harm and not s.craft then u.aimed = nil end end
  if s.after and (not s.attr or n > 0 or not s.harm and S.roll.hit) then s.after(S, u, t, n) end
  if s.choice and n > 0 and up(t) and not S.over then
    S.choose = { u = u.id, t = t.id, name = name }
    local l = F.choices(S)
    if #l == 1 then F.choose(S, l[1][1]) elseif #l == 0 then S.choose = nil end      -- with nothing to choose between, nobody is asked
  end
  if s.tried then s.tried(S, u, t) end
  u.done, u.last = name, name
  check_over(S)
  return true
end
-- throw a failed roll again, for those who may
function F.again(S)
  local a = S.again
  if not a then return false end
  S.gift[a.u] = nil; S.again = nil
  local u = S.units[a.u]
  u.open = nil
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
  S.roll = nil; S.again = nil; u.last = item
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
      out[#out + 1] = { n = i, l = l, need = l.attr and max(2, min(20, (type(l.dc) == 'function' and l.dc(S, u, t) or l.dc) + 3 * ((t.heard or {})[i] or 0) - (t.true_ and 6 or 0) - (S.loud and 2 or 0) - F.adds(u, l.attr))) or nil }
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
  u.hid, u.last = nil, 'talk'
  u.acts = u.acts - (l.cost or 1)
  S.again = nil
  local ok = true
  t.heard = t.heard or {}                      -- the same line is harder to swallow each time
  t.heard[line.n] = (t.heard[line.n] or 0) + 1
  if line.need then
    local d = yours(S)
    ok = d == 20 or d > 1 and d >= line.need
    S.roll = { d = d, a = F.adds(u, l.attr), need = line.need + F.adds(u, l.attr), hit = ok, n = 0, talk = true, twenty = d == 20, one = d == 1 or nil, u = u.id, t = t.id }
    if d == 20 then u.acts = u.acts + (l.cost or 1); F.swell(S, u, 1) end          -- a word that was just right takes no time at all
    if d == 1 then t.heard[line.n] = t.heard[line.n] + 1 end                          -- and one that was just wrong is remembered
  else S.roll = nil end
  local f = ok and l.pass or l.fail
  if f then f(S, u, t) end
  S.talked = (S.talked or 0) + (ok and 1 or 0)
  check_over(S)
  local say = ok and l.yes or not ok and l.no or nil
  return true, ok, type(say) == 'function' and say(S, u, t) or say
end

------------------------------------------------------------------ what a foe means to do: shown over its head, and then done
-- { what, t (unit id), n (harm), to (square) }. Kinds give plan(S, f)
local intent
function F.intent(S, f) F.now = f; local it = intent(S, f); F.now = nil; return it end
F.SWING = { 0.8, 1.3 }                         -- a foe's blow is from a fifth less to three tenths more
function F.arm(S) for _i, f in ipairs(S.units) do if f.side == 2 and up(f) then f.swing = F.SWING[1] + (F.SWING[2] - F.SWING[1]) * floor(F.rand(S) * 5) / 4 end end end
function intent(S, f)
  if f.stun then return { what = 'dazed' } end
  local k = F.kind(f)
  if f.fooled and not k.deaf then              -- it takes one of its own for one of yours
    local l = {}
    for _i, o in ipairs(F.foes(S)) do if o.id ~= f.id then l[#l + 1] = o end end
    local t = F.nearest(S, f, l)
    if t then
      local to, can = F.close_in(S, f, t)
      return { what = can and 'turns' or 'comes', t = t.id, n = can and max(1, floor(8 * F.DEPTH[S.depth].harm * (S.soft or 1) * (1 + .07 * (S.rank or 0)) + 0.5) - (f.weak or 0)) or nil, to = to }
    end
    return { what = 'dazed' }
  end
  if f.fear and not k.deaf then return { what = 'flees', to = F.farthest(S, f) } end
  if S.lure and S.lure.t == S.round and not k.deaf then
    local to = F.close_in(S, f, S.lure)
    return { what = 'lured', to = to }
  end
  local it = k.plan(S, f)
  if f.belay and (it.n or F.BLOW[it.what]) then return { what = 'spoiled', to = it.to, t = it.t } end
  if it.n and f.weak and F.BLOW[it.what] then it.n = max(1, it.n - f.weak) end
  return it
end
-- the square within a walk that is farthest from all of you
function F.farthest(S, f)
  local best, bd
  for _i, q in ipairs(F.reach(S, f)) do
    if q.harm == 0 then
      local d = 0
      for _j, h in ipairs(F.heroes(S)) do d = d + min(5, dist(q, h)) * 10 end
      d = d - q.steps
      if not bd or d > bd then best, bd = q, d end
    end
  end
  return best
end
-- what any foe can be brought to do, whatever kind it is
F.DOES = {
  turns = function(S, f, it, e) local t; e.n, t = F.blow(S, f, S.units[it.t], it.n + (f.weak or 0), 'blunt'); e.t = t.id; e.meant = it.t; f.fooled = nil end,
  flees = function(_S, f) f.fear = nil end,
}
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
  if t.stand == S.round or t.side ~= 1 then return t end
  for _i, h in ipairs(F.heroes(S)) do if h.stand == S.round and h.id ~= t.id and dist(h, t) <= (F.has(h, 'seawall') and 2 or 1) then return h end end
  return t
end
F.BLOW = { takes = true, bills = true, falls = true, copies = true, strikes = true, grip = true, grasp = true, attends = true, cuts = true, throws = true, bites = true, turns = true }   -- what somebody else can take for you
function F.lands_on(S, it)                     -- who an intent will really hurt
  local t = it.t and S.units[it.t]
  return t and F.BLOW[it.what] and F.stands_for(S, t) or t
end
function F.atk(S, f)
  local n = F.kind(f).atk + F.DEPTH[S.depth].atk + (S.rank or 0) // 2 - (S.ease or 0) - (S.eye == S.round and 3 or 0)
  if F.kind(f).drowned then for _i, h in ipairs(F.heroes(S)) do if F.has(h, 'sexton') and dist(h, f) <= 3 then return n - 2 end end end
  return n
end
function F.blow(S, f, t, n, sort)              -- a foe strikes. Harm done, who took it, whether it was meant for them
  local w = F.stands_for(S, t)
  local d = F.d20(S)
  local a = F.atk(S, f)
  n = max(1, n - (f.weak or 0) - (w.riled == S.round and 3 or 0))
  S.thrown = d                                 -- shown beside what came of it
  if F.kind(w).hush and not F.kind(f).person and not w.hushed then w.hushed = true return 0, w, w ~= t end   -- the sea's own think twice, once
  if d == 1 then F.trips(S, f) end
  if d == 1 or (d < 20 and d + a < F.guard(S, w)) then return 0, w, w ~= t end
  if w ~= t then F.swell(S, w, 1) end
  if d == 20 then n = floor(n * 1.5) end
  if F.kind(w).soak then local k = min(n - 1, F.number(S, w, 'soak')); if k > 0 then n = n - k; note(S, 'soaked', w, nil, k) end end      -- behind a shield
  n = hurt(S, w, n, f, sort)
  if w.riled == S.round and up(w) and up(f) and dist(f, w) <= 1 then F.swell(S, w, 1); note(S, 'back', w, f, hurt(S, f, F.number(S, w, 'back'), w, 'blunt')) end
  if w.kite and up(f) then local by = S.units[w.kite]; w.kite = nil; note(S, 'kited', f, w, hurt(S, f, F.number(S, by, 'kite'), by, 'storm')) end
  return n, w, w ~= t
end
function F.nearest(S, f, l)
  local best, bd
  for _i, t in ipairs(l) do
    local d = dist(f, t) * 10 + t.hp / 10
    if not best or d < bd then best, bd = t, d end
  end
  return best
end

-- the fight as it stands, to be looked at later. Whatever happens to the fight does not happen to this
function F.still(S)
  local V = {}
  for k, v in pairs(S) do V[k] = v end
  V.units, V.ground = {}, {}
  for i, u in ipairs(S.units) do local o = {}; for k, v in pairs(u) do o[k] = v end V.units[i] = o end
  for i, g in pairs(S.ground) do V.ground[i] = g end
  return V
end
-- the foes' whole turn: a list of { f, what, t, n, from, to, more, now } in the order it happened. now: how it
-- stood after each, if they are to be looked at one by one
function F.their_turn(S, keep)
  local out = {}
  local function add(e) e.now = keep and F.still(S) or nil; out[#out + 1] = e; return e end
  S.log = {}
  S.theirs = true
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
        local d = F.DOES[it.what] or F.kind(f)['do_' .. it.what]
        S.thrown = nil
        F.now = f                              -- the same number as it was showing
        if d then d(S, f, it, e) end
        F.now = nil
        e.d, S.thrown = S.thrown, nil
      end
      e.to = { c = f.c, r = f.r }
      e.more = F.take_log(S)
      if up(f) or f.gone == 'left' or #e.more > 0 then add(e) end
      f.stun, f.belay, f.fooled, f.fear, f.cried = nil, nil, nil, nil, nil
      if (f.tied or 0) > 1 then f.tied = f.tied - 1 else f.tied, f.trip = nil, nil end
    end
  end
  -- what some kinds do when everybody has had their turn
  for _i, u in ipairs(S.units) do
    local d = not u.gone and not S.over and F.kind(u).dusk
    if d then
      local e = d(S, u)
      if e then e.f, e.n, e.from, e.to, e.more = u.id, e.n or 0, e.from or { c = u.c, r = u.r }, { c = u.c, r = u.r }, F.take_log(S); add(e) end
    end
  end
  S.theirs, S.seen = nil, nil
  -- the ground, and those who are under it
  if not S.over then
    for _i, u in ipairs(S.units) do if up(u) and ground(S, u.c, u.r) == 'fire' then burn_unit(S, u) end end
    for _i, u in ipairs(S.units) do
      if up(u) and u.bleed then u.bleed = u.bleed > 1 and u.bleed - 1 or nil; note(S, 'bled', u, nil, hurt(S, u, F.number(S, nil, 'bleed'))) end
      if up(u) and u.alight then
        local lo, hi = F.limits(nil, F.ROLLS.burn)
        u.alight = u.alight > 1 and u.alight - 1 or nil; note(S, 'burning', u, nil, hurt(S, u, F.fall(S, max(1, lo + (u.flame or 0)), max(1, hi + (u.blaze or 0))), nil, 'fire'))
      end
      if up(u) and u.wear then note(S, 'worn', u, nil, hurt(S, u, F.number(S, nil, 'wear'))) end
      if up(u) and u.knit then u.knit = u.knit > 1 and u.knit - 1 or nil; if u.hp < u.max then note(S, 'knits', u, nil, F.mend(S, u, F.number(S, nil, 'knit'))) end end
    end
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
  if not S.over then
    F.rise(S)
    local l = F.take_log(S)
    if #l > 0 then add({ what = 'ground', more = l, n = 0 }) end
  end
  check_over(S)
  S.round = S.round + 1
  F.your_turn(S)
  return out
end
-- the water comes up a row at a time, S.rise being the next to go, and S.more come in with it: { round, kind, c, r }
function F.rise(S)
  local c = S.rise
  if c and c >= 0 then
    for r = 0, F.H - 1 do F.wet(S, c, r) end
    S.rise = c - 1
    note(S, 'rises', nil, nil, F.H)
  end
  local n = 0
  for i = #(S.more or {}), 1, -1 do
    local q = S.more[i]
    if q[1] <= S.round then
      local best, bd                           -- as near as there is room to where they were to be
      for a = 0, F.W - 1 do for b = 0, F.H - 1 do
        local d = abs(a - q[3]) * 3 + abs(b - q[4])
        if not at(S, a, b) and (not bd or d < bd) and not (S.out and S.out.c == a and S.out.r == b) then best, bd = { a, b }, d end
      end end
      if best and bd <= 7 then
        table.remove(S.more, i)
        local k = F.KIND[q[2]]
        local life = F.life_of(S, k)
        local u = { id = #S.units + 1, kind = q[2], side = 2, c = best[1], r = best[2], hp = life, max = life, acts = 0 }
        S.units[u.id] = u
        if k.start then k.start(S, u) end
        n = n + 1
      end
    end
  end
  if n > 0 then note(S, 'more', nil, nil, n) end
end
function F.life_of(S, k, life) return floor((life or k.life or 1) * F.DEPTH[S.depth].life * (S.soft or 1) * (1 + .13 * (S.rank or 0)) + 0.5) end
-- up the stair, and out of it. It takes a whole turn, and there is room for one
function F.can_climb(S, u)
  if not S.out then return false, 'No stair' end
  if not up(u) then return false, 'Gone under' end
  if u.c ~= S.out.c or u.r ~= S.out.r then return false, 'Too far' end
  if u.held then return false, 'Held' end
  if u.acts < 2 then return false, 'Two actions' end
  return true
end
function F.climb(S, u)
  if not F.can_climb(S, u) then return false end
  u.acts = 0; S.again, S.roll = nil, nil
  note(S, 'climbed', u)
  freed(S, u)
  u.gone = 'out'
  check_over(S)
  return true
end
function F.your_turn(S)
  S.was0 = S.was
  S.was = {}
  for i, u in ipairs(S.units) do if u.side == 1 then S.was[i] = u.hp end end
  for _i, u in ipairs(S.units) do if u.side == 1 then u.acts = up(u) and 2 or 0; u.done, u.last = nil, nil end end
  S.log = {}; S.roll = nil; S.again, S.choose, S.next = nil, nil, nil
  F.arm(S)
  for _i, u in ipairs(S.units) do if u.side == 1 and up(u) and F.kind(u).reads then S.next = floor(F.rand(S) * 20) + 1 break end end
end

------------------------------------------------------------------ starting
-- party: { kind = { hp, max, breath } } for heroes who come as they are
-- def: units = { { kind, c, r, life = .. } }, ground = { brine = { c, r, c, r .. } }, bag, gift
function F.new(def, depth, seed, party)
  seed = floor(seed or 1)
  local S = { v = 1, id = def.id, depth = depth or 2, round = 1, units = {}, ground = {}, log = {}, gver = 1,
    rnd = { seed % 30000 + 1, seed // 7 % 30000 + 1, seed // 49 % 30000 + 1 }, bag = {}, gift = {}, lesson = def.lesson }
  for k, v in pairs(def.bag or {}) do S.bag[k] = v end
  S.rank = def.rank and def.rank ~= 0 and def.rank or nil             -- how far above level 3 this is meant to be: more life, more harm, and better throws for foes
  S.soft, S.ease, S.all_for, S.mild = def.soft, def.ease, def.all_for, def.mild         -- soft: how much of their life and harm foes have here. ease: less on their rolls. mild: how much of their harm, and not of their life
  S.out = def.out and { c = def.out[1], r = def.out[2] } or nil        -- the foot of a stair
  S.rise = def.rise
  S.gaps, S.slab = def.shape and table.concat(def.shape), def.slab      -- squares that are not there, and the picture of what is
  if def.more then S.more = {}; for j, q in ipairs(def.more) do S.more[j] = { q[1], q[2], q[3], q[4] } end end
  if def.called then S.called = {}; for k in pairs(def.called) do S.called[k] = true end end      -- names that have been said since the last sleep
  local i = 0
  for _i, q in ipairs(def.units) do
    local k = F.KIND[q[1]]
    if k and not (party and k.side == 1 and not party[q[1]]) then     -- somebody who is not with you is not there
    i = i + 1
    local life = q.life or k.life or 1
    if k.side == 2 then life = F.life_of(S, k, life) end
    S.units[i] = { id = i, kind = q[1], side = k.side or 0, c = q[2], r = q[3], hp = life, max = life, acts = 0, breath = k.breath, swell = k.side == 1 and 0 or nil }
    if k.gift or (k.side == 1 and S.depth == 1) then S.gift[i] = true end
    local p = party and party[q[1]]
    if p then local u = S.units[i]; u.hp, u.max, u.breath = p.hp, p.max, p.breath; u.light = k.lit; u.friend = p.friend end
    end
  end
  for k, l in pairs(def.ground or {}) do for i = 1, #l, 2 do S.ground[key(l[i], l[i + 1])] = { k = k } end end
  F.map(S)
  for _i = 1, 5 do F.rand(S) end
  for _i, f in ipairs(S.units) do
    local s = F.kind(f).start; if s then s(S, f) end
    if f.side == 1 then
      if F.has(f, 'arson') then S.hot = true end
      if F.has(f, 'navigator') then S.fair = true end
      if F.has(f, 'crier') then S.loud = true end
      if F.has(f, 'lamper') then S.bag.oil = (S.bag.oil or 0) + 1 end
    end
  end
  if def.stays then def.stays(S) end           -- what those who stayed behind have done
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
