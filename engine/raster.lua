-- One bit pictures made or changed in Lua: rows of 24 bit groups, 1 is white. Rows are only opened when
-- something is drawn on them. Letters in our own face are stamped from f<size>.txt.
local P = require('pics')
local R = {}
local unpack, pack, floor = string.unpack, string.pack, math.floor
local WHITE = 0xFFFFFF

local FMT, BLANK = {}, {}
local function fmt(g) if not FMT[g] then FMT[g] = '>' .. string.rep('I3', g) end return FMT[g] end
local function blank_row(n) if not BLANK[n] then BLANK[n] = string.rep('\255', n) end return BLANK[n] end

-- a BMP row is a whole number of 32 bit words; the groups cover all of it but up to two spare bytes
local function shape(w, h) local rb = (w + 31) // 32 * 4; return { w = w, h = h, rb = rb, G = rb // 3, rows = {} } end
function R.blank(w, h) return shape(w, h) end
function R.from(b)
  local w, h = unpack('<I4', b, 19), unpack('<I4', b, 23)
  local cv = shape(w, h)
  cv.src, cv.at = b, unpack('<I4', b, 11)
  return cv
end
local function row(cv, y)
  local r = cv.rows[y]
  if r then return r end
  if y < 0 or y >= cv.h then return nil end
  local G = cv.G
  if cv.src then r = { unpack(fmt(G), cv.src, cv.at + (cv.h - 1 - y) * cv.rb + 1) }
    r[G + 1] = nil                             -- unpack also gives the next position
  else r = { unpack(fmt(G), blank_row(cv.rb)) }; r[G + 1] = nil end
  cv.rows[y] = r
  return r
end
R.row = row

local function le16(v) return pack('<I2', v) end
local function le32(v) return pack('<I4', v) end
function R.bmp(cv)
  local G, rb, rows, f = cv.G, cv.rb, cv.rows, fmt(cv.G)
  local out, n, none, spare = {}, 1, blank_row(rb), blank_row(rb - cv.G * 3)
  local size = rb * cv.h
  out[1] = 'BM' .. le32(62 + size) .. le32(0) .. le32(62) .. le32(40) .. le32(cv.w) .. le32(cv.h) .. le16(1) .. le16(1)
    .. le32(0) .. le32(size) .. le32(2835) .. le32(2835) .. le32(2) .. le32(0) .. '\0\0\0\0\255\255\255\0'
  local src, at = cv.src, cv.at
  local run                                    -- untouched rows of a stored picture are copied in one piece
  for y = cv.h - 1, 0, -1 do
    local r = rows[y]
    if r then
      if run then n = n + 1; out[n] = src:sub(at + (cv.h - 1 - run) * rb + 1, at + (cv.h - 1 - y) * rb); run = nil end
      n = n + 1; out[n] = pack(f, table.unpack(r, 1, G)) .. spare
    elseif src then run = run or y
    else n = n + 1; out[n] = none end
  end
  if run then n = n + 1; out[n] = src:sub(at + (cv.h - 1 - run) * rb + 1, at + cv.h * rb) end
  return table.concat(out)
end

------------------------------------------------------------------ shapes
local function span(cv, y, x0, x1, white)
  if x0 < 0 then x0 = 0 end
  if x1 >= cv.w then x1 = cv.w - 1 end
  if x1 < x0 then return end
  local r = row(cv, y)
  if not r then return end
  local i, j = x0 // 24 + 1, x1 // 24 + 1
  local a, b = WHITE >> (x0 % 24), WHITE ~ (WHITE >> (x1 % 24 + 1))
  if i == j then a = a & b end
  if white then
    r[i] = r[i] | a
    if i ~= j then for k = i + 1, j - 1 do r[k] = WHITE end; r[j] = r[j] | b end
  else
    r[i] = r[i] & (WHITE ~ a)
    if i ~= j then for k = i + 1, j - 1 do r[k] = 0 end; r[j] = r[j] & (WHITE ~ b) end
  end
end
R.span = span
function R.rect(cv, x, y, w, h, white) for k = y, y + h - 1 do span(cv, k, x, x + w - 1, white) end end
function R.frame(cv, x, y, w, h, side, cap)    -- side: thickness left and right, cap: top and bottom
  R.rect(cv, x, y, w, cap); R.rect(cv, x, y + h - cap, w, cap)
  for _i, a in ipairs({ x, x + w - side }) do    -- the two sides: the same bits in every row
    local g, sh = a // 24 + 1, a % 24
    if sh + side <= 24 and a >= 0 and a + side <= cv.w then
      local keep = WHITE ~ ((WHITE >> sh) & (WHITE ~ (WHITE >> (sh + side))))
      for k = y + cap, y + h - cap - 1 do local r = row(cv, k); if r then r[g] = r[g] & keep end end
    else for k = y + cap, y + h - cap - 1 do span(cv, k, a, a + side - 1) end end
  end
end
local HALF = {}                                -- half widths of a disc of diameter d, per row
local function half(d)
  local t = HALF[d]
  if not t then
    t = {}
    local rr = d / 2
    for k = 0, d - 1 do local dy = k + 0.5 - rr; t[k] = math.sqrt(math.max(0, rr * rr - dy * dy)) end
    HALF[d] = t
  end
  return t
end
function R.disc(cv, x, y, d, white)
  local t, y0 = half(d), floor(y - d / 2 + 0.5)
  for k = 0, d - 1 do local q = t[k]; span(cv, y0 + k, floor(x - q + 0.5), floor(x + q + 0.5) - 1, white) end
end

-- a round pen drawn along a path of points. While the path keeps going up or keeps going down, what it
-- covers in a row is one unbroken piece, so the rows are gathered and painted once for each such run
function R.stroke(cv, p, d, white)
  local n = #p
  local t, off, step = half(d), d / 2, math.max(1, math.sqrt(d))
  local lo, hi, top, bot, way, far = {}, {}, 1e9, -1e9, 0, p[2]
  local function flush()
    for y = top, bot do
      local l = lo[y]
      if l then span(cv, y, floor(l + 0.5), floor(hi[y] + 0.5) - 1, white) end
    end
    lo, hi, top, bot = {}, {}, 1e9, -1e9
  end
  local function disc(x, y)
    local a = floor(y - off + 0.5)
    if a < top then top = a end
    if a + d - 1 > bot then bot = a + d - 1 end
    for r = 0, d - 1 do
      local q, k = t[r], a + r
      local l = lo[k]
      if not l then lo[k] = x - q; hi[k] = x + q
      else
        if x - q < l then lo[k] = x - q end
        if x + q > hi[k] then hi[k] = x + q end
      end
    end
  end
  disc(p[1], p[2])
  for i = 3, n - 1, 2 do
    local x0, y0, x1, y1 = p[i - 2], p[i - 1], p[i], p[i + 1]
    local dy = y1 - far                        -- a wobble of a pixel and a half is not a turn
    if way == 0 then if dy > 1.5 then way = 1; far = y1 elseif dy < -1.5 then way = -1; far = y1 end
    elseif dy * way > 0 then far = y1
    elseif dy * way < -1.5 then flush(); way = -way; far = y1; disc(x0, y0) end
    local k = math.max(1, floor(math.max(math.abs(x1 - x0), math.abs(y1 - y0)) / step + 0.6))
    for s = 1, k do disc(x0 + (x1 - x0) * s / k, y0 + (y1 - y0) * s / k) end
  end
  flush()
end

-- a masked figure (tools/packer.py): rows of groups, mask then colour. x, y: its frame's top left
function R.stamp(cv, b, e, x, y, flip)
  local g, G = e.w, cv.G
  local f = fmt(g * 2)
  x, y = x + e.ox, y + e.oy
  local gx, sh = x // 24, x % 24
  local up = 24 - sh
  for k = 0, e.h - 1 do
    local r = row(cv, y + k)
    if r then
      local v = { unpack(f, b, k * g * 6 + 1) }
      for i = 1, g do
        local m, c = v[2 * i - 1], v[2 * i]
        if m ~= 0 then
          local at = gx + i
          if at >= 1 and at <= G then r[at] = (r[at] & (WHITE ~ (m >> sh))) | (c >> sh) end
          if sh > 0 and at >= 0 and at < G then
            local m2 = (m << up) & WHITE
            if m2 ~= 0 then r[at + 1] = (r[at + 1] & (WHITE ~ m2)) | ((c << up) & WHITE) end
          end
        end
      end
    end
  end
end

------------------------------------------------------------------ letters
local FACE = {}
local function face(size)
  local f = FACE[size]
  if f then return f end
  f = { raw = {}, adv = {}, made = {} }
  P.each('f' .. size .. '.txt', function(l)
    local c, a, rest = l:match('^(%d+)\t(%d+)\t(.*)$')
    if c then local n = tonumber(c); f.adv[n] = tonumber(a); f.raw[n] = rest end
  end)
  if not f.adv[65] then error('letters ' .. size) end
  FACE[size] = f
  return f
end
function R.forget() FACE = {} end
local function glyph(f, c)
  local g = f.made[c]
  if g == nil then
    local raw = f.raw[c]
    if not raw then f.made[c] = false; return false end
    local x, y, n, h, hex = raw:match('^(%-?%d+)\t(%-?%d+)\t(%d+)\t(%d+)\t(%x*)$')
    g = { x = tonumber(x), y = tonumber(y), n = tonumber(n), h = tonumber(h) }
    if g.h > 0 then for i = 1, #hex // 6 do g[i] = tonumber(hex:sub(i * 6 - 5, i * 6), 16) end end
    f.made[c] = g
  end
  return g
end
-- the letters of a string as numbers, without asking the host for a utf8 library
local function letters(s)
  local o = {}
  for c in s:gmatch('[\0-\127\194-\244][\128-\191]*') do
    local a, b, d, e = c:byte(1, 4)
    if not b then o[#o + 1] = a
    elseif not d then o[#o + 1] = (a % 32) * 64 + b % 64
    elseif not e then o[#o + 1] = ((a % 16) * 64 + b % 64) * 64 + d % 64
    else o[#o + 1] = 65533 end
  end
  return o
end
R.letters = letters
-- width in pixels, or nil when a letter is missing
function R.width(size, s)
  local f, w = face(size), 0
  for _p, c in ipairs(letters(s)) do
    local a = f.adv[c]
    if not a then return nil end
    w = w + a
  end
  return (w + 15) // 16
end
-- black letters with their left edge at x and their feet on base
function R.write(cv, size, x, base, s)
  local f, pen = face(size), x * 16
  for _p, c in ipairs(letters(s)) do
    local g = glyph(f, c)
    if g and g.h > 0 then
      local gx = pen // 16 + g.x
      local at, sh = gx // 24, gx % 24
      local up, n, i, y = 24 - sh, g.n, 1, base + g.y
      for k = 0, g.h - 1 do
        local r = row(cv, y + k)
        for q = 1, n do
          local v = g[i]; i = i + 1
          if r and v ~= 0 then
            local a = at + q
            if r[a] then r[a] = r[a] & (WHITE ~ (v >> sh)) end
            if sh > 0 and r[a + 1] then r[a + 1] = r[a + 1] & (WHITE ~ ((v << up) & WHITE)) end
          end
        end
      end
    end
    pen = pen + (f.adv[c] or 0)
  end
end
return R
