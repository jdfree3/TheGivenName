-- The bone look (Given Lab 0.3.5, on trial): everything that is touched is cut from whalebone and lashed with rope.
-- U.look is 'd' by day, 'n' after dark, or nil for the plain page. What lies under the words is stored as strips as wide
-- as the page (tools/packer.py look_art, sealed/workshop/art/look.py) and is laid down without opening a row.
local P, R, U = require('pics'), require('raster'), require('ui')
local L = {}
local W, TOP = 480, 454
local SM = 'small'
local function s(name, from, n) return { U.look .. name, from, n } end
L.s = s
-- n rows of a strip that comes round again every H
local function turns(o, name, H, n) while n > 0 do local k = math.min(n, H); o[#o + 1] = s(name, 0, k); n = n - k end end

------------------------------------------------------------------ the heading: the sky, and a tag of bone
function L.head(gg, title, tag, menu)
  local b = U.band('head', 0, 46)
  b:under({ s('head', 0, 46) })
  b:write(26, 16, 31, title, nil, nil, U.look == 'n')
  b:draw(gg)
  U.mid(gg, 343, 10, 124, tag, SM)
  if menu then U.hit(0, 0, W, 46, menu) end
end
-- an emphasis: a line cut just inside the edge, open at the corners
function L.mark(b, x, y, w, h)
  b:rect(x + 14, y + 5, w - 28, 2); b:rect(x + 14, y + h - 7, w - 28, 2)
  b:rect(x + 6, y + 13, 2, h - 26); b:rect(x + w - 8, y + 13, 2, h - 26)
end
-- buttons on bone that is already there: { label, fn, heavy, grow, sub }, spots { x, w }
local FEET = { { { 12, 456 } }, { { 12, 222 }, { 246, 222 } }, { { 12, 146 }, { 167, 146 }, { 322, 146 } } }
function L.foot(b, list)
  for i, k in ipairs(list) do
    local q = FEET[#list][i]
    if k[3] then L.mark(b, q[1], 742, q[2], 46) end
    b:write(26, q[1], 774, k[1], 'c', q[2])
    U.hit(q[1], 734, q[2], 66, k[2])
  end
end
-- one big piece of bone under the board (y 454) or under the heading (y 46), with n buttons below it.
-- Words go from L.IN[1] to L.IN[2] across, and down to L.IN[3]
L.IN = { 28, 452, 716 }
function L.big(slot, y, n)
  local b = U.band(slot, y, 800 - y)
  local o = { s(y == TOP and 'ptop' or 'stop', 0, 60) }
  turns(o, 'mid', 160, 700 - y - 60)
  o[#o + 1] = s('foot' .. n, 0, 100)
  b:under(o)
  return b
end

------------------------------------------------------------------ marks
-- life: a stroke for each, and the fifth across the other four. Past thirty, a stroke stands for two
function L.tally(b, x, y, n, max)
  local each = (max + 29) // 30
  local all, live = (max + each - 1) // each, (math.max(0, math.ceil(n)) + each - 1) // each
  for g = 0, (all - 1) // 5 do
    local full = math.min(5, live - g * 5)     -- what stands of this five goes on in one piece
    if full > 0 then b:stamp((full > 1 and 'tn' or 'tw') .. full, x + g * 28, y) end
    for i = math.max(0, full) + 1, math.min(5, all - g * 5) do b:stamp('tw' .. i .. 'g', x + g * 28, y) end
  end
  return x + ((all - 1) // 5) * 28 + ((all - 1) % 5 == 4 and 27 or ((all - 1) % 5) * 6 + 8)
end
-- one for each thing somebody can still do. dark: it lies on the black
function L.bead(gg, x, y, r, full, dark)
  local a, z = dark and { fill = true, color = 0 } or { fill = true }, dark and { fill = true } or { fill = true, color = 0 }
  gg:circle(x, y, r, a)
  if full then gg:circle(x, y, math.max(2, r // 2), z); if r > 7 then gg:circle(x, y, 2, a) end
  else gg:circle(x, y, r - 2, z) end
end

------------------------------------------------------------------ a conversation
-- q: title, tag, menu, face, who, text = { paragraphs }, die, rows = { { text, fn } }, go = { label, fn }
local GAP = 12
function L.talk(gg, q)
  L.head(gg, q.title, q.tag, q.menu)
  local pitch, lines, y = U.pitch(), {}, q.die and 184 or 154   -- a die stands beside the name
  local SLIM, WIDE, X, XS = 246, 424, 28, 208
  for i, p in ipairs(q.text) do
    if i > 1 then y = y + GAP - 4 end
    local by = y + pitch // 2 < 262 and math.ceil((264 - y) / pitch) or 0
    if by == 0 then y = math.max(y, 274) end
    for k, t in ipairs(U.wrap(p, WIDE, nil, by > 0 and WIDE - SLIM or nil, by)) do
      if k == by + 1 and y < 276 and by > 0 then y = math.max(y, 274) end
      lines[#lines + 1] = { k <= by and XS or X, y, t }
      y = y + pitch
    end
  end
  local foot = math.max(y + 8, 326)              -- where the big piece ends
  local base = { s('talk', 0, 254) }
  turns(base, 'wide', 200, foot - 300 - 18)
  base[#base + 1] = s('wbot', 0, 24)
  local at = 300 + math.max(0, foot - 300 - 18) + 24
  local rungs = {}
  for i, r in ipairs(q.rows or {}) do
    local l = U.wrap(r[1], 384)
    local h = math.max(48, #l * pitch + 14)
    base[#base + 1] = s('rtop' .. i % 2, 4, 36)
    if h > 46 then turns(base, 'rmid', 140, h - 46) end
    base[#base + 1] = s('rbot' .. i % 2, 0, 20)
    rungs[i] = { y = at + 4, h = h, l = l, fn = r[2] }
    at = at + 36 + math.max(0, h - 46) + 20
  end
  if q.go then
    if at < 734 then base[#base + 1] = s('deep', at - 300, 734 - at) end
    base[#base + 1] = s('rtop0', 4, 36); base[#base + 1] = s('rmid', 0, 4); base[#base + 1] = s('rbot0', 0, 20)
    at = 794
  end
  if at < 800 then base[#base + 1] = s('deep', at - 300, 800 - at) end
  local b = U.band('page', 46, 754)
  b:under(base)
  b:stamp('fc' .. q.face .. '0', 4, 62); b:stamp('fc' .. q.face .. '1', 100, 62)
  b:write(26, XS, 147, q.who)
  if q.die then b:die(392, 120, q.die) end
  for i, r in ipairs(rungs) do b:write(26, 32, r.y + r.h // 2 + 9, tostring(i)); U.hit(0, r.y - 4, W, r.h + 10, r.fn) end
  if q.go then L.mark(b, 12, 738, 456, 50); b:write(26, 12, 772, q.go[1], 'c', 456); U.hit(0, 730, W, 70, q.go[2]) end
  local ok = b:draw(gg)
  for _i, l in ipairs(lines) do U.line(gg, l[1], l[2], l[3]) end
  for _i, r in ipairs(rungs) do for k, t in ipairs(r.l) do U.line(gg, 62, r.y + (r.h - #r.l * pitch) // 2 + (k - 1) * pitch, t) end end
  return ok, at
end
return L
