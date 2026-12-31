-- Drawing on a mask with a finger. A stroke is a pen and a path in the 400 by 400 front view. The same
-- path is bent onto each way the head can be held by a 17 by 17 map, and inked into that picture.
local P, R, U, H = require('pics'), require('raster'), require('ui'), require('host')
local BEND = require('bend')                   -- made by tools/packer.py
local K = { PEN = { 8, 13, 24 }, THIN = { 3, 4, 8 }, live = true, max = 400, stats = nil }
local floor = math.floor

------------------------------------------------------------------ strokes as text, for the save and the six ready marks
local DIG = '0123456789abcdefghijklmnopqrstuvwxyz'
local function b36(v) v = math.max(0, math.min(1295, floor(v + 0.5))); return DIG:sub(v // 36 + 1, v // 36 + 1) .. DIG:sub(v % 36 + 1, v % 36 + 1) end
function K.encode(list)
  local out = {}
  for _i, s in ipairs(list) do
    local t = { tostring(s.w) }
    for _k, v in ipairs(s.p) do t[#t + 1] = b36(v) end
    out[#out + 1] = table.concat(t)
  end
  return table.concat(out, '.')
end
function K.decode(str)
  local out = {}
  for one in (str or ''):gmatch('[^%.]+') do
    local w, p = tonumber(one:sub(1, 1)), {}
    for c in one:sub(2):gmatch('%w%w') do p[#p + 1] = tonumber(c, 36) end
    if w and w >= 1 and w <= 3 and #p >= 2 and #p % 2 == 0 then out[#out + 1] = { w = w, p = p } end
  end
  return out
end
function K.points(list) local n = 0; for _i, s in ipairs(list) do n = n + #s.p // 2 end return n end
function K.mark(i) return K.decode(BEND.marks[i]) end

------------------------------------------------------------------ the map from the front view to a tilt
local maps, nmaps = {}, 0
local function map(who, tilt)
  local key = who .. tilt
  if not maps[key] then
    local g = {}
    for v in BEND[key]:gmatch('%-?%d+') do g[#g + 1] = tonumber(v) / 10 end
    if nmaps >= 2 then maps, nmaps = {}, 0 end -- two at most are kept: about 9 KB each
    maps[key] = g; nmaps = nmaps + 1
  end
  return maps[key]
end
local function bend(g, x, y)
  x, y = math.min(math.max(x / 25, 0), 15.999), math.min(math.max(y / 25, 0), 15.999)
  local i, j = floor(x), floor(y)
  local a, b = x - i, y - j
  local q = (j * 17 + i) * 2 + 1
  local r = q + 34
  local u = (g[q] * (1 - a) + g[q + 2] * a) * (1 - b) + (g[r] * (1 - a) + g[r + 2] * a) * b
  local v = (g[q + 1] * (1 - a) + g[q + 3] * a) * (1 - b) + (g[r + 1] * (1 - a) + g[r + 3] * a) * b
  return u, v
end
K.bend = function(who, tilt, x, y) return bend(map(who, tilt), x, y) end

-- through the middles of the pieces, so that corners made by a coarse finger path are rounded
local function smooth(p)
  local n = #p
  if n < 6 then return p end
  local o = { p[1], p[2] }
  local ax, ay = p[1], p[2]
  for i = 3, n - 3, 2 do
    local cx, cy = p[i], p[i + 1]
    local bx, by = (cx + p[i + 2]) / 2, (cy + p[i + 3]) / 2
    if i == n - 3 then bx, by = p[n - 1], p[n] end
    o[#o + 1] = (ax + 2 * cx + bx) / 4; o[#o + 1] = (ay + 2 * cy + by) / 4
    o[#o + 1] = bx; o[#o + 1] = by
    ax, ay = bx, by
  end
  return o
end
K.smooth = smooth

------------------------------------------------------------------ inside the mask
local rims = {}
local function rim(who)
  local r = rims[who]
  if r then return r end
  local p = {}
  for v in BEND[who .. 'rim']:gmatch('%-?%d+') do p[#p + 1] = tonumber(v) end
  r = { x = p[1], y = p[2] }                   -- the middle, then 72 distances round it
  for i = 1, 72 do r[i] = p[i + 2] end
  rims[who] = r
  return r
end
function K.inside(who, x, y, pen)
  local r = rim(who)
  local dx, dy = x - r.x, y - r.y
  local a = math.atan(dy, dx) / (2 * math.pi) * 72 % 72
  local i = floor(a)
  local f = a - i
  local d = r[i + 1] * (1 - f) + r[(i + 1) % 72 + 1] * f
  return dx * dx + dy * dy < (d - pen / 2 - 1) ^ 2
end

------------------------------------------------------------------ pictures with ink on them
-- slot, picture, tilt, strokes and their version number. Falls back to the bare picture
-- strokes as they lie on a portrait of 180 by 210. zoom: for a smaller one
function K.bent(who, tilt, list, zoom)
  local g, bent, far = map(who, tilt), {}, zoom and 25 or 9
  for i, s in ipairs(list) do
    local q, o = smooth(s.p), {}
    local n, m = 0, #q
    for k = 1, m, 2 do                         -- at this size points nearer than 3 px say nothing
      local u, v = bend(g, q[k], q[k + 1])
      if n == 0 or k == m - 1 or (u - o[n - 1]) ^ 2 + (v - o[n]) ^ 2 >= far then o[n + 1] = u; o[n + 2] = v; n = n + 2 end
    end
    if zoom then for k = 1, n do o[k] = o[k] * zoom end end
    bent[i] = o
  end
  return bent
end
-- over: something fixed to the mask, which lies on top of the ink. It is stored in pieces of 96: pr1l0, pr1l1
local function lay(cv, over)
  for i = 0, 3 do
    if not P.entry(over .. i) then return end
    local b, e = P.bytes(over .. i)
    R.stamp(cv, b, e, 0, 0)
  end
end
-- under: a mouth, which is cut into the mask before anybody draws on it. The first of the five is in the picture already
function K.portrait(gg, slot, who, pic, tilt, x, y, list, ver, over, under)
  if #list == 0 and not over and not under then return P.pic(gg, slot, pic, x, y) end
  return P.show(gg, slot, pic .. tilt .. ver .. (over or '') .. (under or ''), x, y, function()
    local cv = R.from((P.bytes(pic)))
    if under then lay(cv, under) end
    local bent = K.bent(who, tilt, list)
    for i, s in ipairs(list) do R.stroke(cv, bent[i], K.THIN[s.w] + 3, true) end
    for i, s in ipairs(list) do R.stroke(cv, bent[i], K.THIN[s.w]) end
    if over then lay(cv, over) end
    return R.bmp(cv)
  end)
end

------------------------------------------------------------------ the board you draw on
-- o: who, pic, over, under, x, y, list, ver, w (pen), changed() when a stroke is finished or taken back
local D = {}
D.__index = D
function K.board(o) o.ver = o.ver or 1; return setmetatable(o, D) end
local function front(b)
  local name = b.pic .. (b.over or '') .. (b.under or '')
  if b.base_name ~= name then
    b.base, b.base_name, b.done, b.done_n = (P.bytes(b.pic)), name, nil, 0
    if b.over or b.under then
      local cv = R.from(b.base)
      if b.under then lay(cv, b.under) end
      if b.over then lay(cv, b.over) end
      b.base = R.bmp(cv)
    end
  end
  -- finished strokes are kept in the picture; only new ones are added to it
  if not b.done or b.done_n > #b.list or b.stale then b.done, b.done_n, b.stale = b.base, 0, nil end
  if b.done_n < #b.list then
    b.last, b.last_n = b.done, b.done_n        -- one step back is kept, for Undo
    local cv = R.from(b.done)
    for i = b.done_n + 1, #b.list do R.stroke(cv, smooth(b.list[i].p), K.PEN[b.list[i].w]) end
    if b.over then lay(cv, b.over) end         -- ink does not take on it
    b.done, b.done_n = R.bmp(cv), #b.list
  end
  return b.done
end
function D:draw(gg)
  local ok = P.show(gg, 'front', self.pic .. self.ver .. (self.over or '') .. (self.under or ''), self.x, self.y, function() return front(self) end)
  if not ok then gg:circle(self.x + 200, self.y + 200, 190, { line_width = 1 }) end
  local c = self.cur
  if c and (K.live or not ok) then
    local p, w, n = c.p, K.PEN[c.w], #c.p
    gg:circle(self.x + p[1], self.y + p[2], w // 2, { fill = true })
    for a = 1, n - 2, 118 do
      local o = {}
      for k = a, math.min(n, a + 119), 2 do o[#o + 1] = self.x + p[k]; o[#o + 1] = self.y + p[k + 1] end
      if #o >= 4 then gg:polyline(o, { line_width = w }) end
    end
    if n > 2 then gg:circle(self.x + p[n - 1], self.y + p[n], w // 2, { fill = true }) end
  end
  if not ok then
    for _i, s in ipairs(self.list) do
      local o = {}
      for k = 1, #s.p, 2 do o[k], o[k + 1] = self.x + s.p[k], self.y + s.p[k + 1] end
      if #o >= 4 then gg:polyline(o, { line_width = K.PEN[s.w] }) else gg:circle(o[1], o[2], K.PEN[s.w] // 2, { fill = true }) end
    end
  end
end
local function finish(b)
  local c = b.cur
  b.cur = nil
  if c then b.list[#b.list + 1] = c; b.ver = b.ver + 1; if b.changed then b.changed(b) end end
end
function D:touch()                             -- the strokes were set from outside
  self.stale = true; self.last = nil; self.ver = self.ver + 1
end
function D:undo()
  local n = #self.list
  if n == 0 then return end
  self.list[n] = nil
  if self.last and self.last_n == n - 1 and self.done_n == n and not self.stale then
    self.done, self.done_n, self.last = self.last, n - 1, nil
    self.ver = self.ver + 1
  else self:touch() end
  if self.changed then self.changed(self) end
end
function D:wipe() for i = #self.list, 1, -1 do self.list[i] = nil end self:touch(); if self.changed then self.changed(self) end end
function D:set(list) for i = #self.list, 1, -1 do self.list[i] = nil end for i, s in ipairs(list) do self.list[i] = s end self:touch() end

-- true when the event was ours
function D:pointer(ev)
  local x, y = floor((ev.x or 0) - self.x + 0.5), floor((ev.y or 0) - self.y + 0.5)
  local ph = ev.phase
  local st = K.stats
  if ph == 'down' then
    if x < 0 or x >= 400 or y < 0 or y >= 400 then return false end
    self.held = true
    if st then st.downs = st.downs + 1; st.last = H.now() end
  elseif not self.held then return false end
  if st and ph == 'move' then
    local t = H.now()
    st.moves = st.moves + 1
    local gap = t - (st.last or t)
    if gap > st.gap then st.gap = gap end
    st.time = st.time + gap; st.last = t
  end
  if ph == 'down' or ph == 'move' or ph == 'hold' or ph == 'up' then
    local w = self.w or 2
    local full = K.points(self.list) + (self.cur and #self.cur.p // 2 or 0) >= K.max
    if full and ph == 'down' and self.dry then self.dry(self) end
    if not full and K.inside(self.who, x, y, K.PEN[w]) then
      local c = self.cur
      if not c then if ph ~= 'up' then self.cur = { w = w, p = { x, y } }; self.fresh = true end
      else
        local n = #c.p
        local dx, dy = x - c.p[n - 1], y - c.p[n]
        if dx * dx + dy * dy >= 49 or (ph == 'up' and dx * dx + dy * dy >= 9) then c.p[n + 1] = x; c.p[n + 2] = y; self.fresh = true end
      end
    elseif self.cur then finish(self); H.refresh(false) end
  end
  if ph == 'up' then
    self.held = false
    local had = self.cur
    finish(self)
    H.dirty = true
    if had then H.refresh(false) end
  elseif self.fresh and K.live and not H.owed() then self.fresh = false; H.refresh(false, true) end
  return true
end
return K
