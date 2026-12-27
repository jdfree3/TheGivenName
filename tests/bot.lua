-- Players who never tire, for tests/fights.py. style: 'random', 'plain' (hits what is near), 'good', 'talker'
local F = ...
local dist, up = F.dist, F.up
local B = {}
-- B.aloud: names, if the app has any. Set by whoever loads this
local function rnd(S2, n) S2.x = (S2.x * 171 + 7) % 30269; return S2.x % n + 1 end
-- everything a hero could do now: { act = function, score }
local function options(S, u)
  local o = {}
  local function add(name, fn, ...) o[#o + 1] = { name = name, fn = fn, a = { ... } } end
  if u.acts < 1 or not up(u) then return o end
  for _, q in ipairs(F.reach(S, u)) do add('move', F.move, S, u, q) end
  local does = {}
  for _, d in ipairs(F.kind(u).does) do does[#does + 1] = d end
  for _, d in ipairs(F.kind(u).more or {}) do does[#does + 1] = d end
  does[#does + 1] = F.kind(u).breaker
  for _, d in ipairs(does) do
    local s = F.SKILL[d]
    if s.on == 'self' then if F.can(S, u, d) then add(d, F.act, S, u, d) end
    elseif s.on == 'square' then for i = 1, F.W * F.H do local q = { c = (i - 1) % F.W, r = (i - 1) // F.W }; if F.can(S, u, d, q) then add(d, F.act, S, u, d, q) end end
    else for _, t in ipairs(S.units) do if F.can(S, u, d, t) then add(d, F.act, S, u, d, t) end end end
  end
  for _, t in ipairs(S.units) do
    if not t.gone and F.can_push(S, u, t) then add('push', F.push, S, u, t) end
    if t.side == 2 and up(t) and F.can_speak(S, u, t) then for _, l in ipairs(F.lines(S, u, t)) do add('speak', F.speak, S, u, t, l) end end
    for _, i in ipairs({ 'bandage', 'pitch' }) do if t.side == 1 and F.can_use(S, u, i, t) then add(i, F.use, S, u, i, t) end end
  end
  for _, i in ipairs({ 'oil', 'salt' }) do for c = 0, 5 do for r = 0, 4 do local q = { c = c, r = r }; if F.can_use(S, u, i, q) then add(i, F.use, S, u, i, q) end end end end
  if F.kind(u).lamp then add('cover', F.cover, S, u) end
  if F.can_climb(S, u) then add('climb', F.climb, S, u) end
  if B.aloud then
    for _, q in ipairs(B.aloud.NAMES) do if not (S.called or {})[q[1]] then add('aloud', B.aloud.say, S, u, q[2]) end end
    for _, f in ipairs(F.foes(S)) do if F.kind(f).wrapped and (f.asked or 0) >= 3 then add('truth', B.aloud.say, S, u, F.kind(f).truth:match('^[^,]+')) end end
  end
  return o
end
B.options = options
-- how good things look: used to weigh a try on a copy of the fight
local function copy(v) if type(v) ~= 'table' then return v end local o = {}; for k, x in pairs(v) do o[k] = type(x) == 'table' and copy(x) or x end return o end
local function value(S, talker)
  if S.over == 'won' then return 1000 end
  if S.over == 'lost' then return -1000 end
  local v = 0
  for _, u in ipairs(S.units) do
    if u.side == 1 then
      if u.gone == 'out' then v = v + u.hp + 60 elseif u.gone == 'off' then v = v + u.hp - 18 elseif u.gone then v = v - 60 elseif u.under then v = v - 45 else
        v = v + u.hp + 8 + (u.swell or 0) * 0.8 + (u.breath or 0) * 0.7 + (u.light and 5 or 0) - (u.held and 9 or 0)
        if u.hp * 2 < u.max then v = v - 6 end
        v = v + (u.ward or 0) * .4 + (u.splint or 0) + (u.knit or 0) * 2.2 - (u.limp and 5 or 0) - (u.bleed or 0) * 3 + (u.hid and 1 or 0) + (u.aimed and 4 or 0) + (u.bond and 6 or 0) + math.min(2, u.acts) * 1.1
        if u.ox == S.round and u.acts > 0 then v = v + 2 * math.min(2, u.acts) end
        if F.ground(S, u.c, u.r) == 'fire' then v = v - 6 end
        if F.ground(S, u.c, u.r) == 'oil' then v = v - 1 end
        for _ in pairs(u.lost or {}) do v = v - 9 end
        if u.settled then v = v + 16 end
        if S.out then v = v - 4.5 * dist(u, S.out) - (F.ground(S, u.c, u.r) == 'brine' and 3 or 0) end
      end
    elseif u.side == 2 and up(u) then
      v = v - u.hp * 0.9 - 16
      if F.kind(u).wrapped then v = v - 45 + 9 * math.min(3, u.asked or 0) end
      if u.stun then v = v + 5 end
      if F.kind(u).books then v = v + math.min(u.owed or 0, 16) * .8 end
      if u.knows then v = v - 8 end
      if u.wait then v = v + u.wait * 3 end
      if u.paid then v = v + 14 end
      if u.doused then v = v + 12 end
      v = v + (u.weak or 0) * .7 + (u.cracked or 0) * .6 + (u.rust or 0) * .6 + (u.bleed or 0) * 2.4 + (u.alight or 0) * 1.7 + (u.wear and 11 or 0) + (u.limp and 2 or 0) + (u.trip and 1 or 0) + (u.tied and 2 or 0) + (u.marked and 1.5 or 0) + (u.fooled and 3 or 0)
    end
  end
  for i, n in pairs(S.bag) do v = v + n * 2 end
  if S.stills then v = v + S.stills * 25 end
  -- what is about to happen
  for _, f in ipairs(F.foes(S)) do
    local it = F.intent(S, f)
    if it.t and it.n and S.units[it.t].side == 1 then
      local t = F.stands_for(S, S.units[it.t])
      local p = it.what == 'squeeze' and 1 or math.min(0.95, math.max(0.05, (21 - (F.guard(S, t) - F.atk(S, f))) / 20))
      local n = F.kind(t).soak and it.n - 2 or it.n
      v = v - n * p * ((t.hp <= n) and 2.5 or 1) * ((S.shield == S.round) and 0 or 1)
    end
  end
  return v
end
-- a hit that asks something: whichever comes to more. thinks: false for somebody on a first evening, who does the one or the other
local function decide(S, thinks, S2)
  if not S.choose then return end
  local l = F.choices(S)
  local best, bv = l[1][1], nil
  if thinks then
    for _, c in ipairs(l) do
      local T = copy(S); T.mean = true
      F.choose(T, c[1])
      local v = value(T)
      if not bv or v > bv then best, bv = c[1], v end
    end
  else best = l[rnd(S2, #l)][1] end
  if B.chose and not S.mean then local k = S.choose.name .. '.' .. best; B.chose[k] = (B.chose[k] or 0) + 1 end
  F.choose(S, best)
end
-- somebody on a first evening: hits what is near with the first button, walks at the nearest foe, mends the badly hurt
local function novice(S, S2)
  for _, u in ipairs(F.heroes(S)) do
    for _ = 1, 2 do
      if S.over or not up(u) or u.acts < 1 then break end
      local d = F.kind(u).does[1]
      local done
      if S.out then                            -- they have been told to get to the stair
        if F.can_climb(S, u) then done = F.climb(S, u)
        elseif u.c == S.out.c and u.r == S.out.r then break
        else
          local q, bd
          for _, w in ipairs(F.reach(S, u)) do local x = dist(w, S.out) + w.harm; if not bd or x < bd then q, bd = w, x end end
          if q and bd < dist(u, S.out) then done = F.move(S, u, q) end
        end
      end
      for _, t in ipairs(S.units) do           -- and to ask what the thing is. They guess it after four answers
        if not done and t.side == 2 and up(t) and F.kind(t).wrapped then
          if (t.asked or 0) >= 4 then done = B.aloud.say(S, u, F.kind(t).truth:match('^[^,]+'))
          elseif (S.asks or 0) ~= S.round then for _, l in ipairs(F.lines(S, u, t)) do if l.n == 1 and not done then done = F.speak(S, u, t, l); S.asks = S.round end end end
        end
      end
      for _, t in ipairs(S.units) do           -- what they have been told to do: report what is so, and fetch back what was taken
        if not done and t.side == 2 and up(t) and t.want == u.id and not t.knows and F.kind(t).family == 'porters' then
          for _, l in ipairs(F.lines(S, u, t)) do
            if not done and not l.l.text:find('quiet') then
              local T = copy(S); F.speak(T, T.units[u.id], T.units[t.id], l)
              if T.units[t.id].gone then done = F.speak(S, u, t, l) end
            end
          end
        end
        if not done and t.has and t.of == u.id and u.lost and u.lost[d] then
          if F.can_push(S, u, t) then done = F.push(S, u, t)
          else local q, bd; for _, w in ipairs(F.reach(S, u)) do local x = dist(w, t) + w.harm; if not bd or x < bd then q, bd = w, x end end if q and bd < dist(u, t) then done = F.move(S, u, q) end end
        end
      end
      for _, t in ipairs(S.units) do
        if t.side == 1 and not t.gone and not done and t.hp * 5 < t.max * 2 then
          if F.kind(u).does[3] == 'steady' and F.can(S, u, 'steady', t) then done = F.act(S, u, 'steady', t); B.taps = B.taps + 2
          else for _, i in ipairs({ 'bandage', 'pitch' }) do if not done and F.can_use(S, u, i, t) then F.use(S, u, i, t); done = true; B.taps = B.taps + 3 end end end
        end
      end
      if not done and not F.spent(u) and u.swell == 6 then
        local b = F.kind(u).breaker
        for _, t in ipairs(F.foes(S)) do if not done and F.can(S, u, b, t) then done = F.act(S, u, b, t); B.taps = B.taps + 1 end end
      end
      if not done then
        local best
        for _, t in ipairs(F.foes(S)) do if F.can(S, u, d, t) and not F.kind(t).wrapped and (not best or t.hp < best.hp) then best = t end end
        if best then F.act(S, u, d, best); decide(S, false, S2); done = true; B.taps = B.taps + 1.5
        else
          local f = F.nearest(S, u, F.foes(S))
          local q, bd
          for _, w in ipairs(F.reach(S, u)) do local x = dist(w, f) + w.harm; if not bd or x < bd then q, bd = w, x end end
          if q and bd < dist(u, f) then F.move(S, u, q); B.taps = B.taps + 1; done = true
          elseif F.can(S, u, F.kind(u).does[2]) and rnd(S2, 2) == 1 then F.act(S, u, F.kind(u).does[2]); done = true end
        end
      end
      if not done then break end
    end
  end
end
-- somebody who thinks: one person after another, everything they could do now, weighed by the real odds and not by trying it a few
-- times. About six times as fast as 'good', and nearly as good. For tests/tourney.py
local function weigh(S, u, o)                  -- what doing this comes to, on average
  local s = F.SKILL[o.name]
  local a = { nil, nil }
  local function go(d)
    local T = copy(S)
    T.rnd, T.mean = { 7, 11, 13 }, true
    if d then T.force = { d } end
    a[1], a[2] = T, T.units[u.id]
    for i = 3, #o.a do local x = o.a[i]; a[i] = (type(x) == 'table' and x.id and T.units[x.id]) or x end
    o.fn(table.unpack(a, 1, #o.a))
    T.force = nil
    decide(T, true)
    return value(T), T
  end
  local need
  if s and s.attr and not s.breaker then need = F.need(S, u, o.a[4], s.attr, s) elseif o.name == 'speak' then need = o.a[4].need end
  if need and S.next then local v, T = go(nil); return v, T end      -- somebody has seen what it will be
  if not need or need <= 1 then local v, T = go(need and 10 or nil); return v, T end
  local miss, twenty, well = (need - 1) / 20, 1 / 20, s and s.harm and math.max(0, 19 - (need + 5) + 1) / 20 or 0
  local plain = 1 - miss - twenty - well
  local v = 0
  if miss > 0.05 then v = v + (miss - 0.05) * go(math.min(need - 1, 19) > 1 and need - 1 or 2) end
  v = v + 0.05 * go(1) + twenty * go(20)
  if plain > 0 then v = v + plain * go(need) end
  if well > 0 then v = v + well * go(math.min(19, need + 5)) end
  return v
end
local function able(S, S2)
  local l = F.heroes(S)
  for i = #l, 2, -1 do local j = rnd(S2, i); l[i], l[j] = l[j], l[i] end      -- in no particular order
  local again = true
  for _ = 1, 3 do
    if not again or S.over then return end
    again = false
    for _i, u in ipairs(l) do
      local tries = 0
      while not S.over and up(u) and u.acts > 0 and tries < 6 do
        tries = tries + 1
        local base, best = value(S), nil
        local bv = base + 0.3
        local first = F.SKILL[F.kind(u).does[1]]
        local g = F.nearest(S, u, F.foes(S))
        for _j, o in ipairs(options(S, u)) do
          if not (o.name == 'cover') then
            local v, T = weigh(S, u, o)
            if o.name == 'move' and T then
              local w = T.units[u.id]
              if up(w) then
                local f = F.nearest(T, w, F.foes(T))
                if f and w.acts > 0 and F.can(T, w, F.kind(w).does[1], f) and not F.can(S, u, F.kind(u).does[1], S.units[f.id]) then v = v + (first.harm or 4) * F.odds(T, w, f, first.attr, first) / 20 * 0.9 end
                if g and dist(u, g) > first.reach then v = v + (dist(u, g) - dist(w, T.units[g.id])) * 0.9 end
              end
            end
            v = v + 1.1 * (F.SKILL[o.name] and F.SKILL[o.name].cost or 1) + rnd(S2, 100) / 400
            if v > bv then best, bv = o, v end
          end
        end
        if not best then break end
        again = true
        B.taps = B.taps + (best.name == 'move' and 1 or best.name == 'speak' and 3 or (F.ITEM[best.name] and 3) or 1.5)
        B.used[best.name] = (B.used[best.name] or 0) + 1
        if B.who then local k = u.kind .. '.' .. best.name; B.who[k] = (B.who[k] or 0) + 1 end
        best.fn(table.unpack(best.a)); decide(S, true)
      end
    end
  end
end
local function play_turn(S, style, S2)
  if style == 'able' then return able(S, S2) end
  if style == 'novice' then return novice(S, S2) end
  local guard = 0
  while not S.over and guard < 40 do
    guard = guard + 1
    local all = {}
    for _, u in ipairs(F.heroes(S)) do for _, o in ipairs(options(S, u)) do o.u = u.id; all[#all + 1] = o end end
    if #all == 0 then return end
    local best
    if style == 'random' then
      best = all[rnd(S2, #all)]
      if rnd(S2, 9) == 1 then return end
    else
      local base = value(S)
      local bv = base + 0.3
      for _, o in ipairs(all) do
        local allowed = true
        if style == 'plain' then allowed = o.name == 'move' or o.name == F.kind(S.units[o.u]).does[1] or o.name == 'bandage' or o.name == 'steady'
        elseif style == 'talker' then allowed = o.name == 'move' or o.name == 'speak' or o.name == 'stand' or o.name == 'steady' or o.name == 'bandage' or o.name == 'pitch' or o.name == 'cover' or o.name == 'haul' or o.name == 'push' end
        if allowed then
          -- try it a few times on copies
          local v, n = 0, (F.SKILL[o.name] and F.SKILL[o.name].attr or o.name == 'speak') and 4 or 1
          for k = 1, n do
            local T = copy(S)
            T.rnd = { rnd(S2, 30000), rnd(S2, 30000), rnd(S2, 30000) } -- the bot must not see the dice
            local a = { T, T.units[o.u] }
            for i = 3, #o.a do local x = o.a[i]; a[i] = (type(x) == 'table' and x.id and T.units[x.id]) or x end
            o.fn(table.unpack(a, 1, #o.a)); decide(T, true)
            v = v + value(T) / n
          end
          if o.name == 'move' then
            -- a walk is worth what it lets the hero do next
            local T = copy(S); local u = T.units[o.u]; F.move(T, u, o.a[3])
            local f = F.nearest(T, u, F.foes(T))
            local s = F.SKILL[F.kind(u).does[1]]
            if f and u.acts > 0 and style ~= 'talker' and F.can(T, u, F.kind(u).does[1], f) and not F.can(S, S.units[o.u], F.kind(u).does[1], S.units[f.id]) then v = v + s.harm * F.odds(T, u, f, s.attr, s) / 20 * 0.9 end
            if f and style == 'talker' and dist(u, f) <= 3 then v = v + 1.2 end
            local g = F.nearest(S, S.units[o.u], F.foes(S))
            if g and dist(S.units[o.u], g) > s.reach then v = v + (dist(S.units[o.u], g) - dist(u, T.units[g.id])) * 0.9 end
          end
          v = v + 1.1 * (F.SKILL[o.name] and F.SKILL[o.name].cost or 1)      -- an action spent is not a loss. One that is given to somebody is a gain
          v = v + rnd(S2, 100) / 400
          if v > bv then best, bv = o, v end
        end
      end
      if not best then return end
    end
    B.taps = B.taps + (best.name == 'move' and 1 or best.name == 'speak' and 3 or (F.ITEM[best.name] and 3) or 1.5)
    B.used[best.name] = (B.used[best.name] or 0) + 1
    best.fn(table.unpack(best.a)); decide(S, true)
  end
end
function B.play(def, depth, seed, style, party, dress)
  if dress then dress() end
  local S = F.new(def, depth, seed, party)
  local S2 = { x = seed % 30000 + 3 }
  if B.tally then S.tally = {} end
  B.taps, B.used, B.events = 0, {}, 0
  while not S.over and S.round < 25 do
    play_turn(S, style, S2)
    if not S.over then local ev = F.their_turn(S); B.events = math.max(B.events, #ev); B.taps = B.taps + 2 end
  end
  local dead, left = 0, 0
  for _, e in ipairs(S.ended or {}) do if S.units[e[1]].side == 2 then if e[2] == 'dead' then dead = dead + 1 else left = left + 1 end end end
  return S.over or 'long', S.round, B.taps, dead, left, S.fell or 0, S
end
return B
