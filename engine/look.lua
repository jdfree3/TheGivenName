-- The bone look (on trial in Given Lab 0.3.5, everywhere in The Given Name from 0.4.1): everything that is touched is cut
-- from whalebone and lashed with rope. U.look is 'd' by day, 'n' after dark, or nil for the plain page. What lies under the
-- words is stored as strips as wide as the page (tools/packer.py look_art, sealed/workshop/art/look.py) and is laid down
-- without opening a row.
local P, R, U = require('pics'), require('raster'), require('ui')
local L = {}
U.Lk = L
local W, TOP = 480, 454
local SM = 'small'
local function s(name, from, n) return { U.look .. name, from, n } end
L.s = s
-- n rows of a strip that comes round again every H
local function turns(o, name, H, n) while n > 0 do local k = math.min(n, H); o[#o + 1] = s(name, 0, k); n = n - k end end

------------------------------------------------------------------ the heading: the sky, and a tag of bone
-- the tag is as wide as the note on it. With a menu behind the heading the tag shows it. TAGS: strip, where its words begin,
-- how wide they may be, where the heading must have ended
local TAGS = { { 'head', 343, 124, 312 }, { 'hea2', 261, 206, 230 }, { 'hea1', 231, 236, 200 } }
local function wide(s) return kit.width(kit.font(SM), U.q(s)) end
function L.head(gg, title, tag, menu)
  local bars = menu and tag ~= '' and 18 or 0
  local q = { 'hea0', 0, 480, 464 }
  if tag ~= '' then for i = 3, 1, -1 do if i == 3 or wide(tag) + bars <= TAGS[i][3] - 2 then q = TAGS[i] end end end
  if not menu and tag ~= '' and (R.width(26, title) or 0) > q[4] - 16 then q, tag = { 'hea0', 0, 480, 464 }, '' end      -- a long name has the heading to itself
  local kind, x, w = q[1], q[2], q[3] - bars
  if wide(tag) > w then
    while wide(tag .. '\u{2026}') > w do tag = kit.drop_last(tag) end
    tag = tag:gsub(' +$', '') .. '\u{2026}'
  end
  L.spare = nil
  local b = U.band('head', 0, 46)
  b:under({ s(kind, 0, 46) })
  b:write(26, 16, 31, title, nil, nil, U.look == 'n')
  if bars > 0 then for k = 0, 2 do b:rect(449, 16 + k * 6, 14, 2) end end
  b:draw(gg)
  if (R.width(26, title) or 0) > q[4] - 16 then L.long = title end      -- the tests look at this
  if tag ~= '' then U.mid(gg, x, 10, w, tag, SM) end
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
    local w = R.width(26, k[1]) or 90
    if w > q[2] - 16 then L.long = k[1] end
    L.spare = { x = q[1] + q[2] - 14, y = 765, w = (q[2] - w) // 2 - 28 }      -- what is free at the right of the last one
  end
end
-- the same for a sheet; one button by itself may have a small line beside its label: { label, fn, heavy, _, line }
function L.feet(b, list, gg)
  local k = list[1]
  b.feet = #list
  if #list > 1 or not k[5] then return L.foot(b, list) end
  local w = R.width(26, k[1]) or 90
  local x = 12 + (456 - w - 16 - wide(k[5])) // 2
  if x < 24 then L.long = k[5] end
  if k[3] then L.mark(b, 12, 742, 456, 46) end
  b:write(26, x, 774, k[1]); U.hit(12, 734, 456, 66, k[2])
  U.line(gg, x + w + 16, 753, k[5], SM)
end
-- a page's code, small, at the right of the last piece of bone
function L.code(gg, s)
  local q = L.spare
  if q and kit.width(kit.font(SM), s) <= q.w then U.right(gg, q.x, q.y - 13, s, SM) end
end
-- one sheet of bone from under the heading, or from under a picture that ends at `top`, with n buttons below it (0: none)
function L.sheet(top, n)
  local o = { s(top == U.TOP and 'stop' or 'ptop', 0, 60) }
  turns(o, 'mid', 160, (n > 0 and 700 or 772) - top - 60)
  o[#o + 1] = n > 0 and s('foot' .. n, 0, 100) or s('wbot', 0, 24)
  if n == 0 then o[#o + 1] = s('deep', 496, 4) end
  return o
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
function L.small(b, who, x, y) b:stamp('mk' .. who, x, y) end      -- the mask of somebody in a fight. An app may draw on it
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

------------------------------------------------------------------ a page that is told
-- one piece of bone with the words on it, down to `foot`, and the answers hanging below it, over the water.
-- top: where it begins; face: somebody stands behind it; heights: of the answers; go: one button at the very bottom.
-- Returns the strips, the first row of each answer, and the first free row
function L.story(top, face, foot, heights, go)
  local o = face and { s('talk', 0, 254) } or { s(top == U.TOP and 'stop' or 'ptop', 0, 60) }
  if face then turns(o, 'wide', 200, foot - 300 - 18) else turns(o, 'mid', 160, foot - 18 - top - 60) end
  o[#o + 1] = s('wbot', 0, 24)
  local at, ys = foot + 6, {}
  for i, h in ipairs(heights) do
    o[#o + 1] = s('rtop' .. i % 2, 4, 36)
    if h > 46 then turns(o, 'rmid', 140, h - 46) end
    ys[i] = at + 4
    at = at + h + 10
    o[#o + 1] = s('rbot' .. i % 2, 0, 20 - math.max(0, at - 800))      -- the last one may stand on the edge of the page
  end
  if go then
    if at < 734 then o[#o + 1] = s('deep', at - 300, 734 - at) end
    o[#o + 1] = s('rtop0', 4, 36); o[#o + 1] = s('rmid', 0, 4); o[#o + 1] = s('rbot0', 0, 20)
    at = 794
  end
  if at < 800 then o[#o + 1] = s('deep', at - 300, 800 - at) elseif at > 806 then L.long = 'answers down to ' .. at end
  return o, ys, at
end
function L.go(b, label, fn)                    -- the one button over the water
  L.mark(b, 12, 738, 456, 50); b:write(26, 12, 772, label, 'c', 456); U.hit(12, 730, 456, 70, fn)
  local w = R.width(26, label) or 90
  if w > 430 then L.long = label end
  L.spare = { x = 454, y = 763, w = (456 - w) // 2 - 22 }
end
function L.face(b, face) b:stamp('fc' .. face .. '0', 4, 62); b:stamp('fc' .. face .. '1', 100, 62) end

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
  local rungs, hs = {}, {}
  for i, r in ipairs(q.rows or {}) do
    local l = U.wrap(r[1], 384)
    hs[i] = math.max(48, #l * pitch + 14)
    rungs[i] = { h = hs[i], l = l, fn = r[2] }
  end
  local base, ys, at = L.story(U.TOP, true, math.max(y + 8, 326), hs, q.go)
  for i, r in ipairs(rungs) do r.y = ys[i] end
  local b = U.band('page', 46, 754)
  b:under(base)
  L.face(b, q.face)
  b:write(26, XS, 147, q.who)
  if q.die then b:die(392, 120, q.die) end
  for i, r in ipairs(rungs) do b:write(26, 32, r.y + r.h // 2 + 9, tostring(i)); U.hit(0, r.y - 4, W, r.h + 10, r.fn) end
  if q.go then L.go(b, q.go[1], q.go[2]) end
  local ok = b:draw(gg)
  for _i, l in ipairs(lines) do U.line(gg, l[1], l[2], l[3]) end
  for _i, r in ipairs(rungs) do for k, t in ipairs(r.l) do U.line(gg, 62, r.y + (r.h - #r.l * pitch) // 2 + (k - 1) * pitch, t) end end
  return ok, at
end
return L
