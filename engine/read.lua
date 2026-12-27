-- Reading about a fight while it goes on: what a skill does, exactly, with every term in it explained beneath.
-- Held open over the board, which waits as it is. The words are in terms.txt; the numbers come from the rules.
local P, R, U, F, W, Lk = require('pics'), require('raster'), require('ui'), require('fight'), require('words'), require('look')
local Rd = { at = nil }
local T, order                                 -- the texts, while somebody is reading
local function load()
  if T then return end
  T, order = {}, {}
  P.each('terms.txt', function(l)
    local k, n, by, t = l:match('^(%l%.[%w_]+)\t([^\t]*)\t([^\t]*)\t(.*)$')
    if k then T[k] = { n, by, t }; if k:sub(1, 1) == 't' then order[#order + 1] = k end end
  end)
  table.sort(order, function(a, b) return T[a][1] < T[b][1] end)
end
function Rd.drop() T, order, Rd.at = nil, nil, nil; Rd.laid = nil end
function Rd.has(k) load(); return T[k] ~= nil end
function Rd.text(k) load(); return T[k] and T[k][3] or '' end
-- at: { skill = name, u = hero } or { foe = unit } or { term = key } or { all = true }, with leaf, and from: the one before
function Rd.open(at) at.leaf = 1; Rd.at = at; Rd.laid = nil end

------------------------------------------------------------------ what is on a page: { head, text, gap }
local function plural(n, s) return n .. ' ' .. s .. (n == 1 and '' or 's') end
local terms
function terms(o, list, been)
  for k in list:gmatch('[%w_]+') do
    local t = T['t.' .. k]
    if t and not been[k] then been[k] = true; o[#o + 1] = { t[1], t[3] } end
    if k == 'roll' then terms(o, 'much,critical,slip,balance', been) end
  end
end
local function odds_line(S, u, s, t)
  local k, you = F.kind(u), u.kind == 'you'
  local add = F.adds(u, s.attr) + (s.craft and k.craft or 0)
  local l = W.cap(s.attr) .. ': ' .. (you and 'you add ' or k.title .. ' adds ') .. add .. ' to the die.'
  if t and t.side == 2 and F.up(t) then l = l .. ' Against ' .. W.name(t) .. ', Guard ' .. F.guard(S, t) .. ', that is ' .. F.odds(S, u, t, s.attr, s) .. ' in 20' .. (s.harm and ', for ' .. F.span(F.range(S, u, s, t)) or '') .. '.' end
  return l
end
local MOVES = { bailiff = 'grip,squeeze', caller = 'grasp,calls', curate = 'attends,waits', wrecker = 'cuts,gang,runs', linkman = 'throws,lights,runs,home', lanternmouth = 'bites,drifts' }      -- an app adds its own
Rd.MOVES = MOVES
local function number(S, k, of)
  if k == 'waits' then return F.DEPTH[S.depth].waits end
  F.now = { swing = F.SWING[1] }; local lo = of.hits and F.hard(S, of.hits) or F.force(S, k)      -- what they roll when the round begins
  F.now = { swing = F.SWING[2] }; local hi = of.hits and F.hard(S, of.hits) or F.force(S, k)
  F.now = nil
  return F.span(lo, hi)
end
local function page(S, at, t)
  local o, been = {}, {}
  if at.all then
    for _i, k in ipairs(order) do o[#o + 1] = { T[k][1], T[k][3] } end
  elseif at.term then
    local q = T[at.term]
    o[1] = { q[1], q[3], at.term:sub(1, 1) == 's' }
    been[at.term:sub(3)] = at.term:sub(1, 1) == 't'
    terms(o, q[2], been)
  elseif at.skill then
    local u, s, q = at.u, F.SKILL[at.skill], T['s.' .. at.skill]
    local cost = plural(s.cost, 'action') .. (s.breath and ' and ' .. F.breath(u, s) .. ' Breath' or '') .. (s.deep and ' and 1 Salt' or '') .. '. '
    o[1] = { nil, cost .. q[3] }
    if s.breaker then o[2] = { nil, (F.kind(u).twice and 'Twice' or 'Once') .. ' a fight, with a full Swell. ' .. (u.kind == 'you' and 'You have ' or F.kind(u).title .. ' has ') .. (F.spent(u) and 'spent it.' or (u.swell or 0) .. ' of 6.') } end
    if s.attr then o[#o + 1] = { nil, odds_line(S, u, s, t) } end
    o[#o].rule = true
    local far = F.first_to(S, u, at.skill, t)
    terms(o, (far and 'walkfirst,' or '') .. (u.hid and 'hidden,' or '') .. q[2], been)
  elseif at.foe then
    local f = at.foe
    local k, q = F.kind(f), T['f.' .. f.kind]
    o[1] = { nil, 'Life ' .. math.floor(f.hp) .. ' of ' .. f.max .. ', Guard ' .. F.guard(S, f) .. ', walks ' .. plural(k.move, 'square') .. ', adds ' .. F.atk(S, f) .. ' to the die. ' .. (q and q[3] or '') }
    local it = F.intent(S, f)
    o[2] = { nil, W.means(S, f, it) }
    o[2].rule = true
    local by = q and q[2] or ''
    for m in (MOVES[f.kind] or ''):gmatch('%a+') do
      local x = T['m.' .. m]
      if x and (m ~= 'gang' or F.DEPTH[S.depth].gang) then
        o[#o + 1] = { x[1], (x[3]:gsub('{n}', function() return tostring(number(S, m, k)) end)) }
        by = by .. ',' .. x[2]
      end
    end
    o[#o].rule = true
    if it.t and it.n then by = 'aimed,' .. by end
    if f.stun then by = 'dazed,' .. by end
    if f.trip then by = 'pinned,' .. by end
    if (f.cracked or 0) > 0 then by = 'opened,' .. by end
    if f.open == S.round then by = 'balance,' .. by end
    for _i, q in ipairs({ { f.weak, 'weakened' }, { f.limp, 'limps' }, { f.bleed, 'bleeds' }, { f.alight, 'alight' }, { f.wear, 'wears' }, { f.rust, 'rusted' }, { f.marked, 'marked' }, { f.fooled, 'fooled' }, { f.belay, 'spoiled' }, { f.fear, 'afraid' } }) do
      if q[1] then by = q[2] .. ',' .. by end
    end
    terms(o, by, been)
  end
  return o
end
-- and the numbers in it are worked out for whoever it is about
local function told(S, at, t)
  local o, k, f = page(S, at, t), at.u and F.kind(at.u), at.foe
  if f and f.flame then k = { wits = 4 + f.flame + f.blaze } end      -- it burns as hard as whoever lit it was good at that
  for _i, q in ipairs(o) do q[2] = F.tell(k, q[2]) end
  return o
end
Rd.page = function(S, at, t) load(); return told(S, at, t) end

------------------------------------------------------------------ laid out on as many leaves as it takes
local HEAD = 26
local function room() if U.look then return Lk.IN[1], Lk.IN[2] - Lk.IN[1], Lk.IN[3] end return 16, 448, U.FOOT end   -- left, width, bottom
local function measure(o, size)
  local f = kit.font(size)
  local _x, WIDE = room()
  for _i, q in ipairs(o) do
    local less = q[1] and (R.width(HEAD, q[1]) or kit.width(kit.font('medium'), q[1])) + 12 or nil
    q.less = less or 0
    q.l = U.wrap(q[2], WIDE, size, less, 1)
  end
  return f
end
local function lay(S, at, t, top)
  local _x, _w, FOOT = room()
  local key = table.concat({ U.look or '', U.size, top, at.skill or '', at.term or '', at.foe and at.foe.id or '', at.u and at.u.id or '', at.all and 'a' or '', t and t.id or '', S.round, S.gver }, '.')
  if Rd.laid and Rd.laid.key == key then return Rd.laid end
  local o = told(S, at, t)
  local size = U.size
  measure(o, size)
  local pitch = U.pitch(size) - (size == 'medium' and 2 or 1)
  local leaf, y = {}, top
  local leaves = { leaf }
  for _i, q in ipairs(o) do
    local h = #q.l * pitch
    if y + h > FOOT - 6 and #leaf > 0 then leaf = {}; leaves[#leaves + 1] = leaf; y = top end
    leaf[#leaf + 1] = q
    q.y = y
    y = y + h + (q.rule and 19 or 9)
  end
  Rd.laid = { key = key, leaves = leaves, size = size, pitch = pitch }
  return Rd.laid
end

------------------------------------------------------------------ the page
-- back: what leaving it does
function Rd.draw(gg, S, t, back)
  load()
  local at = Rd.at
  P.keep('plate')                              -- the board will be wanted again in a moment
  local u, k = at.u, at.u and F.kind(at.u)
  local title = at.all and 'Every word' or at.foe and T['f.' .. at.foe.kind] and T['f.' .. at.foe.kind][1] or at.skill and k.title or 'What it is'
  local X, WIDE, FOOT = room()
  local note = at.skill and k.trade or at.all and 'In a fight' or at.foe and 'What it does' or ''
  if U.look then Lk.head(gg, title, note == '' and 'A word' or note) else U.head(gg, title, note, nil) end
  local top = U.TOP + (U.look and 26 or 10)
  local tabs = top
  if at.skill then top = top + 116 end
  local l = lay(S, at, t, top)
  if at.leaf > #l.leaves then at.leaf = 1 end
  local leaf = l.leaves[at.leaf]
  local foot = { { 'Back', function() if at.from then Rd.at = at.from; Rd.laid = nil else back() end end } }
  if not at.all then foot[#foot + 1] = { U.look and 'All words' or 'Every word', function() Rd.open({ all = true, from = at }) end, false, 1.4 } end
  if #l.leaves > 1 then foot[#foot + 1] = { at.leaf < #l.leaves and 'Go on' or #foot > 1 and U.look and 'The start' or 'From the top', function() at.leaf = at.leaf % #l.leaves + 1 end, at.leaf < #l.leaves, 1.4 } end
  local b = U.look and Lk.big('page', U.TOP, #foot) or U.band('page', U.TOP, 800 - U.TOP)
  if at.skill then
    for i, n in ipairs({ k.does[1], k.does[2], k.does[3], k.breaker }) do
      local x, y = X + (i - 1) % 2 * (WIDE // 2 + 4), tabs + (i - 1) // 2 * 54
      U.pick(b, x, y, WIDE // 2 - 4, 46, F.SKILL[n].name, at.skill == n, function() if at.skill == n then return false end Rd.open({ skill = n, u = u, from = at.from }) end)
    end
  end
  for i, q in ipairs(leaf) do
    if q[1] then b:write(HEAD, X, q.y + l.pitch // 2 + 9, q[1]) end
    if q.rule and i < #leaf then b:rect(X, q.y + #q.l * l.pitch + 8, WIDE, 2) end
  end
  if U.look then Lk.foot(b, foot) else U.buttons(b, foot, FOOT) end
  b:draw(gg)
  local f, up = kit.font(l.size), (l.pitch - kit.line_h(l.size)) // 2
  for _i, q in ipairs(leaf) do
    for i, s in ipairs(q.l) do gg:text(X + (i == 1 and q.less or 0), q.y + (i - 1) * l.pitch + up, s, { font = f }) end
  end
end
function Rd.place() local a = Rd.at; return a and table.concat({ a.skill or '', a.term or '', a.foe and a.foe.id or '', a.all and 'all' or '', a.u and a.u.id or '', a.leaf }, '.') or '' end
return Rd
