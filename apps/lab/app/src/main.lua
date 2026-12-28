-- Given Lab, Stage 3: a day on the Practice Shore, a yard to learn in, and two fights. Nothing here is from the story.
-- The reader tests of Stage 0 are in the history at 0.0.1; their answers are in docs/device-results.md.
local H, P, U, F, W, G, C = require('host'), require('pics'), require('ui'), require('fight'), require('words'), require('board'), require('cast')
local Te, Fu, Card = require('teach'), require('full'), require('card')
local B, T, L, D, Lk = require('book'), require('trip'), require('land'), require('day'), require('look')
B.start = 'GA01'
local VERSION = '@VERSION@'
local W0 = 480
local screen = 'home'
local SET = { size = 'medium', depth = 2, hour = 'n', clear = 'none' }
local BIG = {}                                 -- the bigger board: where the ring is, and how it goes
local HALL = { people = 'coast', trade = 'wreck', way = 'cutpurse', school = 'brine', level = 3, all = false, friends = 2, fight = 'slip', depth = 2, salt = 0, out = {}, home = {}, kept = {} }      -- the drill hall, as it was left
local WALK = {}                                -- who is walking home, and what they left
local hallfight = false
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
local Y = Te.Y
F.KIND.watcher = { side = 0, fig = 1, person = true, name = 'Tam' }
local YARD = {
  ['1'] = { n = 1, p = { 'Everyone here learned to fight on that barrel. It has a better record than most of them. \u{201C}Show me how you walk,\u{201D} says Tam.' },
    l = 'You get two actions a turn. A walk of up to three squares is one. Tap the big ring by the barrel.', rings = { { 1, 3 }, { 0, 2 }, { 1, 2 }, { 2, 3 }, { 1, 4 }, { 0, 4 } }, big = { 2, 2 },
    b = { { 'I know all this', 'home' }, { 'Walk there', '2' } } },
  ['2'] = { n = 2, p = { 'The barrel lets you come.' }, l = 'Tap a foe, and then a blow. You always see the odds before you commit to it. How hard it lands is thrown as well.', aim = true,
    b = { { 'Strike the barrel', '3', '16 in 20, 4 to 6 harm' } } },
  ['3'] = { n = 3, die = 12, p = { '12 and 5 is 17, and it needed 10. That was your two actions. The barrel spends its own turn being a barrel. \u{201C}Now move it,\u{201D} says Tam.' },
    l = 'Some things are better pushed than hit. A push takes one action and no roll.', aim = true, b = { { 'Push the barrel', '4', 'One square, no roll' } } },
  ['4'] = { n = 4, p = { 'It goes over, and comes open. It turns out to have been full of lamp oil since before you were born.' },
    l = 'Look at the ground. This hatching is oil. It is slippery, and it burns. Water and salt have tricks of their own.', b = { { 'Tam looks at the wall', '5' } } },
  ['5'] = { n = 5, p = { 'A Curate has come over the wall. They come for whoever is doing worst, which at present is the barrel.' }, labels = true,
    l = 'White underfoot is yours, black is theirs, gray is nobody\u{2019}s. The word by a foe is what it means to do next. It is never a lie. The bar is its life.', b = { { 'End your turn', '6', 'Keep your last action, and see' } } },
  ['6'] = { n = 5, nums = { 'The Curate steps nearer and folds its hands, or what it has.', 'The barrel leaks.', 'Tam finishes his biscuit.' },
    l = 'That was their whole turn. Read it by the numbers. Tap One by one to have it a piece at a time.',
    l1 = 'Their turn comes a piece at a time. The ring shows who it is about. Tap All at once to have it in one picture.', b = { { 'Your turn', '7' } } },
  ['7'] = { n = 6, p = { '\u{201C}You could hit it,\u{201D} says Tam. \u{201C}Think of something else first.\u{201D}' }, l = 'There is always another way past a foe. Fighting is only the loud one.', labels = true,
    o = { { 'Hit it. (12 in 20)', '8a' }, { 'Say that the barrel is feeling much better.', '8b' }, { 'Light the oil.', '8c' } } },
  ['8a'] = { n = 6, die = 14, p = { 'You hit it. It is deeply offended, and also hit. It leaves by the gate, like a person.', '\u{201C}You will do,\u{201D} says Tam, which is not true yet, and is kind.' } },
  ['8b'] = { n = 6, p = { 'The Curate looks at the barrel. Then it unfolds its hands and goes, like somebody got out of bed for nothing.', '\u{201C}Well,\u{201D} says Tam. He writes that one down.' } },
  ['8c'] = { n = 6, p = { 'The yard is very bright for two rounds. Somebody comes to a window and looks at Tam. Tam looks at you.', 'The Curate has gone. So have your eyebrows, under there.' } },
}
for _i, k in ipairs({ '8a', '8b', '8c' }) do YARD[k].l = 'That is all of it. The rest comes up as you go, and is kept under the heading of every fight.'; YARD[k].b = { { 'Out by the gate', 'done' } } end
Te.yard(YARD, function(k) if k == 'done' then ANS.yard = 'done' end open('home') end)
local yard_go = Te.go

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
B.hook.fight = function(id) return D.fights[id] and G.needs(D.fights[id], G.S and G.S.look or SET.hour) end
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
  LOG[#LOG + 1] = title .. ', ' .. ({ 'Slack', 'Ebb', 'Flood', 'Drowned' })[S.depth] .. ': ' .. S.over .. ', ' .. rounds .. ' rounds, ' .. secs // 60 .. ' min ' .. secs % 60 .. ' s, ' .. G.taps .. ' taps, '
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

------------------------------------------------------------------ the drill hall: any trade, any way, any level
-- HALL.out: whoever was taken on the deepest setting, and the evenings since. HALL.home: whoever has walked back, and what
-- they left. HALL.kept: names that have been heard (1) or used (2)
local DEEP = { 'Slack', 'Ebb', 'Flood', 'Drowned' }
local function some(q) local o = {}; for k, v in pairs(q) do o[#o + 1] = k .. ':' .. v end table.sort(o); return table.concat(o, ',') end
local function hall_text() return table.concat({ HALL.trade, HALL.way, HALL.school, HALL.level, HALL.all and 1 or 0, HALL.friends, HALL.fight, HALL.depth, HALL.salt }, '.') end
local function hall_read(s, k)
  for a, b, c in (k.with or ''):gmatch('(%l+),(%l+),(%l+)') do if C.FIVE.STAYS[a] and C.FIVE.STAYS[b] and C.FIVE.STAYS[c] and a ~= b and b ~= c and a ~= c then local t = C.FIVE.THREE; t[1], t[2], t[3] = a, b, c end end
  local a, b, c, d, e, f, g, h, i = (s or ''):match('^(%l+)%.(%l+)%.(%l+)%.(%d+)%.(%d)%.(%d)%.(%l+)%.(%d)%.(%d+)$')
  if a and F.TRADES[a] and F.WAYS[b] and F.SCHOOLS[c] and C.FRIENDS[tonumber(f)] and (C.fights[g] or C.halls[g]) and F.DEPTH[tonumber(h)] then
    HALL.trade, HALL.way, HALL.school, HALL.level, HALL.all, HALL.friends, HALL.fight, HALL.depth, HALL.salt = a, b, c, tonumber(d), e == '1', tonumber(f), g, tonumber(h), math.min(10, tonumber(i))
  end
  if C.KINDS[k.people or ''] then HALL.people = k.people end
  for one, n in (k.out or ''):gmatch('(%l+):(%d)') do if C.PEOPLE[one] then HALL.out[one] = tonumber(n) end end
  for one, x in (k.home or ''):gmatch('(%l+):(%l+)') do if C.PEOPLE[one] then HALL.home[one] = x end end
  for one, n in (k.names or ''):gmatch('(%l+):(%d)') do HALL.kept[one] = tonumber(n) end
end
local function hall_in() T.undress(); C.drill(HALL); hallfight, dayfight = true, false end
-- a name is kept for you as soon as it is heard on Slack Water, once it has been used on the Ebb, and not at all below that
G.names = function(key, S) local n = hallfight and HALL.kept[key] or 0; return S.depth == 1 and n > 0 or S.depth == 2 and n > 1 end
G.heard = function(key) if hallfight then HALL.kept[key] = 2 end end
local function hall_go(text)                   -- begin one, or go on with one that was put down
  hall_in()
  local d = C.hall_fight(HALL.fight, HALL)
  W.more(d.words)
  if text then if not G.resume(d, text) then C.usual(); hallfight = false; return false end
  else
    local n = C.HEARD[HALL.fight]; if n then HALL.kept[n] = math.max(1, HALL.kept[n] or 0) end
    G.begin(d, HALL.depth, H.now()); G.S.look = d.hour or SET.hour; G.changed()
  end
  kept = nil; screen = 'fight'
  return true
end
local function friends() return C.FRIENDS[HALL.friends] end
local function waiting() for _i, n in ipairs(C.BACK) do if HALL.out[n] then return n end end end      -- somebody who is still out there
local function draw_hall(gg)                   -- who you are
  U.head(gg, 'The drill hall', '1 of 2', nil)
  local b, S = U.band('page', 46, 754), 'small'
  local t = F.TRADES[HALL.trade]
  local function set(k, v) if HALL[k] == v then return false end HALL[k] = v end
  for i, n in ipairs(C.TRADES) do
    U.pick(b, 16 + (i - 1) % 2 * 226, 54 + (i - 1) // 2 * 39, 222, 36, F.TRADES[n].name, HALL.trade == n, function() if HALL.trade == n then return false end HALL.trade, HALL.way = n, F.TRADES[n].ways[1] end)
  end
  for i, n in ipairs(t.ways) do U.pick(b, 16 + (i - 1) * 226, 256, 222, 36, F.WAYS[n].name, HALL.way == n, function() return set('way', n) end) end
  for i, n in ipairs(C.SCHOOLS) do U.pick(b, 16 + (i - 1) * 113, 352, 109, 42, F.SCHOOLS[n].name, HALL.school == n, function() return set('school', n) end) end
  for i, n in ipairs(C.LEVELS) do U.pick(b, 112 + (i - 1) * 60, 402, 56, 42, tostring(n), HALL.level == n, function() return set('level', n) end) end
  U.pick(b, 356, 402, 108, 42, 'It all', HALL.all, function() HALL.all = not HALL.all end)
  for i, y in ipairs({ 454, 494, 534 }) do b:rect(16, y, 448, 1); if i < 3 then U.hit(0, y, W0, 40, i == 1 and function()
    for k, n in ipairs(C.PEOPLES) do if n == HALL.people then HALL.people = C.PEOPLES[k % #C.PEOPLES + 1] break end end
  end or function() open('salt') end) end end
  foot(b, { { 'Home', function() open('home') end }, { 'What it says', function() back_to = 'hall'; open('hallwho') end, false, 1.3 }, { 'Go on', function() open('hall2') end, true, 1.2 } })
  b:draw(gg)
  U.para(gg, 20, 298, 440, HALL.level < 3 and 'It turns this way or that at level 3.' or F.WAYS[HALL.way].always, S)
  U.line(gg, 20, 413, 'Level', S)
  U.line(gg, 20, 463, C.KINDS[HALL.people][1] .. '. ' .. C.KINDS[HALL.people][2], S); U.right(gg, 460, 463, 'Next', S)
  U.line(gg, 20, 503, 'Salt ' .. HALL.salt .. ' of 10. ' .. (HALL.salt >= 8 and 'Your craft is 2 better.' or HALL.salt >= 4 and 'Your craft is 1 better.' or 'It does not show yet.'), S); U.right(gg, 460, 503, 'Your mask', S)
  C.drill(HALL)
  local k = F.KIND.you
  local more = {}
  for i, n in ipairs(k.more or {}) do more[i] = F.SKILL[n].name end
  local s = F.says(k) .. (#more > 0 and ' Also: ' .. table.concat(more, ', ') .. '.' or '')
  if #U.wrap(s, 440, S) > 7 then s = 'Also: ' .. table.concat(more, ', ') .. '.' end
  U.para(gg, 20, 542, 440, s, S)
  C.usual()
end
local fire_go
local function draw_hall2(gg)                  -- where, and who with
  U.head(gg, 'Where, and who with', '2 of 2', nil)
  local b, late, S = U.band('page', 46, 754), {}, 'small'
  local at = 0                                 -- nine on the first leaf, and the rest on the second
  local function cell(s, on, go) U.pick(b, 16 + at % 2 * 226, 54 + at // 2 * 44, 222, 40, s, on, go); at = at + 1 end
  if HALL.leaf == nil then HALL.leaf = 0; for i, n in ipairs(C.HALLS) do if n == HALL.fight and i > 9 then HALL.leaf = 9 end end end
  for i = HALL.leaf + 1, HALL.leaf == 0 and 9 or #C.HALLS do local n = C.HALLS[i]; cell(C.SHORT[n], HALL.fight == n, function() if HALL.fight == n then return false end HALL.fight = n end) end
  at = 9
  cell(HALL.leaf == 0 and 'Six more places' or 'The first nine', false, function() HALL.leaf = 9 - HALL.leaf end)
  local x = 16
  for i, w in ipairs({ 100, 90, 110, 136 }) do U.pick(b, x, 280, w, 40, DEEP[i], HALL.depth == i, function() if HALL.depth == i then return false end HALL.depth = i end); x = x + w + 4 end
  b:rect(16, 328, 448, 1); U.hit(0, 328, W0, 42, function() fire_go() end); b:rect(16, 370, 448, 1)
  local names = {}
  for i, n in ipairs(friends()) do names[i] = C.PEOPLE[n].title:gsub('^%u%l+ ', '') .. (HALL.out[n] and ' (gone)' or '') end
  local gone = waiting()
  foot(b, { { 'Back', function() open('hall') end }, gone and { 'Three evenings', function() WALK.who, WALK.what = gone, nil; screen = 'walk' end, false, 1.8 } or { 'What it says', function() back_to = 'hall2'; open('hallwho') end, false, 1.3 }, { 'Fight', function() hall_go() end, true, 1.2 } })
  b:draw(gg)
  U.line(gg, 20, 338, 'With ' .. table.concat(names, ', '), S); U.right(gg, 460, 338, 'The fire', S)
  local told = W.all('hall.' .. HALL.fight)[1] or ''
  local y = U.para(gg, 20, 380, 440, told, #U.wrap(told, 440) * U.pitch() > 318 and S or nil) + 8
  local s = HALL.depth == 4 and 'Drowned: the Flood, and whoever is under for three rounds is taken. They walk home on the third evening.' or HALL.depth == 3 and 'The Flood: names have to be spelled right, and are not kept for you.' or (C.HEARD[HALL.fight] or HALL.fight == 'sheet') and 'To say something aloud in a fight, press the button beside Done, and then Say a name aloud.' or nil
  if gone then s = C.PEOPLE[gone].title .. (gone == 'you' and ' were' or ' was') .. ' taken, and will walk home on the third evening. Let three evenings go by, or go on without.' end
  if s and y + #U.wrap(s, 440, S) * 23 < 716 then U.para(gg, 20, y, 440, s, S) end
end
-- the fire: seven people, and three of them come. FIRE.at: whoever is being spoken to
local FIRE = {}
local function comes(n) for i, k in ipairs(C.FIVE.THREE) do if k == n then return i end end end
function fire_go()                             -- as they are now, to begin with
  if HALL.friends ~= 6 then local f, t = friends(), C.FIVE.THREE; t[1], t[2], t[3] = f[1], f[2], f[3]; HALL.friends = 6 end
  FIRE.said = nil
  open('fire')
end
local function choose(n)                       -- somebody gets up, and whoever has been standing longest sits down
  local t = C.FIVE.THREE
  if comes(n) then return end
  local off = table.remove(t, 1)
  t[3] = n
  FIRE.said = C.PEOPLE[n].title .. ' gets up, and ' .. C.PEOPLE[off].title .. ' sits down to make room.'
end
local function draw_fire(gg)
  U.head(gg, 'The fire', 'Three come with you', nil)
  local b, late, S = U.band('page', 46, 754), {}, 'small'
  local at, H1 = 106, 86
  for i = 2, #C.BACK do
    local n = C.BACK[i]
    local y, on = at + (i - 2) * H1, comes(n)
    b:frame(12, y, 456, H1 - 6, on and 5 or 1, on and 5 or 1)
    Lk.small(b, n, 16, y - 2)
    local said = on and F.TRADES[C.PEOPLE[n].trade].name .. ', ' .. F.WAYS[C.PEOPLE[n].way].name or C.FIVE.STAYS[n][1]
    local two = #U.wrap(said, 352, S) > 1
    b:write(26, 100, y + (two and 26 or 34), C.PEOPLE[n].title)
    U.hit(0, y, W0, H1, function() FIRE.at = n; screen = 'speak' end)
    late[#late + 1] = function()
      U.right(gg, 456, y + (two and 8 or 14), on and 'Comes' or 'Stays', S)
      U.para(gg, 100, y + (two and 32 or 44), 352, said, S)
    end
  end
  foot(b, { { 'Back', function() open('hall2') end, true } })
  b:draw(gg)
  U.para(gg, 20, 52, 440, FIRE.said or 'The rest look after the camp, and that helps too. Tap anybody to talk.', S)
  for _i, f in ipairs(late) do f() end
end
local function draw_speak(gg)                  -- one of them, on a page of their own
  local n = FIRE.at
  local p, on = C.PEOPLE[n], comes(n)
  U.head(gg, p.title, on and 'Is coming' or 'Is staying', nil)
  local b, S = U.band('page', 46, 754), 'small'
  Lk.small(b, n, 20, 58)
  b:write(26, 122, 92, F.TRADES[p.trade].name .. ', ' .. F.WAYS[p.way].name)
  local out = { { 'The fire', function() screen = 'fire' end, on and true } }
  if not on then out[2] = { 'Come with us', function() choose(n); screen = 'fire' end, true, 1.6 } end
  foot(b, out)
  b:draw(gg)
  local t = F.TRADES[p.trade]
  U.para(gg, 122, 106, 338, F.WAYS[p.way].always, S)
  local y = U.para(gg, 20, 172, 440, C.FIVE.SAYS[n][on and 1 or 2]) + 16
  y = U.para(gg, 20, y, 440, F.tell(nil, require('people').about({ does = { t.blow, t.two[1], t.two[2] } }))) + 16
  U.para(gg, 20, y, 440, 'At the camp, ' .. p.title .. ' ' .. C.FIVE.STAYS[n][1]:sub(1, 1):lower() .. C.FIVE.STAYS[n][1]:sub(2))
end
local function draw_hallwho(gg)
  C.drill(HALL)
  local l = { 'you' }
  for _i, n in ipairs(friends()) do l[#l + 1] = n end
  Te.who(gg, l, function() screen = hallfight and 'help' or back_to or 'hall' end, function() if hallfight then screen = 'fight' else hall_go() end end)
  if not hallfight then C.usual() end
end
local function draw_salt(gg)                   -- what it looks like, and what it does
  U.head(gg, 'Salt', HALL.salt .. ' of 10', nil)
  local b = U.band('page', 474, 326)
  local at = HALL.salt >= 8 and 8 or HALL.salt >= 4 and 4 or 0
  P.show(gg, 'plate', 'lsalt' .. at, 60, 50, function() return (P.bytes('lsalt' .. at)) end)
  for i, n in ipairs({ 0, 4, 8 }) do U.pick(b, 20 + (i - 1) * 149, 660, 142, 46, tostring(n), at == n, function() if at == n then return false end HALL.salt = n end) end
  foot(b, { { 'Back', function() open('hall') end } })
  b:draw(gg)
  U.para(gg, 20, 484, 440, at == 0 and 'Salt is what the sea leaves in you: 1 for a deep working, and 1 each time you go under. Nothing shows yet.'
    or at == 4 and 'At 4 there is a crust along the edge of the mask, and everything you do with craft is 1 better. People have begun to look at the edge, and not at you.'
    or 'At 8 most of the mask has gone under it, and your craft is 2 better. Children are called indoors. The drowned nod to you.')
end

------------------------------------------------------------------ the walk home: the third evening
local function draw_walk(gg)
  local n = WALK.who
  local p, l = C.PEOPLE[n], C.LATE.LEFT[n]
  local you, two = n == 'you', nil
  if not WALK.what then
    two = you and { 'It is the third evening. You come up the beach, wet through, and sit down where there is a space.', 'They have kept you a plate. There is a crack in your mask. You have left something out there. What was it?' }
      or { 'It is the third evening. Somebody comes up the beach, wet through, not hurrying, and sits down in the usual place.', 'It is ' .. p.title .. '. There is a crack in the mask that was not there before, and something has been left behind. What was it?' }
  else two = { l[WALK.what][2], (C.LATE.MEANS[C.LATE.KINDS[WALK.what]]) } end
  local rows
  if not WALK.what then
    rows = {}
    for i = 1, 3 do rows[i] = { l[i][1], function() WALK.what = i; HALL.out[n] = nil; HALL.home[n] = C.LATE.KINDS[i] end } end
  end
  Lk.talk(gg, { title = 'The walk home', tag = 'Third evening', face = n .. 'x', who = p.title, text = two, rows = rows, go = WALK.what and { 'The hall', function() open('hall2') end } })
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
    C.usual(); T.undress(); dayfight = false
    G.begin(d, SET.depth, H.now()); kept = nil
    open('fight')
  end, true, 1.6 } })
  b:draw(gg)
  U.para(gg, 20, y + 98, 440, ABOUT[SET.depth])
end
local function finished()                      -- called once, when a fight is decided
  local S = G.S
  if dayfight then log_fight(S, D.fights[S.id].title) return end
  last = log_fight(S, (C.title(S.id):gsub('^The ', '')) .. (hallfight and ' (' .. F.TRADES[HALL.trade].name .. ' ' .. HALL.level .. ')' or S.look and ' ' .. HOURS[S.look]:lower() or ''))
  kept = nil
  if hallfight then                            -- what the hall remembers of it
    local salt = 0
    last.taken = {}
    for _i, u in ipairs(S.units) do
      if u.side == 1 then
        if u.kind == 'you' then salt = (u.salt or 0) + (u.fell or 0) end
        if F.DEPTH[S.depth].walk and u.gone == 'taken' and S.over == 'won' then HALL.out[u.kind] = 0; HALL.home[u.kind] = nil; last.taken[#last.taken + 1] = u.kind end
      end
    end
    for _i, u in ipairs(S.units) do if u.gone == 'out' then last.out = (last.out or 0) + 1 end end
    last.behind = S.left or 0
    last.off = S.off
    last.salt = math.min(10 - HALL.salt, salt); HALL.salt = HALL.salt + last.salt
  end
end
G.ended = finished
local function draw_over(gg)
  local l = last
  U.head(gg, l.won and 'Won' or 'Lost', C.title(l.id), nil)
  local key = not l.won and (l.off and 'lost.off' or 'lost') or l.dead == 0 and 'won.talked' or l.left == 0 and 'won.killed' or 'won.mixed'
  local y = U.para(gg, 20, 60, 440, W.all(key)[1] or '') + 16
  local lines = { 'Rounds: ' .. l.rounds .. '. Time: ' .. l.secs // 60 .. ' min ' .. l.secs % 60 .. ' s. Taps: ' .. l.taps .. '.', 'Killed: ' .. l.dead .. '. Went home: ' .. l.left .. '. Your people who went under: ' .. l.fell .. '.' }
  for _i, s in ipairs(lines) do y = U.para(gg, 20, y, 440, s) + 4 end
  if l.out then y = U.para(gg, 20, y, 440, 'Up the stair: ' .. l.out .. '. Left behind: ' .. l.behind .. '.') + 4 end
  if (l.salt or 0) > 0 then y = U.para(gg, 20, y, 440, 'Salt: ' .. l.salt .. ' more, so ' .. HALL.salt .. ' of 10.') + 4 end
  for _i, n in ipairs(l.taken or {}) do y = U.para(gg, 20, y, 440, C.PEOPLE[n].title .. (n == 'you' and ' were' or ' was') .. ' taken. Three evenings, and then see.') + 4 end
  y = math.max(y + 14, 380)
  local b = U.band('page', y, 800 - y)
  b:rect(20, y, 440, 3)
  ask(b, y + 46, 'fun_' .. l.id, { 'Yes', 'Nearly', 'No' })
  ask(b, y + 138, 'long_' .. l.id, { 'Short', 'Right', 'Long' })
  foot(b, { { 'Home', function() open('home') end }, l.id:sub(1, 2) == 'h_' and { 'The hall', function() open('hall2') end, true, 1.4 } or { 'Again', function() pickd = l.id; open('intro') end, true, 1.4 } })
  b:draw(gg)
  U.line(gg, 20, y + 12, 'Was it fun?'); U.line(gg, 20, y + 104, 'How long did it feel?')
end

------------------------------------------------------------------ under the heading of a fight
local function draw_who(gg) if hallfight then return draw_hallwho(gg) end Te.who(gg, C.party, function() screen = 'help' end, function() screen = 'fight' end) end
local function draw_help(gg)
  local h = SET.hour == 'n' and 'd' or 'n'
  Te.help(gg, function()
    if dayfight then return day_after(true) end
    G.S = nil; G.free(); kept = nil; open('home')
  end, function() open('home') end, function() screen = 'fight' end, function() screen = 'who' end,
    G.S and G.S.look and { HOURS[h], function() set_hour(h); screen = 'fight' end })
end

------------------------------------------------------------------ home and results
local function draw_home(gg)
  U.head(gg, 'Given Lab', 'The late rules', nil)
  local y0 = U.para(gg, 28, 58, 424, 'New: five more fights, each with a rule of its own. They are in the drill hall, on the second page, under Six more places. Please play one or two, and photograph Results.') + 12
  local b = U.band('page', y0, 800 - y0)
  local l = {}
  local on = kept and kept:match('id="([%w_]+)"')
  if day_on() then
    local over = B.page().kind == 'end'
    l[1] = { over and 'The end' or 'Go on', over and 'The day is done' or T.S.fighting and 'In a fight' or T.cap(T.clock()) .. ', ' .. D.places[T.S.at].name:gsub('^The', 'the'), day_go }
  end
  l[#l + 1] = { 'The drill hall', F.TRADES[HALL.trade].name .. ', level ' .. HALL.level, function() open('hall') end }
  if on then l[#l + 1] = { 'Fight on', C.title(on), function()
    if on:sub(1, 2) == 'h_' then if not hall_go(kept) then kept = nil end return end
    C.usual(); T.undress(); dayfight = false; if C.fights[on] and G.resume(C.fights[on], kept) then screen = 'fight' else kept = nil end
  end } end
  l[#l + 1] = { 'A day out', day_on() and 'Begin again' or '20 to 40 minutes', function() sure = false; open('begin') end }
  l[#l + 1] = { 'The yard', ANS.yard and 'Done' or 'Five minutes, and first', function() yard_go('1'); screen = 'yard' end }
  for _i, k in ipairs({ 'low', 'light' }) do
    local n = 0
    for _k, s in ipairs(LOG) do if s:find(C.fights[k].title:gsub('^The ', ''), 1, true) then n = n + 1 end end
    l[#l + 1] = { C.fights[k].title, n == 0 and 'Not yet' or n == 1 and 'Once' or n .. ' times', function() pickd = k; open('intro') end }
  end
  if Fu.have() then l[#l + 1] = { 'The full size', ANS.full and 'Done' or 'One minute, by itself', function() open('full') end } end
  l[#l + 1] = { 'A bigger board', ANS.big and 'Done' or 'Twelve taps', function() BIG.left = nil; open('big') end }
  l[#l + 1] = { 'Foes\u{2019} turn', G.steps and 'One by one' or 'All at once', function() G.steps = not G.steps end }
  l[#l + 1] = { 'Letters', SET.size == 'medium' and 'Medium' or 'Small', function() SET.size = SET.size == 'medium' and 'small' or 'medium'; U.set_size(SET.size) end }
  l[#l + 1] = { 'Results', 'To photograph', function() open('results') end }
  local late = rows(b, y0, math.min(62, (766 - y0) // #l), l)
  b:draw(gg); late(gg)
  U.right(gg, 464, 772, VERSION, 'small')
end
-- how much memory there is, and how the card is best read
local function draw_room(gg)
  U.head(gg, 'Room', 'Ten seconds', nil)
  local y = 58
  for _i, t in ipairs(ANS.room and { 'Memory: the ceiling is ' .. ANS.room .. '.', ANS.card and 'Reading: ' .. ANS.card .. '.', 'The same is on the Results page, to photograph.' } or
    { 'Two questions for the reader. How much memory is there before it says no, and which way of reading the card is the quickest?', 'Press Begin and wait for the answer. If it closes the app, nothing is lost: please tell me that it did.' }) do y = U.para(gg, 20, y, 440, t, ANS.room and 'small' or nil) + 12 end
  local b = U.band('page', 640, 160)
  foot(b, { { 'Results', function() open('results') end }, { ANS.room and 'Again' or 'Begin', function()
    ANS.room, ANS.card = nil, nil
    H.dirty = true; H.flush()                   -- written down first
    if Fu.have() then ANS.card = Card.ways() end
    ANS.room = Card.room()
  end, true, 1.4 } })
  b:draw(gg)
end
-- a board of eight squares by six, to try with a finger. It is one picture, and nothing on it moves
local BW = ',2.1,3.1,4.3,5.3,5.4,0.4,1.4,'              -- the houses on it
local function big_at(c, r) return 32 + 46 * c + 17 * r, 96 + 150 - 13 * c + 36 * r end
local function big_next()
  local c, r
  repeat c, r = (BIG.c * 5 + 3 + BIG.n) % 8, (BIG.r * 3 + 1 + BIG.n * 2) % 6; BIG.c, BIG.r = c, r; BIG.n = BIG.n + 1 until not BW:find(',' .. c .. '.' .. r .. ',', 1, true)
end
local function draw_big(gg)
  U.head(gg, 'A bigger board', BIG.left and BIG.left > 0 and BIG.left .. ' to go' or 'Eight by six', nil)
  local b, S = U.band('page', 520, 280), 'small'
  P.show(gg, 'plate', 'lbig', 0, 96, function() return (P.bytes('lbig')) end)
  if BIG.left and BIG.left > 0 then
    local x, y = big_at(BIG.c, BIG.r)
    gg:circle(x, y, 14, { fill = true, color = 0 }); gg:circle(x, y, 11, { fill = true }); gg:circle(x, y, 7, { fill = true, color = 0 })
    U.hit(0, 96, 480, 408, function(px, py)
      local X, Y, d = px - 32, py - 246, 46 * 36 + 17 * 13
      local c, r = math.floor((X * 36 - Y * 17) / d + .5), math.floor((Y * 46 + X * 13) / d + .5)
      if c == BIG.c and r == BIG.r then BIG.left = BIG.left - 1; if BIG.left > 0 then big_next() else ANS.big = '12 taps, ' .. BIG.wrong .. ' beside it' end
      else BIG.wrong = BIG.wrong + 1 end
    end)
  elseif ANS.big then
    for i, q in ipairs({ 'Yes', 'Nearly', 'No' }) do U.pick(b, 20 + (i - 1) * 149, 642, 142, 46, q, ANS.bigsee == q, function() if ANS.bigsee == q then return false end ANS.bigsee = q end) end
  end
  foot(b, { { 'Home', function() open('home') end }, not (BIG.left and BIG.left > 0) and { ANS.big and 'Again' or 'Begin', function() BIG.left, BIG.wrong, BIG.c, BIG.r, BIG.n = 12, 0, 3, 2, 0; big_next() end, true, 1.4 } or nil })
  b:draw(gg)
  U.para(gg, 20, 52, 440, BIG.left and BIG.left > 0 and 'Tap the ring.' .. (BIG.wrong > 0 and ' Beside it so far: ' .. BIG.wrong .. '.' or '') or 'As it might look, in a town. Nothing on it moves.', S)
  if BIG.left and BIG.left > 0 then U.para(gg, 20, 530, 440, 'Do not take more care than you would in a fight.')
  elseif ANS.big then U.para(gg, 20, 530, 440, ANS.big:gsub('beside it', 'missed') .. '.'); U.line(gg, 20, 602, 'Can you tell everybody apart?')
  else U.para(gg, 20, 530, 440, 'A board now has 30 squares. This has 48, and they are smaller, and so is everybody. Press Begin, and tap twelve rings.') end
end
local function draw_full(gg)                   -- before it, during it and after it
  if Fu.on then return Fu.draw(gg, function(k, v) ANS[k] = v end) end
  U.head(gg, 'The full size', 'One minute', nil)
  local w, p, n = Fu.about()
  local function big(x) return (tostring(x):reverse():gsub('(%d%d%d)(%d)', '%1,%2'):reverse()) end
  local y = 58
  for _i, t in ipairs(ANS.full and { ANS.full, not ANS.full:find('not known yet', 1, true) and 'That is all of it. The same is on the Results page, to photograph.' or nil } or
    { 'This Lab has been made as big as the finished game: ' .. big(w) .. ' words, ' .. big(p) .. ' pages and ' .. big(n) .. ' pictures. The words are nonsense, shuffled out of the day on the Practice Shore.',
      'Press Begin and put the reader down. It opens 48 pages from all over, one after another, and then says how long they took.' }) do y = U.para(gg, 20, y, 440, t) + 12 end
  local b = U.band('page', 640, 160)
  foot(b, { { 'Home', function() open('home') end }, { ANS.full and 'Again' or 'Begin', function() Fu.start() end, true, 1.4 } })
  b:draw(gg)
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
  if ANS.full then o[#o + 1] = 'Full size: ' .. ANS.full end
  if ANS.big then o[#o + 1] = 'Bigger board: ' .. ANS.big .. (ANS.bigsee and '. Told apart: ' .. ANS.bigsee:lower() or '') end
  local used = H.memory()
  o[#o + 1] = 'Memory: ' .. (used and used .. ' KB in use' or 'not said') .. (ANS.peak and ', most in a fight ' .. ANS.peak or '') .. (ANS.room and ', the ceiling ' .. ANS.room or '') .. '. Cleared ' .. H.cleared .. (H.cleared == 1 and ' time' or ' times') .. ', ' .. math.floor(H.clear_ms) .. ' ms at most' .. (P.again and ', tried again ' .. P.again or '') .. '.'
  if ANS.card then o[#o + 1] = 'Reading: ' .. ANS.card .. '.' end
  local a = {}
  local asked = { 'low', 'light' }
  for _i, k in ipairs(C.HALLS) do asked[#asked + 1] = 'h_' .. k end
  for _i, k in ipairs(asked) do if ANS['fun_' .. k] or ANS['long_' .. k] then a[#a + 1] = (k:sub(1, 2) == 'h_' and 'Hall, ' or '') .. C.title(k) .. ': fun ' .. (ANS['fun_' .. k] or '?') .. ', length ' .. (ANS['long_' .. k] or '?') end end
  a[#a + 1] = 'Letters ' .. SET.size
  o[#o + 1] = table.concat(a, '. ')
  local lk = {}
  for _i, k in ipairs({ 'plain', 'day', 'dark' }) do
    for _k, w in ipairs({ 'f', 't' }) do
      local n, sum, worst = (ANS['ms_' .. k .. w] or ''):match('^(%d+)/(%d+)/(%d+)$')
      if n then lk[#lk + 1] = k .. (w == 'f' and ' fight ' or ' talk ') .. tonumber(sum) // tonumber(n) .. ' to ' .. worst end
    end
  end
  if #lk > 0 then o[#o + 1] = 'Fights and talk in this version, ms, usual to worst: ' .. table.concat(lk, ', ') .. '. First page of a fight ' .. (ANS.first or 'none yet') end
  if ANS.lk_keep then o[#o + 1] = 'New look. Shadows: day ' .. (ANS.lk_day or '?') .. ', dark ' .. (ANS.lk_dark or '?') .. ', clearing ' .. (ANS.lk_clear or '?') .. ' (now ' .. SET.clear .. '), taps ' .. (ANS.lk_quick or '?') .. ', keep ' .. ANS.lk_keep end
  local t, n, sum, worst = {}, 0, 0, 0
  for _i, q in ipairs(H.turns) do if q.code == 'fight' then n = n + 1; sum = sum + q.draw; worst = math.max(worst, q.draw); t[#t + 1] = math.floor(q.wait + q.draw) end end
  o[#o + 1] = 'Board, ms: ' .. (n > 0 and table.concat(t, ' ') .. ', worst ' .. math.floor(worst) or 'none yet')
  o[#o + 1] = 'Taps ' .. H.taps .. ', too early ' .. H.ignored .. ', frames ' .. H.frames .. ', files read ' .. P.reads .. ', ahead of time ' .. (H.fetched or 0) .. ', pictures ' .. P.made .. (P.way ~= '' and ' by ' .. P.way .. ' and ' .. P.hexway or '') .. (P.why and ', trouble ' .. P.why or ', no trouble')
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
  local b, k = U.band('page', 700, 100), { { 'Back', function() rleaf = 1; open('home') end }, { 'Room', function() open('room') end } }
  if rleaf > n then rleaf = 1 end
  if n > 1 then k[3] = { rleaf < n and 'The rest' or 'Page 1', function() rleaf = rleaf % n + 1 end, rleaf < n } end
  foot(b, k)
  b:draw(gg)
  U.mid(gg, 0, 772, W0, n > 1 and 'A photo of each page, please. ' .. rleaf .. ' of ' .. n or 'Take a photo of this page, please.', 'small')
end

------------------------------------------------------------------ wiring
local DRAW = { room = draw_room, big = draw_big, fire = draw_fire, speak = draw_speak, full = draw_full, hall = draw_hall, hall2 = draw_hall2, hallwho = draw_hallwho, salt = draw_salt, walk = draw_walk, home = draw_home, look = draw_look, saw = draw_saw, talk = draw_talk, intro = draw_intro, over = draw_over, help = draw_help, who = draw_who, results = draw_results, begin = draw_begin, day = function(gg) if L.screen == 'read' and B.page().kind == 'end' then draw_end(gg) else L.draw(gg) end end, yard = function(gg) Y.draw(gg) end,
  fight = function(gg) G.draw(gg, function() Te.sure = false; screen = 'help' end) end }
function open(name)
  if name == 'home' and G.S and (dayfight or not G.S.over) then   -- one from the day counts even if it was put down at the end
    if dayfight then dkept = G.save() or dkept else kept = G.save() or kept end
    G.S = nil
  end
  if name == 'home' then L.drop(); L.read() end
  if name == 'home' or name == 'intro' or name == 'hall' or name == 'hall2' then G.free() end
  Fu.stop()
  if hallfight and name ~= 'fight' and name ~= 'over' then C.usual(); hallfight = false end
  screen = name
end
H.start({
  draw = function(gg)
    if screen == 'fight' and G.mode == 'over' then if dayfight then day_after() else screen = 'over' end end
    U.set_look(screen == 'fight' and G.S and G.S.look or screen == 'talk' and SET.hour or screen == 'walk' and 'n' or nil)
    U.begin(gg); DRAW[screen](gg); U.finish()
  end,
  tap = U.tap, hold = U.hold,
  swipe = function(d) return screen == 'day' and L.swipe(d) end,
  back = function()
    if screen == 'home' then return false end
    if screen == 'full' and Fu.on then Fu.stop() return true end
    if screen == 'day' then L.press_back()
    elseif screen == 'fight' then if not G.back() then Te.sure = false; screen = 'help' end
    elseif screen == 'help' then screen = 'fight'
    elseif screen == 'who' then screen = 'help'
    elseif screen == 'hallwho' then screen = hallfight and 'help' or back_to or 'hall'
    elseif screen == 'hall2' or screen == 'salt' then open('hall')
    elseif screen == 'walk' or screen == 'fire' then open('hall2')
    elseif screen == 'speak' then screen = 'fire'
    elseif screen == 'room' then open('results')
    elseif screen == 'talk' or screen == 'saw' then open('look')
    else open('home') end
    return true
  end,
  place = function() return screen .. (screen == 'fight' and G.place() or '') .. (screen == 'yard' and Te.place() or '') .. (screen == 'day' and L.place() or '') .. (screen == 'talk' and SAY.at or '') .. (screen == 'results' and rleaf or '') .. (screen == 'full' and Fu.at() or '') .. (screen == 'big' and (BIG.left or '') .. '.' .. (BIG.wrong or '') or '') .. ((screen == 'fire' or screen == 'speak') and (FIRE.at or '') .. table.concat(C.FIVE.THREE) or '') end,
  -- a page of another kind than the one before, and what to show for a moment in between
  look = function() return U.look end,
  ahead = function()
    if screen == 'intro' then return G.needs(C.fights[pickd]) end      -- these two are on the plain page
    if screen == 'hall2' then local d = C.fights[HALL.fight] or C.halls[HALL.fight]; return d and G.needs(d, d.hour or SET.hour) end
    if screen == 'day' and L.screen == 'read' then return B.ahead() end
  end,
  scene = function() return screen .. (screen == 'fight' and G.mode or screen == 'talk' and SAY.at or '') .. (U.look or '') end,
  clear = function() if (screen == 'fight' and G.S and G.S.look or screen == 'talk' or U.look) and SET.clear ~= 'none' then return SET.clear end end,
  noted = function(l)
    if l.code == 'fight' then local m = H.memory(); if m and m > (tonumber(ANS.peak) or 0) then ANS.peak = m end end
    if l.code ~= 'fight' and l.code ~= 'talk' then return end
    if G.fresh and l.code == 'fight' then       -- the first page of a fight is made of everything at once: it is counted by itself
      G.fresh = nil; ANS.first = (ANS.first and ANS.first .. ' ' or ''):sub(-24) .. math.floor(l.wait + l.draw) return
    end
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
    local o = { 'v=2', 'size=' .. SET.size, 'depth=' .. SET.depth, 'hour=' .. SET.hour, 'clear=' .. SET.clear, 'steps=' .. (G.steps and 1 or 0), 'hall=' .. hall_text(), 'people=' .. HALL.people, 'out=' .. some(HALL.out), 'home=' .. some(HALL.home), 'names=' .. some(HALL.kept), 'with=' .. table.concat(C.FIVE.THREE, ',') }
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
      G.steps = k.steps == '1'
      SET.depth = math.max(1, math.min(3, tonumber(k.depth) or 2))
      if k.hour == 'd' then SET.hour = 'd' end
      hall_read(k.hall, k)
      if k.clear == 'white' or k.clear == 'black' then SET.clear = k.clear end
      for a, v in pairs(k) do local n = a:match('^a_([%w_]+)$'); if n then ANS[n] = v end end
      if ANS.ver ~= VERSION then               -- times and memory are of one version only
        for a in pairs(ANS) do if a:sub(1, 3) == 'ms_' then ANS[a] = nil end end
        ANS.peak, ANS.first, ANS.room, ANS.card = nil, nil, nil, nil
      end
      for i = 1, 8 do LOG[#LOG + 1] = k['log' .. i] end
    end
    ANS.ver = VERSION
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
    HALL = function() return HALL end, FIRE = FIRE, BIG = BIG, Bo = require('boss'), fire = function() fire_go() end, choose = choose, hall_go = hall_go, walk = function(n) WALK.who, WALK.what = n, nil; screen = 'walk' end,
    step = function() return screen .. (screen == 'fight' and G.place() or screen == 'day' and L.place() or screen == 'talk' and SAY.at or Te.place()) end }
end
