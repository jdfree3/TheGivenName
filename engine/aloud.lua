-- Saying a name aloud, and what was typed. A name is known to the app, not to the rules: each app fills A.NAMES itself.
-- A.NAMES[i] = { key, name, words = 'cold harriet,harriet', act = function(S, u) .. return n end }
-- when = function(S): if it is there and says no, whoever it is looks round and goes again, and nothing is spent
local F = require('fight')
local A = { NAMES = {} }
local min = math.min
function A.plain(s)
  s = ' ' .. s:lower():gsub('[^%w ]', ' ') .. ' '
  for _i, w in ipairs({ 'the', 'a', 'an', 'about', 'your', 'my' }) do s = s:gsub(' ' .. w .. ' ', ' ') end
  return (s:gsub('^ +', ''):gsub(' +$', ''):gsub(' +', ' '))
end
local function near(a, b)                      -- one letter wrong, missing, extra or changed about
  if a == b then return true end
  local la, lb = #a, #b
  if min(la, lb) < 4 or math.abs(la - lb) > 1 then return false end
  local i = 1
  while i <= min(la, lb) and a:byte(i) == b:byte(i) do i = i + 1 end
  if la == lb then return a:sub(i + 1) == b:sub(i + 1) or (a:sub(i, i) == b:sub(i + 1, i + 1) and a:sub(i + 1, i + 1) == b:sub(i, i) and a:sub(i + 2) == b:sub(i + 2)) end
  if la > lb then return a:sub(i + 1) == b:sub(i) end
  return a:sub(i) == b:sub(i + 1)
end
-- does what was typed hold one of these words? strict: no slips forgiven
function A.hears(typed, words, strict)
  typed = A.plain(typed)
  if typed == '' then return false end
  for w in words:gmatch('[^,]+') do
    if typed == w or (' ' .. typed .. ' '):find(' ' .. w .. ' ', 1, true) then return true end
    if not strict then
      if near(typed, w) then return true end
      for one in typed:gmatch('%S+') do if near(one, w) then return true end end
    end
  end
  return false
end

------------------------------------------------------------------ in a fight
function A.name(key) for _i, q in ipairs(A.NAMES) do if q[1] == key then return q end end end
-- what would answer to it: 'truth' and whose it is, 'name' and which, 'here' and who, or nothing
function A.find(S, typed)
  local strict = F.DEPTH[S.depth].strict
  for _i, f in ipairs(F.foes(S)) do
    local k = F.kind(f)
    if k.truth and A.hears(typed, k.truth, strict) then return 'truth', f end
  end
  for _i, q in ipairs(A.NAMES) do if A.hears(typed, q.words, strict) then return 'name', q end end
  for _i, u in ipairs(S.units) do
    if not u.gone and u.side > 0 then
      local n = A.plain(u.name or F.kind(u).name)
      if n ~= '' and A.hears(typed, n .. ',' .. (n:match('(%w+)$') or n), strict) then return 'here', u end
    end
  end
end
function A.can(S, u) if not F.up(u) then return false, 'Gone under' end if u.acts < 1 then return false, 'No actions' end return true end
-- u says it. Gives back what came of it, for the words, and who it was about. It costs an action only if something comes
function A.say(S, u, typed)
  if not A.can(S, u) then return nil end
  local what, x = A.find(S, typed)
  S.called = S.called or {}
  if what == 'truth' then
    u.acts = u.acts - 1; u.hid = nil; S.again = nil; S.roll = nil
    F.kind(x).named(S, u, x)
    return 'truth.' .. x.kind, x
  elseif what == 'name' then
    if S.called[x[1]] then return 'aloud.again', nil, x[1] end
    if x.when and not x.when(S, u) then return 'aloud.' .. x[1] .. '_not' end
    S.called[x[1]] = true
    u.acts = u.acts - 1; u.hid = nil; S.again = nil; S.roll = nil
    local n = x.act(S, u)
    F.check_over(S)
    return 'aloud.' .. x[1], nil, x[1], n
  elseif what == 'here' then return x.id == u.id and 'aloud.self' or x.side == 1 and 'aloud.friend' or 'aloud.foe', x end
  S.wrong = (S.wrong or 0) + 1
  return 'aloud.nobody'
end
return A
