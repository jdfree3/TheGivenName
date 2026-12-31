-- Cutting a mask, drawing on it and naming it: four screens. The words come from the page's tags.
local P, U, H, K, B, R = require('pics'), require('ui'), require('host'), require('ink'), require('book'), require('raster')
local M = {}
local EYES = { 'Slit', 'Round', 'Low', 'Wide' }
-- what can be fixed to it. Nobody else in either game may wear one of these (sealed/workshop/art/props.py)
local PROPS = { 'A starfish', 'A whelk', 'Coral', 'Bone hooks', 'An urchin', 'A fork' }
M.PROPS = PROPS
-- five mouths: straight, round, up at the ends, down at the ends, five cuts. The first is in the pictures (sealed/workshop/art/mouths.py)
local function mouth(view) return B.S.mouth > 1 and 'mo' .. B.S.mouth .. view or nil end
local function prop(view) return B.S.prop > 0 and 'pr' .. B.S.prop .. view or nil end
local SIX = { 'Thumb', 'Ladder', 'Rain', 'Two tides', 'Fishbone', 'Button' }
local pen, six, said, board = 2, false, nil, nil
local asked = false                             -- the keyboard was offered once; nobody has to type

function M.leave() board = nil; said = nil; six = false end
local function strokes() return board and board.list or K.decode(B.S.ink) end
local list, listver, listink = {}, 0, nil
local function kept()                          -- the strokes for portraits, decoded once per change
  if listink ~= B.S.ink then list, listink, listver = K.decode(B.S.ink), B.S.ink, listver + 1 end
  return list, listver
end
M.kept = kept
function M.face(gg, slot, tilt, x, y)
  local l, v = kept()
  local view = ({ level = 'l', up = 'u', down = 'd' })[tilt]
  if not K.portrait(gg, slot, 'you', 'm' .. view .. (B.S.eyes - 1), tilt, x, y, l, v, prop(view), mouth(view)) then gg:rect(x, y, 180, 210, { line_width = 1 }) end
end

-- the same on the small mask in a fight, which was cut 3 px from the edge of its picture
local tiny, tinyver
function M.small(b, x, y)
  local l, v = kept()
  local on, cut = prop('s'), mouth('s')
  if cut then b:stamp(cut, x, y) end
  if #l == 0 then if on then b:stamp(on, x, y) end return end
  if tinyver ~= v then tiny, tinyver = K.bent('you', 'level', l, .4), v end
  local o = {}
  for i, p in ipairs(tiny) do local q = {}; for k = 1, #p, 2 do q[k], q[k + 1] = p[k] + x + 3, p[k + 1] + y + 3 end; o[i] = q end
  b:pen('w' .. v, o, 5, true); b:pen('b' .. v, o, 2)
  if on then b:stamp(on, x, y) end
end

-- and on the figure on the board, where the head is. x, y: where its picture begins. Without anything to draw on: what it is
local HEADS
function M.worn(cv, figure, look, right, x, y)
  local n = B.S.prop
  if not cv then return n end
  if n < 1 then return end
  HEADS = HEADS or require('heads')
  local at = (tonumber(look:sub(1, 1)) * 10 + tonumber(look:sub(2))) * 4 + (right and 3 or 1)
  local a, b = HEADS.at:byte(at, at + 1)
  local i = (n - 1) * 4 + (right and 3 or 1)
  local d, e = figure('wn' .. n .. (right and 'r' or ''))
  R.stamp(cv, d, e, x + a - 32 + HEADS.worn[i], y + b - 32 + HEADS.worn[i + 1])
end

local S = {}
function S.eyes(gg, p, o)
  U.head(gg, p.title, p.note, o.menu)
  local top, w = U.y + 10, U.r - 212
  local y = U.para(gg, 212, top, w, p.tag.a) + 8
  U.para(gg, 212, y, w, p.tag.b)
  y = U.para(gg, U.l, top + 218, U.w, p.tag.c) + 6
  local b, late = U.sheet(y), nil
  for i = 1, 4 do U.pick(b, U.l + (i - 1) * (U.w + 8) // 4, y, U.w // 4 - 6, 42, EYES[i], B.S.eyes == i, function() if B.S.eyes == i then return false end B.S.eyes = i end) end
  y = y + 42 + 6
  for i = 1, 5 do
    local e, x, w = P.entry('mo' .. i .. 'i'), U.l + (i - 1) * (U.w + 6) // 5, U.w // 5 - 5
    U.pick(b, x, y, w, 46, not e and tostring(i) or nil, B.S.mouth == i, function() if B.S.mouth == i then return false end B.S.mouth = i end)
    if e then b:stamp('mo' .. i .. 'i', x + (w - 60) // 2, y + 6) end
  end
  y = y + 46 + 8
  local ask, on = y, B.S.prop
  if on > 0 then b:write(26, U.r, y + 19, PROPS[on], 'r') end
  y = y + 30
  for i = 1, 6 do
    local e, x, w = P.entry('pr' .. i .. 'i'), U.l + (i - 1) * (U.w + 6) // 6, U.w // 6 - 5
    U.pick(b, x, y, w, 62, not e and PROPS[i]:sub(-4) or nil, on == i, function() B.S.prop = on == i and 0 or i end)
    if e then b:stamp('pr' .. i .. 'i', x + (w - 64) // 2, y + 2) end
  end
  y = y + 62 + 10
  if B.set.lessons then local h; late, h = U.note(b, gg, U.l, y, U.w, p.tag.note); y = y + h + 10 end
  b:rect(U.l, y, U.w, 3)
  local y2 = y + 8
  U.buttons(b, { { p.turn.label, function() return o.go(p.turn.go) end, true } }, U.FOOT)
  b:draw(gg)
  M.face(gg, 'mask', 'level', U.l, top + 2)
  U.para(gg, U.l, ask, U.w, p.tag.e)
  U.para(gg, U.l, y2, U.w, p.tag.d)
  if late then late() end
end

local function fy() return U.look and 126 or 114 end      -- where the big mask begins
local function save_ink(b) B.S.ink = K.encode(b.list) end
function M.front()
  if not board or board.y ~= fy() then
    board = K.board({ who = 'you', x = 40, y = fy(), list = K.decode(B.S.ink) })
    board.changed = function(b) said = nil; save_ink(b); if #b.list == 0 then B.S.mark = '' end end
    board.dry = function() if said ~= 'dry' then said = 'dry'; H.refresh(false) end end
  end
  board.pic, board.w, board.over, board.under = 'mf' .. (B.S.eyes - 1), pen, prop('f'), mouth('f')
  return board
end
function S.draw(gg, p, o)
  U.head(gg, p.tag.head, p.note, o.menu)
  U.para(gg, U.l, U.y + 8, U.w, said and p.tag[said] or p.tag.a)
  local d = M.front()
  local y = fy() + 400 + 8
  local b, late = U.sheet(y), nil
  local x0 = U.l
  for i, dia in ipairs({ 8, 13, 24 }) do
    U.pick(b, x0 + (i - 1) * 71, y, 64, 48, nil, pen == i, function() if pen == i then return false end pen = i end)
    b:disc(x0 + (i - 1) * 71 + 32, y + 24, dia)
  end
  U.pick(b, U.r - 210, y, 101, 48, 'Undo', false, function() if #d.list == 0 then return false end d:undo() end)
  U.pick(b, U.r - 101, y, 101, 48, 'Wipe', false, function() if #d.list == 0 and not said then return false end d:wipe(); said = nil end)
  y = y + 58
  if six then
    for i = 1, 6 do
      local c, r = (i - 1) % 3, (i - 1) // 3
      U.pick(b, x0 + c * (U.w + 7) // 3, y + r * 50, U.w // 3 - 5, 44, SIX[i], false, function()
        d:set(K.mark(i)); save_ink(d); said = 'k' .. i; B.S.mark = SIX[i]:lower()
      end)
    end
  elseif B.set.lessons then late = (U.note(b, gg, U.l, y, U.w, p.tag.note)) end
  U.buttons(b, { { 'Back', function() M.leave(); return o.go('01') end }, { 'Use hers', function() six = not six end, false, 1.2 },
    { p.turn.label, function()
      if #d.list == 0 then said = 'none' return end
      M.leave(); return o.go(p.turn.go)
    end, true, 1.2 } }, U.FOOT)
  b:draw(gg)
  d:draw(gg)
  if late then late() end
end

function S.name(gg, p, o)
  U.head(gg, p.tag.head, p.note, o.menu)
  local top = U.y + 10
  local y = top
  for _i, k in ipairs({ 'a', 'b', 'c' }) do y = U.para(gg, 212, y, U.r - 212, p.tag[k]) + 8 end
  local low = U.look and 24 or 0
  local b, late = U.sheet(284), nil
  if B.S.mark ~= '' then b:write(38, U.l + 4, 326 + low, B.S.mark) end
  b:rect(U.l, 340 + low, U.w, 3)
  U.hit(U.l, 278 + low, U.w, 74, o.word)
  if B.set.lessons then late = (U.note(b, gg, U.l, 366 + low, U.w, p.tag.note)) end
  U.buttons(b, { { 'Not yet', function() return o.go('02') end }, { p.turn.label, function()
    if B.S.mark == '' and not asked then asked = true; return o.word() end
    asked = false
    return o.go(p.turn.go)
  end, true, 2 } }, U.FOOT)
  b:draw(gg)
  M.face(gg, 'mask', 'level', U.l, top + 2)
  if late then late() end
end

function S.out(gg, p, o)
  U.head(gg, p.tag.head, p.note, o.menu)
  local y = U.para(gg, U.l, U.y + 12, U.w, p.tag.a) + 10
  y = U.para(gg, U.l, y, U.w, p.tag.b) + 14
  local fy = y
  y = y + 214
  local b, late = U.sheet(y), nil
  local w, x2 = U.w // 2 - 8, U.l + U.w // 2 + 8
  b:rect(U.l, y, w, 3); b:rect(x2, y, w, 3)
  b:write(26, U.l, y + 29, 'Up', 'c', w); b:write(26, x2, y + 29, 'Down', 'c', w)
  if B.set.lessons then late = (U.note(b, gg, U.l, y + 52, U.w, p.tag.note)) end
  U.buttons(b, { { 'Back', function() return o.go('03') end }, { p.turn.label, function() return o.go(p.turn.go) end, true, 2 } }, U.FOOT)
  b:draw(gg)
  M.face(gg, 'mask', 'up', U.l + (w - 180) // 2, fy)
  M.face(gg, 'mask2', 'down', x2 + (w - 180) // 2, fy)
  if late then late() end
end

function M.draws(kind) return S[kind] ~= nil end
-- these screens are laid out for one size of letter
function M.draw(gg, p, o)
  local size = U.size
  U.size = 'small'
  local ok, e = pcall(S[p.kind], gg, p, o)
  U.size = size
  if not ok then error(e, 0) end
  B.foot(gg)
end
function M.pointer(ev)
  if not board then return false end
  return board:pointer(ev)
end
return M
