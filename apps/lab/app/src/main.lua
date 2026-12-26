-- Given Lab, Stage 3: a day on the Practice Shore, a yard to learn in, and two fights. Nothing here is from the story.
-- The reader tests of Stage 0 are in the history at 0.0.1; their answers are in docs/device-results.md.
local H, P, U, F, W, G, C = require('host'), require('pics'), require('ui'), require('fight'), require('words'), require('board'), require('cast')
local B, T, L, D, Lk = require('book'), require('trip'), require('land'), require('day'), require('look')
B.start = 'GA01'
local VERSION = '@VERSION@'
local W0 = 480
local screen = 'home'
local SET = { size = 'medium', depth = 2, hour = 'n', clear = 'none' }
local LOG = {}                                 -- finished fights: strings, newest last
local ANS = {}                                 -- answers
local kept                                     -- text of a fight that was put down
local dayfight                                 -- the fight in hand is one from the day
local dkept                                    -- text of that one, put down
local last                                     -- the fight just finished
local back_to
local open

local function foot(b, list) U.buttons(b, list, U.FOOT) end
local function ask(b, y, key, list)
  for i, a in ipairs(list) do
    local w = (440 - 8 * (#list - 1)) // #list
    U.pick(b, 20 + (i - 1) * (w + 8), y, w, 46, a, ANS[key] == a, function() if ANS[key] == a then return false end ANS[key] = a end)
  end
end
local function rows(b, y0, h, list)            -- large labels with a small note at the right
  local late = {}
  for i, r in ipairs(list) do
    local y = y0 + (i - 1) * h
    b:write(32, 28, y + h // 2 + 11, r[1])
    if i < #list then b:rect(28, y + h - 1, 424, 1) end
    U.hit(0, y, W0, h, r[3])
    late[i] = function(gg) if r[2] then U.right(gg, 452, y + h // 2 - 12, r[2], 'small') end end
  end
  return function(gg) for _i, f in ipairs(late) do f(gg) end end
end

------------------------------------------------------------------ the yard, a lesson in eight pages
local Y = { at = '1' }
F.KIND.watcher = { side = 0, fig = 1, person = true, name = 'Tam' }
local YARD = {
  ['1'] = { n = 1, p = { 'Everyone here learned to fight on that barrel. It has a better record than most of them. \u{201C}Show me how you walk,\u{201D} says Tam.' },
    l = 'You get two actions a turn. A walk of up to three squares is one. Tap the big ring by the barrel.', rings = { { 1, 3 }, { 0, 2 }, { 1, 2 }, { 2, 3 }, { 1, 4 }, { 0, 4 } }, big = { 2, 2 },
    b = { { 'I know all this', 'home' }, { 'Walk there', '2' } } },
  ['2'] = { n = 2, p = { 'The barrel lets you come.' }, l = 'Tap a foe, and then a blow. You always see the odds before you commit to it.', aim = true,
    b = { { 'Strike the barrel', '3', '5 harm, 16 in 20' } } },
  ['3'] = { n = 3, die = 12, p = { '12 and 5 is 17, and it needed 10. That was your two actions. The barrel spends its own turn being a barrel. \u{201C}Now move it,\u{201D} says Tam.' },
    l = 'Some things are better pushed than hit. A push takes one action and no roll.', aim = true, b = { { 'Push the barrel', '4', 'One square, no roll' } } },
  ['4'] = { n = 4, p = { 'It goes over, and comes open. It turns out to have been full of lamp oil since before you were born.' },
    l = 'Look at the ground. This hatching is oil. It is slippery, and it burns. Water and salt have tricks of their own.', b = { { 'Tam looks at the wall', '5' } } },
  ['5'] = { n = 5, p = { 'A Curate has come over the wall. They come for whoever is doing worst, which at present is the barrel.' }, labels = true,
    l = 'White underfoot is yours, black is theirs, gray is nobody\u{2019}s. The word by a foe is what it means to do next. It is never a lie. The bar is its life.', b = { { 'End your turn', '6', 'Keep your last action, and see' } } },
  ['6'] = { n = 5, nums = { 'The Curate steps nearer and folds its hands, or what it has.', 'The barrel leaks.', 'Tam finishes his biscuit.' },
    l = 'Their whole turn comes as one picture. Read it by the numbers.', b = { { 'Your turn', '7' } } },
  ['7'] = { n = 6, p = { '\u{201C}You could hit it,\u{201D} says Tam. \u{201C}Think of something else first.\u{201D}' }, l = 'There is always another way past a foe. Fighting is only the loud one.', labels = true,
    o = { { 'Hit it. (12 in 20)', '8a' }, { 'Say that the barrel is feeling much better.', '8b' }, { 'Light the oil.', '8c' } } },
  ['8a'] = { n = 6, die = 14, p = { 'You hit it. It is deeply offended, and also hit. It leaves by the gate, like a person.', '\u{201C}You will do,\u{201D} says Tam, which is not true yet, and is kind.' } },
  ['8b'] = { n = 6, p = { 'The Curate looks at the barrel. Then it unfolds its hands and goes, like somebody got out of bed for nothing.', '\u{201C}Well,\u{201D} says Tam. He writes that one down.' } },
  ['8c'] = { n = 6, p = { 'The yard is very bright for two rounds. Somebody comes to a window and looks at Tam. Tam looks at you.', 'The Curate has gone. So have your eyebrows, under there.' } },
}
for _i, k in ipairs({ '8a', '8b', '8c' }) do YARD[k].l = 'That is all of it. The rest comes up as you go, and is kept under the heading of every fight.'; YARD[k].b = { { 'Out by the gate', 'done' } } end
local function yard_state(at)
  local S = F.new({ id = 'yard', lesson = true, units = { { 'you', 0, 3 }, { 'barrel', 3, 2 }, { 'watcher', 5, 1 }, { 'curate', 3, 0 }, { 'rock', 0, 0 }, { 'rock', 5, 4 }, { 'barrel', 1, 0 }, { 'barrel', 0, 1 } } }, 2, 7)
  local you, cask, cur = S.units[1], S.units[2], S.units[4]
  local n = tonumber(at:sub(1, 1))
  cur.gone = 'left'
  if n >= 2 then you.c, you.r = 2, 2 end
  if n >= 4 then
    cask.c, cask.kind = 4, 'hull'
    for _i, q in ipairs({ { 3, 2 }, { 4, 2 }, { 4, 3 } }) do F.lay(S, q[1], q[2], at == '8c' and 'fire' or 'oil', 9) end
  end
  if n >= 5 and n < 8 then cur.gone = nil; if n >= 6 then cur.r = 1 end end
  S.gver = 'y' .. at
  return S
end
local function yard_go(k)
  if k == 'home' then open('home') return end
  if k == 'done' then ANS.yard = 'done'; open('home') return end
  Y.at, Y.S = k, yard_state(k)
  G.changed()
end
function Y.draw(gg)
  local q = YARD[Y.at]
  U.head(gg, 'The yard', 'Lesson ' .. q.n .. ' of 6', nil)
  local discs
  if q.nums then
    local a, b, c = { G.centre(3, 1) }, { G.centre(4, 2) }, { G.centre(5, 1) }
    discs = { { a[1] - 30, a[2] - 40, 1 }, { b[1] + 30, b[2] - 26, 2 }, { c[1] - 28, c[2] - 44, 3 } }
  end
  G.picture(gg, Y.S, { labels = q.labels, discs = discs })
  for _i, r in ipairs(q.rings or {}) do G.ring(gg, { c = r[1], r = r[2] }, false, Y.S) end
  if q.big then
    G.ring(gg, { c = q.big[1], r = q.big[2] }, true, Y.S)
    G.touch(Y.S, { { c = q.big[1], r = q.big[2], ring = true, fn = function() yard_go('2') end } })
  end
  G.brackets(gg, Y.S.units[1])
  if q.aim then G.oval(gg, Y.S.units[2]) end
  local top = G.BOTTOM
  -- your size of letter if it fits, small if not
  local size, pitch
  local FOOT = 736
  local floor_y = q.o and 800 - 8 - 46 * #q.o or FOOT - 4
  for _i, s in ipairs({ { U.size, U.pitch() }, { U.size, U.pitch() - (U.size == 'medium' and 3 or 0) }, { 'small', 26 } }) do
    size, pitch = s[1], s[2]
    local h = 8
    for k, p in ipairs(q.p or {}) do h = h + math.max(q.die and k == 1 and 66 or 0, #U.wrap(p, 448, size, q.die and k == 1 and 74 or nil, q.die and math.ceil(66 / pitch) or nil) * pitch) + 6 end
    for _k, p in ipairs(q.nums or {}) do h = h + #U.wrap(p, 416, size) * pitch + 4 end
    if q.l then h = h + 26 + #U.wrap(q.l, 431, size) * pitch end
    if top + h <= floor_y then break end
  end
  local b = U.band('panel', top, 800 - top)
  b:rect(0, top, W0, 3)
  local late, y = {}, top + 8
  local function para(x, w, s) for _k, t in ipairs(U.wrap(s, w, size)) do local yy = y; late[#late + 1] = function() gg:text(x, yy + (pitch - kit.line_h(size)) // 2, t, { font = kit.font(size) }) end; y = y + pitch end end
  for i, p in ipairs(q.nums or {}) do b:write(26, 18, y + pitch // 2 + 9, tostring(i)); para(48, 416, p); y = y + 4 end
  for i, p in ipairs(q.p or {}) do
    if q.die and i == 1 then                   -- a throw: the die stands beside the first lines
      local n, y1 = math.ceil(66 / pitch), y
      b:die(16, y + 2, q.die)
      for k, t in ipairs(U.wrap(p, 448, size, 74, n)) do local yy = y; late[#late + 1] = function() gg:text(k <= n and 90 or 16, yy + (pitch - kit.line_h(size)) // 2, t, { font = kit.font(size) }) end; y = y + pitch end
      y = math.max(y, y1 + 66)
    else para(16, 448, p) end
    y = y + 6
  end
  if q.l then
    local h = 26 + #U.wrap(q.l, 431, size) * pitch
    b:rect(16, y, 5, h); b:write(26, 33, y + 20, 'How it is done')
    y = y + 26; para(33, 431, q.l)
  end
  local subs
  if q.o then
    for i, o in ipairs(q.o) do
      local yy = floor_y + 4 + (i - 1) * 46
      b:write(26, 22, yy + 31, tostring(i)); b:rect(20, yy, 440, 1)
      late[#late + 1] = function() U.line(gg, 56, yy + 10, o[1], 'small') end
      U.hit(0, yy, W0, 46, function() yard_go(o[2]) end)
    end
  else
    local l = {}
    for i, o in ipairs(q.b) do l[i] = { o[1], function() yard_go(o[2]) end, i == #q.b, 1, o[3] } end
    subs = U.buttons(b, l, FOOT, 56)
  end
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
  if subs then U.subs(gg, subs) end
end

------------------------------------------------------------------ the day
local sure = false
local fresh_start = true                       -- the first look since the app was opened
local function day_on()                        -- there is a day to go on with
  return T.S ~= nil and B.S ~= nil
end
local function day_go()                        -- into it, by way of the page that says where you were
  if fresh_start then T.S.sat = T.S.sat + 1; fresh_start = false; L.to('recap') end
  B.clock(); screen = 'day'
  L.drop()
  if L.screen ~= 'recap' and T.S.fighting then L.resume() end
end
function L.resume()
  T.dress()
  if T.S.fighting and dkept and D.fights[T.S.fighting] and G.resume(D.fights[T.S.fighting], dkept) then
    dayfight = true; screen = 'fight'
    L.read()
    return
  end
  T.S.fighting = nil
  L.read()
end
function L.leave() open('home') end
function L.fight(id)
  T.dress()
  T.S.fighting = id
  dkept = nil; dayfight = true
  G.begin(D.fights[id], T.S.depth, H.now(), T.fighters())
  for k, v in pairs(T.S.bag) do G.S.bag[k] = v end
  screen = 'fight'
end
local function log_fight(S, title)
  local dead, left = 0, 0
  for _i, e in ipairs(S.ended or {}) do if S.units[e[1]].side == 2 then if e[2] == 'dead' then dead = dead + 1 else left = left + 1 end end end
  local rounds = G.mode == 'foes' and S.round - 1 or S.round
  local secs = math.floor(G.elapsed())
  LOG[#LOG + 1] = title .. ', ' .. ({ 'Slack', 'Ebb', 'Flood' })[S.depth] .. ': ' .. S.over .. ', ' .. rounds .. ' rounds, ' .. secs // 60 .. ' min ' .. secs % 60 .. ' s, ' .. G.taps .. ' taps, '
    .. dead .. ' killed, ' .. left .. ' left, ' .. (S.fell or 0) .. ' under, ' .. (S.talked or 0) .. ' said'
  if #LOG > 8 then table.remove(LOG, 1) end
  return { id = S.id, won = S.over == 'won', depth = S.depth, rounds = rounds, secs = secs, taps = G.taps, dead = dead, left = left, fell = S.fell or 0, talk = S.talked or 0 }
end
local function day_after(gave_up)              -- a fight from the day is decided
  local S, id = G.S, T.S.fighting
  local f = D.fights[id]
  local won, dead = S.over == 'won', 0
  for _i, e in ipairs(S.ended or {}) do if S.units[e[1]].side == 2 and e[2] == 'dead' then dead = dead + 1 end end
  if gave_up then S.over = 'gave up'; log_fight(S, f.title) end
  T.after(S)
  T.S.fighting, dkept, dayfight = nil, nil, false
  G.S = nil; G.free()
  B.go(not won and f.lost or dead == 0 and f.talked or f.won)
  screen = 'day'; L.read()
end
local function draw_begin(gg)
  U.head(gg, 'A day out', 'The Practice Shore', nil)
  local y = 58
  local on = day_on() and B.S.at ~= 'GB07'
  for _i, t in ipairs({ 'A day and a night on the Practice Shore, with a chart, water to be careful of, and people to talk to. None of it is in the game.',
    on and 'You are in the middle of one. Beginning again ends it.' or 'It takes about 40 minutes. Stop whenever you like, wherever you are, and it will tell you where you were.' }) do y = U.para(gg, 20, y, 440, t) + 12 end
  y = math.max(y + 6, 420)
  local b = U.band('page', y, 800 - y)
  b:write(26, 20, y + 24, 'How deep?')
  for i = 1, 3 do U.pick(b, 20 + (i - 1) * 149, y + 36, 142, 50, ({ 'Slack', 'The Ebb', 'The Flood' })[i], SET.depth == i, function() if SET.depth == i then return false end SET.depth = i end) end
  foot(b, { { 'Back', function() open('home') end }, { on and not sure and 'Begin again' or on and 'Sure?' or 'Begin', function()
    if on and not sure then sure = true return end
    sure = false; fresh_start = false
    dkept = nil
    T.begin(SET.depth); B.forget(); B.clock()
    screen = 'day'; L.read()
  end, true, 1.6 } })
  b:draw(gg)
  U.para(gg, 20, y + 98, 440, D.depths[SET.depth])
end
local function draw_end(gg)                    -- after the far gate
  U.head(gg, 'The end of the day', D.fights and #D.signed() .. ' names', nil)
  local S = T.S
  local m = math.floor(B.S.secs / 60)
  local y = U.para(gg, 20, 58, 440, 'That is the whole of the Practice Shore. It took ' .. m .. ' minutes' .. (S.sat > 1 and ', in ' .. S.sat .. ' sittings' or '') .. '. You could have done it quite differently.') + 10
  local b = U.band('page', y, 800 - y)
  b:rect(20, y, 440, 3)
  local late = {}
  for i, q in ipairs({ { 'Could you stop and come back to it?', 'day_back', { 'Yes', 'Nearly', 'No' } }, { 'How long did it feel?', 'day_long', { 'Short', 'Right', 'Long' } },
    { 'Counting water was', 'day_water', { 'Good', 'Fine', 'A chore' } }, { 'Would you want another day?', 'day_more', { 'Yes', 'Maybe', 'No' } } }) do
    local yy = y + 10 + (i - 1) * 100
    late[i] = function() U.line(gg, 20, yy, q[1]) end
    ask(b, yy + 36, q[2], q[3])
  end
  foot(b, { { 'Home', function() open('home') end }, { 'Results', function() open('results') end, true, 1.4 } })
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
end

------------------------------------------------------------------ the new look, on trial: one fight, one conversation, and what they leave behind
local HOURS = { d = 'By day', n = 'After dark' }
local SAY = { at = '1' }
local TALK = {
  ['1'] = { face = 'copy', who = 'Fair Copy', p = { 'Fair Copy is cutting marks in the sea wall. Four, and one across. Four, and one across.', '\u{201C}Twenty two,\u{201D} says Fair Copy, and looks you up and down, to check. \u{201C}That is how much of you there is. I like to keep count of everybody.\u{201D}' },
    o = { { '\u{201C}What happens when you run out of wall?\u{201D}', '2' }, { 'Count them yourself. (Wits, 14 in 20)', '3', 7 }, { 'Ask who the short row is.', '4' } } },
  ['2'] = { face = 'copy', who = 'Fair Copy', p = { '\u{201C}There is a great deal of wall,\u{201D} says Fair Copy. \u{201C}I have looked into it. It goes on past the end of us.\u{201D}' }, b = { 'Go on', '5' } },
  ['3'] = { face = 'copy', who = 'Fair Copy', p = { 'You make it twenty two as well. Fair Copy is pleased, and cuts one small mark lower down, to say that it was checked.' }, b = { 'Go on', '5' } },
  ['3x'] = { face = 'copy', who = 'Fair Copy', p = { 'You make it twenty five. Fair Copy looks at you for some time, and then counts your fingers.' }, b = { 'Go on', '5' } },
  ['4'] = { face = 'copy', who = 'Fair Copy', p = { '\u{201C}That is the barrel in the yard,\u{201D} says Fair Copy. \u{201C}It has not had a good year.\u{201D}' }, b = { 'Go on', '5' } },
  ['5'] = { face = 'tallow', who = 'Mrs Tallow', d = { 'Mrs Tallow has her lamp lit, in the middle of the day. She looks from it to the sun.', '\u{201C}That one goes out at six,\u{201D} she says. \u{201C}This one is mine.\u{201D}' },
    n = { 'Mrs Tallow has turned her lamp down, and is looking at the moon.', '\u{201C}Somebody has left that on,\u{201D} she says.' },
    o = { { '\u{201C}It has been on for a long time.\u{201D}', '6' }, { 'Offer to see to it.', '7' } } },
  ['6'] = { face = 'tallow', who = 'Mrs Tallow', p = { '\u{201C}Then think of the oil,\u{201D} says Mrs Tallow. She does think of it. You can see her doing the sum.' }, b = { 'Go on', '8' } },
  ['7'] = { face = 'tallow', who = 'Mrs Tallow', p = { 'You reach up as far as you can. It turns out to be a good deal farther than that.', '\u{201C}Well,\u{201D} says Mrs Tallow. \u{201C}Now we know where it is.\u{201D}' }, b = { 'Go on', '8' } },
  ['8'] = { face = 'tam', who = 'Tam', p = { 'Tam has been listening with his eyes shut. \u{201C}Is mine still up there?\u{201D} he says.', 'Fair Copy counts it. It is twenty six.', '\u{201C}Good,\u{201D} says Tam, and goes back to sleep.' }, b = { 'That is all of it', 'done' } },
}
local function talk_go(k, need)
  SAY.die = nil
  if need then SAY.die = B.d20(); if SAY.die < need then k = k .. 'x' end end
  if k == 'done' then open('look') return end
  SAY.at = k
end
local function draw_talk(gg)
  local q, rows = TALK[SAY.at], nil
  if q.o then rows = {}; for i, o in ipairs(q.o) do rows[i] = { o[1], function() talk_go(o[2], o[3]) end } end end
  Lk.talk(gg, { title = 'The sea wall', tag = HOURS[SET.hour], face = q.face, who = q.who, die = SAY.die, text = q.p or q[SET.hour], rows = rows, go = q.b and { q.b[1], function() talk_go(q.b[2]) end } })
end
local function set_hour(h) SET.hour = h; if G.S and G.S.look then G.S.look = h; G.changed() end end
local function draw_look(gg)
  U.head(gg, 'The new look', 'On trial', nil)
  local y = U.para(gg, 20, 58, 440, 'Bone, rope and tally marks, by day and after dark. Play some of each, and watch for shadows of the page before.') + 10
  local b = U.band('page', y, 800 - y)
  b:write(26, 20, y + 26, 'What time is it?')
  for i, h in ipairs({ 'd', 'n' }) do U.pick(b, 20 + (i - 1) * 224, y + 38, 216, 50, HOURS[h], SET.hour == h, function() if SET.hour == h then return false end set_hour(h) end) end
  b:write(26, 20, y + 128, 'Before each new page, show')
  for i, c in ipairs({ { 'none', 'Nothing' }, { 'white', 'White' }, { 'black', 'Black' } }) do U.pick(b, 20 + (i - 1) * 149, y + 140, 142, 50, c[2], SET.clear == c[1], function() if SET.clear == c[1] then return false end SET.clear = c[1] end) end
  local y1 = y + 206
  local on = kept and kept:match('look="(%l)"')
  local late = rows(b, y1, 60, {
    { on and 'Go on with the fight' or 'A fight', not on and 'The Low Landing' or nil, function()
      T.undress(); dayfight = false
      if on and G.resume(C.fights.low, kept) then set_hour(SET.hour); screen = 'fight' return end
      G.begin(C.fights.low, SET.depth, H.now()); kept = nil
      G.S.look = SET.hour; G.changed()
      open('fight')
    end },
    { 'A conversation', 'Two minutes', function() talk_go('1'); screen = 'talk' end },
    { 'What did you see?', ANS.lk_day and ANS.lk_dark and 'Answered' or 'Five questions', function() open('saw') end } })
  foot(b, { { 'Home', function() open('home') end } })
  b:draw(gg); late(gg)
  U.para(gg, 20, y1 + 190, 440, 'Under the heading of the fight you can change the time without leaving it.', 'small')
end
local function draw_saw(gg)
  U.head(gg, 'What did you see?', 'The new look', nil)
  local b, late = U.band('page', 50, 750), {}
  for i, q in ipairs({ { 'Shadows of the last page, by day', 'lk_day', { 'None', 'Faint', 'Bad' } }, { 'Shadows, after dark', 'lk_dark', { 'None', 'Faint', 'Bad' } },
    { 'Showing white or black first', 'lk_clear', { 'White helps', 'Black helps', 'No use' } }, { 'After dark, taps felt', 'lk_quick', { 'The same', 'Slower', 'Too slow' } },
    { 'Which would you keep?', 'lk_keep', { 'Both', 'Day only', 'Neither' } } }) do
    local yy = 62 + (i - 1) * 98
    late[i] = function() U.line(gg, 20, yy, q[1]) end
    ask(b, yy + 36, q[2], q[3])
  end
  b:rect(20, 556, 440, 1)
  foot(b, { { 'Back', function() open('look') end }, { 'Results', function() open('results') end, true, 1.4 } })
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
  U.para(gg, 20, 566, 440, 'If a shadow stays, a photo of it would help. So would the page of Results.', 'small')
end

------------------------------------------------------------------ before a fight, and after it
local pickd                                    -- the fight about to begin
local ABOUT = { 'For the story. Foes are gentler and slower.', 'The game as meant. Foes press hard.', 'Foes hit harder, last longer and gang up.' }
local function draw_intro(gg)
  local d = C.fights[pickd]
  U.head(gg, d.title, 'The Practice Shore', nil)
  local y = 58
  for _i, t in ipairs(W.all(pickd .. '.intro')) do y = U.para(gg, 20, y, 440, t) + 12 end
  y = math.max(y + 6, 420)
  local b = U.band('page', y, 800 - y)
  b:write(26, 20, y + 24, 'How deep?')
  for i = 1, 3 do U.pick(b, 20 + (i - 1) * 149, y + 36, 142, 50, ({ 'Slack', 'The Ebb', 'The Flood' })[i], SET.depth == i, function() if SET.depth == i then return false end SET.depth = i end) end
  foot(b, { { 'Back', function() open('home') end }, { 'Begin', function()
    T.undress(); dayfight = false
    G.begin(d, SET.depth, H.now()); kept = nil
    open('fight')
  end, true, 1.6 } })
  b:draw(gg)
  U.para(gg, 20, y + 98, 440, ABOUT[SET.depth])
end
local function finished()                      -- called once, when a fight is decided
  local S = G.S
  if dayfight then log_fight(S, D.fights[S.id].title) return end
  last = log_fight(S, (C.fights[S.id].title:gsub('^The ', '')) .. (S.look and ' ' .. HOURS[S.look]:lower() or ''))
  kept = nil
end
G.ended = finished
local function draw_over(gg)
  local l = last
  U.head(gg, l.won and 'Won' or 'Lost', C.fights[l.id].title, nil)
  local key = not l.won and 'lost' or l.dead == 0 and 'won.talked' or l.left == 0 and 'won.killed' or 'won.mixed'
  local y = U.para(gg, 20, 60, 440, W.all(key)[1] or '') + 16
  local lines = { 'Rounds: ' .. l.rounds .. '. Time: ' .. l.secs // 60 .. ' min ' .. l.secs % 60 .. ' s. Taps: ' .. l.taps .. '.', 'Killed: ' .. l.dead .. '. Went home: ' .. l.left .. '. Your people who went under: ' .. l.fell .. '.' }
  for _i, s in ipairs(lines) do y = U.para(gg, 20, y, 440, s) + 4 end
  y = math.max(y + 14, 380)
  local b = U.band('page', y, 800 - y)
  b:rect(20, y, 440, 3)
  ask(b, y + 46, 'fun_' .. l.id, { 'Yes', 'Nearly', 'No' })
  ask(b, y + 138, 'long_' .. l.id, { 'Short', 'Right', 'Long' })
  foot(b, { { 'Home', function() open('home') end }, { 'Again', function() pickd = l.id; open('intro') end, true, 1.4 } })
  b:draw(gg)
  U.line(gg, 20, y + 12, 'Was it fun?'); U.line(gg, 20, y + 104, 'How long did it feel?')
end

------------------------------------------------------------------ under the heading of a fight
local HELP = {
  'White underfoot is yours, black is theirs, gray is nobody\u{2019}s. The dice are the same.',
  'You each have two actions a turn. A walk is one, and so is a blow, a push or a word.',
  'Hold a finger on a skill, a foe or a square to read about it, or tap the question mark.',
  'Tap a foe to hear what it means to do. The dotted arrow points at its target.',
  '\u{201C}Walk first\u{201D} on a button: one tap shows the way, a second one walks there and does it.',
  '\u{201C}Shoves\u{201D} or \u{201C}drags\u{201D} on a button: if it lands, they will be moved.',
  'Squares are counted along the lines, never across a corner.',
  'At 0 you go under. The others have 3 rounds to reach you.',
  'When More says Talk, you can talk to that foe. All but one will answer, and that one minds the light.',
}
local giving_up = false
local function draw_who(gg)                    -- what each of the four can do
  U.head(gg, 'Who does what', '', nil)
  local b = U.band('page', 46, 754)
  foot(b, { { 'Back', function() screen = 'help' end }, { 'Fight on', function() screen = 'fight' end, true, 1.2 } })
  local late, y = {}, 54
  for _i, n in ipairs(C.party) do
    local k = F.KIND[n]
    b:write(26, 16, y + 24, k.title .. ', ' .. k.trade)
    local br = F.SKILL[k.breaker]
    local t = k.about .. ' With a full Swell, ' .. br.name .. ': ' .. br.gives .. '.'
    local y1 = y + 32
    late[#late + 1] = function() local q = y1; for _k, l in ipairs(U.wrap(t, 448, 'small')) do gg:text(16, q + 1, l, { font = kit.font('small') }); q = q + 24 end end
    y = y1 + #U.wrap(t, 448, 'small') * 24 + 12
  end
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
end
local function draw_help(gg)
  U.head(gg, 'How it is done', '', nil)
  local y, size, pitch, gap = 56, 'small', 26, 10
  local n = 0
  for _i, s in ipairs(HELP) do n = n + #U.wrap(s, 448, U.size) end
  if U.size == 'medium' and n * 28 + #HELP * 6 <= 590 then size, pitch, gap = 'medium', 28, 6 end
  local b = U.band('page', 640, 160)
  foot(b, { { giving_up and 'Sure?' or 'Give up', function()
    if not giving_up then giving_up = true return end
    giving_up = false
    if dayfight then return day_after(true) end
    G.S = nil; G.free(); kept = nil; open('home')
  end }, { 'Put it down', function() open('home') end, false, 1.2 }, { 'Fight on', function() screen = 'fight' end, true, 1.2 } })
  local k = { { 'Who does what', function() screen = 'who' end } }
  if G.S and G.S.look then local h = SET.hour == 'n' and 'd' or 'n'; k[2] = { HOURS[h], function() set_hour(h); screen = 'fight' end } end
  U.buttons(b, k, 650, 50)
  b:draw(gg)
  for _i, s in ipairs(HELP) do
    for _k, l in ipairs(U.wrap(s, 448, size)) do gg:text(16, y + (pitch - kit.line_h(size)) // 2, l, { font = kit.font(size) }); y = y + pitch end
    y = y + gap
  end
end

------------------------------------------------------------------ home and results
local function draw_home(gg)
  U.head(gg, 'Given Lab', 'Stage 3, a whole day', nil)
  local y0 = U.para(gg, 28, 58, 424, 'A day on the Practice Shore, a yard to learn in, and two fights. Nothing here is in the game.') + 12
  local b = U.band('page', y0, 800 - y0)
  local l = {}
  local on = kept and kept:match('id="(%w+)"')
  if day_on() then
    local over = B.page().kind == 'end'
    l[1] = { over and 'The end' or 'Go on', over and 'The day is done' or T.S.fighting and 'In a fight' or T.cap(T.clock()) .. ', ' .. D.places[T.S.at].name:gsub('^The', 'the'), day_go }
  end
  l[#l + 1] = { 'A day out', day_on() and 'Begin again' or '20 to 40 minutes', function() sure = false; open('begin') end }
  l[#l + 1] = { 'The new look', ANS.lk_keep and 'Answered' or 'New: a fight and a talk', function() open('look') end }
  if on and C.fights[on] then l[#l + 1] = { 'Fight on', C.fights[on].title, function() T.undress(); dayfight = false; if G.resume(C.fights[on], kept) then screen = 'fight' else kept = nil end end } end
  l[#l + 1] = { 'The yard', ANS.yard and 'Done' or 'Five minutes, and first', function() yard_go('1'); screen = 'yard' end }
  for _i, k in ipairs({ 'low', 'light' }) do
    local n = 0
    for _k, s in ipairs(LOG) do if s:find(C.fights[k].title:gsub('^The ', ''), 1, true) then n = n + 1 end end
    l[#l + 1] = { C.fights[k].title, n == 0 and 'Not yet' or n == 1 and 'Once' or n .. ' times', function() pickd = k; open('intro') end }
  end
  l[#l + 1] = { 'Letters', SET.size == 'medium' and 'Medium' or 'Small', function() SET.size = SET.size == 'medium' and 'small' or 'medium'; U.set_size(SET.size) end }
  l[#l + 1] = { 'Results', 'To photograph', function() open('results') end }
  local late = rows(b, y0, math.min(62, (766 - y0) // #l), l)
  b:draw(gg); late(gg)
  U.right(gg, 464, 772, VERSION, 'small')
end
local function result_lines()
  local o = {}
  if T.S then
    local S, s = T.S, B.S
    o[1] = 'Day, ' .. ({ 'Slack', 'Ebb', 'Flood' })[S.depth] .. ': ' .. s.secs // 60 .. ' min, ' .. S.sat .. (S.sat == 1 and ' sitting' or ' sittings') .. ', page ' .. s.at .. ', day ' .. S.day .. ' hour ' .. S.hour .. ', water ' .. S.water .. ', names ' .. #D.signed()
      .. ', walks ' .. S.walks .. ', throws ' .. (S.wins or 0) .. ' of ' .. (S.rolls or 0) .. ', bought ' .. (S.bought or 0) .. ', went under ' .. (S.went or 0)
    local t = {}
    for k, v in pairs(S.spent or {}) do t[#t + 1] = k .. ' ' .. (v + 30) // 60 end
    table.sort(t)
    o[2] = 'Minutes: ' .. (#t > 0 and table.concat(t, ', ') or 'none')
    if S.typed then o[#o + 1] = 'Asked: ' .. table.concat(S.typed, ', ') end
    local h = {}
    for i = math.max(1, #s.hist - 11), #s.hist do h[#h + 1] = s.hist[i] end
    o[#o + 1] = 'Choices: ' .. (#h > 0 and table.concat(h, ' ') or 'none')
    o[#o + 1] = 'You: come back ' .. (ANS.day_back or '?') .. ', length ' .. (ANS.day_long or '?') .. ', water ' .. (ANS.day_water or '?') .. ', another ' .. (ANS.day_more or '?') .. '. Save ' .. (B.save_size or 0)
  end
  for i = #LOG, math.max(1, #LOG - 4), -1 do o[#o + 1] = LOG[i] end
  if #LOG == 0 then o[#o + 1] = 'No fights finished yet.' end
  local a = {}
  for _i, k in ipairs({ 'low', 'light' }) do if ANS['fun_' .. k] or ANS['long_' .. k] then a[#a + 1] = C.fights[k].title .. ': fun ' .. (ANS['fun_' .. k] or '?') .. ', length ' .. (ANS['long_' .. k] or '?') end end
  a[#a + 1] = 'Letters ' .. SET.size
  o[#o + 1] = table.concat(a, '. ')
  local lk = {}
  for _i, k in ipairs({ 'plain', 'day', 'dark' }) do
    for _k, w in ipairs({ 'f', 't' }) do
      local n, sum, worst = (ANS['ms_' .. k .. w] or ''):match('^(%d+)/(%d+)/(%d+)$')
      if n then lk[#lk + 1] = k .. (w == 'f' and ' fight ' or ' talk ') .. tonumber(sum) // tonumber(n) .. ' to ' .. worst end
    end
  end
  if #lk > 0 or ANS.lk_keep then
    o[#o + 1] = 'New look, ms, usual to worst: ' .. (#lk > 0 and table.concat(lk, ', ') or 'none') .. '. Shadows: day ' .. (ANS.lk_day or '?') .. ', dark ' .. (ANS.lk_dark or '?') .. ', clearing ' .. (ANS.lk_clear or '?') .. ' (now ' .. SET.clear .. '), taps ' .. (ANS.lk_quick or '?') .. ', keep ' .. (ANS.lk_keep or '?')
  end
  local t, n, sum, worst = {}, 0, 0, 0
  for _i, q in ipairs(H.turns) do if q.code == 'fight' then n = n + 1; sum = sum + q.draw; worst = math.max(worst, q.draw); t[#t + 1] = math.floor(q.wait + q.draw) end end
  o[#o + 1] = 'Board, ms: ' .. (n > 0 and table.concat(t, ' ') .. ', worst ' .. math.floor(worst) or 'none yet')
  o[#o + 1] = 'Taps ' .. H.taps .. ', too early ' .. H.ignored .. ', frames ' .. H.frames .. ', pictures ' .. P.made .. ' by ' .. P.way .. ' and ' .. P.hexway .. (P.why and ', trouble ' .. P.why or ', no trouble')
  return o
end
local rleaf = 1
local function draw_results(gg)
  U.head(gg, 'Results', 'Given Lab ' .. VERSION, nil)
  local y, f, n = 54, kit.font('small'), 1
  for _i, s in ipairs(result_lines()) do
    local l = U.wrap(s, 452, 'small')
    if y + #l * 23 > 698 then n = n + 1; y = 54 end        -- the rest goes on a second page, and nothing is left out
    for _k, t in ipairs(l) do if n == rleaf then gg:text(14, y, t, { font = f }) end y = y + 23 end
    y = y + 5
  end
  local b, k = U.band('page', 700, 100), { { 'Back', function() rleaf = 1; open('home') end } }
  if rleaf > n then rleaf = 1 end
  if n > 1 then k[2] = { rleaf < n and 'The rest' or 'From the top', function() rleaf = rleaf % n + 1 end, rleaf < n } end
  foot(b, k)
  b:draw(gg)
  U.mid(gg, 0, 772, W0, n > 1 and 'A photo of each page, please. ' .. rleaf .. ' of ' .. n or 'Take a photo of this page, please.', 'small')
end

------------------------------------------------------------------ wiring
local DRAW = { home = draw_home, look = draw_look, saw = draw_saw, talk = draw_talk, intro = draw_intro, over = draw_over, help = draw_help, who = draw_who, results = draw_results, begin = draw_begin, day = function(gg) if L.screen == 'read' and B.page().kind == 'end' then draw_end(gg) else L.draw(gg) end end, yard = function(gg) Y.draw(gg) end,
  fight = function(gg) G.draw(gg, function() giving_up = false; screen = 'help' end) end }
function open(name)
  if name == 'home' and G.S and (dayfight or not G.S.over) then   -- one from the day counts even if it was put down at the end
    if dayfight then dkept = G.save() or dkept else kept = G.save() or kept end
    G.S = nil
  end
  if name == 'home' then L.drop(); L.read() end
  if name == 'home' or name == 'intro' then G.free() end
  screen = name
end
H.start({
  draw = function(gg)
    if screen == 'fight' and G.mode == 'over' then if dayfight then day_after() else screen = 'over' end end
    U.look = screen == 'fight' and G.S and G.S.look or screen == 'talk' and SET.hour or nil
    U.begin(gg); DRAW[screen](gg); U.finish()
  end,
  tap = U.tap, hold = U.hold,
  swipe = function(d) return screen == 'day' and L.swipe(d) end,
  back = function()
    if screen == 'home' then return false end
    if screen == 'day' then L.press_back()
    elseif screen == 'fight' then if not G.back() then giving_up = false; screen = 'help' end
    elseif screen == 'help' then screen = 'fight'
    elseif screen == 'who' then screen = 'help'
    elseif screen == 'talk' or screen == 'saw' then open('look')
    else open('home') end
    return true
  end,
  place = function() return screen .. (screen == 'fight' and G.place() or '') .. (screen == 'yard' and Y.at or '') .. (screen == 'day' and L.place() or '') .. (screen == 'talk' and SAY.at or '') .. (screen == 'results' and rleaf or '') end,
  -- a page of another kind than the one before, and what to show for a moment in between
  look = function() return U.look end,
  scene = function() return screen .. (screen == 'fight' and G.mode or screen == 'talk' and SAY.at or '') .. (U.look or '') end,
  clear = function() if (screen == 'fight' and G.S and G.S.look or screen == 'talk' or U.look) and SET.clear ~= 'none' then return SET.clear end end,
  noted = function(l)
    if l.code ~= 'fight' and l.code ~= 'talk' then return end
    local k = 'ms_' .. (l.look == 'n' and 'dark' or l.look == 'd' and 'day' or 'plain') .. l.code:sub(1, 1)
    local n, sum, worst = (ANS[k] or ''):match('^(%d+)/(%d+)/(%d+)$')
    local ms = math.floor(l.wait + l.draw)
    ANS[k] = (tonumber(n) or 0) + 1 .. '/' .. (tonumber(sum) or 0) + ms .. '/' .. math.max(tonumber(worst) or 0, ms)
  end,
  code = function() return screen == 'day' and (L.screen == 'read' and B.S.at or L.screen) or screen end,
  save = function()
    if screen == 'fight' or screen == 'help' or screen == 'who' then
      local t = G.S and (dayfight or not G.S.over) and G.save() or nil
      if dayfight then dkept = t else kept = t end
    end
    local o = { 'v=2', 'size=' .. SET.size, 'depth=' .. SET.depth, 'hour=' .. SET.hour, 'clear=' .. SET.clear }
    for k, v in pairs(ANS) do o[#o + 1] = 'a_' .. k .. '=' .. v end
    for i, s in ipairs(LOG) do o[#o + 1] = 'log' .. i .. '=' .. s end
    kit.write('lab.txt', table.concat(o, '\n') .. '\n')
    kit.write('fight.txt', kept or 'none')
    kit.write('dayfight.txt', dkept or 'none')
    if T.S then B.save() end
  end,
})
function on_load()
  local ok, e = pcall(function()
    U.straight = not U.find_quotes()
    local k = kit.kv(kit.read('lab.txt'))
    if k.v == '2' then
      if k.size == 'small' then SET.size = 'small' end
      SET.depth = math.max(1, math.min(3, tonumber(k.depth) or 2))
      if k.hour == 'd' then SET.hour = 'd' end
      if k.clear == 'white' or k.clear == 'black' then SET.clear = k.clear end
      for a, v in pairs(k) do local n = a:match('^a_([%w_]+)$'); if n then ANS[n] = v end end
      for i = 1, 8 do LOG[#LOG + 1] = k['log' .. i] end
    end
    U.set_size(SET.size); B.set.size = SET.size
    W.load('words.txt')
    local t = kit.read('fight.txt')
    if t and t:sub(1, 1) == '{' and F.unpack(t) then kept = t end
    t = kit.read('dayfight.txt')
    if t and t:sub(1, 1) == '{' and F.unpack(t) then dkept = t end
    if B.load() then
      if not T.wake() or not pcall(B.page) then B.S = nil; T.S = nil end
      B.forget()
    end
  end)
  if not ok then H.err = tostring(e) end
end
function on_draw(_c, gg) H.on_draw(gg) end
function on_input(_c, ev) return H.on_input(ev) end
function on_leave() H.leave() end

if rawget(_G, '__TEST') then
  __TEST.api = { H = H, P = P, U = U, F = F, W = W, G = G, Rd = require('read'), C = C, ANS = ANS, LOG = LOG, SET = SET, Lk = Lk, TALK = TALK, SAY = SAY, hour = set_hour, B = false, T = T, L = L, D = D, K = B, day = function() screen = 'day' end, open = function(n) open(n) end, screen = function() return screen end,
    intro = function(k) pickd = k; open('intro') end, yard = function(k) yard_go(k); screen = 'yard' end, kept = function() return kept end,
    step = function() return screen .. (screen == 'fight' and G.place() or screen == 'day' and L.place() or screen == 'talk' and SAY.at or Y.at) end }
end
