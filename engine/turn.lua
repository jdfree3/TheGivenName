-- What people are, and what they become: keep or change the trade and the points of somebody who has joined, choose which way a
-- trade turns at level 3, and one working more at level 4. Each is asked once, when the next page is turned. What was said is in
-- T.S.made, and an app that wants to be asked gives T.D.grows: TRADE, TRADES, ATTR, base[who] = { trade, a }.
local P, R, U, B, T, F, L, Rd = require('pics'), require('raster'), require('ui'), require('book'), require('trip'), require('fight'), require('land'), require('read')
local Pe = require('people')
local FOR = Pe.FOR
local SM, floor, max, min = 'small', math.floor, math.max, math.min
local X = {}                                   -- what has been tapped, and not said yet
local function G() return T.D.grows end
local function made(n) return T.made(n) end
-- the same words about somebody else: the shield, and not your shield
local function of(n, s)
  if n == 'you' then return s end
  return (s:gsub('^Your ', 'The '):gsub(' your ', ' the '):gsub('costs you ', 'costs '):gsub('You bring a flask of oil of your own', 'A flask of oil of their own comes'):gsub('^You walk', 'They walk'):gsub('^You can', 'They can'):gsub('^Whatever you mend, you mend', 'Whatever they mend, they mend'):gsub('^Whoever you ', 'Whoever they '):gsub('within 3 squares of you', 'within 3 squares of them'))
end
Pe.of = of
local on = nil                                 -- where the page was going when somebody had to be asked about first
local function next_one()                      -- another to ask about, or on with the page
  local q, go = T.S.pend and T.S.pend[1], on
  X = {}; B.forget()
  if q and go then L.to(q.k, { n = q.n, old = q.old }) return end
  on = nil
  L.read()
  if go then B.go(go[1], go[2]) end
end
local function done() if T.S.pend then table.remove(T.S.pend, 1) end next_one() end
local function trade(n) return made(n).trade or G().base[n].trade end
local function sum(a) local s = 0; for _i, v in ipairs(a) do s = s + v end return s end
local function copy(a) local o = {}; for i, v in ipairs(a) do o[i] = v end return o end
-- where the points go unless you say otherwise: as many as this one has
local function usual(n, t)
  local a, all = copy(G().TRADE[t].first), sum(G().base[n].a)
  if t == G().base[n].trade then return copy(G().base[n].a) end
  local lean, i = Pe.LEAN[t], 0
  while sum(a) < all do i = i % 2 + 1; for k, w in ipairs(G().ATTR) do if w == lean[i] then a[k] = min(8, a[k] + 1) end end end
  return a
end
-- the head, and five rows of dots beside it
local function shows(gg, n, a)
  local up, fx = U.y, U.look and 24 or 14
  for i, w in ipairs(G().ATTR) do
    local y = up + 14 + (i - 1) * 30
    U.line(gg, 212, y, T.cap(w), SM)
    U.later(function() for q = 1, 8 do gg:circle((U.look and 290 or 300) + q * 19, y + 13, 7, q <= a[i] and { fill = true } or { line_width = 2 }) end end)
  end
  if not (L.face and L.face(gg, n, fx, up + 10)) then P.pic(gg, 'face', T.D.faces[n], fx, up + 10) end
  L.ask_five(gg, n, 204, { U.r - 16, up + 206 }, 276, 222, up)
end
local function what_for(n, t) local q = G().TRADE[t]; local k = F.KIND[n]; return { F.tell(k, q.first_blow .. ' ' .. q.rest), of(n, F.tell(k, q.only)) } end

function L.SCREENS.joins(gg)
  local n = L.about().n
  local k, t, a = F.KIND[n], trade(n), made(n).a or G().base[n].a
  U.head(gg, T.name(n), L.about().old and 'Is with you' or 'Joins you', nil)
  local up = U.y
  U.line(gg, 212, up + 170, 'Life ' .. T.max(n) .. ', Guard ' .. k.guard, SM)
  U.line(gg, 212, up + 194, 'Moves ' .. k.move .. (k.breath and ', Breath ' .. k.breath or ''), SM)
  local y = up + 232
  local b = U.sheet(y)
  b:rect(U.l, y, U.w, 3)
  b:write(32, U.l, y + 44, G().TRADE[t].trade)
  U.buttons(b, { { 'Change', function() X = { n = n, t = t }; L.aside('trade', { n = n }) end }, { 'Keep', function() made(n).asked = true; done() end, true, 1.4 } }, U.FOOT)
  b:draw(gg)
  local yy = y + 62
  for _i, s in ipairs(what_for(n, t)) do yy = U.para(gg, U.l, yy, U.w, s) + 10 end
  if yy + 90 < U.low then U.para(gg, U.l, yy + 4, U.w, 'You can change this now, and not again. Only the fights will be different. The story stays the same.', SM) end
  shows(gg, n, a)
end
function L.SCREENS.trade(gg)
  local n = L.about().n
  U.head(gg, T.name(n), 'A trade', nil)
  local y0 = U.y + 8
  local b = U.sheet(U.TOP)
  for i, t in ipairs(G().TRADES) do
    local w = (U.w - 8) // 2
    U.pick(b, U.l + (i - 1) % 2 * (w + 8), y0 + (i - 1) // 2 * 48, w, 42, G().TRADE[t].trade, X.t == t, function() if X.t == t then return false end X.t = t; X.a = nil end)
  end
  local y = y0 + 5 * 48 + 8
  b:rect(U.l, y, U.w, 3)
  U.buttons(b, { { 'Back', L.back }, { 'Points', function() X.stat = nil; X.a = X.a or usual(n, X.t); L.aside('points', { n = n }) end, true, 1.4 } }, U.FOOT)
  b:draw(gg)
  y = y + 14
  for _i, s in ipairs(what_for(n, X.t)) do y = U.para(gg, U.l, y, U.w, s) + 10 end
  U.para(gg, U.l, y, U.w, 'It leans on ' .. G().TRADE[X.t].leans .. '.' .. (X.t == G().base[n].trade and ' This is what they were.' or ''))
end
function L.SCREENS.points(gg)
  local n, a = L.about().n, X.a
  local left = sum(G().base[n].a) - sum(a)
  U.head(gg, T.name(n), G().TRADE[X.t].trade, nil)
  local y = U.y + 8
  local b, late = U.sheet(U.TOP), {}
  for i, w in ipairs(G().ATTR) do
    local yy, v = y + (i - 1) * 74, a[i]
    b:write(26, U.l, yy + 28, T.cap(w))
    b:rect(U.l, yy + 70, U.w, 1)
    U.pick(b, U.r - 120, yy + 6, 56, 54, nil, false, function() if v <= 2 then return false end X.stat = nil; a[i] = v - 1 end)
    U.pick(b, U.r - 56, yy + 6, 56, 54, nil, false, function() if left <= 0 or v >= 8 then return false end X.stat = nil; a[i] = v + 1 end)
    U.hit(0, yy, U.r - 126, 70, function() X.stat = X.stat ~= w and w or nil end)      -- the name: more about it, below
    b:rect(U.r - 102, yy + 32, 20, 3); b:rect(U.r - 38, yy + 32, 20, 3); b:rect(U.r - 30, yy + 24, 3, 20)
    late[i] = function()
      for q = 1, 8 do gg:circle((U.look and 126 or 128) + q * (U.look and 21 or 22), yy + 20, 7, q <= v and { fill = true } or { line_width = 2 }) end
      U.line(gg, U.l, yy + 38, FOR[w], SM)
    end
  end
  local y2 = y + 5 * 74 + 6
  b:write(26, U.l, y2 + 26, X.stat and T.cap(X.stat) or left == 0 and 'All of them placed' or left == 1 and 'One to place' or T.cap(T.number(left)) .. ' to place')
  U.buttons(b, { { 'The usual', function() X.stat = nil; X.a = usual(n, X.t) end }, { 'Done', function()
    if left > 0 then return false end
    T.remake(n, X.t, X.a); made(n).asked = true
    done()
  end, left == 0, 1.2 } }, U.FOOT)
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
  if X.stat then U.para(gg, U.l, y2 + 40, U.w, Rd.text('t.' .. X.stat)) return end
  local t, me, does = G().TRADE[X.t], {}, {}
  for i, w in ipairs(G().ATTR) do me[w] = a[i] end
  for _i, id in ipairs(t.does) do local s = F.tell(me, '{' .. id .. '}'); if s:sub(1, 1) ~= '{' then does[#does + 1] = F.SKILL[id].name .. ' ' .. s end end
  local y3 = y2 + 40
  if #does > 0 then y3 = U.para(gg, U.l, y3, U.w, table.concat(does, ', ') .. '. ' .. t.leans .. ' move ' .. (#does > 1 and 'these.' or 'this.')) + 8 end
  if y3 + 26 < U.low then U.para(gg, U.l, y3, U.w, 'Tap a name to read about it.', SM) end
end

------------------------------------------------------------------ two ways to turn, and one thing more
local function leave(what, first)               -- everybody but you makes up their own mind, so that seven screens need not come one after another
  for i = #(T.S.pend or {}), 1, -1 do local q = T.S.pend[i]; if q.k == what and q.n ~= 'you' then T.grow(q.n, what, first(q.n)); table.remove(T.S.pend, i) end end
  next_one()
end
local function choose(gg, n, head, note, list, fn, what, first)      -- list: { key, name, lines }
  U.head(gg, head, note, nil)
  local b, late = U.sheet(U.TOP), {}
  local y0 = U.y + 8
  local h = (U.low - 4 - y0) // #list
  for i, q in ipairs(list) do
    local y, on = y0 + (i - 1) * h, X.on == q[1]
    b:frame(U.l, y, U.w, h - 8, on and 5 or 1, on and 5 or 1)
    b:write(#list > 2 and 26 or 32, U.l + 16, y + (#list > 2 and 30 or 40), q[2])
    U.hit(0, y, 480, h, function() if on then return false end X.on = q[1] end)
    late[i] = function()
      local yy = y + (#list > 2 and 38 or 54)
      local size, need = #list > 2 and SM or nil, yy
      for _k, s in ipairs(q[3]) do need = need + #U.wrap(s, U.w - 32, size) * U.pitch(size) + 6 end
      if need > y + h - 4 then size = SM end           -- the reader's letters are not quite ours
      for _k, s in ipairs(q[3]) do yy = U.para(gg, U.l + 16, yy, U.w - 32, s, size) + 6 end
      if yy > y + h - 4 then U.Lk.long = q[2] end
    end
  end
  local one = { X.on and 'That one' or 'Tap one', function() if not X.on then return false end fn(X.on); done() end, X.on ~= nil, 1.2 }
  U.buttons(b, n == 'you' and { one } or { { 'They choose', function() leave(what, first) end }, one }, U.FOOT)
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
end
local function words(n, id) return F.tell(F.KIND[n], Rd.text('s.' .. id)) end
local THEY = { { 'You, or a friend beside you, have', 'They, or a friend beside them, have' } }
Pe.THEY = THEY
function L.SCREENS.way(gg)
  local n = L.about().n
  local t, l = F.TRADES[trade(n)], {}
  for i, w in ipairs(t.ways) do
    local q = F.WAYS[w]
    l[i] = { w, q.name, { of(n, q.always), F.SKILL[q.two[1]].name .. ': ' .. words(n, q.two[1]) } }
  end
  choose(gg, n, n == 'you' and 'What are you?' or 'What is ' .. T.name(n) .. '?', 'Level 3', l, function(w) T.grow(n, 'way', w) end, 'way', function(m) return F.TRADES[trade(m)].ways[1] end)
end
function L.SCREENS.work(gg)
  local n = L.about().n
  local l = {}
  for i, id in ipairs(Pe.offer(trade(n))) do l[i] = { id, F.SKILL[id].name .. (F.SKILL[id].breath and ', Breath ' .. F.SKILL[id].breath or ''), { words(n, id) } } end
  choose(gg, n, n == 'you' and 'What did you learn?' or T.name(n) .. ' has learned', 'Level 4', l, function(w) T.grow(n, 'work', w) end, 'work', function(m) return Pe.offer(trade(m))[1] end)
end
function L.turning() return (X.stat or '') .. (X.t or '') .. (X.on or '') .. (X.a and table.concat(X.a) or '') end
-- whatever is still to be asked comes up when the page is turned, and not before that page has been read
-- the page that said somebody is with you is being left: their screen comes now, before the fight, the chart or the next page
function L.hold(to, why)
  local q = T.S.pend and T.S.pend[1]
  if not q or q.at ~= B.S.at or L.screen ~= 'read' then return false end
  on, X = { to, why }, {}
  L.to(q.k, { n = q.n, old = q.old })
  return true
end
function B.hook.label(p)                       -- and the button on that page says what is coming
  local q = T.S and T.S.pend and T.S.pend[1]
  if q and q.k == 'joins' and not q.old and (not q.at or q.at == B.S.at) then local s = T.name(q.n); return (#s > 8 and 'What ' or 'See what ') .. s .. ' can do' end
end
function L.asks()
  local S = T.S
  local q = S and S.pend and S.pend[1]
  if not q or L.screen ~= 'read' then return end
  if not q.at then for _i, o in ipairs(S.pend) do o.at = o.at or B.S.at end return end
  if q.at == B.S.at or B.page().kind == 'stop' then return end
  X = {}
  L.to(q.k, { n = q.n, old = q.old })
end
