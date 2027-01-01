-- A Name Given. The pages come from data files; nothing here knows what is in them.
local H, P, R, U, B, K, M = require('host'), require('pics'), require('raster'), require('ui'), require('book'), require('ink'), require('maker')
local Lk, Fa = require('look'), require('fate')
local F, W, G, T, L, D, Te, Q, C = require('fight'), require('words'), require('board'), require('trip'), require('land'), require('day'), require('teach'), require('parish'), require('cast')
require('turn')                                -- keeping or changing whoever joins, and what a level brings
local VERSION = '@VERSION@'
local WIDE = 480
local screen, back_to = 'title', nil           -- title, tellings, sure, read, check, menu, settings, report, yard, fight, help, who
local fresh_start = true                       -- the first look since the app was opened
local dkept                                    -- text of a fight that was put down
local resume_day
local note

local function to(s) screen = s; note = nil end
local function begin()
  if G.S then G.S = nil; G.free() end
  dkept, T.S = nil, nil
  B.S = B.fresh(); B.forget(); M.leave(); B.clock(); fresh_start = false; L.read(); to('read')
end
-- another of the tellings: what is open is put down first
local SLOTS, peeked = 3, nil
local function put_down()
  if G.S then dkept = G.save() or dkept end
  kit.write(B.file('fight'), dkept or 'none')
  if B.S then B.save() end
end
local function open_kept()                     -- whatever is in the slot that settings.txt names
  dkept, T.S = nil, nil
  local t = kit.read(B.file('fight'))
  if t and t:sub(1, 1) == '{' and F.unpack(t) then dkept = t end
  B.load()
  if B.S and B.S.trip then T.wake() end
  if B.S and not pcall(B.page) then            -- a page that this version no longer has
    B.S.at, B.S.leaf = T.S and T.page(T.D.places[T.S.at].hub) or '0A01', 1; B.forget()
  end
end
local function turn_to(slot)
  if slot == B.set.slot then return false end
  put_down()
  G.S = nil; G.free(); M.leave(); L.drop(); B.forget()
  B.set.slot = slot; B.save_set()
  open_kept()
  fresh_start = true
end
local function resume()
  B.clock(); to('read')
  if T.S then resume_day() end
end

------------------------------------------------------------------ bone by day and after dark, or the plain page
-- before the first morning nobody keeps the time, so the pages say it themselves (D.sky), and the title page is always dark
local function hour()
  if B.set.plain then return nil end
  if screen == 'title' or not B.S then return 'n' end
  local code = B.S.at:sub(1, 2)
  return D.sky[B.S.at] or D.sky[code] or T.S and (T.dark() and 'n' or 'd') or 'd'
end
local function see()
  local v = hour()
  U.set_look(v)
  if screen == 'fight' and G.S and G.S.look ~= v then G.S.look = v; G.changed() end
end
------------------------------------------------------------------ from the first morning on there are days, and fights
function resume_day()                          -- into it, by way of the page that says where you were
  L.drop()
  if fresh_start and B.page().kind ~= 'stop' then T.S.sat = T.S.sat + 1; fresh_start = false; L.to('recap') return end
  fresh_start = false
  if L.screen ~= 'recap' and T.S.fighting then L.resume() end
end
function L.resume()
  T.dress()
  local later = T.S.fighting and D.fights[T.S.fighting]
  if later then W.more(later.words) end
  if T.S.fighting and dkept and D.fights[T.S.fighting] and G.resume(D.fights[T.S.fighting], dkept) then L.read(); screen = 'fight' return end
  T.S.fighting = nil
  L.read()
end
B.hook.fight = function(id) return D.fights[id] and G.needs(D.fights[id], U.look or 'd', D.party) end
function L.leave() M.leave(); L.read(); to('title') end
function L.fight(id, sure)
  if id == 'yard' then Te.go('1'); screen = 'yard' return end
  if #D.party > T.FOUR and not sure and not D.fights[id].small then L.aside('fire', { id = id }) return end
  L.read()
  T.dress()
  T.S.fighting, dkept = id, nil
  W.more(D.fights[id].words)
  G.begin(T.cast(D.fights[id]), T.S.depth, H.now(), T.fighters(D.fights[id]))
  for k, v in pairs(T.S.bag) do G.S.bag[k] = v end
  screen = 'fight'
end
-- one line a fight, numbers only, for the Report page
local function log_fight(S)
  local dead, away = 0, 0
  for _i, e in ipairs(S.ended or {}) do if S.units[e[1]].side == 2 then if e[2] == 'dead' then dead = dead + 1 else away = away + 1 end end end
  local rounds = G.mode == 'foes' and S.round - 1 or S.round
  local secs = math.floor(G.elapsed())
  local n = 0
  for id in pairs(D.fights) do if id < S.id then n = n + 1 end end
  local l = T.S.fl or {}
  T.S.fl = l
  l[#l + 1] = 'F' .. n + 1 .. ' ' .. S.over .. ' ' .. rounds .. 'r ' .. secs // 60 .. 'm' .. secs % 60 .. 's ' .. G.taps .. 't ' .. dead .. 'k ' .. away .. 'l ' .. (S.fell or 0) .. 'u ' .. (S.talked or 0) .. 's'
  if #l > 8 then table.remove(l, 1) end
end
G.ended = function() log_fight(G.S) end
local function after_fight(gave_up)
  local S, f = G.S, D.fights[T.S.fighting]
  local won, dead = S.over == 'won', 0
  for _i, e in ipairs(S.ended or {}) do if S.units[e[1]].side == 2 and e[2] == 'dead' then dead = dead + 1 end end
  if gave_up then S.over = 'gave up'; log_fight(S) end
  T.after(S)
  T.S.fighting, dkept = nil, nil
  G.S = nil; G.free(); W.more(nil)
  if f.after then f.after(S) end               -- what was said there, for the pages
  B.go(not won and f.lost or dead == 0 and T.page(f.talked) or T.page(f.won))
  screen = 'read'; L.read()
end
Te.yard(require('yard'), function(k) B.go(k == 'done' and '1B02' or '1B03'); screen = 'read'; L.read() end)
local set_more = B.hook.set
B.hook.set = function(k, v, more)
  if k == 'begin' then                         -- the first morning: everything that was said to the Reeve becomes somebody
    T.begin(Q.depth(), true, Q.me())
    if D.born then D.born() end                -- what was already in their pockets
    L.read()
    return true
  end
  return set_more(k, v, more)
end
function L.face(gg, n, x, y) if n == 'you' then M.face(gg, 'mask', 'level', x, y) return true end end
-- the small masks under a fight: yours has what you drew on it
Lk.small = function(b, who, x, y)
  b:stamp('mk' .. (who == 'you' and 'you' .. B.S.eyes - 1 or D.mask(who)), x, y)
  if who == 'you' then M.small(b, x, y) end
end
Lk.worn = M.worn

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
  local want = Fa.want(ck.plus, ck.need)
  local title = c.text:gsub(' *%(.-%)$', ''):gsub('%.$', '')
  U.head(gg, title, 'Fair, ' .. ck.need, nil)
  local up, bone = U.y - 46, U.look
  U.line(gg, U.l, 62 + up, ck.skill:sub(1, 1):upper() .. ck.skill:sub(2) .. ' ' .. ck.plus, 'small')
  U.right(gg, U.r, 62 + up, 'You are ten', 'small')
  U.line(gg, U.l, 102 + up, 'You need ' .. want .. ' or better. That is ' .. (21 - want) .. ' in 20.', 'small')
  local got = roll.got
  local pic = got and ('die' .. got) or 'die'
  local b, step = bone and U.sheet(134) or U.band('page', 134, 34), bone and 21 or 22
  for i = 1, 20 do
    if i >= want then b:rect(U.l + (i - 1) * step, 138 + up, 19, 20) else b:frame(U.l + (i - 1) * step, 138 + up, 19, 20, 2, 2) end
  end
  if not bone then b:draw(gg) end
  local f = bone and b or U.band('low', 414, 386)
  local late
  if got then
    f:write(38, 0, 446 + up, roll.fell and Fa.head(got) or got .. ' and ' .. ck.plus .. ' is ' .. (got + ck.plus), 'c', WIDE)
    f:rect(U.l, 468 + up, U.w, 3)
    U.buttons(f, { { 'Turn the page', function()
      local win = Fa.wins(got, ck.plus, ck.need)
      B.S.roll, B.S.plus, B.S.need = got, ck.plus, ck.need
      B.choose({ go = win and c.go or ck.fail, sets = c.sets }, roll.n .. (win and 'a' or 'b'))
      roll = nil; to('read')
    end } }, U.FOOT)
  else
    if B.set.lessons then late = (U.note(f, gg, U.l, 440 + up, U.w, 'When a thing might not come off, a die is thrown for it. The black squares are the numbers that will do. What you are good at is added on. You always see the odds before you commit to it.')) end
    U.buttons(f, { { 'Think again', function() roll = nil; to('read') end }, { 'Throw', function() roll.got = B.d20(); roll.fell = Fa.falls(nil, roll.got, roll.got == 20 and c.go or ck.fail, ck.skill) end, true, 1.4 } }, U.FOOT)
  end
  f:draw(gg)
  P.show(gg, 'plate', pic, 72, 178 + up, function()
    local cv = R.from((P.bytes('dieb')))
    if got then
      local s = tostring(got)
      R.write(cv, 50, 168 - R.width(50, s) // 2, 135, s)
    end
    return R.bmp(cv)
  end)
  if late then late() end
  if got then for i, s in ipairs(U.wrap(roll.fell or Fa.wins(got, ck.plus, ck.need) and 'That will do.' or 'That will not do.', 420, roll.fell and U.size or 'small')) do U.mid(gg, 0, 482 + up + (i - 1) * U.pitch(), WIDE, s, not roll.fell and 'small' or nil) end end
  B.foot(gg)
end

------------------------------------------------------------------ the page being read
local function pick(c, n)
  if c.check then roll = { c = c, n = n }; to('check') return end
  B.choose(c, n)
end
local ACTS = {
  menu = function() if T.S then L.aside('menu') else to('menu') end end,
  pick = pick, field = ask_name, word = ask_word,
  go = function(where) B.go(where) end,
}
local function draw_card(gg, p)
  U.head(gg, '', '', ACTS.menu)
  local l = U.wrap(p.tag.line, 380)
  for i, s in ipairs(l) do U.mid(gg, 0, 372 + (i - 1) * U.pitch(), WIDE, s) end
  local b = U.sheet(700)
  U.buttons(b, { { p.turn.label, function() B.go(p.turn.go) end, true } }, U.FOOT)
  b:draw(gg)
  P.pic(gg, 'plate', p.tag.art, 40, 180)
  B.foot(gg)
end
local function row(b, gg, y, h, label, sub, fn, last)
  b:write(32, U.look and 32 or 28, y + h // 2 + 11, label)
  if not last then b:rect(28, y + h - 1, 424, 1) end
  U.hit(0, y, WIDE, h, fn)
  return function() if sub then U.right(gg, U.look and 448 or 452, y + h // 2 - 12, sub, 'small') end end
end
local function rows(gg, y0, h, list, top)
  local b, late = U.sheet(y0, top), {}
  for i, r in ipairs(list) do late[i] = row(b, gg, y0 + (i - 1) * h, h, r[1], r[2], r[3], i == #list) end
  return b, function() for _i, f in ipairs(late) do f() end end
end
local ASKS = { { 'Would you show it to somebody?', 'z_show', { 'Yes', 'Nearly', 'No' } }, { 'How long did it feel?', 'z_long', { 'Short', 'Right', 'Long' } },
  { 'The fights were', 'z_fights', { 'Too few', 'Right', 'Too many' } }, { 'Were you ever lost?', 'z_lost', { 'No', 'Once', 'Often' } } }
local function draw_stop(gg)
  U.head(gg, 'The end of this build', '', ACTS.menu)
  local S, f = T.S, B.S.flags
  local m = math.floor(B.S.secs / 60)
  local y = U.para(gg, U.l, U.y + 10, U.w, 'That is as far as version ' .. VERSION .. ' goes. It took ' .. m .. ' minutes' .. (S and S.sat > 1 and ', in ' .. S.sat .. ' sittings' or '') .. '. Your place is kept, and the next build goes on from here.') + 8
  local b, late = U.sheet(y), {}
  b:rect(U.l, y, U.w, 3)
  for i, q in ipairs(ASKS) do
    local yy = y + 10 + (i - 1) * 96
    late[i] = function() U.line(gg, U.l, yy, q[1]) end
    for k, a in ipairs(q[3]) do U.pick(b, U.l + (k - 1) * (U.w + 7) // 3, yy + 34, U.w // 3 - 4, 46, a, f[q[2]] == k, function() if f[q[2]] == k then return false end f[q[2]] = k end) end
  end
  U.buttons(b, { { 'Title page', function() L.leave() end }, { 'Report', function() back_to = 'read'; to('report') end, true, 1.4 } }, U.FOOT)
  b:draw(gg)
  for _i, q in ipairs(late) do q() end
  B.foot(gg)
end
local function special(gg, p)                  -- pages that are drawn by code
  if p.kind == 'card' then draw_card(gg, p)
  elseif p.kind == 'stop' then draw_stop(gg)
  elseif M.draws(p.kind) then M.draw(gg, p, ACTS)
  elseif Q.draws(p.kind) then Q.draw(gg, p, ACTS)
  else return false end
  return true
end
L.kind = special
local function draw_read(gg)
  if T.S then return L.draw(gg) end
  if not special(gg, B.page()) then B.draw(gg, ACTS) end
end
local function draw_help(gg)
  Te.help(gg, function() return after_fight(true) end, function() dkept = G.save() or dkept; G.S = nil; G.free(); L.leave() end, function() screen = 'fight' end, function() screen = 'who' end)
end

------------------------------------------------------------------ title, menu, settings
local function draw_title(gg)
  local l, up = {}, U.look and 24 or 0
  if up > 0 then U.wait = {} end
  if B.S then l[#l + 1] = { 'Go on', 'Page ' .. B.S.at, resume } end
  if not B.S then l[#l + 1] = { 'Begin', 'A new telling', begin } end
  l[#l + 1] = { 'Tellings', 'Begin another, or change', function() peeked = nil; to('tellings') end }
  l[#l + 1] = { 'Settings', nil, function() back_to = 'title'; to('settings') end }
  l[#l + 1] = { 'Report', 'Numbers, for a photo', function() back_to = 'title'; to('report') end }
  local b, late = rows(gg, 544 + up, up > 0 and 51 or 55, l, 544)
  b:draw(gg); late()
  if not P.pic(gg, 'plate', 'title', 0, 0) then gg:text(90, 240, '@TITLE@', { font = kit.font('large') }) end
  U.right(gg, up > 0 and 448 or 464, up > 0 and 764 or 772, VERSION, 'small')
end
-- three tellings can be kept. Tapping one opens it, and the buttons are about that one
local function who_is(s)                       -- somebody, in a line
  local f = s.flags
  local tr, pe = Q.chosen('t_', C.TRADES, f), Q.chosen('p_', C.PEOPLES, f)
  if not s.trip then return 'Before the first morning' end
  return C.PEOPLE[pe or 'coast'].name .. ', ' .. C.TRADE[tr or 'bell'].trade .. ', level ' .. (s.trip.level or 1)
end
local function draw_tellings(gg)
  U.head(gg, 'Tellings', 'Three can be kept', nil)
  if not peeked then peeked = {}; for i = 1, SLOTS do if i ~= B.set.slot then peeked[i] = B.peek(i) or false end end end
  local y0, h = U.y + 10, 150
  local b, late = U.sheet(y0), {}
  for i = 1, SLOTS do
    local mine = i == B.set.slot
    local s = peeked[i]
    if mine then s = B.S end
    local y = y0 + (i - 1) * (h + 10)
    if mine then b:frame(U.l, y, U.w, h, 4, 4) else b:frame(U.l, y, U.w, h, 1, 1) end
    b:write(32, U.l + 20, y + 44, s and (s.name ~= '' and s.name or 'Nobody has a name yet') or 'Nobody yet')
    U.hit(U.l, y, U.w, h, function() if mine then return false end turn_to(i); peeked = nil end)
    late[i] = function()
      U.line(gg, U.l + 20, y + 62, s and who_is(s) or 'An empty page, and a pen beside it.', 'small')
      if s then U.line(gg, U.l + 20, y + 90, (s.trip and 'Day ' .. s.trip.day .. ', p' or 'P') .. 'age ' .. s.at .. ', read for ' .. math.floor(s.secs / 60) .. ' min', 'small') end
      if mine then U.line(gg, U.l + 20, y + 118, 'This is the one that is open.', 'small') end
    end
  end
  local o = { { 'Title page', function() to('title') end } }
  if B.S then o[2] = { 'End it', function() to('sure') end }; o[3] = { 'Go on', resume, true } else o[2] = { 'Begin', begin, true } end
  U.buttons(b, o, U.FOOT)
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
end
local function draw_sure(gg)
  U.head(gg, 'End this telling?', '', nil)
  U.para(gg, U.l, U.y + 10, U.w, 'You are on page ' .. B.S.at .. ' of it. If you end it, it cannot be opened again. The other two are left as they are.')
  local b = U.sheet(700)
  U.buttons(b, { { 'Keep it', function() to('tellings') end }, { 'End it', function()
    if G.S then G.S = nil; G.free() end
    dkept, T.S, B.S, peeked = nil, nil, nil, nil
    M.leave(); L.drop(); B.forget(); B.drop(); kit.write(B.file('fight'), 'none')
    to('tellings')
  end, true, 1.4 } }, U.FOOT)
  b:draw(gg)
end
local function draw_menu(gg)
  U.head(gg, 'The book is closed on your thumb', '', nil)
  local s = B.S
  local b, late = rows(gg, 80, 62, {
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
  { 'Foes\u{2019} turn', function() return G.steps and 'One by one' or 'All at once' end, function() G.steps = not G.steps; B.set.steps = G.steps end },
  { 'Ink', function() return B.set.live and 'Follows the finger' or 'When the finger lifts' end, function() B.set.live = not B.set.live; K.live = B.set.live end },
  { 'Quotes', function() return U.straight and 'Plain' or 'Curly' end, function() U.straight = not U.straight; B.set.quotes = U.straight and 'plain' or 'curly'; U.reset() end },
  { 'Page codes', function() return B.set.codes and 'Shown' or 'Hidden' end, function() B.set.codes = not B.set.codes end },
  { 'Pages', function() return B.set.plain and 'Plain' or 'Bone' end, function() B.set.plain = not B.set.plain end },
  { 'Between pages', function() return ({ none = 'Nothing', white = 'A white one', black = 'A black one' })[B.set.clear] end, function() B.set.clear = ({ none = 'white', white = 'black', black = 'none' })[B.set.clear] end },
}
local function draw_settings(gg)
  U.head(gg, 'Settings', 'Tap to change', nil)
  local l = {}
  for i, s in ipairs(SETS) do l[i] = { s[1], s[2](), function() s[3](); B.forget(); B.save_set() end } end
  local b, late = rows(gg, U.y + 8, 46, l)
  U.buttons(b, { { 'Back', function() to(back_to or 'title') end } }, U.FOOT)
  b:draw(gg); late()
  local y = U.y + 390
  U.line(gg, 28, y, '\u{201C}These are curly,\u{201D} says the cat.'); U.line(gg, 28, y + U.pitch(), '"These are plain," says the cat.')
  U.para(gg, 28, y + 2 * U.pitch() + 12, 424, U.q('The lots are kept in a biscuit tin. There was a silver box once, and they sold it the winter the herring failed.'))
end

------------------------------------------------------------------ the report
-- from tap to page, in ms: how many, all of them together, and the worst, for each look. Kept with the settings of the reader
local MS = {}
local function times()
  local o = {}
  for _i, k in ipairs({ { 'd', 'day' }, { 'n', 'dark' }, { 'p', 'plain' } }) do local m = MS[k[1]]; if m then o[#o + 1] = k[2] .. ' ' .. m[2] // m[1] .. ' to ' .. m[3] end end
  return 'Tap to page, usual to worst: ' .. (#o > 0 and table.concat(o, ', ') or 'none yet') .. (H.blanks and ', empty frames ' .. H.blanks or '')
end
local function draw_report(gg)
  U.head(gg, 'Report', '@TITLE@ ' .. VERSION, nil)
  local f = kit.font('small')
  local x0, y, pitch = U.look and 26 or 16, U.y + 10, 23
  local b = U.sheet(700)
  U.buttons(b, { { 'Back', function() to(back_to or 'title') end } }, U.FOOT)
  b:draw(gg)
  local function line(s) for _i, l in ipairs(U.wrap(s, 464 - 2 * x0 + 16, 'small')) do gg:text(x0, y, l, { font = f }); y = y + pitch end end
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
    if T.S then
      local S = T.S
      line('Depth ' .. S.depth .. ', ' .. Q.me().people:sub(1, 1) .. Q.me().trade:sub(1, 2) .. ', sittings ' .. S.sat .. ', day ' .. S.day .. ' hour ' .. S.hour .. ', water ' .. S.water .. ', walks ' .. S.walks .. ', throws ' .. (S.wins or 0) .. ' of ' .. (S.rolls or 0) .. ', bought ' .. (S.bought or 0) .. ', asked ' .. (S.asked or 0) .. ', under ' .. (S.went or 0))
      local q = {}
      for k, v in pairs(S.spent or {}) do q[#q + 1] = k .. ' ' .. (v + 30) // 60 end
      table.sort(q)
      line('Minutes ' .. (#q > 0 and table.concat(q, ', ') or 'none'))
      line('Fights ' .. (S.fl and table.concat(S.fl, '; ') or 'none'))
      local a = {}
      for i, w in ipairs(ASKS) do a[i] = w[3][s.flags[w[2]] or 0] or '?' end
      line('You: show ' .. a[1] .. ', length ' .. a[2] .. ', fights ' .. a[3] .. ', lost ' .. a[4])
    end
  end
  y = y + 6
  line('Turns in ms: wait, draw, then free')
  local t = H.turns
  for i = math.max(1, #t - (T.S and 5 or 9)), #t do
    gg:text(x0, y, t[i].code, { font = f })
    for k, v in ipairs({ t[i].wait, t[i].draw, t[i].free }) do gg:text(110 + (k - 1) * 90, y, tostring(math.floor(v)), { font = f }) end
    y = y + pitch
  end
  line(times())
  line('Taps ' .. H.taps .. ', too early ' .. H.ignored .. ', frames ' .. H.frames)
  line('Pictures ' .. P.made .. ' by ' .. P.way .. ' and ' .. P.hexway .. (P.why and ', trouble: ' .. P.why or ', no trouble'))
  line('Quote widths ' .. (U.qwidths or ''))
  local v, o = H.vitals(), {}
  for i = 1, math.min(8, #v) do o[i] = (v[i][1] .. ' ' .. v[i][2]):gsub('_', ' ') end      -- an underscore means italics here
  line('Host: ' .. (#o > 0 and table.concat(o, ', ') or 'says nothing'))
  if H.drawerr then line('Draw error: ' .. H.drawerr) end
end

------------------------------------------------------------------ wiring
local DRAW = { title = draw_title, tellings = draw_tellings, sure = draw_sure, read = draw_read, check = draw_check, menu = draw_menu, settings = draw_settings, report = draw_report,
  yard = function(gg) Te.Y.draw(gg) end, help = draw_help, who = function(gg) Te.who(gg, G.S and G.sides() or T.comers(), function() screen = 'help' end, function() screen = 'fight' end) end,
  fight = function(gg) G.draw(gg, function() Te.sure = false; screen = 'help' end) end }
H.start({
  draw = function(gg)
    if screen == 'fight' and G.mode == 'over' then after_fight() end
    see(); U.begin(gg); DRAW[screen](gg); U.finish()
  end,
  tap = U.tap, hold = U.hold,
  pointer = function(ev) if screen == 'read' and B.S and B.page().kind == 'draw' then return M.pointer(ev) end return false end,
  swipe = function(d)
    if screen ~= 'read' then return false end
    if T.S then return L.swipe(d) end
    local p = B.page()
    if p.kind ~= '' then return false end
    return B.turn(d)
  end,
  back = function()
    if screen == 'title' then return false end
    if screen == 'check' then if roll and roll.got then return true end roll = nil; to('read')
    elseif screen == 'read' and T.S then L.press_back()
    elseif screen == 'fight' then if not G.back() then Te.sure = false; screen = 'help' end
    elseif screen == 'help' then screen = 'fight'
    elseif screen == 'who' then screen = 'help'
    elseif screen == 'yard' then B.go('1B03'); screen = 'read'; L.read()
    elseif screen == 'read' then if B.page().kind ~= '' or not B.turn(-1) then to('menu') end
    elseif screen == 'menu' then resume()
    elseif screen == 'sure' then to('tellings')
    elseif screen == 'tellings' then to('title')
    else to(back_to or 'title') end
    return true
  end,
  place = function()
    local s = B.S
    return screen .. (screen == 'fight' and G.place() or '') .. (screen == 'yard' and Te.place() or '') .. (screen == 'read' and T.S and L.place() or s and s.at .. '/' .. s.leaf or '') .. (roll and roll.got and 'got' or '')
  end,
  look = function() return U.look end,
  -- a page of another kind than the one before, and what to show for a moment in between
  ahead = function() if screen == 'read' and B.S and (not T.S or L.screen == 'read') then local l = B.ahead(); if U.look then table.insert(l, 1, U.look .. 'rmid') end return l end end,
  scene = function() return screen .. (screen == 'fight' and G.mode or screen == 'read' and (T.S and L.screen or '') .. (B.S and B.S.at or '') or '') end,
  clear = function() return B.set.clear ~= 'none' and B.set.clear or nil end,
  noted = function(l)
    local k, ms = l.look or 'p', math.floor(l.wait + l.draw)
    local m = MS[k] or { 0, 0, 0 }
    MS[k] = { m[1] + 1, m[2] + ms, math.max(m[3], ms) }
  end,
  code = function() return screen == 'read' and (T.S and L.screen ~= 'read' and L.screen or B.S and B.S.at) or screen end,
  save = function()
    if (screen == 'fight' or screen == 'help' or screen == 'who') and G.S then dkept = G.save() end
    kit.write(B.file('fight'), dkept or 'none')
    local o = {}
    for k, m in pairs(MS) do o[#o + 1] = k .. '=' .. table.concat(m, ',') end
    kit.write('times.txt', table.concat(o, '\n') .. '\n')
    if B.S then B.save() end
  end,
})

function on_load()
  local ok, e = pcall(function()
    B.load_set()
    G.steps = B.set.steps; G.on_steps = function(on) B.set.steps = on; B.save_set() end
    U.set_size(B.set.size); K.live = B.set.live
    local can = U.find_quotes()
    U.straight = B.set.quotes == 'plain' or (B.set.quotes == 'auto' and not can)
    W.load('words.txt')
    for k, v in pairs(kit.kv(kit.read('times.txt'))) do local a, b, c = v:match('^(%d+),(%d+),(%d+)$'); if a then MS[k] = { tonumber(a), tonumber(b), tonumber(c) } end end
    open_kept()
  end)
  if not ok then H.err = tostring(e) end
end
function on_draw(_c, gg) H.on_draw(gg) end
function on_input(_c, ev) return H.on_input(ev) end
function on_leave() H.leave() end

if rawget(_G, '__TEST') then
  __TEST.api = { check = function(c, n, got) roll = { c = c, n = n, got = got, fell = Fa.falls(nil, got, got == 20 and c.go or c.check.fail, c.check.skill) }; to('check') end, Fa = Fa, W = require('words'), Lk = Lk, H = H, P = P, R = R, U = U, B = B, K = K, M = M, F = F, G = G, T = T, L = L, D = D, Te = Te, Q = Q, to = to, set_screen = function(x) screen = x end, screen = function() return screen end, begin = begin, step = nil }
end
