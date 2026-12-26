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
local function header(w, h, size)
  return 'BM' .. le32(62 + size) .. le32(0) .. le32(62) .. le32(40) .. le32(w) .. le32(h) .. le16(1) .. le16(1)
    .. le32(0) .. le32(size) .. le32(2835) .. le32(2835) .. le32(2) .. le32(0) .. '\0\0\0\0\255\255\255\0'
end
-- stored strips laid under each other, without opening a row. list: { bytes, first row, rows }, from the top down
function R.stack(w, list)
  local rb, h, out = (w + 31) // 32 * 4, 0, {}
  for _i, q in ipairs(list) do h = h + q[3] end
  out[1] = header(w, h, rb * h)
  for i = #list, 1, -1 do
    local b, from, n = list[i][1], list[i][2], list[i][3]
    local tall, at = unpack('<I4', b, 23), unpack('<I4', b, 11)
    if unpack('<I4', b, 19) ~= w or from < 0 or from + n > tall then error('strip ' .. i .. ' of ' .. tall .. ' rows') end
    out[#out + 1] = b:sub(at + (tall - from - n) * rb + 1, at + (tall - from) * rb)
  end
  return table.concat(out)
end
function R.bmp(cv)
  local G, rb, rows, f = cv.G, cv.rb, cv.rows, fmt(cv.G)
  local out, n, none, spare = {}, 1, blank_row(rb), blank_row(rb - cv.G * 3)
  local size = rb * cv.h
  out[1] = header(cv.w, cv.h, size)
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

-- h rows of its left edge, w across (between 65 and 96), as a picture of its own
function R.edge(cv, y0, w, h)
  local out = { header(w, h, 12 * h) }
  for y = y0 + h - 1, y0, -1 do
    local r, at = cv.rows[y], cv.src and cv.at + (cv.h - 1 - y) * cv.rb
    out[#out + 1] = r and pack('>I3I3I3I3', r[1], r[2], r[3], r[4]) or cv.src:sub(at + 1, at + 12)
  end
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
local function groups(cv, y0, b, f, g, h, gx, sh)
  -- up to four groups a row, without a table for each: this is the busiest loop there is
  local up, G = 24 - sh, cv.G
  local i1, i2, i3, i4, i5 = gx + 1, gx + 2, gx + 3, gx + 4, gx + 5
  local rows, step = cv.rows, g * 6
  for k = 0, h - 1 do
    local y = y0 + k
    if y >= 0 and y < cv.h then
      local r = rows[y] or row(cv, y)
      local m1, c1, m2, c2, m3, c3, m4, c4 = unpack(f, b, 1 + k * step)
      if g == 3 then m4 = nil elseif g == 2 then m3 = nil elseif g == 1 then m2 = nil end -- unpack ends with a position
      -- the groups after shifting: mask and colour of five columns
      local M, C = m1 >> sh, c1 >> sh
      if M ~= 0 and i1 >= 1 and i1 <= G then r[i1] = (r[i1] & (WHITE ~ M)) | C end
      M, C = (m1 << up) & WHITE, (c1 << up) & WHITE
      if m2 then M = M | (m2 >> sh); C = C | (c2 >> sh) end
      if M ~= 0 and i2 >= 1 and i2 <= G then r[i2] = (r[i2] & (WHITE ~ M)) | C end
      if m2 then
        M, C = (m2 << up) & WHITE, (c2 << up) & WHITE
        if m3 then M = M | (m3 >> sh); C = C | (c3 >> sh) end
        if M ~= 0 and i3 >= 1 and i3 <= G then r[i3] = (r[i3] & (WHITE ~ M)) | C end
        if m3 then
          M, C = (m3 << up) & WHITE, (c3 << up) & WHITE
          if m4 then M = M | (m4 >> sh); C = C | (c4 >> sh) end
          if M ~= 0 and i4 >= 1 and i4 <= G then r[i4] = (r[i4] & (WHITE ~ M)) | C end
          if m4 then
            M = (m4 << up) & WHITE
            if M ~= 0 and i5 >= 1 and i5 <= G then r[i5] = (r[i5] & (WHITE ~ M)) | ((c4 << up) & WHITE) end
          end
        end
      end
    end
  end
end
function R.stamp(cv, b, e, x, y)
  if e.w > 4 then error('a figure of ' .. e.w .. ' groups') end
  x, y = x + e.ox, y + e.oy
  groups(cv, y, b, fmt(e.w * 2), e.w, e.h, x // 24, x % 24)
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
    g.all = 0                                  -- every bit that is used in some row, to know when half of a letter is empty
    if g.h > 0 then for i = 1, #hex // 6 do local v = tonumber(hex:sub(i * 6 - 5, i * 6), 16); g[i] = v; g.all = g.all | v end end
    f.made[c] = g
  end
  return g
end
-- the letters of a string as numbers, without asking the host for a utf8 library
local function letters(s)
  if not s:find('[\128-\255]') then return { s:byte(1, -1) } end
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
-- black letters (or white ones, on black) with their left edge at x and their feet on base. Most letters are no wider
-- than one group: those go down a column at a time, which is where nearly all the time of a page used to go
function R.write(cv, size, x, base, s, white)
  local f, pen = face(size), x * 16
  local rows, H, G = cv.rows, cv.h, cv.G
  for _p, c in ipairs(letters(s)) do
    local g = glyph(f, c)
    if g and g.h > 0 then
      local gx = pen // 16 + g.x
      local a, sh = gx // 24 + 1, gx % 24
      local up, n, y, h = 24 - sh, g.n, base + g.y, g.h
      if n == 1 and y >= 0 and y + h <= H and a >= 1 and a <= G then
        local b, k = a + 1, 1
        for q = y, y + h - 1 do if not rows[q] then row(cv, q) end end
        if sh == 0 or b > G or (g.all << up) & WHITE == 0 then
          if white then for q = y, y + h - 1 do local r = rows[q]; r[a] = r[a] | (g[k] >> sh); k = k + 1 end
          else for q = y, y + h - 1 do local r = rows[q]; r[a] = r[a] & (WHITE ~ (g[k] >> sh)); k = k + 1 end end
        elseif white then
          for q = y, y + h - 1 do local r, v = rows[q], g[k]; r[a] = r[a] | (v >> sh); r[b] = r[b] | ((v << up) & WHITE); k = k + 1 end
        else
          for q = y, y + h - 1 do local r, v = rows[q], g[k]; r[a] = r[a] & (WHITE ~ (v >> sh)); r[b] = r[b] & (WHITE ~ ((v << up) & WHITE)); k = k + 1 end
        end
      else
        local i, at = 1, a - 1
        for k = 0, h - 1 do
          local r = row(cv, y + k)
          for q = 1, n do
            local v = g[i]; i = i + 1
            if r and v ~= 0 then
              local e = at + q
              if white then
                if r[e] then r[e] = r[e] | (v >> sh) end
                if sh > 0 and r[e + 1] then r[e + 1] = r[e + 1] | ((v << up) & WHITE) end
              else
                if r[e] then r[e] = r[e] & (WHITE ~ (v >> sh)) end
                if sh > 0 and r[e + 1] then r[e + 1] = r[e + 1] & (WHITE ~ ((v << up) & WHITE)) end
              end
            end
          end
        end
      end
    end
    pen = pen + (f.adv[c] or 0)
  end
end
return R
