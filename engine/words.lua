-- What happened in a fight, as sentences. The foes' own lines come from words.txt; the plain ones are here.
local F, P = require('fight'), require('pics')
local W = { bank = nil }
function W.load(name)
  if W.bank then return end
  local b = {}
  P.each(name or 'words.txt', function(l)
    local k, t = l:match('^([^\t#]+)\t(.*)$')
    if k then b[k] = b[k] or {}; local q = b[k]; q[#q + 1] = t end
  end)
  W.bank = b
end
function W.drop() W.bank = nil end

local function cap(s)                          -- the first letter, past an opening quote
  local q = s:sub(1, 3) == '\u{201C}' and s:sub(1, 3) or ''
  local r = s:sub(#q + 1)
  return q .. r:sub(1, 1):upper() .. r:sub(2)
end
W.cap = cap
function W.name(u) return u and F.kind(u).name or 'nobody' end
local function you(u) return u and u.kind == 'you' end
-- {T} and so on, and [a|b]: a for you, b for anybody else
local function fill(s, S, v)
  local who = v.T or v.U or v.A
  s = s:gsub('%[([^|%]]*)|([^%]]*)%]', function(a, b) return you(who) and a or b end)
  s = s:gsub('{(%a+)}', function(k)
    if k == 'Ts' then return you(v.T) and 'your' or W.name(v.T) .. '\u{2019}s' end
    if k == 'n' then return tostring(v.n or 0) end
    local x = v[k]
    return x and W.name(x) or ''
  end)
  return cap(s)
end
W.fill = fill
-- a line from the bank: each is used once before any is used again
function W.pick(S, key, v)
  local l = W.bank and W.bank[key]
  if not l then return nil end
  S.said = S.said or {}
  local at = S.said[key]
  if not at then at = (S.round * 7 + #key * 3 + (S.ended and #S.ended or 0)) % #l end
  at = at % #l + 1
  S.said[key] = at
  return fill(l[at], S, v or {})
end
function W.has(key) return W.bank and W.bank[key] ~= nil end
function W.all(key) return W.bank and W.bank[key] or {} end

local PLAIN = {
  spared = 'Not this round. {A} [are|is] not touched.',
  lit = '{A} [go|goes] down, and the light is still on, so {A} [get|gets] up again.',
  under = '{A} [go|goes] under.',
  rose = '{A} [get|gets] up.',
  burned = 'Fire: {n} harm to {A}.',
  alight = 'The oil goes up, all {n} squares of it.',
  fogged = 'The brine goes up as fog.',
  doused = 'The link goes out in the wet.',
  struck = '{A} [go|goes] into {B}. 3 each.',
  slipped = '{A} [slip|slips] on the oil, and [go|goes] on.',
  spilled = 'The barrel goes over, and comes open.',
  pushed = '{A} [shove|shoves] {B} along.',
  stands = '{A} [stand|stands]. A blow meant for a neighbor will fall on {A} instead.',
  pinned = '{A} [are|is] pinned, and will not walk.',
  opened = '{A} [are|is] opened up: 2 easier to hit from now on.',
  twice = '{A} may cut again, for nothing.',
  shamed = '{A} [are|is] ashamed, and will sit the next turn out.',
  light = '{A} [leave|leaves] a light on for {B}.',
  tolled = 'Standing in brine, and listening now: {n}.',
  steadied = '{A} [steady|steadies] {B}. {n} life back.',
  used_bandage = '{A} [bandage|bandages] {B}. {n} life back.',
  used_pitch = '{A} [see|sees] to {B} with nails and pitch. {n} life back.',
  used_oil = 'The flask breaks, and the oil gets on with it.',
  used_salt = 'Salt goes down. The drowned will not cross it.',
  covered = '{A} [cover|covers] the lamp. It is darker than anyone expected.',
  uncovered = '{A} [take|takes] the cover off the lamp.',
  taken = '{A} [have|has] been under too long, and [are|is] out of this fight.',
  b_no = '{A} [say|says] no. It is not loud. Until your next turn nothing hurts anybody.',
  b_line = '{A} [throw|throws], and [let|lets] out all the line there is, and then [take|takes] it in. {n} harm.',
  b_day = '{A} [take|takes] the shutters off. For a moment it is noon, and everybody has been caught at something.',
  b_peal = '{A} [ring|rings] the long one, for everybody. Those who are down get up. The drowned stand still for it.',
}
-- one note from the log. Dead foes speak from the bank
function W.note(S, l)
  local a, b = l.a and S.units[l.a], l.b and S.units[l.b]
  if l.what == 'dead' then return W.pick(S, a.kind .. '.dead', { T = a }) or fill('{A} [are|is] dead.', S, { A = a }) end
  if l.what == 'tolled' and (l.n or 0) == 0 then return 'Nobody was standing in brine. It is a good bell, though.' end
  if l.what == 'dragged' then return fill(l.n == 1 and '{A} [come|comes] a square nearer.' or '{A} [come|comes] {n} squares nearer.', S, { A = a, n = l.n }) end
  if l.what == 'burned' and (l.n or 0) == 0 then return nil end
  local t = PLAIN[l.what]
  return t and fill(t, S, { A = a, B = b, n = l.n }) or nil
end
function W.notes(S, log)
  local o, burned = {}, {}
  for _i, l in ipairs(log or {}) do
    if l.what == 'burned' and (l.n or 0) == 4 then
      if #burned == 0 then o[#o + 1] = '' ; burned.at = #o end
      burned[#burned + 1] = W.name(S.units[l.a])
    else local t = W.note(S, l); if t then o[#o + 1] = t end end
  end
  if #burned > 0 then                          -- one fire, one sentence
    local s = burned[1]
    for i = 2, #burned do s = s .. (i == #burned and ' and ' or ', ') .. burned[i] end
    o[burned.at] = 'Fire: 4 harm to ' .. s .. '.'
  end
  return o
end
-- how the die fell
function W.roll(r)
  if not r then return nil end
  local s = r.d .. ' and ' .. r.a .. ' is ' .. (r.d + r.a) .. ', and it needed ' .. r.need .. '.'
  if r.d == 20 then s = 'A 20.' .. (r.talk and '' or ' Twice the harm.') end
  if r.talk then return s end
  return s .. (r.hit and ' ' .. r.n .. ' harm.' or ' A miss.')
end
function W.short_roll(r)                       -- when there is more to say than room to say it
  if r.talk then return (r.d + r.a) .. ', and it needed ' .. r.need .. '.' end
  return r.hit and 'Hit, for ' .. r.n .. '.' or 'A miss.'
end
-- one entry of the foes' turn
function W.event(S, e)
  if e.what == 'ground' then return table.concat(W.notes(S, e.more), ' ') end
  local f = S.units[e.f]
  local t = e.t and S.units[e.t] or nil
  local key = f.kind .. '.' .. e.what
  if W.has(key .. '.hit') then key = key .. (e.n > 0 and '.hit' or '.miss') end
  local o = { W.pick(S, key, { T = t, F = f }) or '' }
  if e.n > 0 and e.what ~= 'waits' and e.what ~= 'drifts' then o[1] = o[1] .. ' ' .. e.n .. ' harm.' .. (e.held and t and t.held and ' Held.' or '') end
  if e.instead and e.n > 0 then o[#o + 1] = fill('It was meant for {T}.', S, { T = S.units[e.meant] }) end
  for _i, x in ipairs(W.notes(S, e.more)) do o[#o + 1] = x end
  return table.concat(o, ' ')
end

------------------------------------------------------------------ the word over a head, and the same thing said in full
local SHORT = { squeeze = 'holds', attends = 'pecks', lights = 'fire', cuts = 'cuts', home = 'leaves', drifts = 'dark' }
function W.label(it)
  local s = SHORT[it.what] or it.what
  if it.n then s = s .. ' ' .. it.n end
  return s
end
local MEANS = {
  grip = 'It means to take hold of {T}, for {n}.', squeeze = 'It has {T}, and will squeeze for {n}.', grasp = 'It has come for {T}: {n} harm.',
  calls = 'It means to call {T} nearer, for {n}.', attends = 'It means to attend to {T}, for {n}.', cuts = 'He means to cut {T}, for {n}.',
  throws = 'He means to throw fire at {T}, for {n}.', lights = 'He means to light the oil {T} [are|is] standing in.', bites = 'It has seen {T}, and bites for {n}.',
  runs = 'He is about to run for it.', home = 'He is about to go home.', dazed = 'It will do nothing this turn.', drifts = 'It can see no light. That is {n} of 2.',
}
function W.means(S, f, it)
  local t = it.t and S.units[it.t]
  if it.what == 'waits' then return it.n and 'It is waiting for somebody to be poorly. That is ' .. it.n .. ' of ' .. F.DEPTH[S.depth].waits .. '.' or 'It waits.' end
  if it.what == 'comes' then return t and fill('Coming for {T}, and not there yet.', S, { T = t }) or 'Keeping its distance.' end
  local s, other = fill(MEANS[it.what] or '', S, { T = t, n = it.n }), F.lands_on(S, it)
  if other and other ~= t then s = s .. fill(' {A} [are|is] in the way, and will take it.', S, { A = other }):gsub('^ (%l)', function(c) return ' ' .. c:upper() end) end
  return s
end
return W
