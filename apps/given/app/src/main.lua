-- The Given Name. The pages come from data files; nothing here knows what is in them.
local H, P, R, U, B, K, M = require('host'), require('pics'), require('raster'), require('ui'), require('book'), require('ink'), require('maker')
local VERSION = '@VERSION@'
local W = 480
local screen, back_to = 'title', nil           -- title, sure, read, check, menu, settings, report
local note

local function to(s) screen = s; note = nil end
local function begin()
  B.S = B.fresh(); B.forget(); M.leave(); B.clock(); to('read')
end
local function resume()
  B.clock(); to('read')
end

------------------------------------------------------------------ typing
local function ask(title, text, max, fn)
  local ok, e = pcall(function()
    ctx.input:text({ title = title, text = text }, function(_c, s)
      s = tostring(s or ''):gsub('[%c|{}]', ' '):gsub('^ +', ''):gsub(' +$', ''):gsub('  +', ' ')
      while #R.letters(s) > max do s = kit.drop_last(s) end
      fn(s)
      B.forget(); H.dirty = true; H.refresh(true)
    end)
  end)
  if not ok then H.err = 'keyboard ' .. tostring(e) end
end
local function ask_name() ask('What does she say?', B.S.name, 14, function(s) B.S.name = s end) end
local function ask_word() ask('What is it?', B.S.mark, 18, function(s) B.S.mark = s end) end

------------------------------------------------------------------ rolling for it
local roll                                     -- { c, n, result }
local function draw_check(gg)
  local c = roll.c
  local ck = c.check
  local want = math.max(1, ck.need - ck.plus)
  local title = c.text:gsub(' *%(.-%)$', ''):gsub('%.$', '')
  U.head(gg, title, 'Fair, ' .. ck.need, nil)
  U.line(gg, 20, 62, ck.skill:sub(1, 1):upper() .. ck.skill:sub(2) .. ' ' .. ck.plus, 'small')
  U.right(gg, 460, 62, 'You are ten', 'small')
  U.line(gg, 20, 102, 'You need ' .. want .. ' or better. That is ' .. (21 - want) .. ' in 20.', 'small')
  local got = roll.got
  local pic = got and ('die' .. got) or 'die'
  P.show(gg, 'plate', pic, 72, 178, function()
    local cv = R.from((P.bytes('dieb')))
    if got then
      local s = tostring(got)
      R.write(cv, 50, 168 - R.width(50, s) // 2, 135, s)
    end
    return R.bmp(cv)
  end)
  local b = U.band('page', 134, 34)
  for i = 1, 20 do
    if i >= want then b:rect(20 + (i - 1) * 22, 138, 19, 20) else b:frame(20 + (i - 1) * 22, 138, 19, 20, 2, 2) end
  end
  b:draw(gg)
  local f = U.band('low', 414, 386)
  local late
  if got then
    f:write(38, 0, 446, got .. ' and ' .. ck.plus .. ' is ' .. (got + ck.plus), 'c', W)
    f:rect(20, 468, 440, 3)
    U.buttons(f, { { 'Turn the page', function()
      local win = got + ck.plus >= ck.need
      B.S.roll, B.S.plus, B.S.need = got, ck.plus, ck.need
      B.choose({ go = win and c.go or ck.fail, sets = c.sets }, roll.n .. (win and 'a' or 'b'))
      roll = nil; to('read')
    end } }, U.FOOT)
  else
    if B.set.lessons then late = (U.note(f, gg, 20, 440, 440, 'When a thing might not come off, a die is thrown for it. The black squares are the numbers that will do. What you are good at is added on. You always see the odds before you commit to it.')) end
    U.buttons(f, { { 'Think again', function() roll = nil; to('read') end }, { 'Throw', function() roll.got = B.d20() end, true, 1.4 } }, U.FOOT)
  end
  f:draw(gg)
  if late then late() end
  if got then U.mid(gg, 0, 482, W, got + ck.plus >= ck.need and 'That will do.' or 'That will not do.', 'small') end
  B.foot(gg)
end

------------------------------------------------------------------ the page being read
local function pick(c, n)
  if c.check then roll = { c = c, n = n }; to('check') return end
  B.choose(c, n)
end
local ACTS = {
  menu = function() to('menu') end,
  pick = pick, field = ask_name, word = ask_word,
  go = function(where) B.go(where) end,
}
local function draw_card(gg, p)
  P.pic(gg, 'plate', p.tag.art, 0, 180)
  local l = U.wrap(p.tag.line, 380)
  for i, s in ipairs(l) do U.mid(gg, 0, 372 + (i - 1) * U.pitch(), W, s) end
  local b = U.band('page', 700, 100)
  U.buttons(b, { { p.turn.label, function() B.go(p.turn.go) end, true } }, U.FOOT)
  b:draw(gg)
  U.hit(0, 0, W, 60, ACTS.menu)
  B.foot(gg)
end
local function row(b, gg, y, h, label, sub, fn, last)
  b:write(32, 28, y + h // 2 + 11, label)
  if not last then b:rect(28, y + h - 1, 424, 1) end
  U.hit(0, y, W, h, fn)
  return function() if sub then U.right(gg, 452, y + h // 2 - 12, sub, 'small') end end
end
local function rows(gg, slot, y0, h, list)
  local b, late = U.band(slot, y0, 800 - y0), {}
  for i, r in ipairs(list) do late[i] = row(b, gg, y0 + (i - 1) * h, h, r[1], r[2], r[3], i == #list) end
  return b, function() for _i, f in ipairs(late) do f() end end
end
local function draw_stop(gg)
  U.head(gg, 'The end of this build', '', ACTS.menu)
  M.face(gg, 'mask', 'level', 150, 70)
  local y = U.para(gg, 28, 296, 424, 'That is as far as version ' .. VERSION .. ' goes. The next pages come once the fights have been tried in Given Lab.')
  local b, late = rows(gg, 'page', math.max(y + 20, 440), 60, {
    { 'Draw another', 'Same name', function() B.go('0B01') end },
    { 'Read it again', 'From the tin', begin },
    { 'Report', 'Numbers, for a photo', function() back_to = 'read'; to('report') end },
    { 'Title page', nil, function() to('title') end },
  })
  b:draw(gg); late()
  B.foot(gg)
end
local function draw_read(gg)
  local p = B.page()
  if p.kind == 'card' then draw_card(gg, p)
  elseif p.kind == 'stop' then draw_stop(gg)
  elseif M.draws(p.kind) then M.draw(gg, p, ACTS)
  else B.draw(gg, ACTS) end
end

------------------------------------------------------------------ title, menu, settings
local function draw_title(gg)
  if not P.pic(gg, 'plate', 'title', 0, 0) then
    gg:text(90, 240, 'The Given Name', { font = kit.font('large') })
  end
  local l = {}
  if B.S then l[#l + 1] = { 'Go on', 'Page ' .. B.S.at, resume } end
  l[#l + 1] = { 'Begin', 'A new telling', function() if B.S and B.S.at ~= '0A01' then to('sure') else begin() end end }
  l[#l + 1] = { 'Settings', nil, function() back_to = 'title'; to('settings') end }
  l[#l + 1] = { 'Report', 'Numbers, for a photo', function() back_to = 'title'; to('report') end }
  local b, late = rows(gg, 'page', 544, 55, l)
  b:draw(gg); late()
  U.right(gg, 464, 772, VERSION, 'small')
end
local function draw_sure(gg)
  U.head(gg, 'Begin again', '', nil)
  U.para(gg, 28, 80, 424, 'You are on page ' .. B.S.at .. ' of the telling you have. This version keeps one at a time, so beginning again ends that one.')
  local b = U.band('page', 700, 100)
  U.buttons(b, { { 'Keep it', function() to('title') end }, { 'Begin again', begin, true, 1.4 } }, U.FOOT)
  b:draw(gg)
end
local function draw_menu(gg)
  U.head(gg, 'The book is closed on your thumb', '', nil)
  local s = B.S
  local b, late = rows(gg, 'page', 80, 62, {
    { 'Go on reading', 'Page ' .. s.at, resume },
    { 'Settings', nil, function() back_to = 'menu'; to('settings') end },
    { 'Report', 'Numbers, for a photo', function() back_to = 'menu'; to('report') end },
    { 'Title page', 'Your place is kept', function() M.leave(); to('title') end },
  })
  b:draw(gg); late()
end
local SETS = {
  { 'Letters', function() return U.size == 'small' and 'Small' or 'Larger' end, function()
    B.set.size = U.size == 'small' and 'medium' or 'small'; U.set_size(B.set.size)
  end },
  { 'Lessons', function() return B.set.lessons and 'On' or 'Off' end, function() B.set.lessons = not B.set.lessons end },
  { 'Ink', function() return B.set.live and 'Follows the finger' or 'When the finger lifts' end, function() B.set.live = not B.set.live; K.live = B.set.live end },
  { 'Quotes', function() return U.straight and 'Plain' or 'Curly' end, function() U.straight = not U.straight; B.set.quotes = U.straight and 'plain' or 'curly'; U.reset() end },
  { 'Page codes', function() return B.set.codes and 'Shown' or 'Hidden' end, function() B.set.codes = not B.set.codes end },
}
local function draw_settings(gg)
  U.head(gg, 'Settings', 'Tap to change', nil)
  local l = {}
  for i, s in ipairs(SETS) do l[i] = { s[1], s[2](), function() s[3](); B.forget(); B.save_set() end } end
  local b, late = rows(gg, 'page', 60, 60, l)
  U.buttons(b, { { 'Back', function() to(back_to or 'title') end } }, U.FOOT)
  b:draw(gg); late()
  local y = 384
  U.line(gg, 28, y, '\u{201C}These are curly,\u{201D} says the cat.'); U.line(gg, 28, y + U.pitch(), '"These are plain," says the cat.')
  U.para(gg, 28, y + 2 * U.pitch() + 12, 424, U.q('The lots are kept in a biscuit tin. There was a silver box once, and they sold it the winter the herring failed.'))
end

------------------------------------------------------------------ the report
local function draw_report(gg)
  U.head(gg, 'Report', 'The Given Name ' .. VERSION, nil)
  local f = kit.font('small')
  local y = 56
  local function line(s) for _i, l in ipairs(U.wrap(s, 448, 'small')) do gg:text(16, y, l, { font = f }); y = y + 23 end end
  local s = B.S
  if s then
    line('Page ' .. s.at .. ' leaf ' .. s.leaf .. ', read for ' .. math.floor(s.secs // 60) .. ' min ' .. math.floor(s.secs % 60) .. ' s')
    local h = {}
    for i = math.max(1, #s.hist - 7), #s.hist do h[#h + 1] = s.hist[i] end
    line('Choices ' .. (#h > 0 and table.concat(h, ' ') or 'none'))
    local slow = {}
    for _i, t in ipairs(s.times) do local c, n = t:match('^(%w+):(%d+)$'); if c then slow[#slow + 1] = { c, tonumber(n) } end end
    table.sort(slow, function(a, b) if a[2] == b[2] then return a[1] < b[1] end return a[2] > b[2] end)
    local o = {}
    for i = 1, math.min(5, #slow) do o[i] = slow[i][1] .. ' ' .. slow[i][2] .. 's' end
    line('Longest pages ' .. (#o > 0 and table.concat(o, ', ') or 'none'))
    line('Save ' .. (B.save_size or 0) .. ' bytes, ink ' .. K.points(K.decode(s.ink)) .. ' points')
  end
  y = y + 6
  line('Turns in ms: wait, draw, then free')
  local t = H.turns
  for i = math.max(1, #t - 9), #t do
    gg:text(16, y, t[i].code, { font = f })
    for k, v in ipairs({ t[i].wait, t[i].draw, t[i].free }) do gg:text(110 + (k - 1) * 90, y, tostring(math.floor(v)), { font = f }) end
    y = y + 23
  end
  y = y + 6
  line('Taps ' .. H.taps .. ', too early ' .. H.ignored .. ', frames ' .. H.frames)
  line('Pictures ' .. P.made .. ' by ' .. P.way .. ' and ' .. P.hexway .. (P.why and ', trouble: ' .. P.why or ', no trouble'))
  line('Quote widths ' .. (U.qwidths or ''))
  local v, o = H.vitals(), {}
  for i = 1, math.min(8, #v) do o[i] = v[i][1] .. ' ' .. v[i][2] end
  line('Host: ' .. (#o > 0 and table.concat(o, ', ') or 'says nothing'))
  if H.drawerr then line('Draw error: ' .. H.drawerr) end
  local b = U.band('page', 700, 100)
  U.buttons(b, { { 'Back', function() to(back_to or 'title') end } }, U.FOOT)
  b:draw(gg)
end

------------------------------------------------------------------ wiring
local DRAW = { title = draw_title, sure = draw_sure, read = draw_read, check = draw_check, menu = draw_menu, settings = draw_settings, report = draw_report }
H.start({
  draw = function(gg) U.begin(gg); DRAW[screen](gg); U.finish() end,
  tap = U.tap,
  pointer = function(ev) if screen == 'read' and B.S and B.page().kind == 'draw' then return M.pointer(ev) end return false end,
  swipe = function(d)
    if screen ~= 'read' then return false end
    local p = B.page()
    if p.kind ~= '' then return false end
    return B.turn(d)
  end,
  back = function()
    if screen == 'title' then return false end
    if screen == 'check' then if roll and roll.got then return true end roll = nil; to('read')
    elseif screen == 'read' then if B.page().kind ~= '' or not B.turn(-1) then to('menu') end
    elseif screen == 'menu' then resume()
    elseif screen == 'sure' then to('title')
    else to(back_to or 'title') end
    return true
  end,
  place = function()
    local s = B.S
    return screen .. (s and s.at .. '/' .. s.leaf or '') .. (roll and roll.got and 'got' or '')
  end,
  code = function() return screen == 'read' and B.S and B.S.at or screen end,
  save = function() if B.S then B.save() end end,
})

function on_load()
  local ok, e = pcall(function()
    B.load_set()
    U.set_size(B.set.size); K.live = B.set.live
    local can = U.find_quotes()
    U.straight = B.set.quotes == 'plain' or (B.set.quotes == 'auto' and not can)
    B.load()
    if B.S and not pcall(B.page) then            -- a page that this version no longer has
      B.S.at, B.S.leaf = '0A01', 1; B.forget()
    end
  end)
  if not ok then H.err = tostring(e) end
end
function on_draw(_c, gg) H.on_draw(gg) end
function on_input(_c, ev) return H.on_input(ev) end
function on_leave() H.leave() end

if rawget(_G, '__TEST') then
  __TEST.api = { H = H, P = P, R = R, U = U, B = B, K = K, M = M, to = to, screen = function() return screen end, begin = begin, step = nil }
end
