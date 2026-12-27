-- What a thing in the hand, on the back or on the cord does in a fight. The rules only: names, prices and
-- stories belong to the app that has the things.
local F = require('fight')
local K, up = F.SKILL, F.up
K.hew = { name = 'Hew', cost = 1, reach = 1, on = 'foe', attr = 'brawn', harm = 6, wide = 2, sort = 'blade', after = function(S, _u, t, n)
  if n > 0 and up(t) and (t.cracked or 0) < 4 then t.cracked = (t.cracked or 0) + 2; F.note(S, 'opened', t) end end }
K.trip = { name = 'Trip', cost = 1, reach = 2, on = 'foe', attr = 'grace', harm = 4, sort = 'blade', after = function(S, _u, t, n)
  if n > 0 and up(t) then t.trip = true; F.note(S, 'pinned', t) end end }
K.cut = { name = 'Cut', cost = 1, reach = 1, on = 'foe', attr = 'grace', harm = 4, sort = 'blade', after = function(S, u, _t, n)
  if n > 0 and u.twice ~= S.round then u.twice = S.round; u.acts = u.acts + 1; F.note(S, 'twice', u) end end }
K.whack = { name = 'Whack', cost = 1, reach = 1, on = 'foe', attr = 'grace', harm = 1, wide = 0, sort = 'blunt', after = function(S, _u, t, n)
  if n > 0 and up(t) and not t.shamed then t.shamed = true; t.stun = true; F.note(S, 'shamed', t) end end }

-- kind: who. now: list of the things they have on, was: the things their numbers were worked out with.
-- A thing may give skill, about, guard, move (at most), burns (more harm from fire), light, quick
local BASE = {}
function F.rebase() BASE = {} end                -- the people themselves have changed: a level, or a new hand
function F.outfit(kind, now, was)
  local k = F.KIND[kind]
  local b = BASE[kind]
  if not b then
    b = { guard = k.guard, move = k.move, first = k.does[1], about = k.about }
    BASE[kind] = b
  end
  k.guard, k.move, k.does[1], k.about, k.burns, k.lit, k.quick = b.guard, b.move, b.first, b.about, nil, nil, nil
  if not now then return end
  for _i, g in ipairs(was or {}) do k.guard = k.guard - (g.guard or 0) end
  local armed
  for _i, g in ipairs(now) do
    k.guard = k.guard + (g.guard or 0)
    if g.move then k.move = math.min(k.move, g.move) end
    if g.skill then k.does[1] = g.skill; armed = true; k.about = g.about .. ' ' .. (k.rest or '') end
    if g.burns then k.burns = true end
    if g.light then k.lit = true end
    if g.quick then k.quick = true end
  end
  if not armed then k.does[1] = 'whack' end
end
return F
