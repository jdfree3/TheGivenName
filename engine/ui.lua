-- Page furniture. Everything in our own letters, and every rule and frame, goes into bands: strips of the
-- page kept as one picture each. Body text is the reader's own font on top. If pictures fail, a band
-- draws itself with the reader's font and plain lines, so nothing is ever lost.
local P, R = require('pics'), require('raster')
local U = { hits = {}, holds = {}, straight = false }
local W, H = 480, 800
local BODY = 'small'
U.size = BODY
local PITCH = { small = 26, medium = 31, large = 37 }
function U.pitch(f) return PITCH[f or U.size] or 26 end
function U.set_size(s) if U.size ~= s then U.size = s; U.reset() end end
-- where words go: l, r their left and right edges, w between them, y the top of what is under the heading, low the last row.
-- On bone (look 'd' by day, 'n' after dark, nil for the plain page) all of it is a little narrower. U.Lk is look.lua
function U.set_look(v)
  U.look = v
  if v then U.l, U.w, U.r, U.y, U.low = 28, 424, 452, 62, 716 else U.l, U.w, U.r, U.y, U.low = 20, 440, 460, 46, 712 end
end
U.set_look(nil)

------------------------------------------------------------------ taps
-- on bone the words wait until what lies under them has been drawn: U.wait holds them
function U.begin(gg) U.wait = nil; gg:clear(0); if not U.look then U.forget_strips() end; U.hits, U.holds = {}, {}; P.begin() end
local function flush() local l = U.wait; U.wait = nil; for _i, f in ipairs(l or {}) do f() end end
function U.finish() flush(); P.sweep(); P.rest() end
function U.later(fn) if U.wait then U.wait[#U.wait + 1] = fn else fn() end end
function U.hit(x, y, w, h, fn) local l = U.hits; l[#l + 1] = { x, y, w, h, fn } end
-- a finger that stays down: something to read about whatever is under it
function U.held(x, y, w, h, fn) local l = U.holds; l[#l + 1] = { x, y, w, h, fn } end
local function find(l, x, y)
  for k = #l, 1, -1 do
    local r = l[k]
    if x >= r[1] and x < r[1] + r[3] and y >= r[2] and y < r[2] + r[4] then
      if r[5] then return r[5](x, y) end
      return false
    end
  end
  return false
end
function U.tap(x, y) return find(U.hits, x, y) end
function U.hold(x, y) return find(U.holds, x, y) end

------------------------------------------------------------------ body text
local STRAIGHT = { ['\u{2018}'] = "'", ['\u{2019}'] = "'", ['\u{201C}'] = '"', ['\u{201D}'] = '"' }
function U.q(s)
  if not U.straight then return s end
  return (s:gsub('\u{2018}', STRAIGHT):gsub('\u{2019}', STRAIGHT):gsub('\u{201C}', STRAIGHT):gsub('\u{201D}', STRAIGHT))
end
-- a font without curly quotes gives them no width, or the width of any other missing letter
function U.find_quotes()
  local f = kit.font(BODY)
  local a, b, no = kit.width(f, '\u{201C}'), kit.width(f, '\u{201D}'), kit.width(f, '\u{E123}')
  U.qwidths = a .. ' ' .. b .. ' ' .. no
  return a > 0 and b > 0 and not (a == no and b == no)
end

-- a sound, or the name of a ship, stands between two low lines: _tk_. The reader has no slanted letters of its own, so
-- those are ours, cut to the size of his (Bitter, measured from a photo of 28 December 2026)
local SLANT = { medium = { 25, 18 }, small = { 21, 15 } }        -- which letters, and how far their feet are below the top of a line
function U.wide(fname, s)
  local f = kit.font(fname)
  if not s:find('_', 1, true) then return kit.width(f, s) end
  local z, w = (SLANT[fname] or SLANT.medium)[1], 0
  for plain, it in (s .. '__'):gmatch('([^_]*)_([^_]*)_') do
    if plain ~= '' then w = w + kit.width(f, plain) end
    if it ~= '' then w = w + (R.width(z, it) or kit.width(f, it)) + 1 end
  end
  return w
end
local memo, nmemo = {}, 0
function U.reset() memo, nmemo = {}, 0 end
-- lines of s; the first `n1` lines are `less` narrower (they stand beside a cut initial)
function U.wrap(s, w, fname, less, n1)
  fname = fname or U.size
  local key = fname .. w .. '|' .. (less or 0) .. '|' .. (less and n1 or 0) .. '|' .. s
  if memo[key] then return memo[key] end
  local f, out, line = kit.font(fname), {}, ''
  local slant = s:find('_', 1, true)
  if slant then s = s:gsub('_([^_]+)_', function(t) return '_' .. t:gsub(' ', '_ _') .. '_' end) end      -- each word by itself, as a line may end between them
  for word in U.q(s):gmatch('[^ ]+') do
    local cand = line == '' and word or (line .. ' ' .. word)
    local max = (less and #out < n1) and w - less or w
    if line ~= '' and (slant and U.wide(fname, cand) or kit.width(f, cand)) > max then out[#out + 1] = line; line = word else line = cand end
  end
  if line ~= '' then out[#out + 1] = line end
  if nmemo > 60 then U.reset() end
  memo[key] = out; nmemo = nmemo + 1
  return out
end
-- the reader's line box is 20 px for small; centre it in our pitch
function U.line(gg, x, y, s, fname)
  fname = fname or U.size
  if U.wait then U.wait[#U.wait + 1] = function() U.line(gg, x, y, s, fname) end return end
  local f, up = kit.font(fname), (U.pitch(fname) - kit.line_h(fname)) // 2
  if s:find('_', 1, true) then
    local z, late = SLANT[fname] or SLANT.medium, {}
    for plain, it in (s .. '__'):gmatch('([^_]*)_([^_]*)_') do
      if plain ~= '' then late[#late + 1] = { x, plain }; x = x + kit.width(f, plain) end
      local w = it ~= '' and R.width(z[1], it)
      if w then
        local b = U.band('it' .. x .. '.' .. y, y, U.pitch(fname), x - 2, (w + 11) // 8 * 8)
        b:write(z[1], x, y + up + z[2], it); b:draw(gg); x = x + w + 1
      elseif it ~= '' then late[#late + 1] = { x, it }; x = x + kit.width(f, it) + 1 end
    end
    for _i, q in ipairs(late) do gg:text(q[1], y + up, q[2], { font = f }) end
    return
  end
  gg:text(x, y + up, s, { font = f })
end
function U.right(gg, x, y, s, fname) U.line(gg, x - kit.width(kit.font(fname or U.size), U.q(s)), y, U.q(s), fname) end
function U.mid(gg, x, y, w, s, fname) U.line(gg, x + (w - kit.width(kit.font(fname or U.size), U.q(s))) // 2, y, U.q(s), fname) end
function U.para(gg, x, y, w, s, fname)
  for _i, l in ipairs(U.wrap(s, w, fname)) do U.line(gg, x, y, l, fname); y = y + U.pitch(fname) end
  return y
end

------------------------------------------------------------------ bands
local B = {}
B.__index = B
-- x, w: for a band that stands beside something. It is still written to in the coordinates of the page
function U.band(slot, y, h, x, w) return setmetatable({ slot = slot, y = y, h = h, x = x or 0, w = w or W, ops = {} }, B) end
local function op(b, ...) b.ops[#b.ops + 1] = { ... } end
function B:rect(x, y, w, h) op(self, 'r', x, y, w, h) end
function B:frame(x, y, w, h, side, cap) op(self, 'f', x, y, w, h, side, cap) end
-- align: nil from x, 'c' centred in w, 'r' ending at x
function B:write(size, x, base, s, align, w, white) op(self, 't', size, x, base, U.q(s), align or '', w or 0, white and 1 or 0) end
function B:stamp(name, x, y) op(self, 's', name, x, y) end
-- what lies under all of it: stored strips, { name, first row, rows } from the top down
function B:under(list) self.base = list end
-- or a picture that was made just now. name: what it is known by
function B:over(name, bytes) self.raw = bytes; op(self, 'o', name) end
-- strokes of a pen, d wide; ver: a name for them that changes when they do
function B:pen(ver, list, d, white) self.pens = self.pens or {}; self.pens[#self.pens + 1] = list; op(self, 'k', ver, #self.pens, d, white and 1 or 0) end
function B:disc(x, y, d, white) op(self, 'd', x, y, d, white and 1 or 0) end
-- a small die with a number on it: white and 62 across for one of yours, black and 48 across for one of theirs
-- how: 1 one of theirs, 2 yours and critical, 3 yours and a 1. A critical one shines, and a 1 has a crack in it
function B:die(x, y, n, how) op(self, 'n', x, y, n, how or 0) end
local function throw(cv, x, y, n, how)
  local theirs = how == 1
  local great, slip = how == 2 or theirs and n == 20, how == 3 or theirs and n == 1
  local b, e = P.bytes(theirs and 'smallb' or 'smallw')
  if not b then return end
  R.stamp(cv, b, e, x, y)
  local d, z, s = theirs and 48 or 62, theirs and 26 or 32, tostring(n)
  local tx, ty = x + d // 2 - (R.width(z, s) or 0) // 2, y + d // 2 + (theirs and 8 or 11)
  for _i, q in ipairs({ { -2, 0 }, { 2, 0 }, { 0, -2 }, { 0, 2 }, { -3, 1 }, { 3, 1 } }) do R.write(cv, z, tx + q[1], ty + q[2], s, not theirs) end
  R.write(cv, z, tx, ty, s, theirs)
  local cx, cy, r = x + d // 2, y + d // 2, d / 2
  if great then for i = 0, 15 do
    local a, u = (i + .5) * math.pi / 8, math.cos((i + .5) * math.pi / 8)
    local v = math.sin(a)
    R.stroke(cv, { cx + u * (r - 9), cy + v * (r - 9), cx + u * (r - 3), cy + v * (r - 3) }, i % 2 == 0 and 4 or 2, theirs)
  end end
  if slip then for _i, q in ipairs({ { 5, not theirs }, { 2, theirs } }) do R.stroke(cv, { cx + r * .30, cy - r + 2, cx + r * .52, cy - r * .42, cx + r * .30, cy - r * .02, cx + r * .60, cy + r * .40, cx + r * .36, cy + r - 5 }, q[1], q[2]) end end
end

local function placed(o)
  local w = R.width(o[2], o[5])
  if not w then return nil end
  if o[6] == 'c' then return o[3] + (o[7] - w) // 2 elseif o[6] == 'r' then return o[3] - w end
  return o[3]
end
local PLAIN = { [24] = 'medium', [26] = 'medium', [32] = 'large', [38] = 'large' }
local function plain_text(gg, o)
  local fname = PLAIN[o[2]] or 'medium'
  local f = kit.font(fname)
  local w = kit.width(f, o[5])
  local x = o[3]
  if o[6] == 'c' then x = x + (o[7] - w) // 2 elseif o[6] == 'r' then x = x - w end
  gg:text(x, o[4] - kit.line_h(fname) * 4 // 5, o[5], { font = f })
end
-- small bands that come back often (one a hero in a fight) are kept as bytes, seven at most: about 45 KB
local kept, order = {}, {}
local strips, nstrips, heavy = {}, {}, 0      -- the last few stored strips, unpacked: 32 KB at most, and only while the bone look is on
function U.forget_strips() if #nstrips > 0 then strips, nstrips, heavy = {}, {}, 0 end end
function U.forget_bands() kept, order = {}, {}; strips, nstrips, heavy = {}, {}, 0 end
function U.strip(name)
  local b = strips[name]
  if b then return b end
  b = P.bytes(name)
  strips[name] = b; nstrips[#nstrips + 1] = name; heavy = heavy + #b
  while heavy > 32000 and #nstrips > 1 do local n = table.remove(nstrips, 1); heavy = heavy - #strips[n]; strips[n] = nil end
  return b
end
-- a tall piece of bone is made in two halves, one after the other, so that never more than half of it is open in memory.
-- Each half has only what touches it, so a change in one leaves the other as it was
local function reach(o)                        -- the rows something covers
  local k = o[1]
  if k == 'r' or k == 'f' then return o[3], o[3] + o[5] elseif k == 't' then return o[4] - o[2], o[4] + o[2] // 2
  elseif k == 'd' then return o[3] - o[4], o[3] + o[4] elseif k == 'n' then return o[3], o[3] + 64
  elseif k == 's' then local e = P.entry(o[2]); if e then return o[4] + e.oy, o[4] + e.oy + e.h end end
  return 0, H
end
local function halves(self, gg)
  local ok, cut = true, self.h // 2
  for part = 1, 2 do
    local from, n = part == 1 and 0 or cut, part == 1 and cut or self.h - cut
    local b = U.band(self.slot .. (part == 1 and '' or '2'), self.y + from, n)
    local list, at = {}, 0
    for _i, q in ipairs(self.base) do          -- the strips that lie in this half
      local a, z = math.max(at, from), math.min(at + q[3], from + n)
      if z > a then list[#list + 1] = { q[1], q[2] + a - at, z - a } end
      at = at + q[3]
    end
    if at ~= self.h then error('strips of ' .. at .. ' rows for ' .. self.h) end
    b.base, b.pens, b.part = list, self.pens, true
    for _i, o in ipairs(self.ops) do
      local y0, y1 = reach(o)
      if y1 >= b.y and y0 <= b.y + n then b.ops[#b.ops + 1] = o end
    end
    if not b:draw(gg) then ok = false end
  end
  return ok
end
function B:draw(gg)
  if self.bone then self.base = U.Lk.sheet(self.top, self.feet) end
  if self.base and self.h > 420 and not self.part then
    local ok = halves(self, gg)
    if self.bone then flush() end
    return ok
  end
  local parts, x0 = { self.y, self.h, self.x }, self.x
  for _i, o in ipairs(self.base or {}) do parts[#parts + 1] = 'u' .. table.concat(o, ',') end
  for _i, o in ipairs(self.ops) do parts[#parts + 1] = table.concat(o, ',') end
  local y0 = self.y
  local key = table.concat(parts, ';')
  local function build()
    if kept[key] then return kept[key] end
    local cv
    if self.raw then cv = R.from(self.raw)
    elseif self.base then
      local l = {}
      for i, q in ipairs(self.base) do l[i] = { U.strip(q[1]), q[2], q[3] } end
      cv = R.from(R.stack(self.w, l))
      if cv.h ~= self.h then error('strips of ' .. cv.h .. ' rows for ' .. self.h) end
    else cv = R.blank(self.w, self.h) end
    for _i, o in ipairs(self.ops) do
      local k = o[1]
      if k == 'r' then R.rect(cv, o[2] - x0, o[3] - y0, o[4], o[5])
      elseif k == 'f' then R.frame(cv, o[2] - x0, o[3] - y0, o[4], o[5], o[6], o[7])
      elseif k == 'd' then R.disc(cv, o[2] - x0, o[3] - y0, o[4], o[5] == 1)
      elseif k == 'n' then throw(cv, o[2] - x0, o[3] - y0, o[4], o[5])
      elseif k == 's' then local s, e = P.bytes(o[2]); R.stamp(cv, s, e, o[3] - x0, o[4] - y0)
      elseif k == 'o' then -- it is there already
      elseif k == 'k' then for _k, p in ipairs(self.pens[o[3]]) do local q = {}; for i = 1, #p, 2 do q[i], q[i + 1] = p[i] - x0, p[i + 1] - y0 end; R.stroke(cv, q, o[4], o[5] == 1) end
      else local x = placed(o); if x then R.write(cv, o[2], x - x0, o[4] - y0, o[5], o[8] == 1) end end
    end
    local b = R.bmp(cv)
    if self.h <= 130 and not self.raw then
      kept[key] = b; order[#order + 1] = key
      if #order > 7 then kept[table.remove(order, 1)] = nil end
    end
    return b
  end
  if P.show(gg, self.slot, key, x0, y0, build) then
    for _i, o in ipairs(self.ops) do if o[1] == 't' and not placed(o) and o[4] >= y0 and o[4] < y0 + self.h then plain_text(gg, o) end end
    if self.bone then flush() end
    return true
  end
  for _i, o in ipairs(self.ops) do
    local k = o[1]
    if k == 'r' then gg:rect(o[2], o[3], o[4], o[5], { fill = true })
    elseif k == 'f' then gg:rect(o[2], o[3], o[4], o[5], { line_width = o[7] > 3 and 4 or 1 })
    elseif k == 'd' then gg:circle(o[2], o[3], o[4] // 2, { fill = true, color = o[5] == 1 and 0 or 1 })
    elseif k == 's' or k == 'k' or k == 'o' then -- a small picture: nothing is lost without it
    elseif self.part and ((k == 'n' and o[3] or o[4]) < y0 or (k == 'n' and o[3] or o[4]) >= y0 + self.h) then      -- the other half has it
    elseif k == 'n' then
      local d = o[5] == 1 and 24 or 31
      gg:circle(o[2] + d, o[3] + d, d, { line_width = o[5] == 1 and 5 or 2 })
      gg:text(o[2] + d - 6 * #tostring(o[4]), o[3] + d - 11, tostring(o[4]), { font = kit.font('small') })
    else plain_text(gg, o) end
  end
  if self.bone then flush() end
  return false
end
-- all that is under a heading, or under the picture that ends at `top`: a sheet of bone. On the plain page only from y down.
-- It goes down before any picture or circle that lies on it
function U.sheet(y, top)
  if not U.look then return U.band('page', y, H - y) end
  local b = U.band('page', top or U.TOP, H - (top or U.TOP))
  b.bone, b.top, b.feet = true, top or U.TOP, 0
  return b
end

------------------------------------------------------------------ parts of a page
U.TOP = 46                                    -- first row under the heading
U.FOOT = 712                                  -- top of the buttons at the bottom
function U.head(gg, title, note, menu)
  if U.look then U.Lk.head(gg, title, note or '', menu); U.wait = {} return end
  local b = U.band('head', 0, U.TOP)
  b:rect(0, 40, W, 3); b:rect(0, 44, W, 1)
  b:write(26, 16, 29, title)
  if menu then for k = 0, 2 do b:rect(446, 14 + k * 7, 20, 2) end end
  b:draw(gg)
  if note and note ~= '' then U.right(gg, menu and 432 or 464, 8, note, BODY) end
  if menu then U.hit(0, 0, W, U.TOP, menu) end
end
-- buttons in a row: { { label, fn, heavy, grow, sub }, .. }
function U.buttons(b, list, y, h, x, w, gap)
  if U.look and b.bone then
    if y >= U.FOOT - 2 then b.feet = #list; U.Lk.foot(b, list) return {} end
    x, w = x or U.l, w or U.w
  end
  x, w, gap, h = x or 16, w or 448, gap or 12, h or 54
  local grow, room = 0, w - gap * (#list - 1)
  for _i, k in ipairs(list) do grow = grow + (k[4] or 1) end
  local at, sum = x, 0
  local subs = {}
  for i, k in ipairs(list) do
    sum = sum + (k[4] or 1)
    local right = x + room * sum // grow + gap * (i - 1)
    if type(right) == 'number' then right = math.floor(right) end
    local bw = right - at
    if k[3] then b:frame(at, y, bw, h, 2, 5) else b:frame(at, y, bw, h, 1, 3) end
    b:write(26, at, y + h // 2 + (k[5] and -3 or 9), k[1], 'c', bw)
    if (R.width(26, k[1]) or 0) > bw - 10 then U.long = k[1] end      -- the tests look at this
    if k[5] then subs[#subs + 1] = { at, y + h // 2 + 1, bw, k[5] } end
    U.hit(at, y, bw, h, k[2])
    at = right + gap
  end
  return subs
end
function U.subs(gg, subs) for _i, s in ipairs(subs) do U.mid(gg, s[1], s[2], s[3], s[4], BODY) end end
-- one frame in a set where one is chosen
function U.pick(b, x, y, w, h, label, on, fn, size)
  local t = on and 5 or 1
  b:frame(x, y, w, h, t, t)
  if label then b:write(size or 26, x, y + h // 2 + 9, label, 'c', w) end
  U.hit(x, y, w, h, fn)
end
-- a note about how something is done: a bar, a small heading, text. Returns its height
function U.note_h(s, w) return 28 + #U.wrap(s, w - 17) * U.pitch() end
function U.note(b, gg, x, y, w, s, title)
  local h = U.note_h(s, w)
  if U.look then b:rect(x, y + 1, 5, h - 2); b:rect(x + 1, y - 1, 3, h + 2) else b:rect(x, y, 5, h + 2) end
  b:write(26, x + 17, y + 20, title or 'How it is done')
  return function() U.para(gg, x + 17, y + 27, w - 17, s) end, h
end
return U
