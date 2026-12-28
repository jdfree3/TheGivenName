-- The parish book: four pages on which the player says what they are, and one that asks how deep.
-- What is chosen is kept as flags, so it is saved with the telling. The words come from the pages and from cast.lua.
local U, B, C, T, F, Pe, Rd = require('ui'), require('book'), require('cast'), require('trip'), require('fight'), require('people'), require('read')
local Q = {}
local on = {}                                  -- what was tapped last
local function flag(k) return B.S.flags[k] or 0 end
local function chosen(prefix, list, of) for _i, id in ipairs(list) do if ((of or B.S.flags)[prefix .. id] or 0) ~= 0 then return id end end end
local function choose(prefix, list, id) for _i, k in ipairs(list) do B.S.flags[prefix .. k] = k == id and 1 or nil end end
local KN = function() return T.D.KNACKS end

-- the numbers: 2 in each, 5 to place, and one more for coastfolk
local function points() return 5 + (C.PEOPLE[Q.people()].more or 0) end
function Q.people() return chosen('p_', C.PEOPLES) or 'coast' end
function Q.trade() return chosen('t_', C.TRADES) or 'bell' end
local function suggest() for i, a in ipairs(C.ATTR) do B.S.flags['a_' .. a] = C.TRADE[Q.trade()].first[i] end end
local function left()
  local n = 0
  for _i, a in ipairs(C.ATTR) do n = n + math.max(2, flag('a_' .. a)) - 2 end
  return points() - n
end
function Q.me()                                -- everything that was said, for T.begin
  if left() < 0 then suggest() end
  local me = { people = Q.people(), trade = Q.trade(), a = {}, knacks = {} }
  for i, a in ipairs(C.ATTR) do me.a[i] = math.max(2, flag('a_' .. a)) end
  for _i, k in ipairs(KN()) do if flag('k_' .. k[1]) ~= 0 then me.knacks[#me.knacks + 1] = k[1] end end
  return me
end
function Q.depth() local d = flag('deep'); return d > 0 and d or 2 end

local function top(gg, p, o)
  U.head(gg, p.tag.head, '', o.menu)
  return U.para(gg, U.l, U.y + 10, U.w, p.tag.a) + 12
end
local function go_on(b, p, o, ok) U.buttons(b, { { p.turn.label, function() if ok == false then return false end return o.go(p.turn.go) end, ok ~= false } }, U.FOOT) end
local function grid(b, y, cols, h, list, is, fn)
  local w = (U.w - 8 * (cols - 1)) // cols
  for i, q in ipairs(list) do U.pick(b, U.l + (i - 1) % cols * (w + 8), y + (i - 1) // cols * (h + 8), w, h, q[2], is(q[1]), function() return fn(q[1]) end) end
  return y + ((#list + cols - 1) // cols) * (h + 8) + 6
end

local S = {}
function S.people(gg, p, o)
  local y = top(gg, p, o)
  local now = Q.people()
  if not chosen('p_', C.PEOPLES) then choose('p_', C.PEOPLES, now) end
  local b, l = U.sheet(y), {}
  for i, id in ipairs(C.PEOPLES) do l[i] = { id, C.PEOPLE[id].name } end
  local y2 = grid(b, y, 2, 50, l, function(id) return id == now end, function(id) if id == now then return false end choose('p_', C.PEOPLES, id); on.kept = nil end)
  b:rect(U.l, y2, U.w, 3)
  go_on(b, p, o)
  b:draw(gg)
  local q = C.PEOPLE[now]
  local y3 = U.para(gg, U.l, y2 + 14, U.w, q.text) + 12
  U.para(gg, U.l, y3, U.w, q.gives)
end
function S.trade(gg, p, o)
  local y = top(gg, p, o)
  local now = Q.trade()
  if not chosen('t_', C.TRADES) then choose('t_', C.TRADES, now) end
  local b, l = U.sheet(y), {}
  for i, id in ipairs(C.TRADES) do l[i] = { id, C.TRADE[id].trade } end
  local y2 = grid(b, y, 2, 38, l, function(id) return id == now end, function(id) if id == now then return false end choose('t_', C.TRADES, id); on.kept = nil end)
  b:rect(U.l, y2, U.w, 3)
  go_on(b, p, o)
  b:draw(gg)
  local q = C.TRADE[now]
  -- who they are, what nobody else can do, and the three things they do. The numbers are those of somebody who puts the points where the Reeve would
  local k = {}
  for i, a in ipairs(C.ATTR) do k[a] = q.first[i] end
  local y3 = U.para(gg, U.l, y2 + 12, U.w, q.text) + 6
  y3 = U.para(gg, U.l, y3, U.w, F.tell(k, 'It leans on ' .. q.leans .. '. ' .. q.only), 'small') + 6
  U.para(gg, U.l, y3, U.w, F.tell(k, q.first_blow .. ' ' .. q.rest), 'small')
end
local FOR = Pe.FOR
function S.points(gg, p, o)
  local y = top(gg, p, o)
  if on.kept ~= Q.trade() .. Q.people() then
    if on.kept or flag('a_brawn') == 0 or left() < 0 then suggest() end
    on.kept = Q.trade() .. Q.people()
  end
  local b, late = U.sheet(y), {}
  local n = left()
  for i, a in ipairs(C.ATTR) do
    local yy, v = y + (i - 1) * 74, math.max(2, flag('a_' .. a))
    b:write(26, U.l, yy + 28, T.cap(a))
    b:rect(U.l, yy + 70, U.w, 1)
    U.pick(b, U.r - 120, yy + 6, 56, 54, nil, false, function() if v <= 2 then return false end on.stat = nil; B.S.flags['a_' .. a] = v - 1 end)
    U.pick(b, U.r - 56, yy + 6, 56, 54, nil, false, function() if n <= 0 or v >= 8 then return false end on.stat = nil; B.S.flags['a_' .. a] = v + 1 end)
    U.hit(0, yy, U.r - 126, 70, function() on.stat = on.stat ~= a and a or nil end)      -- the name: more about it, below
    b:rect(U.r - 102, yy + 32, 20, 3); b:rect(U.r - 38, yy + 32, 20, 3); b:rect(U.r - 30, yy + 24, 3, 20)
    late[i] = function()
      for q = 1, 8 do gg:circle((U.look and 126 or 128) + q * (U.look and 21 or 22), yy + 20, 7, q <= v and { fill = true } or { line_width = 2 }) end
      U.line(gg, U.l, yy + 38, FOR[a], 'small')
    end
  end
  local y2 = y + 5 * 74 + 6
  local t = C.TRADE[Q.trade()]
  local pe = C.PEOPLE[Q.people()]
  b:write(26, U.l, y2 + 26, on.stat and T.cap(on.stat) or n == 0 and 'All of them placed' or n == 1 and 'One to place' or T.cap(T.number(n)) .. ' to place')
  U.buttons(b, { { 'The usual', function() on.stat = nil; suggest() end }, { p.turn.label, function() if n > 0 then return false end on.stat = nil; return o.go(p.turn.go) end, n == 0, 1.2 } }, U.FOOT)
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
  if on.stat then U.para(gg, U.l, y2 + 38, U.w, Rd.text('t.' .. on.stat), 'small') return end
  local br, gr = math.max(2, flag('a_brawn')), math.max(2, flag('a_grace'))
  -- what the points come to: the first line, and how hard each thing is done
  local me, does = {}, {}
  for _i, a in ipairs(C.ATTR) do me[a] = math.max(2, flag('a_' .. a)) end
  for _i, id in ipairs(t.does) do local s = F.tell(me, '{' .. id .. '}'); if s:sub(1, 1) ~= '{' then does[#does + 1] = F.SKILL[id].name .. ' ' .. s end end
  U.para(gg, U.l, y2 + 38, U.w, 'Life ' .. 12 + 2 * br + (t.life or 0) + (pe.life or 0) .. ', Guard ' .. 11 + gr + (pe.guard or 0) .. ' in a coat' .. (t.craft and ', Breath ' .. 3 + math.max(2, flag('a_nerve')) or '') .. '.', 'small')
  local y3 = y2 + 66
  if #does > 0 then y3 = U.para(gg, U.l, y3, U.w, table.concat(does, ', ') .. '. ' .. t.leans .. ' move ' .. (#does > 1 and 'these.' or 'this.'), 'small') + 2 end
  if y3 + 26 < U.low then U.para(gg, U.l, y3, U.w, 'Tap a name to read about it.', 'small') end
end
function S.knack(gg, p, o)
  local y = top(gg, p, o)
  local l, n = {}, 0
  for i, k in ipairs(KN()) do l[i] = k; if flag('k_' .. k[1]) ~= 0 then n = n + 1 end end
  local b = U.sheet(y)
  local y2 = grid(b, y, 2, 46, l, function(id) return flag('k_' .. id) ~= 0 end, function(id)
    on.knack = id
    if flag('k_' .. id) ~= 0 then B.S.flags['k_' .. id] = nil
    elseif n < 2 then B.S.flags['k_' .. id] = 1
    else                                       -- a third one takes the place of the first
      for _i, k in ipairs(KN()) do if flag('k_' .. k[1]) ~= 0 then B.S.flags['k_' .. k[1]] = nil break end end
      B.S.flags['k_' .. id] = 1
    end
  end)
  b:rect(U.l, y2, U.w, 3)
  go_on(b, p, o, n == 2)
  b:draw(gg)
  local know = C.TRADE[Q.trade()].knows
  local names = {}
  for _i, k in ipairs(KN()) do for _k, w in ipairs(know) do if k[1] == w then names[#names + 1] = k[2] end end end
  local text = 'Each is 2 more on the die, when it helps. A ' .. C.TRADE[Q.trade()].trade .. ' has some ' .. names[1] .. ' and ' .. names[2] .. ' already.'
  for _i, k in ipairs(KN()) do if k[1] == on.knack then text = k[2] .. '. ' .. k[3] .. ' ' .. (flag('k_' .. k[1]) ~= 0 and 'It is 2 more on the die, when it helps.' or '') end end
  U.para(gg, U.l, y2 + 14, U.w, text)
end
function S.depth(gg, p, o)
  local y = top(gg, p, o)
  local d = Q.depth()
  local b = U.sheet(y)
  local y2 = grid(b, y, 1, 54, { { 1, 'Slack Water' }, { 2, 'The Ebb' }, { 3, 'The Flood' } }, function(i) return i == d end, function(i) if i == d then return false end B.S.flags.deep = i end)
  b:rect(U.l, y2, U.w, 3)
  for i, k in ipairs({ 'Lessons shown', 'Not shown' }) do U.pick(b, U.l + (i - 1) * (U.w + 8) // 2, 640, U.w // 2 - 4, 50, k, (i == 1) == (B.set.lessons and true or false), function() if (i == 1) == (B.set.lessons and true or false) then return false end B.set.lessons = i == 1; B.save_set() end) end
  go_on(b, p, o)
  b:draw(gg)
  U.para(gg, U.l, y2 + 14, U.w, T.D.depths[d] .. ' You can change your mind at any time.')
end

function Q.draws(kind) return S[kind] ~= nil end
function Q.draw(gg, p, o) S[p.kind](gg, p, o); B.foot(gg) end
Q.chosen, Q.left = chosen, left
return Q
