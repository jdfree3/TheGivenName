-- The story's own throws: what will do, and what a 20 or a 1 does. land.lua and the game's first pages use it.
-- A 20 always does, and leaves a penny (three at most). A 1 never does, and costs 2 Life (never the last). The line that goes with it
-- is in fate.txt: by the page it leads to, or, where a page has none of its own, by what was thrown for.
local P, B = require('pics'), require('book')
local max, min = math.max, math.min
local Fa = {}
function Fa.want(plus, need) return max(2, min(20, need - plus)) end          -- the least that will do
function Fa.wins(d, plus, need) return d >= Fa.want(plus, need) end
-- code: the page this throw leads to. attr: what it was thrown for
function Fa.line(code, attr, good)
  if #code < 4 then code = B.S.at:sub(1, 2) .. code end
  local own, plain
  local any = (good and 'win.' or 'fail.') .. attr
  P.each('fate.txt', function(l)
    local k, s = l:match('^([^\t]+)\t(.+)$')
    if k == code then own = s elseif k == any then plain = s end
  end)
  return own or plain or ''
end
function Fa.head(d) return d == 20 and 'A critical success' or 'A critical failure' end
-- the die has come down on d. What there is to say about it, if it was one of those two
function Fa.falls(T, d, code, attr)
  if d ~= 20 and d ~= 1 then return nil end
  local s = Fa.line(code, attr, d == 20)
  local S = T and T.S
  if not S then return s end
  if d == 1 then T.heal('you', -2); return s .. ' It costs you 2 Life.' end
  if S.pennies < 3 then S.pennies = S.pennies + 1; return s .. ' You are a penny better off.' end
  return s
end
return Fa
