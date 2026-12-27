-- The trades that come later, the two ways each trade can turn, and the four schools of craft. Rules only, like gear.lua.
-- docs/late-rules.md says what they are for. Every skill here has its entry in terms.txt, and the tests hold the two together.
--
-- Fields beside those in fight.lua: craft (which school), deep (1 Salt), once (a fight), sneak (the harm it does from hiding, and it
-- cannot miss), ok(S, u, t) (true, or false and why), where(S, square, u), more(t) (harder by), harm_at(S, u, t), before, tried.
local F = require('fight')
local K, up, note, dist = F.SKILL, F.up, F.note, F.dist
local min, max = math.min, math.max
local R, number = F.ROLLS, F.number
for k, v in pairs({
  borrow = { 8, 2, 'wits' }, lent = { 4, 1 }, bones = { 10, 3, 'brawn' }, jump = { 2, 1, 'nerve' }, jump4 = { 4, 1, 'nerve' }, hail = { 5, 2, 'nerve' }, weather = { 7, 3, 'nerve' },
  fist2 = { 7, 1, 'brawn' }, fist3 = { 9, 1, 'brawn' }, back = { 4, 1, 'brawn' }, blow = { 4, 1, 'brawn' }, fork = { 5, 2, 'nerve' }, kite = { 7, 2, 'nerve' }, snap = { 2, 1, 'nerve' }, fish = { 4, 1, 'nerve' },
  swung = { 6, 1, 'brawn' }, brace = { 2, 1, 'brawn' }, crush2 = { 12, 1, 'brawn' }, sweep = { 3, 1, 'brawn' }, bleed = { 3, 1 }, wear = { 4, 1 }, knit = { 3, 1 }, ward = { 10, 3, 'wits' }, sneak = { 12, 3, 'grace' },
  knell2 = { 10, 1, 'voice' }, dry2 = { 10, 1, 'nerve' }, stitch = { 6, 2, 'wits' }, press = { 4, 1, 'brawn' }, candle = { 2, 1, 'wits' }, warm = { 5, 2, 'wits' }, noon = { 6, 2, 'wits' }, shell = { 4, 1, 'wits' }, splint = { 2, 1, 'wits' },
}) do R[k] = v end
local CROSS = { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local BLOCK = { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local function every(S, side, fn) for _i, t in ipairs(S.units) do if t.side == side and up(t) and not S.over then fn(t) end end end
local function beside(S, u, side) for _i, t in ipairs(S.units) do if t.side == side and up(t) and dist(u, t) == 1 then return true end end return false end
local function bare(S, q) local o = F.at(S, q.c, q.r) return not (o and o.side == 0) end
local function wet_at(S, t) return F.ground(S, t.c, t.r) == 'brine' end
local function ail(t) return t.limp or t.bleed or t.trip or t.held end
local function ease(S, t) F.freed(S, t); t.limp, t.bleed, t.trip = nil, nil, nil end
local function more(u) return F.has(u, 'surgeon') and 3 or 0 end                 -- what a Surgeon mends, they mend for more
local function mend(S, u, t, n) return F.mend(S, t, n + more(u)) end
local function hurt_or_down(t) return t.under or t.hp < t.max end

------------------------------------------------------------------ Wrecker
K.knife = { name = 'Knife', cost = 1, reach = 1, on = 'foe', attr = 'grace', harm = 6, wide = 2, sort = 'blade', sneak = 12, crit = 18, flank = 15, after = function(S, u, t)
  local hid = S.roll and S.roll.hid
  if hid then F.swell(S, u, 1) end
  if F.has(u, 'cutpurse') and hid and not t.picked then
    t.picked = true
    local l = { 'bandage', 'oil', 'salt' }; local i = F.pick(S, l)
    S.bag[i] = (S.bag[i] or 0) + 1; note(S, 'found_' .. i, u, t)
  end end }
K.hide = { name = 'Hide', cost = 1, on = 'self', sub = 'Unseen', ok = function(S, u)
  if u.hid then return false, 'Hidden' end
  if u.held then return false, 'Held' end
  if beside(S, u, 2) then return false, 'Too close' end
  return true end, after = function(S, u) u.hid = true; F.swell(S, u, 1); note(S, 'hides', u) end }
K.lie = { name = 'Lie', cost = 1, reach = 4, on = 'foe', attr = 'wits', fits = function(t) return not t.lied end, unfit = 'Heard one',
  ok = function(_S, _u, t) if F.kind(t).deaf then return false, 'Deaf to it' end return true end,
  tried = function(_S, _u, t) t.lied = true end, after = function(S, u, t) t.fooled = true; F.swell(S, u, 1); note(S, 'fooled', t, u) end }
K.lights = { name = 'Lights out', gives = 'all of you are hidden, and no foe finds anybody', cost = 1, breaker = true, on = 'self', after = function(S, u)
  note(S, 'b_lights', u)
  every(S, 1, function(t) F.freed(S, t); t.hid = true end)
  for i = 1, F.W * F.H do local g = S.ground[i]; if g and g.k == 'fire' then S.ground[i] = nil; S.gver = (S.gver or 0) + 1 end end end }
------------------------------------------------------------------ Tidecaller
K.douse = { name = 'Douse', craft = 'brine', cost = 1, reach = 3, on = 'foe', attr = 'wits', harm = 4, sort = 'water', after = function(S, u, t)
  if F.wet(S, t.c, t.r) then F.swell(S, u, 1) end end }
K.flood = { name = 'Flood', craft = 'brine', cost = 1, breath = 2, reach = 4, on = 'square', sub = 'Breath 2', ask = 'Where? Brine comes up on that square and the ones round it.', where = bare,
  after = function(S, u, q) local n = 0; for _i, d in ipairs(F.has(u, 'spring') and BLOCK or CROSS) do if F.wet(S, q.c + d[1], q.r + d[2]) then n = n + 1 end end
    if n > 0 then F.swell(S, u, 1) end note(S, 'flooded', u, nil, n) end }
K.borrow = { name = 'Borrow', craft = 'brine', cost = 1, breath = 1, reach = 4, on = 'friend', sub = 'Breath 1', under = true, fits = hurt_or_down, after = function(S, u, t)
  local n = mend(S, u, t, number(S, u, 'borrow') + (F.tide(S) and 0 or 3))
  local l = {}
  for _i, o in ipairs(S.units) do if o.side > 0 and up(o) and o.id ~= t.id then l[#l + 1] = o end end
  note(S, 'borrowed', u, t, n)
  if #l > 0 then local o = F.pick(S, l); note(S, 'lent', o, nil, F.hurt(S, o, number(S, nil, 'lent'), u)) end
  F.swell(S, u, 1) end }
K.high = { name = 'High water', gives = 'brine everywhere, and every foe is swept back', cost = 1, breaker = true, on = 'self', after = function(S, u)
  note(S, 'b_high', u)
  for r = 0, F.H - 1 do for c = 0, F.W - 1 do local g = F.ground(S, c, r); if not g or g == 'fire' or g == 'fog' then F.wet(S, c, r, 2) end end end
  local l = F.foes(S)
  table.sort(l, function(a, b) return dist(u, a) * 50 + a.id > dist(u, b) * 50 + b.id end)       -- the farthest first, so that nobody is in the way
  for _i, t in ipairs(l) do if up(t) then local dc, dr = F.away(u, t); F.slide(S, t, dc, dr, 2 + (F.kind(t).heavy and 1 or 0), nil) end end end }
------------------------------------------------------------------ Bonesetter
K.crack = { name = 'Crack', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 5, wide = 2, sort = 'blunt', ask = 'Something in there has gone. What goes next?', choice = {
  { name = 'The arm', sub = 'The arm: they hit 3 less hard. It can be done twice.', can = function(_S, _u, t) return (t.weak or 0) < 6 end, act = function(S, u, t) t.weak = min(6, (t.weak or 0) + 3); F.swell(S, u, 1); note(S, 'weakened', t) end },
  { name = 'The leg', sub = 'The leg: they walk 1 square at a time from now on.', can = function(_S, _u, t) return not t.limp end, act = function(S, u, t) t.limp = true; F.swell(S, u, 1); note(S, 'lamed', t) end } } }
K.setit = { name = 'Set', craft = 'bone', cost = 1, breath = 2, reach = 1, on = 'friend', sub = 'Breath 2', under = true, unfit = 'Not that',
  fits = function(t) return not F.kind(t).oak and hurt_or_down(t) end, after = function(S, u, t)
  F.freed(S, t); local n = F.mend(S, t, 99); t.limp = true; F.swell(S, u, 1); note(S, 'set_', u, t, n) end }
K.ox = { name = 'Ox', craft = 'bone', cost = 1, breath = 1, reach = 4, on = 'friend', sub = 'Breath 1', fits = function(t, _u, S) return t.ox ~= S.round end, after = function(S, u, t)
  t.ox = S.round; F.swell(S, u, 1); note(S, 'oxed', t) end }
K.bones = { name = 'All the bones', gives = '{bones} harm, and a foe goes to pieces', cost = 1, breaker = true, reach = 2, on = 'foe', after = function(S, u, t)
  note(S, 'b_bones', u, t, F.hurt(S, t, number(S, u, 'bones'), u, 'blunt'))
  if up(t) then t.weak = 6; t.cracked = max(t.cracked or 0, 4); t.stun = true; t.limp = true end end }
------------------------------------------------------------------ Pilot
K.hook = { name = 'Boathook', cost = 1, reach = 2, on = 'foe', attr = 'wits', harm = 6, sort = 'blunt', after = function(S, u, t, n)
  if n > 0 and up(t) then t.marked = u.id; note(S, 'marked', t) end end }
K.order = { name = 'Order', cost = 1, reach = 5, on = 'other', sub = 'Gives an action', unfit = 'Has one', fits = function(t, u, S)
  local n = t.ordered and t.ordered[1] == S.round and t.ordered[2] or 0
  return n < (F.has(u, 'press') and 2 or 1) end, after = function(S, u, t)
  t.ordered = { S.round, (t.ordered and t.ordered[1] == S.round and t.ordered[2] or 0) + 1 }
  t.acts = t.acts + 1; F.swell(S, u, 1); note(S, 'ordered', u, t) end }
K.belay = { name = 'Belay', cost = 1, reach = 4, on = 'foe', attr = 'voice', more = function(t) return 3 * (t.belays or 0) end, unfit = 'Done', fits = function(t) return not t.belay end,
  after = function(S, u, t) t.belay = true; t.belays = (t.belays or 0) + 1; F.swell(S, u, 1); note(S, 'belayed', t) end }
K.hands = { name = 'All hands', gives = 'another action each, and 3 better at everything', cost = 1, breaker = true, on = 'self', after = function(S, u)
  S.eager = S.round; note(S, 'b_hands', u); every(S, 1, function(t) t.acts = t.acts + 1 end) end }

------------------------------------------------------------------ Rainmaker: weather, and everybody who is standing in it
local function near(S, q, side, n) local o = {}; for _i, t in ipairs(S.units) do if up(t) and t.side == side and dist(q, t) <= n then o[#o + 1] = t end end return o end
K.spark = { name = 'Spark', craft = 'storm', cost = 1, reach = 3, on = 'foe', attr = 'nerve', harm = 4, wide = 3, leaps = true, sort = 'storm', after = function(S, u, t)
  local n, all, got = F.has(u, 'rod') and 'jump4' or 'jump', near(S, t, 2, 1), { [t.id] = true }
  if wet_at(S, t) then                         -- brine takes it to everybody who is standing in the same pool, and does not take sides
    for _i, q in ipairs(F.pool(S, t.c, t.r)) do local o = F.at(S, q[1], q[2]); if o and up(o) and o.side > 0 then all[#all + 1] = o end end
  end
  local k, m = 0, 0
  for _i, o in ipairs(all) do if not got[o.id] and up(o) then got[o.id] = true; k = k + 1; m = m + F.hurt(S, o, number(S, u, n), u, 'storm') end end
  if k > 0 then F.swell(S, u, 1); note(S, 'jumped', u, nil, k).m = m end end }
K.hail = { name = 'Hail', craft = 'storm', cost = 1, breath = 2, reach = 4, on = 'square', sub = 'Breath 2', ask = 'Where? It comes down on that square and the four round it, on anybody.', where = function() return true end,
  after = function(S, u, q)
    local k, l = 0, {}
    for _i, d in ipairs(CROSS) do local o = F.on(q.c + d[1], q.r + d[2]) and F.at(S, q.c + d[1], q.r + d[2]); if o and up(o) and o.side > 0 then l[#l + 1] = o end end
    local e = note(S, 'hailed', u, nil, #l); e.m = 0
    for _i, o in ipairs(l) do if up(o) then if o.side == 2 then k = k + 1 end e.m = e.m + F.hurt(S, o, number(S, u, 'hail'), u, 'storm') end end
    if k > 0 then F.swell(S, u, 1) end end }
K.squall = { name = 'Squall', craft = 'storm', cost = 1, breath = 1, on = 'self', sub = 'Breath 1', ok = function(S, u) if #near(S, u, 2, F.has(u, 'glass') and 3 or 2) == 0 then return false, 'Nobody near' end return true end,
  after = function(S, u)
    local l = near(S, u, 2, F.has(u, 'glass') and 3 or 2)
    table.sort(l, function(a, b) return dist(u, a) * 50 + a.id > dist(u, b) * 50 + b.id end)
    note(S, 'squalled', u, nil, #l)
    F.swell(S, u, 1)
    for _i, t in ipairs(l) do if up(t) then local dc, dr = F.away(u, t); F.slide(S, t, dc, dr, 2, nil) end end end }
K.weather = { name = 'All but rain', gives = '{weather} harm to every foe, wherever they are', cost = 1, breaker = true, on = 'self', after = function(S, u)
  local e = note(S, 'b_weather', u); e.m = 0; every(S, 2, function(t) e.m = e.m + F.hurt(S, t, number(S, u, 'weather'), u, 'storm') end) end }
------------------------------------------------------------------ Stevedore: hands
local function fists(u, t) return u.combo and u.combo[1] == t.id and u.combo[2] or 0 end
K.fist = { name = 'Fist', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 5, sort = 'blunt',
  harm_at = function(_S, u, t) return 5 + (F.has(u, 'knuckle') and 2 or 0) + 2 * min(2, t and fists(u, t) or 0) end,
  after = function(S, u, t) u.combo = { t.id, fists(u, t) + 1 }; if u.combo[2] > 1 then F.swell(S, u, 1) end end }
-- over the shoulder, or to whichever side there is room: where t would come down
local function over(S, u, t)
  local dc, dr = F.away(t, u)
  for _i, d in ipairs({ { dc, dr }, { dr, dc }, { -dr, -dc } }) do
    local c, r = u.c + d[1], u.r + d[2]
    if F.on(c, r) and not F.wall(c, r) and not F.at(S, c, r) then return c, r, d[1], d[2] end
  end
end
K.heave = { name = 'Heave', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 4, sort = 'blunt', moves = { 'throws', 2 }, unfit = 'Too heavy', fits = function(t, u) return not F.kind(t).heavy or F.has(u, 'crane') end,
  ok = function(S, u, t) if not over(S, u, t) then return false, 'No room' end return true end,
  would = function(S, u, t, from)
    if t.brace == S.round or F.kind(t).heavy and not F.has(u, 'crane') then return nil end
    local uc, ur, n = u.c, u.r, 0
    if from then u.c, u.r = from.c, from.r end   -- they have walked there by then, and are not where they were
    local c, r, dc, dr = over(S, u, t)
    if c then
      n = 1
      local k, slid = (F.has(u, 'crane') and 2 or 1) - (F.kind(t).heavy and 1 or 0), false
      while k > 0 and F.on(c + dc, r + dr) do
        local o = F.at(S, c + dc, r + dr)
        if o and o ~= t then break end
        c, r = c + dc, r + dr; n = n + 1; k = k - 1
        if k == 0 and not slid and F.ground(S, c, r) == 'oil' then slid = true; k = 1 end      -- and on, over the oil
      end
    end
    u.c, u.r = uc, ur
    if n == 0 then return nil end
    return n, { c = c, r = r }, 'throws'
  end,
  after = function(S, u, t, n)
    if n < 1 or not up(t) or t.brace == S.round or F.kind(t).heavy and not F.has(u, 'crane') then return end
    local c, r, dc, dr = over(S, u, t)
    if not c then return end
    F.freed(S, t); if t.holds then F.freed(S, S.units[t.holds]) end
    note(S, 'heaved', u, t)
    t.c, t.r, t.trip = c, r, true
    F.swell(S, u, 1)
    if F.slide(S, t, dc, dr, F.has(u, 'crane') and 2 or 1, nil) == 0 and up(t) then F.arrive(S, t) end end }
K.comeon = { name = 'Come on', cost = 1, on = 'self', sub = 'Hits back', ok = function(S, u) if u.riled == S.round then return false, 'Done' end return true end, after = function(S, u)
  u.riled = S.round; u.hid = nil
  local l = near(S, u, 2, 3)
  for _i, t in ipairs(l) do t.cried = u.id end
  if #l > 0 then F.swell(S, u, 1) end
  note(S, 'riled', u, nil, #l) end }
K.unload = { name = 'Unload', gives = 'six blows, {blow} harm each, on whoever is near', cost = 1, breaker = true, on = 'self', ok = function(S, u) if #near(S, u, 2, 2) == 0 then return false, 'Nobody near' end return true end, after = function(S, u)
  local e = note(S, 'b_unload', u); e.m = 0
  for i = 1, 6 do
    local l = near(S, u, 2, 2)
    if #l == 0 or S.over then return end
    table.sort(l, function(a, b) return dist(u, a) * 50 + a.id < dist(u, b) * 50 + b.id end)
    e.m = e.m + F.hurt(S, l[(i - 1) % #l + 1], number(S, u, 'blow'), u, 'blunt')
  end end }

------------------------------------------------------------------ the two ways each trade turns
-- Lightning Rod, Weatherglass
K.fork = { name = 'Fork', craft = 'storm', cost = 1, breath = 2, on = 'self', sub = 'Breath 2', ok = function(S, u) if #near(S, u, 2, 4) == 0 then return false, 'Nobody near' end return true end, after = function(S, u)
  local l = near(S, u, 2, 4)
  table.sort(l, function(a, b) return dist(u, a) * 50 + a.id < dist(u, b) * 50 + b.id end)
  local e = note(S, 'forked', u, nil, min(3, #l)); e.m = 0
  for i = 1, min(3, #l) do if up(l[i]) then e.m = e.m + F.hurt(S, l[i], number(S, u, 'fork'), u, 'storm') end end end }
K.kite = { name = 'Kite', craft = 'storm', cost = 1, breath = 1, reach = 3, on = 'friend', sub = 'Breath 1', unfit = 'Has one', fits = function(t) return not t.kite end, after = function(S, u, t) t.kite = u.id; note(S, 'kites', u, t) end }
K.snap = { name = 'Cold snap', craft = 'storm', cost = 1, breath = 2, reach = 4, on = 'square', sub = 'Breath 2', ask = 'Where? It gets cold on that square and the four round it.', where = function() return true end, after = function(S, u, q)
  local l = near(S, q, 2, 1)
  note(S, 'snapped', u, nil, #l)
  for _i, t in ipairs(l) do t.trip = true; t.weak = min(6, (t.weak or 0) + 3); F.hurt(S, t, number(S, u, 'snap'), u, 'storm') end end }
K.fish = { name = 'Fish', craft = 'storm', once = true, cost = 1, breath = 3, reach = 5, on = 'square', sub = 'Breath 3', ask = 'Where? They come down on that square and up to two from it.', where = function() return true end, after = function(S, u, q)
  local l = near(S, q, 2, 2)
  note(S, 'fished', u, nil, #l)
  for _i, t in ipairs(l) do t.stun = true end
  for _i, t in ipairs(near(S, q, 1, 2)) do F.mend(S, t, number(S, u, 'fish')) end end }
-- Bare Knuckle, Crane
K.haymaker = { name = 'Haymaker', cost = 2, reach = 1, on = 'foe', attr = 'brawn', harm = 11, wide = 5, sort = 'blunt', crit = 17 }
K.butt = { name = 'Headbutt', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 4, sort = 'blunt', unfit = 'Had one', fits = function(t) return not t.butted end, after = function(S, u, t, n)
  t.butted = true
  if up(t) then t.stun = true; note(S, 'butted', t) end
  F.hurt(S, u, 2, nil, 'blunt') end }
K.swing = { name = 'Swing', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 3, sort = 'blunt', unfit = 'Too heavy', fits = function(t) return not F.kind(t).heavy end, after = function(S, u, t, n)
  if n < 1 then return end
  local k, m = 0, 0
  for _i, o in ipairs(near(S, u, 2, 1)) do if o.id ~= t.id then k = k + 1; m = m + F.hurt(S, o, number(S, u, 'swung'), u, 'blunt') end end
  note(S, 'swung', u, t, k).m = m end }
local function landing(S, u, t)                -- the free square beside the nearest foe, for somebody who is thrown at them
  local best, bd
  for _i, f in ipairs(near(S, u, 2, 5)) do for _k, d in ipairs(CROSS) do
    local c, r = f.c + d[1], f.r + d[2]
    if F.on(c, r) and not F.wall(c, r) and not F.at(S, c, r) and F.ground(S, c, r) ~= 'fire' then local v = dist(u, f) * 10 + F.straight(u, { c = c, r = r }); if not bd or v < bd then best, bd = { c = c, r = r }, v end end
  end end
  return best
end
K.hoist = { name = 'Hoist', cost = 1, reach = 1, on = 'other', sub = 'A friend flies', unfit = 'Held', fits = function(t) return not t.held end, ok = function(S, u, t) if not landing(S, u, t) then return false, 'Nobody near' end return true end, after = function(S, u, t)
  local q = landing(S, u, t)
  t.c, t.r, t.ox = q.c, q.r, S.round
  note(S, 'hoisted', u, t)
  F.arrive(S, t) end }
-- Seawall, Battering Ram
K.brace = { name = 'Brace', cost = 1, reach = 1, on = 'friend', sub = 'Guard, unmoved', fits = function(t, _u, S) return t.brace ~= S.round end, after = function(S, u, t) F.freed(S, t); t.brace, t.braces = S.round, number(S, u, 'brace'); note(S, 'braced', t, nil, t.braces) end }
K.gate = { name = 'Gate', cost = 1, on = 'self', sub = 'Keeps foes off', ok = function(S, u) if u.gate == S.round then return false, 'Done' end return true end, after = function(S, u) u.gate = S.round; note(S, 'gated', u) end }
K.charge = { name = 'Charge', cost = 1, reach = 4, on = 'foe', attr = 'brawn', harm = 4, sort = 'blunt', moves = { 'shoves', 1 },
  ok = function(S, u, t) if dist(u, t) == 1 then return false, 'Too close' end if not F.approach(S, u, t, 1) then return false, 'No way there' end return true end,
  before = function(S, u, t) local q = F.approach(S, u, t, 1); if q then if u.holds then F.freed(S, S.units[u.holds]) end u.c, u.r = q.c, q.r end end,
  after = function(S, u, t, n) if n > 0 and up(t) then local dc, dr = F.away(u, t); F.slide(S, t, dc, dr, 1, u) end end }
K.crush = { name = 'Crush', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 5, sort = 'blunt', harm_at = function(S, u, t)
  local dc, dr = F.away(u, t); local c, r = t.c + dc, t.r + dr
  return (not F.on(c, r) or F.at(S, c, r)) and 12 or 5 end }
-- Lineman, Widowmaker
K.tie = { name = 'Tie', cost = 1, reach = 3, on = 'foe', attr = 'grace', harm = 2, sort = 'blunt', after = function(S, _u, t, n) if n > 0 and up(t) then t.trip = true; t.tied = 2; note(S, 'tied', t) end end }
K.sweep = { name = 'Sweep', cost = 2, on = 'self', sub = 'Both actions', ok = function(S, u) for _i, t in ipairs(F.foes(S)) do if dist(u, t) <= 2 then return true end end return false, 'Nobody near' end, after = function(S, u)
  local n = 0; every(S, 2, function(t) if dist(u, t) <= 2 then n = n + 1; F.hurt(S, t, number(S, u, 'sweep'), u, 'blunt'); if up(t) then t.trip = true end end end); note(S, 'swept', u, nil, n) end }
K.aim = { name = 'Aim', cost = 1, on = 'self', sub = 'The next one lands', ok = function(_S, u) if u.aimed then return false, 'Aimed' end return true end, after = function(S, u) u.aimed = true; note(S, 'aims', u) end }
K.barb = { name = 'Barb', cost = 1, reach = 3, on = 'foe', attr = 'brawn', harm = 4, sort = 'blade', after = function(S, _u, t, n) if n > 0 and up(t) then t.bleed = 3; note(S, 'barbed', t) end end }
-- Lamplighter, Cutpurse
K.grease = { name = 'Grease', cost = 1, reach = 3, on = 'square', sub = 'Three squares', ask = 'Where? Oil on that square and the one to either side.', where = bare, after = function(S, u, q)
  local fire = false
  for d = -1, 1 do local g = F.ground(S, q.c + d, q.r); if g == 'fire' then fire = true elseif g ~= 'brine' and F.on(q.c + d, q.r) then F.lay(S, q.c + d, q.r, 'oil') end end
  note(S, 'greased', u); if fire then F.flame(S, q.c, q.r) end end }
K.lure = { name = 'False light', cost = 1, reach = 5, on = 'square', once = true, sub = 'Once a fight', ask = 'Hang it where? Every foe will go to look.', where = function(S, q) return not F.at(S, q.c, q.r) end,
  after = function(S, u, q) S.lure = { c = q.c, r = q.r, t = S.round, hp = 0 }; note(S, 'lured', u) end }
K.lift = { name = 'Lift', cost = 1, reach = 1, on = 'foe', attr = 'grace', unfit = 'Done', fits = function(t) return not t.lifted end, after = function(S, u, t)
  t.lifted = true; t.weak = min(6, (t.weak or 0) + 3)
  local i = F.pick(S, { 'bandage', 'oil', 'salt' }); S.bag[i] = (S.bag[i] or 0) + 1; note(S, 'found_' .. i, u, t); note(S, 'weakened', t) end }
K.switch = { name = 'Switch', cost = 1, reach = 3, on = 'foe', attr = 'wits', after = function(S, u, t)
  u.c, u.r, t.c, t.r = t.c, t.r, u.c, u.r; F.freed(S, u); F.freed(S, t); t.cracked = min(4, (t.cracked or 0) + 2); note(S, 'switched', u, t) end }
-- Keeper, Arsonist
K.ward = { name = 'Ward', craft = 'lamp', cost = 1, breath = 2, reach = 3, on = 'friend', sub = 'Breath 2', fits = function(t) return not t.ward end, after = function(S, u, t) t.ward = number(S, u, 'ward'); note(S, 'guarded', t, nil, t.ward) end }
K.home = { name = 'Home', craft = 'lamp', cost = 1, breath = 2, reach = 6, on = 'other', sub = 'Breath 2', fits = function(t, u) return dist(t, u) > 1 end, unfit = 'Beside you',
  ok = function(S, u) for _i, d in ipairs(CROSS) do local c, r = u.c + d[1], u.r + d[2]; if F.on(c, r) and not F.at(S, c, r) and F.ground(S, c, r) ~= 'fire' then return true end end return false, 'No room' end,
  after = function(S, u, t) for _i, d in ipairs(CROSS) do local c, r = u.c + d[1], u.r + d[2]
    if F.on(c, r) and not F.at(S, c, r) and F.ground(S, c, r) ~= 'fire' then F.freed(S, t); t.c, t.r = c, r; note(S, 'homed', t, u) return end end end }
K.brand = { name = 'Brand', craft = 'lamp', lit = true, cost = 1, reach = 1, on = 'foe', attr = 'wits', harm = 5, sort = 'fire', after = function(S, u, t, n)
  if n > 0 then local g = F.ground(S, t.c, t.r); if g == 'oil' then F.flame(S, t.c, t.r, u) elseif not g then F.lay(S, t.c, t.r, 'fire', 2); note(S, 'branded', t) end end end }
K.keg = { name = 'Keg', cost = 1, reach = 2, on = 'square', once = true, sub = 'Once a fight', ask = 'Set it down where? It goes over if it is pushed.', where = function(S, q) return not F.at(S, q.c, q.r) end,
  after = function(S, u, q) S.units[#S.units + 1] = { id = #S.units + 1, kind = 'barrel', side = 0, c = q.c, r = q.r, hp = 1, max = 1, acts = 0 }; note(S, 'kegged', u) end }
-- Sexton, Town Crier
K.knell = { name = 'Knell', craft = 'bell', cost = 1, breath = 1, reach = 4, on = 'foe', attr = 'voice', harm = 5, sort = 'bell', harm_at = function(_S, _u, t) return F.kind(t).drowned and 10 or 5 end }
K.wake = { name = 'Wake', craft = 'bell', cost = 1, breath = 3, reach = 10, on = 'friend', sub = 'Breath 3', under = true, fits = function(t) return t.under end, unfit = 'Is up', after = function(S, u, t) note(S, 'woken', u, t, mend(S, u, t, t.max // 2)) end }
K.cry = { name = 'Cry', craft = 'bell', cost = 1, breath = 1, on = 'self', sub = 'Breath 1', ok = function(S, u) for _i, t in ipairs(F.foes(S)) do if dist(u, t) <= 3 and not t.cried then return true end end return false, 'Nobody near' end, after = function(S, u)
  local n = 0; u.hid = nil; every(S, 2, function(t) if dist(u, t) <= 3 then t.cried = u.id; n = n + 1 end end); note(S, 'cried', u, nil, n) end }
K.callout = { name = 'Call out', craft = 'bell', cost = 1, breath = 1, reach = 4, on = 'foe', attr = 'voice', fits = function(t) return not t.stun end, unfit = 'Dazed', after = function(S, _u, t) t.stun = true; note(S, 'shouted', t) end }
-- Spring Tide, Neap
K.wave = { name = 'Wave', craft = 'brine', cost = 1, breath = 2, on = 'self', sub = 'Breath 2', ok = function(S) for _i, t in ipairs(F.foes(S)) do if wet_at(S, t) then return true end end return false, 'None in brine' end, after = function(S, u)
  local l = {}
  for _i, t in ipairs(F.foes(S)) do if wet_at(S, t) then l[#l + 1] = t end end
  table.sort(l, function(a, b) return dist(u, a) * 50 + a.id > dist(u, b) * 50 + b.id end)
  note(S, 'waved', u, nil, #l)
  for _i, t in ipairs(l) do if up(t) then local dc, dr = F.away(u, t); F.slide(S, t, dc, dr, 2, nil) end end end }
K.hold = { name = 'Hold under', craft = 'brine', cost = 1, breath = 1, reach = 3, on = 'foe', attr = 'wits', harm = 7, wide = 2, sort = 'water', ok = function(S, _u, t)
  if not wet_at(S, t) then return false, 'Not in brine' end if F.kind(t).drowned then return false, 'Drowned' end return true end }
K.ebb = { name = 'Ebb', craft = 'brine', cost = 1, breath = 1, on = 'self', sub = 'Breath 1', ok = function(S) for i = 1, F.W * F.H do local g = S.ground[i]; if g and g.k == 'brine' then return true end end return false, 'No brine' end, after = function(S, u)
  local n = 0
  for i = 1, F.W * F.H do local g = S.ground[i]; if g and g.k == 'brine' then S.ground[i] = nil; n = n + 1 end end
  S.gver = (S.gver or 0) + 1
  note(S, 'ebbed', u, nil, mend(S, u, u, min(12, n))) end }
K.dry = { name = 'Dry', craft = 'brine', cost = 1, breath = 1, reach = 3, on = 'foe', attr = 'nerve', harm = 5, sort = 'dry', harm_at = function(_S, _u, t) return F.kind(t).drowned and 10 or 5 end }
-- Surgeon, Butcher
K.stitch = { name = 'Stitch', craft = 'bone', cost = 1, breath = 1, reach = 1, on = 'friend', sub = 'Breath 1', under = true, fits = function(t) return hurt_or_down(t) or ail(t) end, after = function(S, u, t) ease(S, t); note(S, 'stitched', u, t, mend(S, u, t, number(S, u, 'stitch'))) end }
K.graft = { name = 'Graft', craft = 'bone', cost = 1, breath = 2, reach = 1, on = 'friend', sub = 'Breath 2', fits = function(t) return not t.grafted end, unfit = 'Has one', after = function(S, u, t)
  t.grafted = true; t.max = t.max + 6; note(S, 'grafted', u, t, mend(S, u, t, 6)) end }
K.joint = { name = 'Joint', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 5, sort = 'blade', after = function(S, _u, t, n) if n > 0 and up(t) and not t.limp then t.limp = true; note(S, 'lamed', t) end end }
K.cleave = { name = 'Cleave', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 5, sort = 'blade', after = function(S, u, t, n)
  if n > 0 then for _i, o in ipairs(F.foes(S)) do if o.id ~= t.id and dist(o, u) == 1 then note(S, 'cleft', o, nil, F.hurt(S, o, number(S, u, 'blow') + 1, u, 'blade')) return end end end end }
-- Navigator, Press Gang
K.change = { name = 'Change places', cost = 1, reach = 5, on = 'other', sub = 'You and a friend', fits = function(t, u) return not t.held and not u.held end, unfit = 'Held', after = function(S, u, t)
  u.c, u.r, t.c, t.r = t.c, t.r, u.c, u.r; note(S, 'changed', u, t) end }
K.eye = { name = 'Weather eye', cost = 1, on = 'self', sub = 'Foes roll 3 worse', ok = function(S) if S.eye == S.round then return false, 'Done' end return true end, after = function(S, u) S.eye = S.round; note(S, 'watches', u) end }
K.press = { name = 'Press', cost = 1, reach = 4, on = 'foe', attr = 'voice', ok = function(S, _u, t) if not beside(S, t, 1) then return false, 'No friend by it' end return true end, after = function(S, u, t)
  every(S, 1, function(h) if h.id ~= u.id and dist(h, t) == 1 and up(t) then note(S, 'pressed', h, t, F.hurt(S, t, number(S, h, 'press'), h)) end end) end }
K.volley = { name = 'Volley', cost = 2, reach = 9, on = 'foe', once = true, ok = function(S, u, t)
  for _i, h in ipairs(F.heroes(S)) do local s = K[F.kind(h).does[1]]; if h.id ~= u.id and s.on == 'foe' and dist(h, t) <= s.reach then return true end end return false, 'Out of reach' end, after = function(S, u, t)
  local acts = u.acts
  for _i, h in ipairs(F.heroes(S)) do
    local name = F.kind(h).does[1]
    if h.id ~= u.id and up(t) and K[name].on == 'foe' then
      local was, r = h.acts, nil
      h.acts = max(h.acts, K[name].cost)
      if F.can(S, h, name, t) then F.act(S, h, name, t); r = S.roll; if S.choose then F.choose(S, F.choices(S)[1][1]) end note(S, r and r.hit and 'volleyed' or 'volley_miss', h, t, r and r.n or 0) end
      h.acts = was
    end
  end
  u.acts = acts; S.roll = nil end }

------------------------------------------------------------------ the schools. The last two of each are deep
-- Lamp: flare and leave are in fight.lua
K.glare = { name = 'Glare', craft = 'lamp', lit = true, cost = 1, breath = 1, reach = 4, on = 'foe', attr = 'wits', fits = function(t) return not t.stun end, unfit = 'Dazed', after = function(S, _u, t) t.stun = true; note(S, 'glared', t) end }
K.show = { name = 'Show', craft = 'lamp', lit = true, cost = 1, breath = 1, on = 'self', sub = 'Breath 1', ok = function(S) if S.shown == S.round then return false, 'Done' end return true end, after = function(S, u) S.shown = S.round; note(S, 'shows', u) end }
K.candle = { name = 'Candle', craft = 'lamp', lit = true, cost = 1, breath = 1, on = 'self', sub = 'Breath 1', after = function(S, u) local n = number(S, u, 'candle'); every(S, 1, function(t) if dist(u, t) <= 2 then t.candle, t.candles = S.round, n end end); note(S, 'candled', u, nil, n) end }
K.warm = { name = 'Warm', craft = 'lamp', cost = 1, breath = 1, reach = 3, on = 'friend', sub = 'Breath 1', fits = function(t) return hurt_or_down(t) or ail(t) end, after = function(S, u, t) ease(S, t); note(S, 'warmed', u, t, mend(S, u, t, number(S, u, 'warm'))) end }
K.truth = { name = 'Truth', craft = 'lamp', deep = true, lit = true, cost = 1, breath = 2, reach = 4, on = 'foe', fits = function(t) return not t.true_ end, unfit = 'Done', after = function(S, _u, t) t.true_ = true; t.rust = (t.rust or 0) + 4; note(S, 'truth', t) end }
K.noon = { name = 'Noon', craft = 'lamp', deep = true, once = true, lit = true, cost = 1, breath = 3, on = 'self', sub = 'Breath 3, 1 Salt', after = function(S, u) local e = note(S, 'noon', u); e.m = 0; every(S, 2, function(t) t.stun = true; e.m = e.m + F.hurt(S, t, number(S, u, 'noon'), u, 'fire') end) end }
-- Bell: toll and steady are in fight.lua
K.hush = { name = 'Hush', craft = 'bell', cost = 1, breath = 1, reach = 4, on = 'foe', attr = 'voice', fits = function(t) return (t.weak or 0) < 6 end, unfit = 'Hushed', after = function(S, _u, t) t.weak = 6; note(S, 'hushed_', t) end }
K.hurry = { name = 'Hurry', craft = 'bell', cost = 1, breath = 2, reach = 4, on = 'other', sub = 'Breath 2', fits = function(t, _u, S) return t.hurried ~= S.round end, unfit = 'Hurried', after = function(S, u, t) t.hurried = S.round; t.acts = t.acts + 2; note(S, 'hurried', u, t) end }
K.fear = { name = 'Fear', craft = 'bell', cost = 1, breath = 2, reach = 4, on = 'foe', attr = 'nerve', ok = function(_S, _u, t) if F.kind(t).deaf then return false, 'Deaf to it' end return true end, after = function(S, _u, t) if t.holds then F.freed(S, S.units[t.holds]) end t.fear = true; note(S, 'scared', t) end }
K.clear = { name = 'All clear', craft = 'bell', cost = 1, breath = 1, on = 'self', sub = 'Breath 1', after = function(S, u)
  every(S, 1, function(t) ease(S, t) end)
  for i = 1, F.W * F.H do local g = S.ground[i]; if g and g.k == 'fog' then S.ground[i] = nil; S.gver = (S.gver or 0) + 1 end end
  if S.brine then for _i, i in ipairs(S.brine) do if not S.ground[i] then S.ground[i] = { k = 'brine' } end end S.brine = nil end
  note(S, 'cleared', u) end }
K.passing = { name = 'Passing bell', craft = 'bell', deep = true, cost = 1, breath = 2, reach = 4, on = 'foe', ok = function(_S, _u, t)
  if F.kind(t).boss then return false, 'Not this one' end if t.hp * 3 > t.max then return false, 'Too well' end return true end, after = function(S, _u, t) note(S, 'passed', t); F.leave(S, t, 'left') end }
K.back = { name = 'Backward', craft = 'bell', deep = true, once = true, cost = 1, breath = 3, on = 'self', sub = 'Breath 3, 1 Salt', ok = function(S) if not S.was0 then return false, 'Too soon' end return true end, after = function(S, u)
  note(S, 'backward', u)
  for i, hp in pairs(S.was0) do local t = S.units[i]; if t and not t.gone and hp > t.hp then local rose = t.under; t.under = nil; t.hp = min(t.max, hp); if rose then note(S, 'rose', t) end end end end }
-- Brine: flood and borrow are above
K.swim = { name = 'Swim', craft = 'brine', cost = 1, breath = 1, reach = 3, on = 'friend', sub = 'Breath 1', fits = function(t, _u, S) return not (t.swim and t.swim >= S.round) end, after = function(S, _u, t) t.swim = S.round + 1; note(S, 'swims', t) end }
K.fogbank = { name = 'Fog bank', craft = 'brine', cost = 1, breath = 1, reach = 4, on = 'square', sub = 'Breath 1', ask = 'Where? Nobody can aim into fog, or out of it.', where = bare, after = function(S, u, q)
  S.brine = S.brine or {}
  for _i, d in ipairs(CROSS) do local c, r = q.c + d[1], q.r + d[2]
    if F.on(c, r) then local g = F.ground(S, c, r); if g == 'brine' then S.brine[#S.brine + 1] = F.key(c, r) end if g ~= 'fire' and g ~= 'oil' then F.lay(S, c, r, 'fog', 2) end end end
  if #S.brine == 0 then S.brine = nil end
  note(S, 'fogbank', u) end }
K.undertow = { name = 'Undertow', craft = 'brine', cost = 1, breath = 1, reach = 5, on = 'foe', moves = { 'drags', 3 }, ok = function(S, _u, t) if not wet_at(S, t) then return false, 'Not in brine' end return true end, after = function(S, u, t) F.drag(S, u, t, F.kind(t).heavy and 2 or 3) end }
K.rust = { name = 'Rust', craft = 'brine', cost = 1, breath = 1, reach = 3, on = 'foe', attr = 'wits', harm = 2, sort = 'water', fits = function(t) return not t.rusted end, unfit = 'Rusted', after = function(S, _u, t, n) if n > 0 and up(t) then t.rusted = true; t.rust = (t.rust or 0) + 3; note(S, 'rusted', t) end end }
K.wear = { name = 'Wear away', craft = 'brine', deep = true, cost = 1, breath = 2, reach = 4, on = 'foe', fits = function(t) return not t.wear end, unfit = 'Wearing', after = function(S, _u, t) t.wear = true; note(S, 'wearing', t) end }
K.slack = { name = 'Slack water', craft = 'brine', deep = true, once = true, cost = 1, breath = 3, on = 'self', sub = 'Breath 3, 1 Salt', after = function(S, u)
  note(S, 'slack', u); every(S, 2, function(t) t.stun = true end)
  for i = 1, F.W * F.H do local g = S.ground[i]; if g and g.k == 'fire' then S.ground[i] = nil; S.gver = (S.gver or 0) + 1 end end end }
-- Bone: set and ox are above
K.hare = { name = 'Hare', craft = 'bone', cost = 1, breath = 1, reach = 3, on = 'friend', sub = 'Breath 1', fits = function(t, _u, S) return t.hare ~= S.round end, after = function(S, _u, t) t.hare = S.round; t.limp = nil; note(S, 'hared', t) end }
K.shell = { name = 'Shell', craft = 'bone', cost = 1, breath = 1, reach = 3, on = 'friend', sub = 'Breath 1', fits = function(t, _u, S) return t.shell ~= S.round end, after = function(S, u, t) t.shell, t.shells = S.round, number(S, u, 'shell'); note(S, 'shelled', t, nil, t.shells) end }
K.knit = { name = 'Knit', craft = 'bone', cost = 1, breath = 1, reach = 3, on = 'friend', sub = 'Breath 1', fits = function(t) return not t.knit end, after = function(S, _u, t) t.knit = 3; note(S, 'knitting', t) end }
K.splint = { name = 'Splint', craft = 'bone', cost = 1, breath = 1, reach = 1, on = 'friend', sub = 'Breath 1', fits = function(t) return not t.splint end, unfit = 'Has one', after = function(S, u, t) ease(S, t); t.splint = number(S, u, 'splint'); note(S, 'splinted', t, nil, t.splint) end }
K.bear = { name = 'Wear the bear', craft = 'bone', deep = true, once = true, cost = 1, breath = 2, on = 'self', sub = 'Breath 2, 1 Salt', after = function(S, u) u.bear = S.round + 2; u.max = u.max + 10; u.hp = u.hp + 10; note(S, 'bear', u) end }
K.bond = { name = 'Same bone', craft = 'bone', deep = true, cost = 1, breath = 2, reach = 4, on = 'foe', ok = function(_S, u) if u.bond then return false, 'Done' end return true end, after = function(S, u, t) u.bond = t.id; note(S, 'bond', u, t) end }

------------------------------------------------------------------ what belongs to whom
F.TRADES = {
  lead = { name = 'Breakwater', blow = 'lead', two = { 'stand', 'ram' }, breaker = 'no', ways = { 'seawall', 'rammer' } },
  harpoon = { name = 'Harpooner', blow = 'throw', two = { 'haul', 'pin' }, breaker = 'line', ways = { 'lineman', 'widow' } },
  wreck = { name = 'Wrecker', blow = 'knife', two = { 'hide', 'lie' }, breaker = 'lights', ways = { 'lamper', 'cutpurse' } },
  lamp = { name = 'Lampwright', blow = 'lamp', two = { 'flare', 'leave' }, breaker = 'day', ways = { 'keeper', 'arson' }, school = 'lamp' },
  bell = { name = 'Bellringer', blow = 'bell', two = { 'toll', 'steady' }, breaker = 'peal', ways = { 'sexton', 'crier' }, school = 'bell' },
  tide = { name = 'Tidecaller', blow = 'douse', two = { 'flood', 'borrow' }, breaker = 'high', ways = { 'spring', 'neap' }, school = 'brine' },
  bone = { name = 'Bonesetter', blow = 'crack', two = { 'setit', 'ox' }, breaker = 'bones', ways = { 'surgeon', 'butcher' }, school = 'bone' },
  rain = { name = 'Rainmaker', blow = 'spark', two = { 'hail', 'squall' }, breaker = 'weather', ways = { 'rod', 'glass' }, school = 'lamp' },
  fist = { name = 'Stevedore', blow = 'fist', two = { 'heave', 'comeon' }, breaker = 'unload', ways = { 'knuckle', 'crane' } },
  pilot = { name = 'Pilot', blow = 'hook', two = { 'order', 'belay' }, breaker = 'hands', ways = { 'navigator', 'press' } },
}
F.WAYS = {
  seawall = { name = 'Seawall', two = { 'brace', 'gate' }, always = 'Stand covers friends up to 2 squares away.' },
  rammer = { name = 'Battering Ram', two = { 'charge', 'crush' }, always = 'Whoever you shove goes 1 square farther.' },
  lineman = { name = 'Lineman', two = { 'tie', 'sweep' }, always = 'Whoever you drag comes 1 square nearer.' },
  widow = { name = 'Widowmaker', two = { 'aim', 'barb' }, always = '2 more harm from 3 squares away or more.' },
  lamper = { name = 'Lamplighter', two = { 'grease', 'lure' }, always = 'You bring a flask of oil of your own to every fight.' },
  cutpurse = { name = 'Cutpurse', two = { 'lift', 'switch' }, always = 'A Knife from hiding finds something in their pockets.' },
  keeper = { name = 'Keeper', two = { 'ward', 'home' }, always = 'Night light costs you 1 Breath, and not 2.' },
  arson = { name = 'Arsonist', two = { 'brand', 'keg' }, always = 'Fire does 2 more harm to every foe.' },
  sexton = { name = 'Sexton', two = { 'knell', 'wake' }, always = 'The drowned roll 2 worse within 3 squares of you.' },
  crier = { name = 'Town Crier', two = { 'cry', 'callout' }, always = 'Whatever any of you says to a foe is 2 easier to believe.' },
  spring = { name = 'Spring Tide', two = { 'wave', 'hold' }, always = 'Your Flood covers 9 squares, and not 5.' },
  neap = { name = 'Neap', two = { 'ebb', 'dry' }, always = 'You walk through brine as if it were dry.' },
  surgeon = { name = 'Surgeon', two = { 'stitch', 'graft' }, always = 'Whatever you mend, you mend for 3 more.' },
  butcher = { name = 'Butcher', two = { 'joint', 'cleave' }, always = '2 more harm to any foe who is hurt already.' },
  navigator = { name = 'Navigator', two = { 'change', 'eye' }, always = 'All of you walk 1 square farther in the first round.' },
  rod = { name = 'Lightning Rod', two = { 'fork', 'kite' }, always = 'A Spark that jumps does 4 harm, and not 2.' },
  glass = { name = 'Weatherglass', two = { 'snap', 'fish' }, always = 'Your Squall reaches 3 squares, and not 2.' },
  knuckle = { name = 'Bare Knuckle', two = { 'haymaker', 'butt' }, always = 'Every Fist does 2 more harm.' },
  crane = { name = 'Crane', two = { 'swing', 'hoist' }, always = 'You can Heave anybody, however heavy, and 1 square farther.' },
  press = { name = 'Press Gang', two = { 'press', 'volley' }, always = 'The same friend can be given an Order twice in a turn.' },
}
F.SCHOOLS = {
  lamp = { name = 'Lamp', 'flare', 'leave', 'glare', 'show', 'candle', 'warm', 'truth', 'noon' },
  bell = { name = 'Bell', 'toll', 'steady', 'hush', 'hurry', 'fear', 'clear', 'passing', 'back' },
  brine = { name = 'Brine', 'flood', 'borrow', 'swim', 'fogbank', 'undertow', 'rust', 'wear', 'slack' },
  bone = { name = 'Bone', 'setit', 'ox', 'hare', 'shell', 'knit', 'splint', 'bear', 'bond' },
}
return F
