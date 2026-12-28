-- What is taught about fighting: a yard to learn in, eight pages long, and the pages behind the heading of a fight.
-- The rules and the pictures are here. What is said in the yard belongs to the app.
local U, F, G, Lk = require('ui'), require('fight'), require('board'), require('look')
local W = 480
local Te = { Y = { at = '1' }, sure = false }
local Y, YARD, leave = Te.Y, nil, nil
local function foot(b, list) U.buttons(b, list, U.FOOT) end

------------------------------------------------------------------ the yard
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
  if k == 'home' or k == 'done' then return leave(k) end
  Y.at, Y.S, Y.step = k, yard_state(k), 1
  G.changed()
end
Te.go = yard_go
function Te.place() return Y.at .. (YARD[Y.at].nums and G.steps and '.' .. Y.step or '') end      -- the page, and how far their turn has got
function Te.yard(words, done) YARD, leave = words, done end
function Y.draw(gg)
  local q = YARD[Y.at]
  -- their turn, as it will come in a real fight: all of it on one plate, or one by one, by the same setting and with the same buttons
  local one = q.nums and G.steps and Y.step or nil
  local nums, lesson, keys = one and { q.nums[one] } or q.nums, one and q.l1 or q.l, q.b
  if q.nums then
    keys = { { one and 'All at once' or 'One by one', function() G.steps, Y.step = not G.steps, 1; G.changed(); if G.on_steps then G.on_steps(G.steps) end end },
      one and one < #q.nums and { 'Next', function() Y.step = one + 1; G.changed() end } or q.b[1] }
  end
  U.head(gg, YARD.title or 'The yard', 'Lesson ' .. q.n .. ' of 6', nil)
  local discs
  if q.nums then
    local a, b, c = { G.centre(3, 1) }, { G.centre(4, 2) }, { G.centre(5, 1) }
    discs = { { a[1] - 30, a[2] - 40, 1 }, { b[1] + 30, b[2] - 26, 2 }, { c[1] - 28, c[2] - 44, 3 } }
    if one then discs = { discs[one] } end
  end
  G.picture(gg, Y.S, { labels = q.labels, discs = discs })
  for _i, r in ipairs(q.rings or {}) do G.ring(gg, { c = r[1], r = r[2] }, false, Y.S) end
  if q.big then
    G.ring(gg, { c = q.big[1], r = q.big[2] }, true, Y.S)
    G.touch(Y.S, { { c = q.big[1], r = q.big[2], ring = true, fn = function() yard_go('2') end } })
  end
  G.brackets(gg, Y.S.units[1])
  if q.aim then G.oval(gg, Y.S.units[2]) end
  if one then G.oval(gg, Y.S.units[({ 4, 2, 3 })[one]]) end      -- whoever it is about
  local top = G.BOTTOM
  -- your size of letter if it fits, small if not
  local size, pitch
  local bone = U.look
  local FOOT = bone and U.low + 4 or 736
  local X, WW = bone and U.l or 16, bone and U.w or 448
  local first = top + (bone and 24 or 8)
  local floor_y = q.o and (bone and 784 or 792) - 46 * #q.o or FOOT - 4
  for _i, s in ipairs({ { U.size, U.pitch() }, { U.size, U.pitch() - (U.size == 'medium' and 3 or 0) }, { 'small', 26 }, { 'small', 23 } }) do
    size, pitch = s[1], s[2]
    local h = first - top
    for k, p in ipairs(q.p or {}) do h = h + math.max(q.die and k == 1 and 66 or 0, #U.wrap(p, WW, size, q.die and k == 1 and 74 or nil, q.die and math.ceil(66 / pitch) or nil) * pitch) + 6 end
    for _k, p in ipairs(nums or {}) do h = h + #U.wrap(p, WW - 32, size) * pitch + 4 end
    if lesson then h = h + 26 + #U.wrap(lesson, WW - 17, size) * pitch end
    if top + h <= floor_y then break end
  end
  local b = bone and U.sheet(top, top) or U.band('panel', top, 800 - top)
  if not bone then b:rect(0, top, W, 3) end
  local late, y = {}, first
  local function para(x, w, s) for _k, t in ipairs(U.wrap(s, w, size)) do local yy = y; late[#late + 1] = function() gg:text(x, yy + (pitch - kit.line_h(size)) // 2, t, { font = kit.font(size) }) end; y = y + pitch end end
  for i, p in ipairs(nums or {}) do b:write(26, X + 2, y + pitch // 2 + 9, tostring(one or i)); para(X + 32, WW - 32, p); y = y + 4 end
  for i, p in ipairs(q.p or {}) do
    if q.die and i == 1 then                   -- a throw: the die stands beside the first lines
      local n, y1 = math.ceil(66 / pitch), y
      b:die(X, y + 2, q.die)
      for k, t in ipairs(U.wrap(p, WW, size, 74, n)) do local yy = y; late[#late + 1] = function() gg:text(k <= n and X + 74 or X, yy + (pitch - kit.line_h(size)) // 2, t, { font = kit.font(size) }) end; y = y + pitch end
      y = math.max(y, y1 + 66)
    else para(X, WW, p) end
    y = y + 6
  end
  if lesson then
    local h = 26 + #U.wrap(lesson, WW - 17, size) * pitch
    b:rect(X, y, 5, h); b:write(26, X + 17, y + 20, 'How it is done')
    y = y + 26; para(X + 17, WW - 17, lesson)
  end
  local subs
  if q.o then
    for i, o in ipairs(q.o) do
      local yy = floor_y + 4 + (i - 1) * 46
      b:write(26, X + 4, yy + 31, tostring(i)); b:rect(U.l, yy, U.w, 1)
      late[#late + 1] = function() U.line(gg, X + 40, yy + 10, o[1], 'small') end
      U.hit(0, yy, W, 46, function() yard_go(o[2]) end)
    end
  else
    local l = {}
    for i, o in ipairs(keys) do l[i] = { o[1], type(o[2]) == 'function' and o[2] or function() yard_go(o[2]) end, i == #keys, 1, o[3] } end
    if bone then Lk.feet(b, l, gg) else subs = U.buttons(b, l, FOOT, 56) end
  end
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
  if subs then U.subs(gg, subs) end
end

------------------------------------------------------------------ behind the heading of a fight
local HELP = {
  'White underfoot is yours, black is theirs, gray is nobody\u{2019}s. The dice are the same.',
  'You each have two actions a turn. A walk is one, and so is a blow, a push or a word.',
  'Hold a finger on a skill, a foe or a square to read about it, or tap the question mark.',
  'Tap a foe to hear what it means to do. The dotted arrow points at its target.',
  'Their turn comes all at once, or one by one. The button for that is under it.',
  '\u{201C}Walk first\u{201D} on a button: one tap shows the way, a second one walks there and does it.',
  '\u{201C}Shoves\u{201D} or \u{201C}drags\u{201D} on a button: if it lands, they will be moved.',
  'Squares are counted along the lines, never across a corner.',
  'At 0 you go under. The others have 3 rounds to reach you.',
  'When More says Talk, you are near enough to talk to that foe. Most of them will answer.',
}
-- what each of them can do
function Te.who(gg, party, back, on)
  U.head(gg, 'Who does what', '', nil)
  local b = U.sheet(46)
  local X, WW = U.look and U.l or 16, U.look and U.w or 448
  foot(b, { { 'Back', back }, { 'Fight on', on, true, 1.2 } })
  local late, y, pitch, gap = {}, U.y + 8, 24, 12
  local text, lines = {}, 0
  for i, n in ipairs(party) do
    local k = F.KIND[n]
    local br = F.SKILL[k.breaker]
    text[i] = F.says(k) .. (k.way and k.always and ' ' .. k.way .. ': ' .. k.always or '') .. ' With a full Swell, ' .. br.name .. ': ' .. F.tell(k, br.gives) .. '.' .. (k.gives and ' ' .. k.gives or '')
    lines = lines + #U.wrap(text[i], WW, 'small')
  end
  if #party * 44 + lines * pitch > U.low - U.y - 20 then pitch, gap = 21, 6 end        -- four people, and one of them with a good deal to say
  if #party * 38 + lines * 21 > U.low - U.y - 12 then 
    local also = {}
    for i, n in ipairs(party) do
      local k, l = F.KIND[n], {}
      for j, s in ipairs(k.more or {}) do l[j] = F.SKILL[s].name end
      text[i] = F.says(k)
      also[i] = #l > 0 and F.says(k) .. ' Also: ' .. table.concat(l, ', ') .. '.' or F.says(k)
    end
    local m = 0
    for i = 1, #party do m = m + #U.wrap(also[i], WW, 'small') end
    if #party * 38 + m * 21 <= U.low - U.y - 12 then text = also end
  end
  for i, n in ipairs(party) do
    local k = F.KIND[n]
    b:write(26, X, y + 24, k.title .. ', ' .. k.trade)
    local t, y1 = text[i], y + 31
    late[#late + 1] = function() local q = y1; for _k, l in ipairs(U.wrap(t, WW, 'small')) do gg:text(X, q + 1, l, { font = kit.font('small') }); q = q + pitch end end
    y = y1 + #U.wrap(t, WW, 'small') * pitch + gap
  end
  b:draw(gg)
  for _i, f in ipairs(late) do f() end
end
function Te.help(gg, give_up, put_down, on, who, extra)
  U.head(gg, 'How it is done', '', nil)
  local X, WW = U.look and U.l or 16, U.look and U.w or 448
  local y, size, pitch, gap = U.y + 10, 'small', 26, 10
  for _k, z in ipairs({ { 'medium', 28, 6 }, { 'medium', 27, 3 }, { 'small', 26, 10 }, { 'small', 24, 8 }, { 'small', 23, 5 } }) do      -- the first that fits, at your size of letter if it can
    if z[1] == 'small' or U.size == 'medium' then
      local h = 0
      for _i, s in ipairs(HELP) do h = h + #U.wrap(s, WW, z[1]) * z[2] + z[3] end
      size, pitch, gap = z[1], z[2], z[3]
      if h <= (U.look and 584 or 590) then break end
    end
  end
  local b = U.sheet(640)
  foot(b, { { Te.sure and 'Sure?' or 'Give up', function()
    if not Te.sure then Te.sure = true return end
    Te.sure = false
    return give_up()
  end }, { U.look and 'Put down' or 'Put it down', put_down, false, 1.2 }, { 'Fight on', on, true, 1.2 } })
  U.buttons(b, { { 'Who does what', who }, extra }, U.look and 666 or 650, U.look and 46 or 50)
  b:draw(gg)
  for _i, s in ipairs(HELP) do
    for _k, l in ipairs(U.wrap(s, WW, size)) do gg:text(X, y + (pitch - kit.line_h(size)) // 2, l, { font = kit.font(size) }); y = y + pitch end
    y = y + gap
  end
end
return Te
