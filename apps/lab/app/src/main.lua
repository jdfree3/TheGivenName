-- Given Lab: measures what the reader can do, for The Given Name. Nothing here is from the story.
local H, P, R, U, K = require('host'), require('pics'), require('raster'), require('ui'), require('ink')
local VERSION = '@VERSION@'
local W = 480
local screen = 'home'
local step = 1                                 -- where a test has got to
local T = {}                                   -- results
local DONE = {}
local NAMES = { 'pictures', 'pages', 'letters', 'board', 'taps', 'keys', 'ink' }
local open                                     -- open(name): start a test

local function ms(a) return tostring(math.floor((a or 0) + 0.5)) end
local function next_of(name) for i, n in ipairs(NAMES) do if n == name then return NAMES[i + 1] or 'results' end end end
local function finish() DONE[screen] = true; H.dirty = true; open(next_of(screen)) end
local function foot(b, list) U.buttons(b, list, U.FOOT) end
local function skip() return { 'Leave it', function() open('home') end } end
-- a question with one answer of a few
local function ask(b, y, key, list)
  for i, a in ipairs(list) do
    local w = (440 - 8 * (#list - 1)) // #list
    U.pick(b, 20 + (i - 1) * (w + 8), y, w, 48, a, T[key] == a, function() if T[key] == a then return false end T[key] = a end)
  end
end

------------------------------------------------------------------ 1 pictures, read six ways
local PIC = {}
local function records(prefix, per, first, n)   -- the data of n records, by seeking
  local out = {}
  local rec = first
  while n > 0 do
    local f, at = rec // per, rec % per
    local k = math.min(n, per - at)
    local r = P.reader(prefix and string.format(prefix, f) or 'big.txt')
    r:seek(at * 246)
    for _i = 1, k do
      local l = r:read_line()
      if type(l) ~= 'string' or #l < 245 then error('short line') end
      out[#out + 1] = l:sub(6, 245)
    end
    rec, n = rec + k, n - k
  end
  P.close()
  return table.concat(out)
end
local X = require('extra')                     -- made by prebuild.py: where the other copies are
local WAYS = {
  { 'Hex, unpacked here', function() return P.text('ribs') end, P.table_hex },
  { 'Hex, by the host', function() return P.text('ribs') end, function(s) return ctx.hex:decode(s) end },
  { 'Whole files at once', function()
    local e, o = P.entry('ribs'), {}
    for f = e.rec // 120, (e.rec + e.n - 1) // 120 do
      local t = ctx.package:read_text(string.format('p%02d.txt', f))
      if type(t) ~= 'string' then error('no read_text') end
      local a, b = math.max(0, e.rec - f * 120), math.min(119, e.rec + e.n - 1 - f * 120)
      o[#o + 1] = t:sub(a * 246 + 1, (b + 1) * 246)
    end
    return table.concat(o)
  end, function(s) return P.table_hex((s:gsub('%x%x%x%x%x(%x+)\n', '%1'))) end },
  { 'Base64, by the host', function() return records('b%02d.txt', 120, 0, X.b_n):sub(1, X.b_len) end, function(s) return ctx.base64:decode(s) end },
  { 'Zlib, by the host', function() return records('z%02d.txt', 120, 0, X.z_n):sub(1, X.z_len) end, function(s) return ctx.zlib:decompress(ctx.base64:decode(s)) end },
  { 'End of a 240 KB file', function() return records(nil, 1000000, X.big_at, P.entry('ribs').n) end, P.table_hex },
}
local function run_way(i)
  local w, t = WAYS[i], { H.now() }
  pcall(function() ctx.budget:extend() end)
  P.close()
  local ok, s = pcall(w[2])
  t[2] = H.now()
  local ok2, b, img
  if ok then ok2, b = pcall(w[3], s) end
  t[3] = H.now()
  local why
  if not ok then why = 'read ' .. tostring(s) elseif not ok2 then why = tostring(b) elseif type(b) ~= 'string' then why = 'gave ' .. type(b)
  else
    b = b:sub(1, P.entry('ribs').bytes)
    if b:sub(1, 2) ~= 'BM' or #b ~= P.entry('ribs').bytes then why = 'wrong bytes'
    else
      local ok3, e = pcall(P.decode, b)
      if ok3 then img = e else why = tostring(e) end
    end
  end
  t[4] = H.now()
  P.close()
  if img then pcall(function() img:release() end) end  -- it was never drawn
  if why and tostring(why):find('nil value') then why = 'not offered' end
  T['way' .. i] = why and ('no, ' .. tostring(why):gsub('^.-:%d+: ', ''):gsub('[\n|]', ' '):sub(1, 24)) or (ms(t[2] - t[1]) .. ' + ' .. ms(t[3] - t[2]) .. ' + ' .. ms(t[4] - t[3]))
end
function PIC.start()
  step = 1
  local function go()
    if screen ~= 'pictures' or step > #WAYS then return end
    if H.owed() then H.after(100, go) return end
    run_way(step); P.rest()
    step = step + 1
    H.refresh(false)
    H.after(300, go)
  end
  H.after(600, go)
end
function PIC.draw(gg)
  U.head(gg, 'Pictures', 'Test 1 of 7', nil)
  P.pic(gg, 'plate', 'ribs', 0, U.TOP)
  local y = 356
  U.line(gg, 20, y, step > #WAYS and 'Read, unpacked, taken. In ms.' or 'Reading one picture six ways. No need to tap.'); y = y + 34
  for i, w in ipairs(WAYS) do U.line(gg, 20, y, w[1]); U.right(gg, 460, y, T['way' .. i] and i < step and kit.short(T['way' .. i], 18) or (i == step and 'now' or '')); y = y + 30 end
  local b = U.band('page', 700, 100)
  if step > #WAYS then foot(b, { { 'Next test', finish, true } }) else foot(b, { skip() }) end
  b:draw(gg)
end

------------------------------------------------------------------ 2 page turns
local PG = {}
local TEXT = {
  'This is a page. You turn it, and the machine writes down how long that took. The picture stays where it is for the first four, and only the words change.',
  'Read at your usual speed. There is no story in here. If you find yourself wondering what happens next, what happens next is page three.',
  'A good page turn is one that you do not notice. The book this is for has about two thousand of them, so it matters more than anything else in the Lab.',
  'The picture has not moved. It was read once and kept. If you saw it flicker anyway, that is worth telling me.',
  'Now the picture changes as well. This is the dear kind of page. It has to be fetched, unpacked and inked before you see it.',
  'And back again. In the real book this happens when you walk into another place, which is seldom, and is allowed to take a moment longer.',
  'One more. By now you know whether it feels like a book or like a machine pretending to be one.',
  'Last page. How were they?',
}
local PLATES = { 'ribs', 'ribs', 'ribs', 'ribs', 'camp', 'ribs', 'camp', 'camp' }
function PG.start() step = 1; T.turn = {} end
local function turn_noted(l)                   -- called from the log when a turn is finished
  if l.code:match('^page') and T.turn then T.turn[#T.turn + 1] = l end
end
function PG.draw(gg)
  U.head(gg, 'Page turns', 'Test 2 of 7', nil)
  P.pic(gg, 'plate', PLATES[step], 0, U.TOP)
  local b = U.band('page', 346, 454)
  if step < #TEXT then foot(b, { { 'Turn the page', function() step = step + 1 end } })
  else
    ask(b, 420, 'feel_pages', { 'Quick', 'All right', 'Slow' })
    foot(b, { { 'Next test', finish, true } })
  end
  b:draw(gg)
  U.para(gg, 20, 360, 440, TEXT[step])
end

------------------------------------------------------------------ 3 letters
local LT = {}
local SAMPLE = '\u{201C}I must have lent it,\u{201D} said the clerk, who had never lent anybody anything.'
function LT.start()
  step = 1
  local w = {}
  for _i, f in ipairs({ 'small', 'medium', 'large' }) do w[#w + 1] = kit.width(kit.font(f), 'Morale') .. '/' .. kit.width(kit.font(f), 'The lots are kept in a biscuit t') end
  T.widths = table.concat(w, ' ')
  U.find_quotes()
end
function LT.draw(gg)
  U.head(gg, 'Letters', 'Test 3 of 7', nil)
  local y = U.para(gg, 20, 56, 440, 'Which of these would you read for ten hours? Tap it.') + 8
  local b = U.band('page', y, 800 - y)
  for i, f in ipairs({ 'small', 'medium', 'large' }) do
    local l = U.wrap(SAMPLE, 412, f)
    local h = #l * U.pitch(f) + 16
    local on = T.size == f
    U.pick(b, 20, y, 440, h, nil, on, function() if T.size == f then return false end T.size = f end)
    LT[i] = { y + 8, l, f }
    y = y + h + 10
  end
  local y1 = y + 4
  local y2 = y1 + 34
  -- the same three lines, drawn by the host on the left and by us on the right
  local pts = { 0, 40, 40, 0, 60, 50, 110, 20, 150, 44 }
  for i, w in ipairs({ 3, 8, 13 }) do
    local dx, dy = 250 + 20, y2 + 16
    local o = {}
    for k = 1, #pts, 2 do o[k], o[k + 1] = pts[k] + dx + (i - 1) * 2, pts[k + 1] * 0.7 + dy + (i - 1) * 34 end
    b.raw = b.raw or {}
    b.raw[i] = { o, w }
  end
  foot(b, { { 'Next test', function() if not T.size then return false end finish() end, true } })
  local q2 = y2 + 132
  ask(b, q2, 'lines', { 'The same', 'Different' })
  b:draw(gg)
  for _i, s in ipairs({ LT[1], LT[2], LT[3] }) do for k, t in ipairs(s[2]) do U.line(gg, 34, s[1] + (k - 1) * U.pitch(s[3]), t, s[3]) end end
  U.para(gg, 20, y1, 440, 'Left and right, are these lines the same?')
  P.show(gg, 'lines', 'lines', 256, y2, function()
    local cv = R.blank(192, 128)
    for _i, r in ipairs(b.raw) do local o = {}; for k = 1, #r[1], 2 do o[k], o[k + 1] = r[1][k] - 256, r[1][k + 1] - y2 end R.stroke(cv, o, r[2]) end
    return R.bmp(cv)
  end)
  for _i, r in ipairs(b.raw) do local o = {}; for k = 1, #r[1], 2 do o[k], o[k + 1] = math.floor(r[1][k] - 230), math.floor(r[1][k + 1]) end gg:polyline(o, { line_width = r[2] }) end
end

------------------------------------------------------------------ 4 the board
local BD = {}
local CW, CH, OX, OY, BY = 78, 66, 6, 68, 46
local START = { { 17, 0, 0 }, { 17, 5, 4, true }, { 16, 2, 3 }, { 5, 3, 1, false, 8 }, { 4, 4, 0, true }, { 4, 5, 2, true }, { 6, 1, 0 }, { 3, 2, 2 }, { 1, 1, 2 }, { 2, 0, 3 }, { 0, 1, 4 } }
local units, moved, ground
function BD.start() units = {}; for i, u in ipairs(START) do units[i] = { u[1], u[2], u[3], u[4], u[5] } end; moved = 0; T.board = {} end
local function centre(c, r) return OX + CW * c + CW // 2, OY + CH * r + CH // 2 end
local function free(c, r)
  if c < 0 or c > 5 or r < 0 or r > 4 then return false end
  for _i, u in ipairs(units) do if u[2] == c and u[3] == r then return false end end
  return true
end
local function board_picture()
  ground = ground or (P.bytes('ground0'))
  local cv, order = R.from(ground), {}
  for i, u in ipairs(units) do order[i] = u end
  table.sort(order, function(a, b) if a[3] == b[3] then return a[2] < b[2] end return a[3] < b[3] end)
  for _i, u in ipairs(order) do
    local b, e = P.bytes(string.format('f%02d%s', u[1], u[4] and 'r' or ''))
    local x, y = centre(u[2], u[3])
    R.stamp(cv, b, e, x - 45, y + 26 - 97 + (u[5] or 0))
  end
  return R.bmp(cv)
end
function BD.draw(gg)
  U.head(gg, 'The board', 'Test 4 of 7', nil)
  local key = {}
  for i, u in ipairs(units) do key[i] = u[2] .. u[3] end
  P.show(gg, 'plate', 'board' .. table.concat(key), 0, BY, board_picture)
  local me = units[9]
  for c = me[2] - 2, me[2] + 2 do
    for r = me[3] - 2, me[3] + 2 do
      if math.abs(c - me[2]) + math.abs(r - me[3]) <= 2 and free(c, r) and moved < 6 then
        local x, y = centre(c, r)
        gg:circle(x, y + BY + 6, 6, { fill = true, color = 0 }); gg:circle(x, y + BY + 6, 6, { line_width = 2 })
        U.hit(x - CW // 2, y + BY - CH // 2, CW, CH, function() me[2], me[3] = c, r; moved = moved + 1 end)
      end
    end
  end
  local x, y = centre(me[2], me[3])
  gg:rect(x - 22, y + BY + 29, 44, 5, { line_width = 1 }); gg:rect(x - 22, y + BY + 29, 36, 5, { fill = true })
  local b = U.band('page', 456, 344)
  b:rect(0, 456, W, 3)
  local say
  if moved < 6 then
    say = ('You are the one with the bar underfoot. Tap a ring to walk there. Six walks, please. You have made ' .. moved .. '.')
    foot(b, { skip() })
  else
    say = ('That is six. A whole turn of a fight comes as one picture like these. How did it feel?')
    ask(b, 570, 'feel_board', { 'Quick', 'All right', 'Slow' })
    foot(b, { { 'Next test', function() ground = nil; finish() end, true } })
  end
  b:draw(gg)
  U.para(gg, 20, 472, 440, say)
end

------------------------------------------------------------------ 5 fast taps
local TP = {}
local SPOTS = { 5, 9, 1, 12, 6, 3, 10, 7, 4, 11, 2, 8 }
local hits, misses, ign0, last_hit, sum
function TP.start() hits, misses, ign0, last_hit, sum = 0, 0, H.ignored, nil, 0 end
function TP.draw(gg)
  U.head(gg, 'Fast taps', 'Test 5 of 7', nil)
  local b = U.band('page', 60, 740)
  if hits < #SPOTS then
    for i = 1, 12 do
      local x, y = 20 + (i - 1) % 3 * 150, 160 + (i - 1) // 3 * 132
      b:frame(x, y, 140, 122, 1, 1)
      if i == SPOTS[hits + 1] then b:rect(x + 40, y + 31, 60, 60) end
      U.hit(x, y, 140, 122, function()
        if i == SPOTS[hits + 1] then
          local t = H.now()
          if last_hit then sum = sum + t - last_hit end
          last_hit = t; hits = hits + 1
        else misses = misses + 1 end
      end)
    end
    foot(b, { skip() })
    b:draw(gg)
    U.para(gg, 20, 66, 440, 'Tap the black square. Then the next one, as fast as you like. Twelve in all, and this is number ' .. hits + 1 .. '.')
  else
    T.taps = '12 hit, ' .. misses .. ' missed, ' .. (H.ignored - ign0) .. ' too early, ' .. ms(sum / 11) .. ' ms apart'
    ask(b, 200, 'feel_taps', { 'Quick', 'All right', 'Slow' })
    foot(b, { { 'Next test', finish, true } })
    b:draw(gg)
    U.para(gg, 20, 66, 440, T.taps .. '. Did every tap do what you meant?')
  end
end

------------------------------------------------------------------ 6 the keyboard
local KB = {}
local word, kb_at
function KB.start() word = '' end
local function type_word()
  kb_at = H.now()
  local ok, e = pcall(function()
    ctx.input:text({ title = 'Any word at all', text = word }, function(_c, s)
      word = tostring(s or ''):gsub('[%c|]', ' ')
      while #word > 40 do word = kit.drop_last(word) end
      T.word = 'yes, ' .. #R.letters(word) .. ' letters'
      H.refresh(true)
    end)
  end)
  if not ok then T.word = 'no, ' .. tostring(e):sub(1, 40) end
end
function KB.draw(gg)
  U.head(gg, 'The keyboard', 'Test 6 of 7', nil)
  local y = U.para(gg, 20, 66, 440, 'In the game you name yourself, name your mask, and call people by names you have worked out. Tap the line and type something, with a capital and an odd letter if you can find one.')
  local b = U.band('page', 260, 540)
  if word ~= '' then local w = word; while #R.letters(w) > 20 do w = kit.drop_last(w) end b:write(38, 24, 302, w) end
  b:rect(20, 316, 440, 3)
  U.hit(20, 250, 440, 80, type_word)
  if word ~= '' then ask(b, 440, 'feel_keys', { 'Fine', 'Fiddly' }) end
  foot(b, word ~= '' and { { 'Next test', finish, true } } or { skip(), { 'Type', type_word, true } })
  b:draw(gg)
  if word ~= '' then U.para(gg, 20, 340, 440, 'Our letters above. The reader\u{2019}s own: ' .. word); U.para(gg, 20, 406, 440, 'How was the typing?') end
end

------------------------------------------------------------------ 7 ink
local IK = {}
local board, marks, pen, inkver = nil, {}, 2, 0
local function fresh_stats() return { downs = 0, moves = 0, gap = 0, time = 0, frames = H.frames } end
local function stat_text(s) return s.downs .. ' lines, ' .. s.moves .. ' moves, ' .. ms(s.moves > 0 and s.time / s.moves or 0) .. ' ms apart, worst ' .. ms(s.gap) .. ', ' .. (H.frames - s.frames) .. ' frames' end
local function new_board()
  board = K.board({ who = 'you', pic = 'mf3', x = 40, y = 122, list = {}, w = pen })
end
function IK.start() step = 1; K.live = true; new_board(); K.stats = fresh_stats() end
function IK.draw(gg)
  if step <= 2 then
    U.head(gg, step == 1 and 'Ink, the first way' or 'Ink, the second way', 'Test 7 of 7', nil)
    U.para(gg, 20, 56, 440, step == 1 and 'Draw on the mask with a finger. The line tries to follow you.' or 'Draw again. This time the line comes when you lift the finger.')
    board.w = pen
    board:draw(gg)
    local b = U.band('page', 530, 270)
    for i, dia in ipairs({ 8, 13, 24 }) do
      U.pick(b, 20 + (i - 1) * 74, 534, 66, 48, nil, pen == i, function() if pen == i then return false end pen = i end)
      b:disc(20 + (i - 1) * 74 + 33, 558, dia)
    end
    U.pick(b, 242, 534, 105, 48, 'Undo', false, function() if #board.list == 0 then return false end board:undo() end)
    U.pick(b, 355, 534, 105, 48, 'Wipe', false, function() if #board.list == 0 then return false end board:wipe() end)
    foot(b, { skip(), { step == 1 and 'The second way' or 'Done drawing', function()
      if #board.list == 0 then return false end
      T['ink' .. step] = stat_text(K.stats)
      marks = board.list; inkver = inkver + 1
      step = step + 1
      if step == 2 then K.live = false; new_board(); K.stats = fresh_stats() else K.stats = nil; board = nil end
    end, true, 1.6 } })
    b:draw(gg)
    U.para(gg, 20, 598, 440, 'Try the thick pen as well, a quick line and a slow one. Undo takes back one line.')
  else
    U.head(gg, 'Ink', 'Test 7 of 7', nil)
    local t = H.now()
    local made = P.made
    for i, k in ipairs({ { 'ml3', 'level' }, { 'mu3', 'up' }, { 'md3', 'down' } }) do
      -- three at 180 wide do not fit side by side: two above, one below
      local x, y = i == 2 and 260 or 40, i == 3 and 270 or 54
      K.portrait(gg, 'mask' .. i, 'you', k[1], k[2], x, y, marks, inkver)
    end
    if P.made > made then T.bend = ms(H.now() - t) .. ' ms for three, ' .. K.points(marks) .. ' points' end
    U.para(gg, 240, 290, 220, 'The same ink, on a head held level, up and down. Does it still look like your mark?')
    local b = U.band('page', 482, 318)
    ask(b, 500, 'bent', { 'Yes', 'No' })
    ask(b, 604, 'way', { 'The first', 'The second' })
    foot(b, { { 'Results', finish, true } })
    b:draw(gg)
    U.para(gg, 20, 566, 440, 'Which way of drawing was better?')
  end
end

------------------------------------------------------------------ home and results
local LABEL = { pictures = 'Pictures', pages = 'Page turns', letters = 'Letters', board = 'The board', taps = 'Fast taps', keys = 'The keyboard', ink = 'Ink' }
local function draw_home(gg)
  U.head(gg, 'Given Lab', 'About ten minutes', nil)
  local y0 = U.para(gg, 28, 60, 424, 'Seven short tests of this reader, for a game that is not in here. Start at the top. At the end there is one page to photograph.') + 10
  local b, late = U.band('page', y0, 800 - y0), {}
  local h = 56
  for i, n in ipairs(NAMES) do
    local y = y0 + (i - 1) * h
    b:write(32, 28, y + h // 2 + 11, LABEL[n]); b:rect(28, y + h - 1, 424, 1)
    U.hit(0, y, W, h, function() open(n) end)
    late[i] = { DONE[n] and 'Done' or 'Not yet', y + h // 2 - 12 }
  end
  local n = 'results'
  for i = #NAMES, 1, -1 do if not DONE[NAMES[i]] then n = NAMES[i] end end
  foot(b, { { 'Results', function() open('results') end }, { n == 'pictures' and 'Start' or 'Go on', function() open(n) end, true, 1.6 } })
  b:draw(gg)
  for _i, l in ipairs(late) do U.right(gg, 452, l[2], l[1]) end
  U.right(gg, 464, 772, VERSION, 'small')
end
local function turns_line(l, from, to)
  local o = {}
  for i = from, math.min(to, #l) do o[#o + 1] = ms(l[i].wait) .. '/' .. ms(l[i].draw) .. '/' .. ms(l[i].free) end
  return table.concat(o, ' ')
end
local function result_lines()
  local o = {}
  local function add(s) o[#o + 1] = s end
  add('Pictures: read + unpacked + taken, ms')
  for i, w in ipairs(WAYS) do add('  ' .. w[1] .. ': ' .. (T['way' .. i] or 'not run')) end
  add('Turns, wait/draw/free: ' .. (T.turn and #T.turn > 0 and turns_line(T.turn, 1, 7) or 'not run'))
  add('Board: ' .. (T.board and #T.board > 0 and turns_line(T.board, 1, 6) or 'not run'))
  add('Taps: ' .. (T.taps or 'not run'))
  add('Ink 1: ' .. (T.ink1 or 'not run'))
  add('Ink 2: ' .. (T.ink2 or 'not run'))
  add('Bent: ' .. (T.bend or 'not run'))
  add('Widths ' .. (T.widths or 'not run') .. ', quotes ' .. (U.qwidths or ''))
  add('You: pages ' .. (T.feel_pages or '?') .. ', board ' .. (T.feel_board or '?') .. ', taps ' .. (T.feel_taps or '?') .. ', keys ' .. (T.feel_keys or '?') .. ' ' .. (T.word or '') .. ', letters ' .. (T.size or '?') .. ', lines ' .. (T.lines or '?') .. ', mark ' .. (T.bent or '?') .. ', ink ' .. (T.way or '?'))
  local v, h = H.vitals(), {}
  for i = 1, math.min(10, #v) do h[i] = v[i][1] .. ' ' .. v[i][2] end
  add('Host: ' .. (#h > 0 and table.concat(h, ', ') or 'says nothing') .. '. Frames ' .. H.frames .. ', too early ' .. H.ignored .. (P.why and ', trouble ' .. P.why or ''))
  return o
end
local function draw_results(gg)
  U.head(gg, 'Results', 'Given Lab ' .. VERSION, nil)
  local y, f = 52, kit.font('small')
  for _i, s in ipairs(result_lines()) do
    for _k, l in ipairs(U.wrap(s, 456, 'small')) do if y < 684 then gg:text(12, y, l, { font = f }); y = y + 22 end end
  end
  local b = U.band('page', 700, 100)
  foot(b, { { 'Back', function() open('home') end } })
  b:draw(gg)
  U.mid(gg, 0, 772, W, 'Take a photo of this page, please.', 'small')
end

------------------------------------------------------------------ wiring
local SCREENS = { pictures = PIC, pages = PG, letters = LT, board = BD, taps = TP, keys = KB, ink = IK }
function open(name)
  screen, step = name, 1
  board = nil; K.stats = nil
  if SCREENS[name] and SCREENS[name].start then SCREENS[name].start() end
end
local function draw(gg)
  U.begin(gg)
  if screen == 'home' then draw_home(gg) elseif screen == 'results' then draw_results(gg) else SCREENS[screen].draw(gg) end
  U.finish()
end
H.start({
  draw = draw, tap = U.tap,
  pointer = function(ev) if screen == 'ink' and board then return board:pointer(ev) end return false end,
  swipe = function(d) if screen == 'pages' and d > 0 and step < #TEXT then step = step + 1; return true end return false end,
  back = function() if screen == 'home' then return false end open('home'); return true end,
  place = function() return screen .. step .. (screen == 'board' and moved or '') .. (screen == 'taps' and hits or '') end,
  code = function() return screen == 'pages' and 'page' .. step or screen end,
  noted = function(l) turn_noted(l); if l.code == 'board' and T.board then T.board[#T.board + 1] = l end end,
  save = function()
    local o = {}
    for k, v in pairs(T) do if type(v) == 'string' then o[#o + 1] = k .. '=' .. v end end
    table.sort(o)
    for _i, n in ipairs(NAMES) do if DONE[n] then o[#o + 1] = 'done_' .. n .. '=1' end end
    o[#o + 1] = ''
    for _i, s in ipairs(result_lines()) do o[#o + 1] = '# ' .. s end
    kit.write('results.txt', table.concat(o, '\n') .. '\n')
  end,
})
function on_load()
  U.straight = not U.find_quotes()
  local k = kit.kv(kit.read('results.txt'))
  for a, v in pairs(k) do local d = a:match('^done_(%w+)$'); if d then DONE[d] = true else T[a] = v end end
end
function on_draw(_c, gg) H.on_draw(gg) end
function on_input(_c, ev) return H.on_input(ev) end
function on_leave() H.leave() end

if rawget(_G, '__TEST') then
  __TEST.api = { H = H, P = P, R = R, U = U, K = K, T = T, open = function(n) open(n) end, screen = function() return screen end, DONE = DONE,
    step = function() return step .. '/' .. tostring(moved) .. '/' .. tostring(hits) end }
end
