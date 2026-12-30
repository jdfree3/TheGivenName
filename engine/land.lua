-- The screens of a day's walking: pages, the die, the chart, people and what they carry, the stall, camp,
-- the journal, and where you were when you put the reader down. The rules are in trip.lua.
local H, P, R, U, B, T, F, Lk = require('host'), require('pics'), require('raster'), require('ui'), require('book'), require('trip'), require('fight'), require('look')
local Fa, Rd, Pe = require('fate'), require('read'), require('people')
local L = { screen = 'read' }
local W, TOP, FOOT = 480, U.TOP, U.FOOT
local SM = 'small'
local floor, max, min = math.floor, math.max, math.min
local X = {}                                   -- what the open screen is about
local back                                     -- where Back goes from the side screens
local ACTS

------------------------------------------------------------------ moving between screens
-- a lesson turns up once, on the first screen that needs it
local due
local function lesson(id)
  if B.set.lessons and T.D.lessons[id] and T.learn(id) then due = id else due = nil end
end
function L.to(name, about)
  L.screen, X = name, about or {}
  due = nil
  if name == 'chart' then X.on = X.on or nil; lesson('walking')
  elseif name == 'party' then lesson('party') elseif name == 'shop' then lesson('shop')
  elseif name == 'roll' then lesson('odds') end
end
local to = L.to
local function aside(name, about) if L.screen ~= name then back = { L.screen, X, back } end to(name, about) end
L.aside = aside
local function go_back()
  local b = back
  if not b then to('read') return end
  back = b[3]
  L.screen, X = b[1], b[2]
  due = nil
end
L.back = go_back
local function read() back = nil; to('read') end
L.read = read

------------------------------------------------------------------ typing
local function short(s, n) while #R.letters(s) > n do s = kit.drop_last(s) end return s end    -- a long word would leave the paper
local function ask(title, fn)
  local ok, e = pcall(function()
    ctx.input:text({ title = title, text = '' }, function(_c, s)
      s = tostring(s or ''):gsub('[%c|{}=]', ' '):gsub('^ +', ''):gsub(' +$', ''):gsub('  +', ' ')
      s = short(s:sub(1, 160), 40)
      if s ~= '' then
        fn(s)
        B.forget(); H.dirty = true; H.refresh(true)
      end
    end)
  end)
  if not ok then H.err = 'keyboard ' .. tostring(e) end
end
function L.heard(s)                            -- what was typed, for the Results page
  local l = T.S.typed or {}
  T.S.typed = l
  l[#l + 1] = s
  if #l > 14 then table.remove(l, 1) end
end
-- the bank of answers: who, words, what it changes, text. Read from the card when somebody asks. It is in so many files, by who is asked
local ASKS = 3
local function answer(who, typed)
  local best, rank, shrug, common = nil, 9, {}, {}
  local strict = F.DEPTH[T.S.depth].strict
  local of = 0
  for i = 1, #who do of = of + who:byte(i) end
  P.each('asks' .. of % ASKS .. '.txt', function(l)
    local w, words, sets, text = l:match('^([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$')
    if w == who or w == 'all' then
      if words == '?' then local q = w == who and shrug or common; q[#q + 1] = text
      else
        local c, x = words:match('^%[(.-)%](.*)$')
        if not c or B.test(c) then
          local r = T.hears(typed, x or words, true) and 1 or (not strict and T.hears(typed, x or words)) and 3 or 9
          if w == 'all' then r = r + 1 end
          if r < rank and r < 9 then best, rank = { text, sets }, r end
        end
      end
    end
  end)
  T.S.asked = (T.S.asked or 0) + 1
  L.heard((best and '' or '?') .. T.plain(typed))
  if best then B.apply(best[2]); return best[1], true end
  local q = #shrug > 0 and shrug or common
  return q[T.S.asked % #q + 1] or 'Nothing comes of it.', false
end
local function ask_about(who, page)
  ask('Ask about what?', function(s)
    local text, known = answer(who, s)
    L.screen, X = 'answer', { who = who, face = page.face, name = page.who or T.D.who and T.D.who[who] or '', said = s, text = text, known = known }
  end)
end
local function say_name(id)
  ask('Say what?', function(s)
    for _i, q in ipairs(T.D.says[id]) do
      if q[1] == '*' or T.hears(s, q[1], F.DEPTH[T.S.depth].strict) then
        L.heard('said ' .. T.plain(s))
        T.S.told = T.S.told or {}; T.S.said = short(s, 16); T.S.told[id] = T.S.said      -- {said} on the page
        if not T.D.first then B.S.mark = s end
        B.go(q[2]); read()
        return
      end
    end
  end)
end

------------------------------------------------------------------ the ways on that are not pages
B.hook.go = function(where, why)
  if not T.S then return false end
  if L.hold and L.hold(where, why) then return true end
  local full = where:match('^%d%d$') and B.S.at:sub(1, 2) .. where or where
  if where == 'ON' or (full == T.page(T.D.places[T.S.at].hub) and T.under(T.S.at)) then T.onward(); return true end
  local s = B.S
  if why and (where:find(':', 1, true) or where == 'chart' or where == 'camp') then
    s.hist[#s.hist + 1] = s.at .. '.' .. why
    if #s.hist > 30 then table.remove(s.hist, 1) end
  end
  if where == 'chart' then aside('chart') return true end
  if where == 'camp' then B.go(T.page(T.D.camp)); read(); return true end
  local k, id = where:match('^(%a+):(%w+)$')
  if k == 'ask' then ask_about(id, B.page()) return true
  elseif k == 'say' then say_name(id) return true
  elseif k == 'shop' then aside('shop', { id = id }) return true
  elseif k == 'fight' then if L.fight then L.fight(id) end return true end
  return false
end

------------------------------------------------------------------ small parts
local function rows(b, y0, h, list, right)     -- a label in our letters, a small line at the right, or under it
  local late = {}
  for i, r in ipairs(list) do
    local y = y0 + (i - 1) * h
    b:write(26, U.l + 4, y + h // 2 + 9, r[1])
    if i < #list then b:rect(U.l, y + h - 1, U.w, 1) end
    if r[3] then U.hit(0, y, W, h, r[3]) end
    late[i] = function(gg) if r[2] then U.right(gg, right or U.r - 4, y + (h - 26) // 2, r[2], SM) end end
  end
  return function(gg) for _i, f in ipairs(late) do f(gg) end end
end
local function life_bar(b, late, gg, y, n)      -- on bone it is tally marks in fives
  local S = T.S
  if U.look then Lk.tally(b, U.l, y - 5, S.hp[n], T.max(n)) return end
  late[#late + 1] = function()
    gg:rect(U.l, y, U.w, 12, { line_width = 1 })
    gg:rect(U.l, y, max(1, floor(U.w * S.hp[n] / F.KIND[n].life + .5)), 12, { fill = true })
  end
end
local function life_words(n) return (floor(T.S.hp[n]) .. ' of ' .. T.max(n) .. (T.S.wound[n] and ', a wound' or '')) end
-- a lesson at the foot of a screen that has room for it; returns what to draw afterwards
local function teach(b, gg, y)
  if not due then return nil end
  local l = T.D.lessons[due]
  return U.note(b, gg, U.l, y, U.w, l.text, l.title), U.note_h(l.text, U.w)
end
local function jar() return T.S.water == 0 and 'No water' or 'Water ' .. T.S.water end
local function drops(n) return n .. (n == 1 and ' dram' or ' drams') end

------------------------------------------------------------------ a page
local function hub_feet()
  local l = { { 'Party', function() aside('party') end }, { 'Camp', function() B.go(T.page(T.D.camp)); read() end }, { 'Chart', function() aside('chart') end, true } }
  if T.D.places[T.S.at].roof then              -- nobody pitches a tent in the street. But there may be a fire somewhere near
    if T.D.fire and T.D.fire(T.S) then l[2][1] = 'Fire' else table.remove(l, 2) end
  end
  return l
end
local function pick(c, n)
  if c.check then to('roll', { c = c, n = n }) return end
  B.choose(c, n)
end
-- camp: the picture, who is doing what, and the things a night is for
local function draw_camp(gg, p)
  local S = T.S
  U.head(gg, p.title, jar(), function() aside('menu') end)
  local bone = U.look
  local y = TOP + (bone and 326 or 308)
  local b = U.sheet(TOP + 300, TOP + 300)
  local late = {}
  local words = {}
  for _i, it in ipairs(p.items) do if it[1] == 'p' then words[#words + 1] = it[2] end end
  local lines = U.wrap(table.concat(words, ' '), U.w)
  local under, foot = y + #lines * U.pitch() + (bone and 3 or 6), bone and 660 or 650
  local rh = max(34, min(42, (foot - under) // max(1, #p.choices)))        -- six people round one fire sit a little closer
  local ry = min(under, bone and foot - rh * #p.choices or 520)
  for i, c in ipairs(p.choices) do
    local who, what = c.text:match('^(.-): (.*)$')
    local yy, dy = ry + (i - 1) * rh, (42 - rh) // 2
    b:rect(U.l, yy, U.w, 1)
    b:write(26, U.l + 4, yy + 30 - dy, who or c.text)
    late[#late + 1] = function() if what then U.right(gg, U.r - 4, yy + 8 - dy, what, SM) end end
    U.hit(0, yy, W, rh, function() return pick(c, i) end)
  end
  local can = T.can_sleep()
  U.buttons(b, { { can and (T.S.water < T.sleep_cost() and 'Sleep thirsty' or 'Sleep, ' .. drops(T.sleep_cost())) or 'Wait for evening', function()
    if not can then                            -- nothing left to do today, and it is still light
      T.S.hour = T.D.dusk; B.forget()
      if T.under(T.S.at) then T.onward() end
      return
    end
    B.go(T.page(T.D.night))
  end, can, 1.6 }, { 'Mend', function() aside('mend') end } }, bone and 666 or 654, bone and 48 or 50)
  U.buttons(b, { { 'Journal', function() aside('journal') end }, { 'Party', function() aside('party') end }, { 'Up', function() T.onward() end, not can } }, 712, 50)
  b:draw(gg)
  P.pic(gg, 'plate', p.plate, 0, TOP)
  for i, l in ipairs(lines) do U.line(gg, U.l, y + (i - 1) * U.pitch(), l) end
  for _i, f in ipairs(late) do f() end
  B.foot(gg)
end
local function draw_read(gg)
  local p = B.page()
  if p.kind == 'camp' then draw_camp(gg, p)
  elseif L.kind and L.kind(gg, p) then -- the app has drawn it
  else
    if T.S and p.note == '' then p.note = jar() end
    B.draw(gg, ACTS)
  end
end

------------------------------------------------------------------ the die
local function draw_roll(gg)
  local c, S = X.c, T.S
  local ck = c.check
  if not X.plus then X.plus, X.parts = T.sum(ck) end
  local want = Fa.want(X.plus, ck.need)
  U.head(gg, 'Throw for it', T.cap(T.how_hard(ck.need)) .. ', ' .. ck.need, nil)
  local got = X.got
  local win = got and Fa.wins(got, X.plus, ck.need)
  local sum = {}
  for i, q in ipairs(X.parts) do sum[i] = q[1] .. (q[2] < 0 and ' less ' .. -q[2] or ' ' .. q[2]) end
  local y = U.para(gg, U.l, U.y + 10, U.w, c.label) + 4
  for _i, l in ipairs(U.wrap(table.concat(sum, ', ') .. '. You need ' .. want .. ' or better on the die, which is ' .. 21 - want .. ' in 20.', U.w)) do U.line(gg, U.l, y, l); y = y + U.pitch() end
  y = max(y + 4, U.look and 186 or 176)
  local bone = U.look
  local b, step = bone and U.sheet(y) or U.band('page', y, 28), bone and 21 or 22
  for i = 1, 20 do
    if i >= want then b:rect(U.l + (i - 1) * step, y + 4, 19, 20) else b:frame(U.l + (i - 1) * step, y + 4, 19, 20, 2, 2) end
  end
  if not bone then b:draw(gg) end
  local fy, die_y = y + 262, y
  local f = bone and b or U.band('low', fy, 800 - fy)
  local late, note
  local function cast() X.got = B.d20(); X.fell = Fa.falls(T, X.got, X.got == 20 and c.go or ck.fail, ck.attr) end
  if got then
    f:write(38, 0, fy + 40, X.fell and Fa.head(got) or got .. ' and ' .. X.plus .. ' is ' .. (got + X.plus), 'c', W)
    f:rect(U.l, fy + 62, U.w, 3)
    note = X.fell or 'It wanted ' .. ck.need .. (win and '. That will do.' or '. That will not do.')
    local list, again_ = {}, nil
    local again = cast
    if not win and not X.kept then
      if S.depth == 1 and S.free ~= B.S.at:sub(1, 2) then
        list[1] = { 'Throw again', function() S.free = B.S.at:sub(1, 2); again() end, true, 1 }
        again_ = { ' On Slack Water one throw a scene may be thrown again.', ' This one may be thrown again.' }
      elseif S.pennies > 0 then
        list[1] = { 'Throw again', function() S.pennies = S.pennies - 1; X.spent = true; again() end, false, 1 }
        again_ = { ' You have ' .. (S.pennies == 1 and 'a penny' or T.number(S.pennies) .. ' pennies') .. '. A penny buys another throw.', ' A penny buys another throw.' }
      end
    end
    if again_ then note = note .. again_[#U.wrap(note .. again_[1], 420) > 4 and 2 or 1] end      -- four lines are all that there is room for
    list[#list + 1] = { win and 'Turn the page' or 'Live with it', function()
      B.S.roll, B.S.plus, B.S.need = got, X.plus, ck.need
      S.rolls = (S.rolls or 0) + 1; if win then S.wins = (S.wins or 0) + 1 end
      local n = X.n
      read()
      B.choose({ go = win and c.go or ck.fail, sets = c.sets, key = c.key }, n .. (win and 'a' or 'b'))
    end, #list == 0, 1.2 }
    U.buttons(f, list, FOOT)
  else
    late = teach(f, gg, fy + 14)
    U.buttons(f, { { 'Think again', read }, { 'Throw', cast, true, 1.4 } }, FOOT)
  end
  f:draw(gg)
  P.show(gg, 'plate', 'die' .. (got or ''), 75, die_y + 32, function()
    local cv = R.from((P.bytes('dieb')))
    if got then local s = tostring(got); R.write(cv, 50, 168 - R.width(50, s) // 2, 135, s) end
    return R.bmp(cv)
  end)
  if late then late() end
  if note then
    local l = U.wrap(note, 420)
    for i, s in ipairs(l) do U.mid(gg, 0, fy + 72 + (i - 1) * U.pitch(), W, s) end
  end
  B.foot(gg)
end

------------------------------------------------------------------ the chart
local CH = 478
local function known()                         -- the places that are on the chart by now
  local o = {}
  for _i, id in ipairs(T.D.order) do if B.test(T.D.places[id].when) then o[#o + 1] = id end end
  return o
end
local function chart_picture(where, wet)
  local cv = R.from((P.bytes(wet and T.D.chart_wet or T.D.chart)))
  for _i, id in ipairs(known()) do
    local p = T.D.places[id]
    local w = R.width(26, p.name) or 60
    local x = p.side == 'left' and p.x - 20 - w or p.side == 'under' and p.x - w // 2 or p.x + 20
    local base = p.side == 'under' and p.y + 34 or p.y + 8
    R.rect(cv, x - 3, base - 20, w + 6, 27, true)
    R.write(cv, 26, x, base, p.name)
    for k = -9, 9 do                           -- a diamond, white inside unless you are there
      local n = 9 - math.abs(k)
      local u, y = p.x - n, p.y + k
      R.span(cv, y, u - 2, u + 2 * n + 2, true)
      R.span(cv, y, u, u + 2 * n)              -- straight to the rows: eleven places are a good many lines
      if id ~= where and n > 1 then R.span(cv, y, u + 2, u + 2 * n - 2, true) end
    end
  end
  return R.bmp(cv)
end
-- what it would cost to walk there with what is in the jar, before anybody sets out
local function parched(h, w)
  local S, party = T.S, T.D.party
  local dry, life = T.dearth(h, w)
  local s = (S.water == 0 and 'You have no water. ' or 'You have only ' .. drops(S.water) .. '. ')
    .. (S.water == 0 and 'The whole walk' or dry >= h and 'Nearly the whole walk' or 'The last ' .. (dry == 1 and 'hour' or T.number(dry) .. ' hours'))
    .. ' would be dry, and ' .. T.but() .. ' would lose ' .. T.number(life) .. ' life.'
  local low = {}
  for _i, n in ipairs(party) do if T.thirsts(n) and S.hp[n] - life <= 1 then low[#low + 1] = T.name(n) end end
  if #low == 0 then return s end
  return s .. (#low == #party and ' It would leave nobody with more than one.' or #low == 1 and ' ' .. low[1] .. ' would have one left.' or ' ' .. table.concat(low, ', ', 1, #low - 1) .. ' and ' .. low[#low] .. ' would have one left each.')
end
local function draw_chart(gg)
  local S, D = T.S, T.D
  U.head(gg, D.chart_title, T.cap(T.clock()), function() aside('menu') end)
  local wet = T.flooded()
  if not P.show(gg, 'plate', 'chart' .. S.at .. #known() .. (wet and 'w' or ''), 0, TOP, function() return chart_picture(S.at, wet) end) then
    for _i, id in ipairs(known()) do local p = D.places[id]; gg:text(p.x, p.y + TOP, p.name, { font = kit.font(SM) }) end
  end
  for _i, id in ipairs(known()) do
    local p = D.places[id]
    U.hit(p.side == 'left' and p.x - 130 or p.x - 40, p.y + TOP - 38, 170, 76, function() if X.on == id then return false end X.on = id end)
  end
  local on = X.on
  local p = D.places[on or S.at]
  if on and on ~= S.at then                    -- the way there
    local a = D.places[S.at]
    local ax, ay, bx, by = a.x, a.y + TOP, p.x, p.y + TOP
    local d = max(1, math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2))
    local _h, w = T.leg(S.at, on)
    local dry = S.water < w and T.can_walk(on) and d * S.water / w or d      -- the line ends where the water does, and goes on in dots
    for i = 18, d - 22, 15 do
      if i >= dry then gg:circle(floor(ax + (bx - ax) * (i + 4) / d), floor(ay + (by - ay) * (i + 4) / d), 3, { fill = true })
      else gg:line(floor(ax + (bx - ax) * i / d), floor(ay + (by - ay) * i / d), floor(ax + (bx - ax) * (i + 8) / d), floor(ay + (by - ay) * (i + 8) / d), { line_width = 4 }) end
    end
    gg:circle(bx, by, 17, { line_width = 4 })
  end
  local y = TOP + CH
  local b, down = U.sheet(y, y), U.look and 14 or 0
  if down == 0 then b:rect(0, y, W, 3) end
  b:write(26, U.l, y + 32 + down, p.title or p.name)
  local text, note, late
  if not on or on == S.at then
    text = X.on and p.here or D.thirst and D.thirst(S) or D.chart_text
    note = jar()
    if due and not X.on then late = teach(b, gg, y + 44 + down - down // 7); text = nil end
    U.buttons(b, { { D.chart_back or 'Stay here', go_back, true } }, FOOT)
  else
    local h, w = T.leg(S.at, on)
    local ok, why = T.can_walk(on)
    note = ok and T.cap(T.number(h)) .. (h == 1 and ' hour, ' or ' hours, ') .. drops(w) or why
    text = T.page(p.text)                       -- it may depend on what has happened there
    if ok and S.water < w then text = parched(h, w) end
    if ok and S.day == 1 and T.tide() and D.places[on].low and T.tide() - (S.hour + h) == 1 then text = 'You would have an hour there before the sluice is opened.' end
    U.buttons(b, { { 'Not yet', function() X.on = nil end }, { ok and (S.water < w and 'Go thirsty' or 'Walk there') or why, function()
      if not ok then return false end
      read(); T.walk(on)
    end, ok, 1.8 } }, FOOT)
  end
  b:draw(gg)
  U.right(gg, U.r, y + 11 + down, note, SM)
  if late then late() end
  if text then                                 -- a long one is set in small letters
    local size = #U.wrap(text, U.w) * U.pitch() > FOOT - y - 44 - down and SM or U.size
    for i, l in ipairs(U.wrap(text, U.w, size)) do U.line(gg, U.l, y + 42 + down + (i - 1) * U.pitch(size), l, size) end
  end
end

------------------------------------------------------------------ people
local function kit_line(n)
  local o = {}
  for _i, s in ipairs(T.SLOTS) do local id = T.S.kit[n][s]; if id then o[#o + 1] = T.good(id).name end end
  return #o > 0 and table.concat(o, ', ') or 'Nothing much'
end
function L.party_title() return #T.D.party == 1 and 'You' or 'The ' .. T.number(#T.D.party) .. ' of you' end
local function draw_party(gg)
  local S = T.S
  U.head(gg, L.party_title(), jar(), nil)
  local b = U.sheet(TOP)
  local late = {}
  local h = min(92, 4 * 92 // #T.D.party)      -- four have room for what they carry. Five or six have room for their life, and seven for their names
  for i, n in ipairs(T.D.party) do
    local y = U.y + 6 + (i - 1) * h
    b:write(26, U.l, y + (h < 60 and 32 or 28), T.name(n))
    b:rect(U.l, y + h - 2, U.w, 1)
    if h >= 60 then life_bar(b, late, gg, y + (h < 70 and 37 or 40), n) end
    U.hit(0, y, W, h, function() aside('who', { n = n }) end)
    late[#late + 1] = function()
      U.right(gg, U.r, y + (h < 60 and 10 or 6), life_words(n), SM)
      if h >= 92 then U.line(gg, U.l, y + 58, kit_line(n), SM) end
    end
  end
  local y = U.y + 6 + 4 * 92 + 8
  local tail = teach(b, gg, y)
  if tail then late[#late + 1] = tail
  else
    b:write(26, U.l, y + 24, 'In the bag')
    local o = {}
    for _i, k in ipairs({ 'bandage', 'pitch', 'oil', 'salt' }) do local c = S.bag[k] or 0; if c > 0 then o[#o + 1] = T.D.bagged[k][c == 1 and 1 or 2]:gsub('%%', T.number(c)) end end
    o[#o + 1] = S.pennies == 0 and 'no pennies' or S.pennies == 1 and 'one penny' or T.number(S.pennies) .. ' pennies'
    local s = T.cap(table.concat(o, ', ')) .. '.'
    late[#late + 1] = function() U.para(gg, U.l, y + 34, U.w, s, SM) end
    local yy = y + 34 + #U.wrap(s, U.w, SM) * 26 + 8
    local x, line = U.l, 0
    for _i, id in ipairs(S.own) do             -- loose things, as small buttons
      local w = (R.width(26, T.good(id).name) or 80) + 24
      if x + w > U.r then x = U.l; line = line + 1 end
      if line < 2 then b:frame(x, yy + line * 46, w, 40, 1, 1); b:write(26, x, yy + line * 46 + 29, T.good(id).name, 'c', w); U.hit(x, yy + line * 46, w, 44, function() aside('thing', { id = id }) end) end
      x = x + w + 8
    end
  end
  U.buttons(b, { { 'Back', go_back }, { 'Mend', function() aside('mend') end } }, FOOT)
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
end
local ATTR = { 'brawn', 'grace', 'wits', 'nerve', 'voice' }
-- a ring with a question mark in it, as beside a name in a fight. Whatever is under it opens the page about the five
function L.ask_five(gg, n, x, y, w, h, up)
  U.hit(x, up, w, h, function() aside('stats', { n = n }) end)
  U.later(function() gg:circle(y[1], y[2], 13, { line_width = 2 }); gg:text(y[1] - kit.width(kit.font(SM), '?') // 2, y[2] - 11, '?', { font = kit.font(SM) }) end)
end
local function draw_stats(gg)                  -- what the five are like, and how much of each there is in this one. No sums
  local n = X.n or 'you'
  local k = F.KIND[n]
  T.learn('stats')
  U.head(gg, T.name(n), 'What it means', nil)
  local lean, said = Pe.LEAN[k.of or ''], {}
  for i, a in ipairs(ATTR) do said[i] = Rd.text('t.' .. a) end
  local foot = lean and 'A ' .. k.trade .. ' leans on ' .. T.cap(lean[1]) .. ' and ' .. T.cap(lean[2]) .. '.'
  local size, pitch, gap
  for _k, z in ipairs({ { U.size, U.pitch(), 10 }, { U.size, U.size == 'medium' and 28 or 25, 6 }, { U.size, U.size == 'medium' and 27 or 24, 3 }, { SM, 25, 10 }, { SM, 23, 6 } }) do
    local h = foot and 30 or 0
    for i in ipairs(ATTR) do h = h + 34 + #U.wrap(said[i], U.w, z[1]) * z[2] + z[3] end
    size, pitch, gap = z[1], z[2], z[3]
    if h <= U.low - U.y - 12 then break end
  end
  local b, late, y = U.sheet(TOP), {}, U.y + 6
  for i, a in ipairs(ATTR) do
    b:write(26, U.l, y + 25, T.cap(a))
    local yy, l = y, U.wrap(said[i], U.w, size)
    late[i] = function()
      for q = 1, 8 do gg:circle(U.r - 7 - (8 - q) * 19, yy + 18, 7, q <= k[a] and { fill = true } or { line_width = 2 }) end
      for j, t in ipairs(l) do gg:text(U.l, yy + 34 + (j - 1) * pitch + (pitch - kit.line_h(size)) // 2, t, { font = kit.font(size) }) end
    end
    y = y + 34 + #l * pitch + gap
  end
  if foot then late[#late + 1] = function() U.line(gg, U.l, y + 4, foot, SM) end end
  U.buttons(b, { { 'Back', go_back } }, FOOT)
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
end
local SLOT = { arm = 'In hand', worn = 'Worn', cord = 'On the cord' }
local function draw_who(gg)
  local n, S = X.n, T.S
  local k = F.KIND[n]
  U.head(gg, T.name(n), k.trade .. (S.wound[n] and ', wounded' or ', level ' .. k.level), nil)
  local late, up, fx = {}, U.y, U.look and 24 or 14
  for i, a in ipairs(ATTR) do
    local y = up + 14 + (i - 1) * 30
    U.line(gg, 212, y, T.cap(a), SM)
    U.later(function() for q = 1, 8 do gg:circle((U.look and 290 or 300) + q * 19, y + 13, 7, q <= k[a] and { fill = true } or { line_width = 2 }) end end)
  end
  U.line(gg, 212, up + 170, 'Life ' .. floor(S.hp[n]) .. ' of ' .. T.max(n) .. ', Guard ' .. k.guard, SM)
  U.line(gg, 212, up + 194, 'Moves ' .. k.move .. (S.breath[n] and ', Breath ' .. S.breath[n] or ''), SM)
  L.ask_five(gg, n, 204, { U.r - 16, up + 206 }, W - 204, 222, up)
  local y0 = up + 226
  local b = U.sheet(y0)
  b:rect(U.l, y0, U.w, 3)
  local y = y0 + 6
  for _i, s in ipairs(T.SLOTS) do
    local g = S.kit[n][s] and T.good(S.kit[n][s])
    b:write(26, U.l + 4, y + 27, SLOT[s])
    b:rect(U.l, y + 82, U.w, 1)
    local yy = y
    late[#late + 1] = function()
      U.right(gg, U.r - 4, yy + 6, g and g.name or 'Nothing', SM)
      U.line(gg, U.l + 4, yy + 42, g and F.tell(k, g.short) or 'Tap to put something there.', SM)
    end
    U.hit(0, y, W, 83, function() aside('swap', { n = n, slot = s }) end)
    y = y + 83
  end
  local l = {}
  for _i, t in ipairs(U.wrap(F.says(k), U.w, SM)) do l[#l + 1] = t end
  if n ~= 'you' and T.D.they then for _i, t in ipairs(U.wrap(T.thinks(n), U.w, SM)) do l[#l + 1] = t end end
  for i, t in ipairs(l) do if y + 8 + i * 26 < U.low + 4 then local yy = y + 8 + (i - 1) * 26; late[#late + 1] = function() U.line(gg, U.l, yy, t, SM) end end end
  local at = 1
  for i, m in ipairs(T.D.party) do if m == n then at = i end end
  local nx = T.D.party[at % #T.D.party + 1]
  U.buttons(b, #T.D.party > 1 and { { 'Back', go_back }, { T.name(nx), function() X = { n = nx } end, false, 1.4 } } or { { 'Back', go_back } }, FOOT)
  b:draw(gg)
  if not (L.face and L.face(gg, n, fx, up + 10)) then P.pic(gg, 'face', T.D.faces[n], fx, up + 10) end
  for _i, f in ipairs(late) do f() end
end
local function draw_swap(gg)
  local n, s = X.n, X.slot
  U.head(gg, SLOT[s], T.name(n), nil)
  local now = T.S.kit[n][s]
  local list = {}
  if now then list[1] = { T.good(now).name, 'Now', function() aside('thing', { id = now }) end } end
  for _i, q in ipairs(T.fits(s, n)) do
    local g = T.good(q.id)
    list[#list + 1] = { g.name, q.with and T.does(q.with, 'have', 'has') .. ' it' or 'In the bag', function() T.wear(n, s, q.id); go_back() end }
  end
  local b = U.sheet(TOP)
  local h = min(60, (U.low - U.y - 16 - 4 * U.pitch()) // max(1, #list))      -- seven of you have a good deal between you
  local late = rows(b, U.y + 6, h, list)
  U.buttons(b, { { 'Back', go_back } }, FOOT)
  b:draw(gg); late(gg)
  local y = U.y + 6 + #list * h + 14
  U.para(gg, U.l, y, U.w, #list > (now and 1 or 0) and (now and 'Tap one to change over. If somebody else has it, they take this one.' or 'Tap one.') or 'There is nothing else that would go there. Perhaps somebody sells one.')
end
local function draw_mend(gg)
  local S = T.S
  local bn, pn = S.bag.bandage or 0, S.bag.pitch or 0
  U.head(gg, 'Mending', jar(), nil)
  local b = U.sheet(TOP)
  local late = {}
  local h = min(84, 440 // #T.D.party)
  for i, n in ipairs(T.D.party) do
    local y = U.y + 6 + (i - 1) * h
    b:write(26, U.l, y + (h < 84 and 25 or 28), T.name(n)); b:rect(U.l, y + h - 2, U.w, 1)
    if h >= 70 then life_bar(b, late, gg, y + h - 48, n) end
    local need = S.hp[n] < T.max(n) or S.wound[n]
    local k = T.mends(n)
    late[#late + 1] = function()
      U.right(gg, U.r, y + 6, life_words(n), SM)
      U.line(gg, U.l, y + h - 32, not need and 'Quite well' or (S.bag[k] or 0) < 1 and 'Nothing left for it' or k == 'pitch' and 'Tap to see to it with nails and pitch' or 'Tap to bandage', SM)
    end
    U.hit(0, y, W, h, function() if not T.mend(n) then return false end end)
  end
  local y = U.y + 6 + max(4, #T.D.party) * h + 14
  U.buttons(b, { { 'Back', go_back, true } }, FOOT)
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
  U.para(gg, U.l, y, U.w, 'Bandages ' .. bn .. ', 9 life each. Nails and pitch ' .. pn .. ', 12 life each, for anybody made of oak. Either one closes a wound.')
end

------------------------------------------------------------------ a thing, and the stall
local function draw_thing(gg)
  local g = T.good(X.id)
  U.head(gg, g.name, g.kind, nil)
  local y = U.y + 8
  local bone = U.look
  if g.pic and (bone or P.pic(gg, 'plate', g.pic, 20, TOP + 8)) then y = U.y + 166 end      -- on bone the picture goes on last
  local b = U.sheet(y)
  b:rect(U.l, y, U.w, 3)
  local late = {}
  if g.facts then
    local w = U.w // #g.facts
    local fy = y + 8
    for i, s in ipairs(g.facts) do s = F.tell(nil, s); local x = U.l + (i - 1) * w; late[#late + 1] = function() U.line(gg, x, fy, s, SM) end end
    b:rect(U.l, y + 40, U.w, 1)
    y = y + 40
  end
  y = y + 12
  for _i, s in ipairs(g.text) do s = F.tell(nil, s); local yy = y; late[#late + 1] = function() U.para(gg, U.l, yy, U.w, s) end; y = y + #U.wrap(s, U.w) * U.pitch() + 12 end
  local S = T.S
  if X.buy then
    local can = S.water >= g.price
    late[#late + 1] = function() U.line(gg, U.l, max(y + 4, 640), can and 'You have ' .. drops(S.water) .. '. It would leave ' .. (S.water - g.price) .. '.' or 'You have ' .. drops(S.water) .. '.', SM) end
    U.buttons(b, { { 'Put it back', go_back }, { 'Buy, ' .. drops(g.price), function()
      if not can then return false end
      S.water = S.water - g.price
      if g.bag then S.bag[g.bag] = (S.bag[g.bag] or 0) + 1 else T.give(X.id) end
      S.bought = (S.bought or 0) + 1
      go_back()
    end, can, 1.5 } }, FOOT)
  elseif X.sell then
    U.buttons(b, { { 'Keep it', go_back }, { 'Sell, ' .. drops(T.worth(X.id)), function()
      S.water = S.water + T.worth(X.id); T.lose(X.id); go_back()
    end, true, 1.5 } }, FOOT)
  else
    local on = T.where_is(X.id)
    local list = { { 'Back', go_back } }
    if g.slot and on == 'own' then list[2] = { 'Hand it to', function() to('hand', { id = X.id }) end, true, 1.4 } end
    U.buttons(b, list, FOOT)
  end
  b:draw(gg)
  if bone and g.pic then P.pic(gg, 'plate', g.pic, 20, U.y + 8) end
  for _i, f in ipairs(late) do f() end
end
local function draw_hand(gg)
  local id, g = X.id, T.good(X.id)
  U.head(gg, 'Hand it to', g.name, nil)
  local list = {}
  for i, n in ipairs(T.D.party) do
    local old = T.S.kit[n][g.slot]
    list[i] = { T.name(n), old and 'Instead of ' .. T.good(old).low or 'Nothing there now', function() T.wear(n, g.slot, id); go_back() end }
  end
  local b = U.sheet(TOP)
  local late = rows(b, U.y + 6, 66, list)
  U.buttons(b, { { 'Nobody', go_back } }, FOOT)
  b:draw(gg); late(gg)
end
local function draw_shop(gg)
  local shop = T.D.shops[X.id]
  local S = T.S
  U.head(gg, shop.title, jar(), nil)
  local list = {}
  if X.selling then
    for _i, id in ipairs(S.own) do local g = T.good(id); if g.price > 0 then list[#list + 1] = { g.name, drops(T.worth(id)), function() aside('thing', { id = id, sell = true }) end } end end
  else
    for _i, id in ipairs(shop.goods) do
      local g = T.good(id)
      local mine = not g.bag and T.owns(id)
      list[#list + 1] = { g.name, mine and 'You have it' or drops(g.price), function() if mine then return false end aside('thing', { id = id, buy = true }) end }
    end
  end
  local text = X.selling and (#list > 0 and shop.buys or shop.nothing) or shop.says
  local b = U.sheet(TOP)
  local late, h, n = {}, 8, 0
  local tail, th = teach(b, gg, U.y + 10)
  if tail then late[1] = tail; h = th + 18
  else late[1] = function() U.para(gg, U.l, U.y + 8, U.w, text) end; h = #U.wrap(text, U.w) * U.pitch() + 16 end
  local pitch = min(52, (U.low - 10 - U.y - h) // max(1, #list))
  b:rect(U.l, U.y + h, U.w, 3)
  late[2] = rows(b, U.y + h + 4, pitch, list); n = 2
  U.buttons(b, { { 'Back', go_back }, { X.selling and 'Buy' or 'Sell', function() X.selling = not X.selling or nil end } }, FOOT)
  b:draw(gg)
  late[1](); if n == 2 then late[2](gg) end
end

------------------------------------------------------------------ before a fight, when there are more of you than can go
local function draw_fire(gg)
  local D = T.D
  U.head(gg, 'Who comes?', 'Three, and you', nil)
  local b, late = U.sheet(TOP), {}
  local said = X.said and X.said .. (X.sits and ' ' .. X.sits or '') or 'Whoever stays behind helps as well. Tap somebody who stays, and they come. Whoever has been up longest sits down.'
  local y0 = U.y + max(116, 12 + #U.wrap(said, U.w, SM) * U.pitch(SM))
  local h = min(86, (U.low - 6 - y0) // (#D.party - 1))
  for i = 2, #D.party do
    local n = D.party[i]
    local y, on, off = y0 + (i - 2) * h, T.comes(n), T.apart(n)
    b:frame(U.l, y, U.w, h - 6, on and 4 or 1, on and 4 or 1)
    Lk.small(b, n, U.l + 6, y - 2)
    b:write(26, U.l + 92, y + 32, T.name(n))
    U.hit(0, y, W, h, function()
      local s = D.stays[n]
      if off then local t = T.name(n) .. ' does not look up.'; if X.said == t then return false end X.said, X.sits = t, nil return end
      if on then if X.said == s.comes then return false end X.said, X.sits = s.comes, nil return end
      local sits = T.choose(n)
      X.said, X.sits = s.comes, sits and D.stays[sits].stays or nil
    end)
    late[#late + 1] = function()
      U.right(gg, U.r - 10, y + 12, on and 'Comes' or off and 'Will not come' or 'Stays', SM)
      U.line(gg, U.l + 92, y + 44, on and life_words(n) or off and 'Not until you have put it right' or D.stays[n].text, SM)
    end
  end
  U.buttons(b, { { 'Think again', go_back }, { 'Go', function() L.fight(X.id, true) end, true, 1.4 } }, FOOT)
  b:draw(gg)
  U.para(gg, U.l, U.y + 6, U.w, said, SM)
  for _i, f in ipairs(late) do f() end
end

------------------------------------------------------------------ the journal, and how things are done
local bank
local function entry(id)                       -- heading and text, from journal.txt
  if not bank then bank = {}; P.each('journal.txt', function(l) local k, h, t = l:match('^([^\t#]+)\t([^\t]*)\t(.*)$'); if k then bank[k] = { h, t } end end) end
  return bank[id] or { id, '' }
end
L.entry = entry
function L.drop() bank = nil end
local function journal_leaves()
  local S = T.S
  local all = {}
  for i = #S.log, 1, -1 do all[#all + 1] = S.log[i] end
  local leaves, y = { {} }, U.y + 10
  local head = T.D.journal(S)
  y = y + #U.wrap(head, U.w) * U.pitch() + 14
  for _i, l in ipairs(all) do
    local e = entry(l.id)
    local h = 34 + #U.wrap(e[2], U.w, SM) * 26 + 14
    if y + h > U.low - 6 then leaves[#leaves + 1] = {}; y = U.y + 10 end
    local q = leaves[#leaves]
    q[#q + 1] = { y, e, l }
    y = y + h
  end
  return leaves, head
end
local function draw_journal(gg)
  local S = T.S
  local leaves, head = journal_leaves()
  X.leaf = min(X.leaf or 1, #leaves)
  U.head(gg, T.D.cycle and 'Day ' .. T.number(S.day) or S.day == 1 and 'The first day' or 'The second day', #leaves > 1 and X.leaf .. ' of ' .. #leaves or T.cap(T.clock()), nil)
  local b = U.sheet(TOP)
  local late = {}
  if X.leaf == 1 then late[1] = function() U.para(gg, U.l, U.y + 10, U.w, head) end end
  for _i, q in ipairs(leaves[X.leaf]) do
    if _i > 1 or X.leaf == 1 then b:rect(U.l, q[1] - 6, U.w, 1) end
    b:write(26, U.l, q[1] + 22, q[2][1])
    late[#late + 1] = function()
      U.right(gg, U.r, q[1] + 1, (q[3].day == 1 and '' or 'Day ' .. q[3].day .. ', ') .. T.clock(q[3].hour):gsub(' in the.*$', ''):gsub(' at night$', ''), SM)
      U.para(gg, U.l, q[1] + 32, U.w, q[2][2], SM)
    end
  end
  U.buttons(b, { { 'Back', go_back }, { 'How to', function() aside('lessons') end }, #leaves > 1 and { X.leaf < #leaves and 'Earlier' or 'Latest', function() X.leaf = X.leaf % #leaves + 1 end } or { 'Names', function() aside('names') end } }, FOOT)
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
end
local function draw_names(gg)
  U.head(gg, 'Names', F.DEPTH[T.S.depth].strict and 'Not kept' or 'Kept for you', nil)
  local o = {}
  for id in pairs(T.S.heard) do o[#o + 1] = id end
  table.sort(o)
  local y = U.y + 12
  if F.DEPTH[T.S.depth].strict then U.para(gg, U.l, y, U.w, T.D.names_not)
  elseif #o == 0 then U.para(gg, U.l, y, U.w, T.D.names_none)
  else for _i, id in ipairs(o) do y = U.para(gg, U.l, y, U.w, T.D.names[id]) + 10 end end
  local b = U.sheet(700)
  U.buttons(b, { { 'Back', go_back } }, FOOT)
  b:draw(gg)
end
local function draw_lessons(gg)
  local S, D = T.S, T.D
  local n = 0
  for _i, id in ipairs(D.lesson_order) do if S.learned[id] then n = n + 1 end end
  U.head(gg, 'How it is done', n .. ' of ' .. #D.lesson_order, nil)
  local b = U.sheet(TOP)
  local late = {}
  for i, id in ipairs(D.lesson_order) do
    local y = U.y + 4 + (i - 1) * 46
    local l = D.lessons[id]
    b:write(26, U.l + 28, y + 31, l.title); b:rect(U.l, y + 45, U.w, 1)
    late[#late + 1] = function() gg:circle(U.l + 10, y + 23, 6, S.learned[id] and { fill = true } or { line_width = 2 }); U.right(gg, U.r - 4, y + 10, S.learned[id] and '' or 'Not yet', SM) end
    U.hit(0, y, W, 46, function() aside('lesson', { id = id }) end)
  end
  U.buttons(b, { { 'Back', go_back }, { 'Ask about a word', function()
    ask('Ask about what?', function(s)
      for _i, a in ipairs(ATTR) do if T.hears(s, a) then L.screen, X = 'stats', { n = 'you' } return end end
      for _i, id in ipairs(D.lesson_order) do if T.hears(s, D.lessons[id].words) then L.screen, X = 'lesson', { id = id, said = s } return end end
      L.screen, X = 'lesson', { said = s }
    end)
  end, false, 1.8 } }, FOOT)
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
end
local function draw_lesson(gg)
  local l = X.id and T.D.lessons[X.id]
  U.head(gg, l and l.title or 'How it is done', '', nil)
  local y = U.y + 16
  y = U.para(gg, U.l, y, U.w, l and l.text or 'There is nothing under \u{201C}' .. short(X.said, 16) .. '\u{201D}. Try one of the words from the list, or a smaller one.') + 14
  if l and l.more then U.para(gg, U.l, y, U.w, l.more) end
  local b = U.sheet(700)
  U.buttons(b, { { 'Back', function() if X.said then to('lessons') else go_back() end end }, l and l.show and { 'Show me', function() aside(l.show, { n = 'you' }) end, true, 1.4 } or nil }, FOOT)
  b:draw(gg)
end

------------------------------------------------------------------ an answer to something you asked
local function draw_answer(gg)
  local buttons = { { 'Enough', read }, { 'Ask again', function()
    ask('Ask about what?', function(s) X.said, X.text = s, '' ; X.text, X.known = answer(X.who, s) end)
  end, true, 1.3 } }
  if U.look and X.face then                    -- a conversation like any other
    return Lk.talk(gg, { title = B.page().title, tag = 'Asked: ' .. X.said, face = X.face:sub(2), who = X.name, text = { X.text }, rows = { { 'Ask about something else.', buttons[2][2] }, { 'Say no more about it.', read } } })
  end
  U.head(gg, X.name, 'Asked: ' .. (#R.letters(X.said) > 16 and short(X.said, 15) .. '\u{2026}' or X.said), nil)
  if X.face then P.pic(gg, 'face', X.face, 14, TOP + 10) end
  local y, pitch = U.y + 20, U.pitch()
  local by = X.face and math.ceil((TOP + 224 - y) / pitch) or 0
  for i, l in ipairs(U.wrap(X.text, U.w, nil, by > 0 and 190 or nil, by)) do U.line(gg, i <= by and 210 or U.l, y, l); y = y + pitch end
  local b = U.sheet(700)
  U.buttons(b, buttons, FOOT)
  b:draw(gg)
end

------------------------------------------------------------------ putting it down, and coming back to it
local function draw_menu(gg)
  U.head(gg, 'Put a finger in the page', '', nil)
  local b = U.sheet(TOP)
  local late = rows(b, U.y + 10, 62, {
    { 'Go on', 'Page ' .. B.S.at, go_back },
    { 'Where you are', T.cap(T.clock()), function() aside('recap', { here = true }) end },
    { L.party_title(), nil, function() aside('party') end },
    { 'Journal', nil, function() aside('journal') end },
    { 'How it is done', nil, function() aside('lessons') end },
    { 'How deep', F.DEPTH[T.S.depth].name, function() aside('depth') end },
    { 'Put it down', 'Your place is kept', function() L.leave() end },
  })
  b:draw(gg); late(gg)
end
local function draw_depth(gg)
  U.head(gg, 'How deep?', 'From now on', nil)
  local b = U.sheet(TOP)
  local list = {}
  for i = 1, 3 do list[i] = { F.DEPTH[i].name, T.S.depth == i and 'Now' or '', function() if T.S.depth == i then return false end T.S.depth = i; B.forget() end } end
  local late = rows(b, U.y + 6, 60, list)
  U.buttons(b, { { 'Back', go_back } }, FOOT)
  b:draw(gg); late(gg)
  U.para(gg, U.l, U.y + 206, U.w, (T.D.depths[T.S.depth] or T.D.depths[3]))
end
-- the page that makes a second sitting possible: what o'clock, where, what for, what last, what next
local function draw_recap(gg)
  local S, D = T.S, T.D
  U.head(gg, 'Where you were', D.cycle and 'Day ' .. T.number((select(2, T.now()))) or T.cap(T.clock()), nil)
  local pic = D.places[S.at].pic
  local b = U.sheet(TOP + 300, TOP + 300)
  U.buttons(b, X.here and { { 'Back', go_back } } or { { 'Journal', function() aside('journal') end }, { 'Go on', function() L.resume() end, true, 1.6 } }, FOOT)
  b:draw(gg)
  P.pic(gg, 'plate', pic, 0, TOP)
  local y = TOP + (U.look and 324 or 308)
  local size = U.size
  local list = D.recap(S)
  local function high(z) local h = 0; for _i, s in ipairs(list) do h = h + #U.wrap(s, U.w, z) * U.pitch(z) + 8 end return h end
  if y + high(size) > U.low + 6 then size = SM end
  for _i, s in ipairs(list) do y = U.para(gg, U.l, y, U.w, s, size) + 8 end
end

------------------------------------------------------------------ wiring
ACTS = { menu = function() aside('menu') end, pick = pick, feet = hub_feet, field = function() return false end }
local DRAW = { read = draw_read, roll = draw_roll, chart = draw_chart, party = draw_party, who = draw_who, swap = draw_swap, mend = draw_mend, thing = draw_thing, hand = draw_hand, shop = draw_shop,
  journal = draw_journal, names = draw_names, lessons = draw_lessons, lesson = draw_lesson, answer = draw_answer, menu = draw_menu, depth = draw_depth, recap = draw_recap, fire = draw_fire, stats = draw_stats }
L.SCREENS = DRAW
function L.draw(gg) if L.asks then L.asks() end DRAW[L.screen](gg) end
function L.press_back()
  local s = L.screen
  if s == 'read' then
    if B.page().kind ~= '' or not B.turn(-1) then aside('menu') end
  elseif s == 'roll' then if X.got then return end read()
  elseif s == 'answer' then read()
  elseif s == 'recap' and not X.here then L.leave()
  else go_back() end
end
function L.swipe(d)
  if L.screen ~= 'read' then return false end
  if B.page().kind ~= '' then return false end
  return B.turn(d)
end
function L.place()
  local s = B.S
  return L.screen .. (L.turning and L.turning() or '') .. (s and s.at .. '/' .. s.leaf or '') .. (X.got or '') .. (X.spent and 's' or '') .. (X.on or '') .. (X.n or '') .. (X.slot or '') .. (X.id or '') .. (X.leaf or '') .. (X.selling and 'S' or '') .. (X.said or '') .. (L.screen == 'fire' and table.concat(T.S.four or {}) or '')
end
function L.about() return X end
return L
