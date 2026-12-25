-- Cutting a mask, drawing on it and naming it: four screens. The words come from the page's tags.
local P, U, H, K, B = require('pics'), require('ui'), require('host'), require('ink'), require('book')
local M = {}
local EYES = { 'Slit', 'Round', 'Low', 'Wide' }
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
  local pic = ({ level = 'ml', up = 'mu', down = 'md' })[tilt] .. (B.S.eyes - 1)
  if not K.portrait(gg, slot, 'you', pic, tilt, x, y, l, v) then gg:rect(x, y, 180, 210, { line_width = 1 }) end
end

local S = {}
function S.eyes(gg, p, o)
  U.head(gg, p.title, p.note, o.menu)
  M.face(gg, 'mask', 'level', 20, 58)
  local y = U.para(gg, 214, 56, 250, p.tag.a) + 8
  U.para(gg, 214, y, 250, p.tag.b)
  y = U.para(gg, 20, 278, 440, p.tag.c) + 8
  local b, late = U.band('page', y, 800 - y), nil
  for i = 1, 4 do U.pick(b, 20 + (i - 1) * 112, y, 104, 48, EYES[i], B.S.eyes == i, function() if B.S.eyes == i then return false end B.S.eyes = i end) end
  y = y + 48 + 16
  if B.set.lessons then local h; late, h = U.note(b, gg, 20, y, 440, p.tag.note); y = y + h + 16 end
  b:rect(20, y, 440, 3)
  local y2 = y + 12
  U.buttons(b, { { p.turn.label, function() return o.go(p.turn.go) end, true } }, U.FOOT)
  b:draw(gg)
  U.para(gg, 20, y2, 440, p.tag.d)
  if late then late() end
end

local FY = 114
local function save_ink(b) B.S.ink = K.encode(b.list) end
function M.front()
  if not board then
    board = K.board({ who = 'you', x = 40, y = FY, list = K.decode(B.S.ink) })
    board.changed = function(b) said = nil; save_ink(b); if #b.list == 0 then B.S.mark = '' end end
    board.dry = function() if said ~= 'dry' then said = 'dry'; H.refresh(false) end end
  end
  board.pic, board.w = 'mf' .. (B.S.eyes - 1), pen
  return board
end
function S.draw(gg, p, o)
  U.head(gg, p.tag.head, p.note, o.menu)
  U.para(gg, 20, 54, 440, said and p.tag[said] or p.tag.a)
  local d = M.front()
  d:draw(gg)
  local y = FY + 400 + 8
  local b, late = U.band('page', y, 800 - y), nil
  for i, dia in ipairs({ 8, 13, 24 }) do
    U.pick(b, 20 + (i - 1) * 74, y, 66, 48, nil, pen == i, function() if pen == i then return false end pen = i end)
    b:disc(20 + (i - 1) * 74 + 33, y + 24, dia)
  end
  U.pick(b, 242, y, 105, 48, 'Undo', false, function() if #d.list == 0 then return false end d:undo() end)
  U.pick(b, 355, y, 105, 48, 'Wipe', false, function() if #d.list == 0 and not said then return false end d:wipe(); said = nil end)
  y = y + 58
  if six then
    for i = 1, 6 do
      local c, r = (i - 1) % 3, (i - 1) // 3
      U.pick(b, 20 + c * 149, y + r * 50, 142, 44, SIX[i], false, function()
        d:set(K.mark(i)); save_ink(d); said = 'k' .. i; B.S.mark = SIX[i]:lower()
      end)
    end
  elseif B.set.lessons then late = (U.note(b, gg, 20, y, 440, p.tag.note)) end
  U.buttons(b, { { 'Back', function() M.leave(); return o.go('01') end }, { 'Her six', function() six = not six end, false, 1.2 },
    { p.turn.label, function()
      if #d.list == 0 then said = 'none' return end
      M.leave(); return o.go(p.turn.go)
    end, true, 1.2 } }, U.FOOT)
  b:draw(gg)
  if late then late() end
end

function S.name(gg, p, o)
  U.head(gg, p.tag.head, p.note, o.menu)
  M.face(gg, 'mask', 'level', 20, 58)
  local y = 56
  for _i, k in ipairs({ 'a', 'b', 'c' }) do y = U.para(gg, 214, y, 250, p.tag[k]) + 8 end
  local b, late = U.band('page', 284, 516), nil
  if B.S.mark ~= '' then b:write(38, 24, 326, B.S.mark) end
  b:rect(20, 340, 440, 3)
  U.hit(20, 278, 440, 74, o.word)
  if B.set.lessons then late = (U.note(b, gg, 20, 366, 440, p.tag.note)) end
  U.buttons(b, { { 'Not yet', function() return o.go('02') end }, { p.turn.label, function()
    if B.S.mark == '' and not asked then asked = true; return o.word() end
    asked = false
    return o.go(p.turn.go)
  end, true, 2 } }, U.FOOT)
  b:draw(gg)
  if late then late() end
end

function S.out(gg, p, o)
  U.head(gg, p.tag.head, p.note, o.menu)
  local y = U.para(gg, 20, 58, 440, p.tag.a) + 10
  y = U.para(gg, 20, y, 440, p.tag.b) + 14
  M.face(gg, 'mask', 'up', 35, y)
  M.face(gg, 'mask2', 'down', 265, y)
  y = y + 214
  local b, late = U.band('page', y, 800 - y), nil
  b:rect(20, y, 212, 3); b:rect(248, y, 212, 3)
  b:write(26, 20, y + 29, 'Up', 'c', 212); b:write(26, 248, y + 29, 'Down', 'c', 212)
  if B.set.lessons then late = (U.note(b, gg, 20, y + 52, 440, p.tag.note)) end
  U.buttons(b, { { 'Back', function() return o.go('03') end }, { p.turn.label, function() return o.go(p.turn.go) end, true, 2 } }, U.FOOT)
  b:draw(gg)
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
