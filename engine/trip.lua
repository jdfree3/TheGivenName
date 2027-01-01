-- A day's walking: where you are, what o'clock it is, the water, and what everybody carries and how they are.
-- Rules only, no drawing. What places there are, and what is sold in them, comes from the app in T.D.
-- An app may give D.first (who is there at the start; others join), D.make(S) (builds the people from the save),
-- D.cycle (days come round), and functions for D.road, D.camp and D.night.
local F, B = require('gear'), require('book')
local T = { S = nil, D = nil }
local floor, max, min = math.floor, math.max, math.min
B.extra.trip = { pack = F.pack, unpack = F.unpack }

------------------------------------------------------------------ beginning
local function people(S)                       -- who is with you, and what they are made of
  if S.with then T.D.party = S.with end
  if T.D.make then T.D.make(S); F.rebase() end
end
-- what has been said of somebody since they joined: another trade, other points, the way it turned, one working more. See turn.lua
function T.made(n) local S = T.S; S.made = S.made or {}; S.made[n] = S.made[n] or {}; return S.made[n] end
local function pend(k, n, old)                 -- to be asked when the page is turned
  local S = T.S
  if not T.D.grows then return end
  S.pend = S.pend or {}
  for _i, q in ipairs(S.pend) do if q.k == k and q.n == n then return end end
  S.pend[#S.pend + 1] = { k = k, n = n, old = old }
end
local function owed(n, old)                    -- whatever they have not been asked yet
  local lv, m = T.S.level or 1, T.made(n)
  if n ~= 'you' and not m.asked and not (T.D.grows and T.D.grows.wait and T.D.grows.wait(n)) then pend('joins', n, old) end
  if lv >= 3 and not m.way then pend('way', n) end
  if lv >= 4 and not m.work then pend('work', n) end
end
local function arrive(S, n)
  S.kit[n] = {}
  for k, v in pairs(T.D.kit[n] or {}) do S.kit[n][k] = v end
  S.hp[n] = F.KIND[n].life
  S.breath[n] = F.KIND[n].breath
end
-- keep: go on with the telling that is open. me: what the player is, for D.make
function T.begin(depth, keep, me)
  local D = T.D
  local S = { v = 1, depth = depth, water = D.water[depth] or D.water[3], hour = D.hour, day = 1, pennies = 1, at = D.at, seen = {}, walks = 0, sat = 1,
    next = {}, hp = {}, wound = {}, breath = {}, kit = {}, bag = {}, own = {}, log = {}, learned = {}, heard = {}, free = '', secs = 0 }
  S.me = me
  if D.first then S.with, S.level = {}, 1; for i, n in ipairs(D.first) do S.with[i] = n end end
  people(S)
  for _i, n in ipairs(D.party) do arrive(S, n) end
  for k, v in pairs(D.bag) do S.bag[k] = v end
  for i, k in ipairs(D.own or {}) do S.own[i] = k end
  if not keep then B.S = B.fresh() end
  B.S.trip = S
  T.S = S
  T.dress()
  if D.grows then for _i, n in ipairs(D.party) do owed(n) end end
end
-- after a save was read. False if it is not one of ours
function T.wake()
  local S = B.S and B.S.trip
  if not S or S.v ~= 1 or not S.hp or not T.D.places[S.at or ''] then T.S = nil; return false end
  T.S = S
  people(S)
  T.dress()
  if T.D.grows then for _i, n in ipairs(T.D.party) do owed(n, true) end end
  return true
end
function T.with(n) for _i, m in ipairs(T.D.party) do if m == n then return true end end return false end
function T.join(n)
  local S = T.S
  if T.with(n) then                            -- there from the start, and only now says so
    if T.D.grows and not T.made(n).asked then pend('joins', n) end
    return
  end
  S.with[#S.with + 1] = n
  people(S)
  if not S.kit[n] then arrive(S, n) end        -- somebody who comes back has what they went with
  T.dress()
  if T.D.grows then owed(n) end
end
function T.part(n)
  local S = T.S
  for i, m in ipairs(S.with) do
    if m == n then
      table.remove(S.with, i)
      for s, id in pairs(S.kit[n] or {}) do if (T.D.kit[n] or {})[s] ~= id then S.own[#S.own + 1] = id end end      -- what they were lent stays with you
      S.kit[n] = nil
      if S.apart then S.apart[n] = nil end
      people(S); T.dress()
      return
    end
  end
end
function T.rise(by)                            -- a level for everybody, and the life that goes with it
  local S, was = T.S, {}
  for _i, n in ipairs(T.D.party) do was[n] = F.KIND[n].life end
  S.level = (S.level or 1) + by
  people(S)
  for _i, n in ipairs(T.D.party) do S.hp[n] = min(T.max(n), S.hp[n] + F.KIND[n].life - was[n]) end
  T.dress()
  if T.D.grows then for _i, n in ipairs(T.D.party) do owed(n) end end
end
local function anew(n, fn)                     -- they are put together again, and are no worse for it
  local S = T.S
  local was = F.KIND[n].life
  fn()
  people(S)
  S.hp[n] = max(1, min(T.max(n), S.hp[n] + F.KIND[n].life - was))
  S.breath[n] = F.KIND[n].breath
  T.dress()
end
-- another trade. They get what goes with it, and what they had in their hand goes in the bag
function T.remake(n, trade, a)
  local S, D = T.S, T.D
  local m, was = T.made(n), T.made(n).trade or D.grows.base[n].trade
  anew(n, function() m.trade, m.a = trade, a end)
  if trade == was then return end
  m.way, m.work = nil, nil
  local arm = D.grows.TRADE[trade].arm
  if T.owns(arm) then arm = arm .. '_of_' .. n end      -- one each: see D.goods
  if S.kit[n].arm then S.own[#S.own + 1] = S.kit[n].arm end
  S.kit[n].arm = arm
  T.dress()
end
function T.grow(n, what, id) anew(n, function() T.made(n)[what] = id end) end

------------------------------------------------------------------ people
function T.max(n) return F.KIND[n].life - (T.S.wound[n] and 6 or 0) end
function T.name(n) return F.KIND[n].title end
function T.does(n, yours, theirs) return T.name(n) .. ' ' .. (n == 'you' and yours or theirs) end   -- 'You have', 'Tam has': never a verb straight after a name
function T.good(id) return T.D.goods[id] end
local SLOTS = { 'arm', 'worn', 'cord' }
T.SLOTS = SLOTS
local function has_on(kit) local o = {}; for _i, s in ipairs(SLOTS) do if kit[s] then o[#o + 1] = T.D.goods[kit[s]] end end return o end
function T.dress()                             -- the fight reads what they have on from their kinds
  for _i, n in ipairs(T.D.party) do F.outfit(n, has_on(T.S.kit[n]), T.D.bare and {} or has_on(T.D.kit[n])) end
end
function T.undress() for _i, n in ipairs(T.D.party) do F.outfit(n) end end
local function anyone(fn) for _i, n in ipairs(T.D.party) do if fn(n) then return true end end return false end
function T.poorly() return anyone(function(n) return T.S.hp[n] * 2 < T.max(n) end) end
function T.wounded() return anyone(function(n) return T.S.wound[n] end) end
function T.heal(n, by) local S = T.S; S.hp[n] = max(1, min(T.max(n), S.hp[n] + by)) end
function T.heal_all(by) for _i, n in ipairs(T.D.party) do T.heal(n, by) end end
-- a bandage, or nails and pitch for those who are oak. It closes a wound as well
function T.mends(n) return F.KIND[n].oak and 'pitch' or 'bandage' end
function T.mend(n)
  local S, k = T.S, T.mends(n)
  if (S.bag[k] or 0) < 1 or (S.hp[n] >= T.max(n) and not S.wound[n]) then return false end
  S.bag[k] = S.bag[k] - 1
  S.wound[n] = nil
  T.heal(n, F.KIND[n].oak and 12 or 9)
  return true
end

------------------------------------------------------------------ things
function T.where_is(id)                        -- 'own', or who has it on and where
  for i, k in ipairs(T.S.own) do if k == id then return 'own', i end end
  for _i, n in ipairs(T.D.party) do for _k, s in ipairs(SLOTS) do if T.S.kit[n][s] == id then return n, s end end end
end
function T.owns(id) return T.where_is(id) ~= nil end
function T.give(id) if not T.owns(id) then T.S.own[#T.S.own + 1] = id end end
function T.lose(id)
  local w, i = T.where_is(id)
  if w == 'own' then table.remove(T.S.own, i) elseif w then T.S.kit[w][i] = nil; T.dress() end
end
-- n puts on id. What they had goes in the bag, or to whoever had this
function T.wear(n, slot, id)
  local S = T.S
  local old = S.kit[n][slot]
  if old == id then return end
  local w, i = T.where_is(id)
  if w == 'own' then table.remove(S.own, i) elseif w then S.kit[w][i] = nil end
  S.kit[n][slot] = id
  if old then if w and w ~= 'own' then S.kit[w][i] = old else S.own[#S.own + 1] = old end end
  T.dress()
end
-- everything that would go there, from the bag and from the others
function T.fits(slot, n)
  local o = {}
  for _i, id in ipairs(T.S.own) do if T.D.goods[id].slot == slot then o[#o + 1] = { id = id } end end
  for _i, m in ipairs(T.D.party) do local id = T.S.kit[m][slot]; if m ~= n and id then o[#o + 1] = { id = id, with = m } end end
  return o
end
function T.worth(id) return max(1, T.D.goods[id].price // 2) end

------------------------------------------------------------------ time and tide
local WORD = { 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve' }
-- the hour that the page being read is about, and its day. D.way may say that it is not the hour the day has got to
function T.now()
  local h, d
  if T.D.way and B.S and B.S.at then h, d = T.D.way(T.S, B.S.at) end
  return h or T.S.hour, T.S.day + (d or 0)
end
function T.dark() local h = T.now() return h >= T.D.dusk or h < 5 end
function T.clock(h)
  h = (h or (T.now())) % 24
  if h == 12 then return 'noon' elseif h == 0 then return 'midnight' end
  return WORD[(h - 1) % 12 + 1] .. (h < 12 and ' in the morning' or h < 18 and ' in the afternoon' or h < 21 and ' in the evening' or ' at night')
end
function T.cap(s) return s:sub(1, 1):upper() .. s:sub(2) end
T.WORD = WORD
function T.number(n) return WORD[n] or (n == 0 and 'no') or tostring(n) end
function T.tide() return T.D.tide[math.min(3, T.S.depth)] or nil end  -- the hour the water comes in, or nil
function T.flooded(h)
  local t = T.tide()
  return T.S.day == 1 and t ~= nil and t ~= false and (h or T.S.hour) >= t
end
function T.under(id, h) return T.D.places[id].low and T.flooded(h) or false end
function T.late() return not T.D.cycle and T.S.day > 1 or T.S.hour >= T.D.dusk or T.S.hour < 5 end
-- how many drink. An app may know of somebody who does not
function T.face(n) return T.D.faces[T.D.mask and T.D.mask(n) or n] end      -- the picture of somebody's mask, as it is by now
function T.heads() return T.D.heads and T.D.heads(T.S) or #T.D.party end
function T.leg(a, b)                           -- hours, and drams for everybody
  local h = T.D.legs[a .. ' ' .. b] or T.D.legs[b .. ' ' .. a] or 1
  return h, T.S.depth == 1 and h * 2 or h * T.heads()
end
function T.can_walk(to)
  local S = T.S
  if to == S.at then return false, 'You are here' end
  local h = T.leg(S.at, to)
  if T.under(to) then return false, 'Under water' end
  if h > 12 then return false, 'Too far in a day' end
  if T.under(to, S.hour + h) then return false, 'Under by then' end
  if (S.day == 1 or T.D.cycle) and S.hour + h > T.D.dark then return false, 'Too dark to walk' end
  if not T.D.cycle and S.day > 1 and not T.D.places[to].morning then return false, 'No time now' end
  return true
end
function T.walk(to)
  local S, D = T.S, T.D
  if not T.can_walk(to) then return false end
  local h, w = T.leg(S.at, to)
  local dry = S.water < w
  S.next, S.short = {}, dry and w or nil
  if not dry then S.water = S.water - w end      -- a mile short: it is paid for on the page that says so, in T.parch
  S.left, S.hour = S.hour, S.hour + h
  B.mark_trail()
  S.walks = S.walks + 1
  local from = S.at
  S.at = to
  local e = D.road
  local more                                   -- there may be two things on one road, one after the other
  if type(e) == 'function' then e, more = e(S, from, to) elseif S.day == 1 then e = e[S.walks] else e = nil end
  S.next[1] = e or more
  if e and more then S.next[2] = more end
  if dry then                          -- a mile short: whatever is met on the way comes before it, and what saves you after
    S.next[#S.next + 1] = 'dry'
  end
  T.onward()
  return true
end
-- how many hours of a walk would be without water, and the life that each would lose by it. D.parched: life for each hour without
function T.dearth(h, w)
  local S, D = T.S, T.D
  local lack = w - S.water
  if lack <= 0 then return 0, 0 end
  return min(h, -(-lack * h // w)), D.parched and D.parched * -(-lack // T.heads()) or lack
end
-- the drowned are not thirsty, and T.D.dry_ones names anybody else who never is. An app that has D.parched says so on its pages
function T.thirsts(n) return not (T.D.parched and (F.KIND[n].drowned or T.D.never_drinks and T.D.never_drinks[n])) end
function T.but()                               -- 'each of you', or 'each of you but Jory'
  local o = {}
  for _i, n in ipairs(T.D.party) do if not T.thirsts(n) then o[#o + 1] = n == 'you' and 'you' or T.name(n) end end
  if #o == 0 then return 'each of you' end
  return (o[1] == 'you' and 'everybody but ' or 'each of you but ') .. (#o == 1 and o[1] or table.concat(o, ', ', 1, #o - 1) .. ' and ' .. o[#o])
end
-- the water runs out: it is never the end, but it is never pleasant. Returns the page that says it, or nil if there was some on the way
function T.parch()
  local S, D = T.S, T.D
  local w = S.short or 0
  S.short = nil
  if S.water >= w then S.water = S.water - w return nil end
  local _h, life = T.dearth(1, w)
  S.thirst, S.empty, S.toll = life, S.water == 0 and 1 or 0, {}
  for _i, n in ipairs(D.party) do if T.thirsts(n) then S.toll[#S.toll + 1] = { n, S.hp[n] }; T.heal(n, -life) end end
  for _i, r in ipairs(S.toll) do r[3], r[4] = S.hp[r[1]], T.max(r[1]) end
  S.water = 0
  local a, b = T.page(D.dry)
  if b then table.insert(S.next, 1, b) end
  return a
end
-- under the words in a box: who has lost what. For the layout of a page
B.hook.toll = function(title)
  if title ~= 'Thirst' or not T.S or not T.S.toll then return nil end
  local o = {}
  for i, r in ipairs(T.S.toll) do o[i] = { T.name(r[1]), r[2], r[3], r[4] } end
  return o
end
-- the next page that is due, or the place itself
function T.onward()
  local S, D = T.S, T.D
  local to = table.remove(S.next, 1)
  if to == 'dry' then
    to = T.parch()
    if not to then return T.onward() end
  end
  if not to then
    local p = D.places[S.at]
    if T.under(S.at) then to = D.flood
    elseif S.day > 1 and not D.cycle then to = p.morning or T.page(p.hub)
    elseif not S.seen[S.at] then S.seen[S.at] = true; to = T.page(p.first)
    else to = T.page(p.hub) end
  end
  B.go(to)
end
function T.sleep_cost() return T.heads() end
function T.can_sleep() return (T.S.day == 1 or T.D.cycle or false) and T.S.hour >= T.D.dusk - 1 end
-- a page of the app's that may depend on where you are and what has happened
function T.page(p) if type(p) == 'function' then return p(T.S) end return p end
function T.sleep()
  local S = T.S
  local enough = S.water >= T.heads()
  S.water = max(0, S.water - T.heads())
  for _i, n in ipairs(T.D.party) do
    S.breath[n] = F.KIND[n].breath
    if enough and S.depth < 3 then S.wound[n] = nil end
    T.heal(n, enough and 12 or 4)
  end
  B.mark_trail()
  S.day, S.hour, S.free, S.dry = S.day + 1, 5, '', not enough or nil
  B.box(not enough and 'A thirsty night', 'There was not a dram each to drink. You each got four life back, and not twelve.' .. (T.wounded() and S.depth < 3 and ' No wound has closed.' or ''))
end

------------------------------------------------------------------ what the pages may ask and change
function T.note(id)
  for _i, l in ipairs(T.S.log) do if l.id == id then return end end
  T.S.log[#T.S.log + 1] = { id = id, day = select(2, T.now()), hour = (T.now()) }
end
function T.learn(id) if T.S and not T.S.learned[id] then T.S.learned[id] = true; return true end return false end
local WORDS_OF, feel                           -- {by} and the rest: see T.can
local PLAIN = { water = true, hour = true, pennies = true, day = true, depth = true, walks = true, level = true, dried = true, thirst = true, empty = true }
B.hook.get = function(k)
  local S = T.S
  if not S then return nil end
  if k:sub(1, 5) == 'note_' then for _i, l in ipairs(S.log) do if l.id == k:sub(6) then return 1 end end return 0 end      -- written in the journal already
  if PLAIN[k] then return S[k] end
  if k == 'poorly' then return T.poorly() and 1 or 0 elseif k == 'wounded' then return T.wounded() and 1 or 0
  elseif k == 'flooded' then return T.flooded() and 1 or 0 elseif k == 'late' then return T.late() and 1 or 0
  elseif k == 'dry' then return S.dry and 1 or 0 end
  local a, b = k:match('^(%a+)_([%w_]+)$')
  if a == 'bag' then return S.bag[b] or 0
  elseif a == 'own' then return T.owns(b) and 1 or 0
  elseif a == 'heard' then return S.heard[b] and 1 or 0
  elseif a == 'at' then return S.at == b and 1 or 0
  elseif a == 'with' then return T.with(b) and 1 or 0
  elseif a == 'apart' then return T.apart(b) and 1 or 0
  elseif a == 'can' then return T.can(b, '') and 1 or 0
  elseif a == 'cross' then return T.regard(b) <= -T.TRUST and 1 or 0
  elseif a == 'trusts' then return T.regard(b) >= T.TRUST and 1 or 0
  elseif a == 'been' then return S.seen[b] and 1 or 0
  elseif a == 'way' then return (S.made and S.made.you or {}).way == b and 1 or 0 end
  return T.D.knows and T.D.knows(k) or nil
end
B.hook.set = function(k, v, more)
  local S = T.S
  if not S then return false end
  if k == 'level' then T.rise(v) return true end
  if k == 'till' then S.hour = max(S.hour, v) return true end      -- it takes until then, unless it is later already
  if PLAIN[k] then
    S[k] = max(0, more and S[k] + v or v)
    if k == 'pennies' then S.pennies = min(3, S.pennies) end
    return true
  end
  if k == 'life' then T.heal_all(v) return true elseif k == 'sleep' then T.sleep() return true end
  local a, b = k:match('^(%a+)_([%w_]+)$')
  if a == 're' then return feel(b, v, more)
  elseif a == 'apart' then S.apart = S.apart or {}; S.apart[b] = v > 0 or nil
  elseif a == 'life' then T.heal(b, v)
  elseif a == 'wound' then S.wound[b] = v > 0 or nil; T.heal(b, 0)
  elseif a == 'bag' then S.bag[b] = max(0, (more and (S.bag[b] or 0) or 0) + v)
  elseif a == 'own' then if v > 0 then T.give(b) else T.lose(b) end
  elseif a == 'heard' then S.heard[b] = true
  elseif a == 'at' then S.at = b
  elseif a == 'note' then T.note(b)
  elseif a == 'join' then T.join(b)
  elseif a == 'part' then T.part(b)
  elseif a == 'learn' then T.learn(b)
  elseif a == 'next' then S.next[#S.next + 1] = b
  else return false end
  return true
end
-- who can do a thing that not everybody can. key: a trade, a people (yours alone), somebody by name, a thing you have, or a flag with a label
-- of its own. Returns what stands in front of the answer, and who does it
function T.can(key, label)
  local S, G = T.S, T.D.grows
  if not S then return nil end
  if G and G.TRADE and G.TRADE[key] then
    if S.me and S.me.trade == key then return G.TRADE[key].trade, 'you' end
    for _i, n in ipairs(T.D.party) do if n ~= 'you' and F.KIND[n].of == key and not T.apart(n) then return T.name(n) .. ', ' .. G.TRADE[key].trade:lower(), n end end
    return nil
  end
  if G and G.PEOPLE and G.PEOPLE[key] then if S.me and S.me.people == key then return G.PEOPLE[key].name, 'you' end return nil end
  if F.KIND[key] and F.KIND[key].side == 1 then if T.with(key) and not T.apart(key) then return label ~= '' and label or T.name(key), key end return nil end
  if T.D.goods[key] then if T.owns(key) or (S.bag[key] or 0) > 0 then return label ~= '' and label or T.cap((T.D.goods[key].low or T.D.goods[key].name):gsub('^the ', ''):gsub('^an? ', '')), 'you' end return nil end
  if B.value(key) ~= 0 then return label, 'you' end
  return nil
end
B.hook.can = function(key, label) return T.can(key, label) end
B.hook.does = function(key) local _l, n = T.can(key, ''); if n then T.S.by = n end end
B.hook.doer = function() return T.S and T.S.by or 'you' end
-- {By} takes, {bys} hand, and so on, for whoever did it
local HE = { she = { 'she', 'her', 'her' }, he = { 'he', 'him', 'his' }, it = { 'it', 'it', 'its' } }
local function he(n, i) if n == 'you' then return ({ 'you', 'you', 'your' })[i] end return HE[T.D.they and T.D.they[n] or 'he'][i] end
WORDS_OF = {
  by = function(n) return n == 'you' and 'you' or T.name(n) end, By = function(n) return T.name(n) end,
  bys = function(n) return n == 'you' and 'your' or T.name(n) .. '’s' end, Bys = function(n) return n == 'you' and 'Your' or T.name(n) .. '’s' end,
  he = function(n) return he(n, 1) end, him = function(n) return he(n, 2) end, his = function(n) return he(n, 3) end,
  himself = function(n) return n == 'you' and 'yourself' or T.D.they and T.D.they[n] == 'she' and 'herself' or T.D.they and T.D.they[n] == 'it' and 'itself' or 'himself' end,
  He = function(n) return T.cap(he(n, 1)) end, His = function(n) return T.cap(he(n, 3)) end,
}
------------------------------------------------------------------ what they think of you: re_ and a name, from minus 5 to 5. Never shown as a number
T.TRUST = 3
function T.regard(n) return B.S.flags['re_' .. n] or 0 end
function T.friend() local o, best = nil, T.TRUST - 1; for _i, n in ipairs(T.D.party) do if n ~= 'you' and not T.apart(n) and T.regard(n) > best then o, best = n, T.regard(n) end end return o end
function T.foe() local o, worst = nil, 1 - T.TRUST; for _i, n in ipairs(T.D.party) do if n ~= 'you' and T.regard(n) < worst then o, worst = n, T.regard(n) end end return o end
-- a change of it is kept until the page that it leads to is open, and said at the foot of that page
function feel(n, v, more)
  local f, k = B.S.flags, 're_' .. n
  local was = f[k] or 0
  f[k] = max(-5, min(5, more and was + v or v))
  if f[k] ~= was then local S = T.S; S.feel = S.feel or {}; S.feel[n] = (S.feel[n] or 0) + f[k] - was end
  return true
end
B.hook.feel = function(at)
  local S = T.S
  if not S then return false end
  local any = S.feel and next(S.feel)
  S.felt, S.feel = any and { at = at, who = S.feel } or nil, nil
  return any and true or false
end
B.hook.felt = function(at)
  local S, o, ks = T.S, {}, {}
  if not S or not S.felt or S.felt.at ~= at then return o end
  for n in pairs(S.felt.who) do ks[#ks + 1] = n end
  table.sort(ks)
  for _i, n in ipairs(ks) do
    local v = S.felt.who[n]
    if v ~= 0 then o[#o + 1] = { 'felt', (T.D.known and T.D.known[n] or T.name(n)) .. (math.abs(v) > 1 and ' thinks much ' or ' thinks ') .. (v > 0 and 'better' or 'worse') .. ' of you.', v > 0 } end
  end
  return o
end
-- the same in words, for the page about somebody
function T.thinks(n)
  local v = T.regard(n)
  local o = v > 4 and 'would go anywhere with you, and says so.' or v >= T.TRUST and 'trusts you.' or v > 0 and 'is beginning to like you.' or v == 0 and 'has not made up {his} mind about you.' or v > -T.TRUST and 'has doubts about you.' or 'does not trust you.'
  if v >= T.TRUST then o = o .. ' {He} will get in the way of a blow for you, once a fight, and helps you with whatever is hard.'
  elseif v <= -T.TRUST then o = o .. (T.apart(n) and ' {He} will not fight beside you. You could talk to {him} at the camp.' or ' Things are harder to do with {him} watching.') end
  return T.name(n) .. ' ' .. o:gsub('{(%a+)}', function(k) return WORDS_OF[k](n) end)
end
B.hook.time = function(at, t)
  local S = T.S
  if S then S.spent = S.spent or {}; local k = at:sub(1, 2); S.spent[k] = (S.spent[k] or 0) + t end
end
B.hook.word = function(k)
  if not T.S then return nil end
  local q = WORDS_OF[k]
  if q then return q(T.S.by or 'you') end
  if k == 'said' then return T.S.said or '' elseif k == 'Said' then return T.cap(T.S.said or '') end
  local own = B.hook.words and B.hook.words(k)      -- an app may have more to fill in
  if own then return own end
  if k == 'but' then return T.but() end
  if k == 'thirst' then return T.number(T.S.thirst or 2) end
  if k == 'water' then return T.number(T.S.water) elseif k == 'clock' then return T.clock() elseif k == 'left' and T.D.left then return T.D.left(T.S) end
end

------------------------------------------------------------------ what is added to a die
local HARD = { { 9, 'easy' }, { 13, 'fair' }, { 17, 'hard' }, { 99, 'cruel' } }
function T.sum(c)
  local n = F.KIND.you[c.attr] or 0
  local parts = { { T.cap(c.attr), n } }
  local function add(what, by) if by ~= 0 then parts[#parts + 1] = { what, by }; n = n + by end end
  if c.knack ~= '' and c.knack ~= 'none' then add(T.cap(c.knack), T.D.knacks[c.knack] or 0) end
  for w in (c.help or ''):gmatch('[^%.]+') do
    if T.D.goods[w] then add(T.D.goods[w].name, T.owns(w) and 1 or 0)
    elseif F.KIND[w] then add(T.name(w), T.with(w) and 1 or 0)
    else add(T.D.helps[w] or 'Something said earlier', B.value(w) ~= 0 and 1 or 0) end
  end
  if T.S.wound.you then add('A wound', -1) end
  local good, bad = T.friend(), T.foe()
  if good and not (c.help or ''):find(good) then add(T.name(good) .. ' trusts you', 1) end
  if bad then add(T.name(bad) .. ' does not', -1) end
  return n, parts
end
function T.odds(c) local n = T.sum(c); return 21 - max(2, min(20, c.need - n)) end
function T.how_hard(need) for _i, h in ipairs(HARD) do if need < h[1] then return h[2] end end end
B.hook.odds = function(c) return '(' .. T.cap(c.attr) .. ', ' .. T.how_hard(c.need) .. '. ' .. T.odds(c) .. ' in 20)' end

------------------------------------------------------------------ words that are typed: asking, and saying a name
local Al = require('aloud')
T.plain, T.hears = Al.plain, Al.hears

------------------------------------------------------------------ fights on the way
-- four at the most. When more than that are walking, S.four says which three come, whoever got up last at the end
T.FOUR = 4
function T.apart(n) return T.S.apart and T.S.apart[n] or false end      -- with you still, and not beside you: they have had enough (see T.feels)
function T.comers()
  local S, party = T.S, T.D.party
  if #party <= T.FOUR then
    if not S.apart or not next(S.apart) then return party end
    local o = {}
    for _i, n in ipairs(party) do if not T.apart(n) then o[#o + 1] = n end end
    return o
  end
  local o, has = {}, {}
  local function add(n) if #o < T.FOUR - 1 and n ~= 'you' and not has[n] and T.with(n) and not T.apart(n) then o[#o + 1] = n; has[n] = true end end
  for _i, n in ipairs(S.four or {}) do add(n) end
  for _i, n in ipairs(party) do add(n) end
  S.four = o
  return { 'you', table.unpack(o) }
end
function T.comes(n) for _i, m in ipairs(T.comers()) do if m == n then return true end end return false end
function T.choose(n)                           -- somebody gets up, and whoever has been standing longest sits down. Returns who
  if T.comes(n) or T.apart(n) then return nil end
  local four = T.S.four
  local off = #four >= T.FOUR - 1 and table.remove(four, 1) or nil      -- there may be a place free, when somebody will not come
  four[#four + 1] = n
  return off
end
-- the fight as it will be: whoever comes and has no place of their own takes that of somebody who stays, and what is done at the camp is told
function T.cast(def)                         -- def.small: a place with no room for four. The fight says who stands in it
  if type(def.soft) == 'table' then            -- a fight that can come early or late: how strong they are at each level, and a little less when there are three of you
    local d = {}
    for k, q in pairs(def) do d[k] = q end
    d.soft = def.soft[min(#def.soft, T.S.level or 1)] * (#T.D.party < T.FOUR and 0.85 or 1)
    def = d
  end
  if #T.D.party <= T.FOUR or def.small then return def end
  local d, new, named = {}, {}, {}
  for k, v in pairs(def) do d[k] = v end
  for _i, q in ipairs(def.units) do named[q[1]] = true end
  for _i, n in ipairs(T.comers()) do if not named[n] then new[#new + 1] = n end end
  d.units = {}
  for i, q in ipairs(def.units) do
    local k = F.KIND[q[1]]
    if #new > 0 and k and k.side == 1 and T.with(q[1]) and not T.comes(q[1]) then q = { table.remove(new, 1), q[2], q[3] } end
    d.units[i] = q
  end
  d.stays = function(S)
    if def.stays then def.stays(S) end
    for _i, n in ipairs(T.D.party) do if not T.comes(n) and not T.apart(n) and T.D.stays[n] then T.D.stays[n].does(S) end end
  end
  return d
end
-- def.guests: somebody who is in this fight and in no other, and how they are
function T.fighters(def)
  local S, o = T.S, {}
  for n, q in pairs(def and def.guests or {}) do o[n] = q end
  for _i, n in ipairs(def and def.small and T.D.party or T.comers()) do if not T.apart(n) then o[n] = { hp = min(S.hp[n], T.max(n)), max = T.max(n), breath = S.breath[n] } end end
  if o.you then o.you.friend = T.friend() end      -- who would get in the way of a blow
  return o
end
-- the fight is over: how everybody came out of it. Those who went under are up again, with a wound
function T.after(Fi)
  local S = T.S
  for _i, u in ipairs(Fi.units) do
    if u.side == 1 and T.with(u.kind) then
      local n = u.kind
      if u.gone or u.under or u.hp < 1 then
        if S.depth > 1 then S.wound[n] = true end
        S.hp[n] = min(T.max(n), S.depth == 1 and 10 or 5)
        S.went = (S.went or 0) + 1
      else S.hp[n] = max(1, min(T.max(n), floor(u.hp))) end      -- somebody may have had more for as long as it lasted
      if u.breath then S.breath[n] = u.breath end
    end
  end
  for k, v in pairs(Fi.bag) do S.bag[k] = v end
end
return T
