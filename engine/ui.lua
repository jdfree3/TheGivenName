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

------------------------------------------------------------------ taps
function U.begin(gg) gg:clear(0); if not U.look then U.forget_strips() end; U.hits, U.holds = {}, {}; P.begin() end
function U.finish() P.sweep(); P.rest() end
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

local memo, nmemo = {}, 0
function U.reset() memo, nmemo = {}, 0 end
-- lines of s; the first `n1` lines are `less` narrower (they stand beside a cut initial)
function U.wrap(s, w, fname, less, n1)
  fname = fname or U.size
  local key = fname .. w .. '|' .. (less or 0) .. '|' .. s
  if memo[key] then return memo[key] end
  local f, out, line = kit.font(fname), {}, ''
  for word in U.q(s):gmatch('[^ ]+') do
    local cand = line == '' and word or (line .. ' ' .. word)
    local max = (less and #out < n1) and w - less or w
    if line ~= '' and kit.width(f, cand) > max then out[#out + 1] = line; line = word else line = cand end
  end
  if line ~= '' then out[#out + 1] = line end
  if nmemo > 60 then U.reset() end
  memo[key] = out; nmemo = nmemo + 1
  return out
end
-- the reader's line box is 20 px for small; centre it in our pitch
function U.line(gg, x, y, s, fname)
  fname = fname or U.size
  gg:text(x, y + (U.pitch(fname) - kit.line_h(fname)) // 2, s, { font = kit.font(fname) })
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
function B:disc(x, y, d, white) op(self, 'd', x, y, d, white and 1 or 0) end
-- a small die with a number on it: white and 62 across for one of yours, black and 48 across for one of theirs
function B:die(x, y, n, theirs) op(self, 'n', x, y, n, theirs and 1 or 0) end
local function throw(cv, x, y, n, theirs)
  local b, e = P.bytes(theirs and 'smallb' or 'smallw')
  if not b then return end
  R.stamp(cv, b, e, x, y)
  local d, z, s = theirs and 48 or 62, theirs and 26 or 32, tostring(n)
  local tx, ty = x + d // 2 - (R.width(z, s) or 0) // 2, y + d // 2 + (theirs and 8 or 11)
  for _i, q in ipairs({ { -2, 0 }, { 2, 0 }, { 0, -2 }, { 0, 2 }, { -3, 1 }, { 3, 1 } }) do R.write(cv, z, tx + q[1], ty + q[2], s, not theirs) end
  R.write(cv, z, tx, ty, s, theirs)
end

local function placed(o)
  local w = R.width(o[2], o[5])
  if not w then return nil end
  if o[6] == 'c' then return o[3] + (o[7] - w) // 2 elseif o[6] == 'r' then return o[3] - w end
  return o[3]
end
local PLAIN = { [26] = 'medium', [32] = 'large', [38] = 'large' }
local function plain_text(gg, o)
  local fname = PLAIN[o[2]] or 'medium'
  local f = kit.font(fname)
  local w = kit.width(f, o[5])
  local x = o[3]
  if o[6] == 'c' then x = x + (o[7] - w) // 2 elseif o[6] == 'r' then x = x - w end
  gg:text(x, o[4] - kit.line_h(fname) * 4 // 5, o[5], { font = f })
end
-- small bands that come back often (one a hero in a fight) are kept as bytes, ten at most: about 60 KB
local kept, order = {}, {}
local strips, nstrips = {}, {}                -- the last few stored strips, unpacked: about 40 KB, and only while the bone look is on
function U.forget_strips() if #nstrips > 0 then strips, nstrips = {}, {} end end
function U.forget_bands() kept, order = {}, {}; strips, nstrips = {}, {} end
function U.strip(name)
  local b = strips[name]
  if b then return b end
  b = P.bytes(name)
  strips[name] = b; nstrips[#nstrips + 1] = name
  if #nstrips > 6 then strips[table.remove(nstrips, 1)] = nil end
  return b
end
function B:draw(gg)
  local parts, x0 = { self.y, self.h, self.x }, self.x
  for _i, o in ipairs(self.base or {}) do parts[#parts + 1] = 'u' .. table.concat(o, ',') end
  for _i, o in ipairs(self.ops) do parts[#parts + 1] = table.concat(o, ',') end
  local y0 = self.y
  local key = table.concat(parts, ';')
  local function build()
    if kept[key] then return kept[key] end
    local cv
    if self.base then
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
      elseif k == 'n' then throw(cv, o[2] - x0, o[3] - y0, o[4], o[5] == 1)
      elseif k == 's' then local s, e = P.bytes(o[2]); R.stamp(cv, s, e, o[3] - x0, o[4] - y0)
      else local x = placed(o); if x then R.write(cv, o[2], x - x0, o[4] - y0, o[5], o[8] == 1) end end
    end
    local b = R.bmp(cv)
    if self.h <= 130 then
      kept[key] = b; order[#order + 1] = key
      if #order > 10 then kept[table.remove(order, 1)] = nil end
    end
    return b
  end
  if P.show(gg, self.slot, key, x0, y0, build) then
    for _i, o in ipairs(self.ops) do if o[1] == 't' and not placed(o) then plain_text(gg, o) end end
    return true
  end
  for _i, o in ipairs(self.ops) do
    local k = o[1]
    if k == 'r' then gg:rect(o[2], o[3], o[4], o[5], { fill = true })
    elseif k == 'f' then gg:rect(o[2], o[3], o[4], o[5], { line_width = o[7] > 3 and 4 or 1 })
    elseif k == 'd' then gg:circle(o[2], o[3], o[4] // 2, { fill = true, color = o[5] == 1 and 0 or 1 })
    elseif k == 's' then                         -- a small picture: nothing is lost without it
    elseif k == 'n' then
      local d = o[5] == 1 and 24 or 31
      gg:circle(o[2] + d, o[3] + d, d, { line_width = o[5] == 1 and 5 or 2 })
      gg:text(o[2] + d - 6 * #tostring(o[4]), o[3] + d - 11, tostring(o[4]), { font = kit.font('small') })
    else plain_text(gg, o) end
  end
  return false
end

------------------------------------------------------------------ parts of a page
U.TOP = 46                                    -- first row under the heading
U.FOOT = 712                                  -- top of the buttons at the bottom
function U.head(gg, title, note, menu)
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
  b:rect(x, y, 5, h + 2)
  b:write(26, x + 17, y + 20, title or 'How it is done')
  return function() U.para(gg, x + 17, y + 27, w - 17, s) end, h
end
return U
