-- The scene player. Scenes are text files made by tools/scenes.py, one page after another, each with a
-- code such as 0A03 (scene 0A, page 03). A page that is too long for the paper runs on to another leaf.
local P, U, H, Lk = require('pics'), require('ui'), require('host'), require('look')
local R = require('raster')
local IDX                                      -- where every scene is: file, and the byte it begins at. Read from the package once
-- hook: what an app adds. get(k), set(k, v, more) for things that are not flags, go(to) for ways that are not pages,
-- odds(check) for what is added to a die, extra = { name = { pack, unpack } } for tables kept with the save
local B = { S = nil, start = '0A01', hook = {}, extra = {} }
local W = 480

------------------------------------------------------------------ the telling: everything that is saved
function B.fresh()
  return { at = B.start, leaf = 1, name = '', mark = '', eyes = 4, mouth = 1, prop = 0, ink = '', flags = {}, hist = {}, trail = {}, secs = 0, times = {}, roll = 0, plus = 0, need = 0 }
end
-- plain: no bone. clear: an empty white or black frame before a new page, against shadows of the last one
B.set = { lessons = true, codes = true, live = false, size = 'medium', quotes = 'auto', plain = false, clear = 'none', steps = false, slot = 1 }

local function words(t) local o = {}; for k, v in pairs(t) do o[#o + 1] = k .. ':' .. tostring(v) end table.sort(o); return table.concat(o, ',') end
local function clean(s) return (tostring(s or ''):gsub('[%c]', ' ')) end
function B.save_text()
  local s, o = B.S, { 'v=1' }
  for _i, k in ipairs({ 'at', 'leaf', 'name', 'mark', 'eyes', 'mouth', 'prop', 'ink', 'roll', 'plus', 'need' }) do o[#o + 1] = k .. '=' .. clean(s[k]) end
  o[#o + 1] = 'secs=' .. math.floor(s.secs)
  o[#o + 1] = 'flags=' .. words(s.flags)
  o[#o + 1] = 'hist=' .. table.concat(s.hist, ',')
  o[#o + 1] = 'trail=' .. table.concat(s.trail, ',')
  o[#o + 1] = 'times=' .. table.concat(s.times, ',')
  for k, x in pairs(B.extra) do if s[k] then o[#o + 1] = k .. '=' .. x.pack(s[k]) end end
  o[#o + 1] = 'end=1'
  return table.concat(o, '\n') .. '\n'
end
local function list(s) local o = {}; for w in (s or ''):gmatch('[^,]+') do o[#o + 1] = w end return o end
function B.load_text(t)
  local k = kit.kv(t)
  if k.v ~= '1' or k['end'] ~= '1' or not k.at then return nil end
  local s = B.fresh()
  for _i, n in ipairs({ 'at', 'name', 'mark', 'ink' }) do s[n] = k[n] or '' end
  for _i, n in ipairs({ 'leaf', 'eyes', 'mouth', 'prop', 'roll', 'plus', 'need', 'secs' }) do s[n] = tonumber(k[n]) or s[n] end
  for _i, w in ipairs(list(k.flags)) do local a, b = w:match('^(.-):(%-?%d+)$'); if a then s.flags[a] = tonumber(b) end end
  for n, x in pairs(B.extra) do if k[n] then s[n] = x.unpack(k[n]) end end
  s.hist, s.trail, s.times = list(k.hist), list(k.trail), list(k.times)
  return s
end
-- two copies in turn, so that a write that is cut short never costs more than the last page
local copy = 1
-- more than one telling can be kept: the first has the names it always had. settings.txt says which one is open
function B.file(name, slot) slot = slot or B.set.slot; return name .. (slot > 1 and '_' .. slot or '') .. '.txt' end
function B.save()
  if not B.S then return end
  local t = B.save_text()
  B.save_size = #t
  copy = 3 - copy
  B.stamp = (B.stamp or 0) + 1
  kit.write(B.file('save' .. copy), 'n=' .. B.stamp .. '\n' .. t)
end
function B.peek(slot)                          -- the newer of the two copies, without opening it
  local best, bn, at
  for i = 1, 2 do
    local t = kit.read(B.file('save' .. i, slot))
    local s = t and B.load_text(t)
    local n = s and tonumber(kit.kv(t).n) or 0
    if s and (not bn or n > bn) then best, bn, at = s, n, i end
  end
  return best, bn, at
end
function B.drop(slot) for i = 1, 2 do kit.write(B.file('save' .. i, slot), 'none') end end
function B.load()
  local best, bn, at = B.peek(B.set.slot)
  copy = at or copy
  B.S, B.stamp = best, bn or 0
  return best ~= nil
end
function B.save_set()
  local s = B.set
  kit.write('settings.txt', table.concat({ 'slot=' .. s.slot, 'lessons=' .. (s.lessons and 1 or 0), 'codes=' .. (s.codes and 1 or 0), 'live=' .. (s.live and 1 or 0), 'plain=' .. (s.plain and 1 or 0), 'steps=' .. (s.steps and 1 or 0), 'clear=' .. s.clear, 'size=' .. s.size, 'quotes=' .. s.quotes }, '\n') .. '\n')
end
function B.load_set()
  local k, s = kit.kv(kit.read('settings.txt')), B.set
  for _i, n in ipairs({ 'lessons', 'codes', 'live', 'plain', 'steps' }) do if k[n] then s[n] = k[n] == '1' end end
  s.slot = tonumber(k.slot) or 1
  if k.size == 'medium' or k.size == 'small' then s.size = k.size end
  if k.clear == 'white' or k.clear == 'black' then s.clear = k.clear end
  if k.quotes == 'curly' or k.quotes == 'plain' then s.quotes = k.quotes end
end

------------------------------------------------------------------ pages
local scene = {}                               -- the open scene: code, title, note, pages = code -> lines
local function open(code, num)
  if scene.code == code and (scene.pages[num] or not num) then return scene end
  if not IDX then local l = {}; P.each('ixs.txt', function(x) l[#l + 1] = x end); IDX = ';' .. table.concat(l) end
  local f, at = IDX:match(';' .. code .. '=(%d+),(%d+);')
  for part, a, has in IDX:gmatch(';' .. code .. '%+=(%d+),(%d+):([^;]*)') do if has:find(' ' .. (num or '-') .. ' ', 1, true) then f, at = part, a end end
  if not f then error('no scene ' .. tostring(code)) end
  local s, page = { pages = {} }, nil
  local function line(l)
    local k = l:sub(1, 1)
    if k == '@' then
      if s.code then return true end
      local c, t, n = l:match('^@(%w+)\t([^\t]*)\t([^\t]*)')
      if c == code then s.code, s.title, s.note = c, t, n end
    elseif s.code then
      if k == '#' then page = {}; s.pages[l:match('^#(%w+)')] = page end
      if k == '+' then page[#page] = page[#page] .. ' ' .. l:sub(2) else page[#page + 1] = l end
    end
  end
  local name = string.format('s%02d.txt', tonumber(f))
  if not pcall(P.each, name, line, tonumber(at)) or not s.code then      -- a reader that will not seek is read from the top
    s, page = { pages = {} }, nil
    P.each(name, line)
  end
  if not s.code then error('scene ' .. code .. ' not found') end
  scene = s
  return s
end

function B.value(k)
  if k == 'again' then return B.again() end
  local v = B.hook.get and B.hook.get(k)
  if v == nil then v = B.S.flags[k] or 0 end
  return v
end
local function test(cond)
  if not cond or cond == '' then return true end
  for one in cond:gmatch('[^&]+') do
    local no, k, o, v = one:match('^(!?)([%w_]+)([<>]?)(%d*)$')
    local have = B.value(k)
    local ok
    if o == '>' then ok = have > tonumber(v) elseif o == '<' then ok = have < tonumber(v) else ok = have ~= 0 end
    if no == '!' then ok = not ok end
    if not ok then return false end
  end
  return true
end
B.test = test
local function apply(sets)
  for k, v in (sets or ''):gmatch('([%w_]+):([%+%-]?%d+)') do
    local f = B.S.flags
    local more = v:match('^[%+%-]') and true or false
    if B.hook.set and B.hook.set(k, tonumber(v), more) then -- done
    elseif more then f[k] = (f[k] or 0) + tonumber(v) else f[k] = tonumber(v) end
  end
end
B.apply = apply
-- was this page open before, since the last walk or the last sleep? (they leave a mark in the trail)
function B.again()
  local t = B.S.trail
  for i = #t, 1, -1 do
    if t[i] == '--' then return 0 elseif t[i] == B.S.at then return 1 end
  end
  return 0
end
function B.mark_trail() local t = B.S.trail; t[#t + 1] = '--'; if #t > 30 then table.remove(t, 1) end end
function B.name() return B.S.name ~= '' and B.S.name or 'Wyn' end
function B.mark() return B.S.mark ~= '' and B.S.mark or 'smudge' end
local function fill(s)
  if s:find('[', 1, true) then              -- [take|takes]: the first when it is you who does it
    local mine = not B.hook.doer or B.hook.doer() == 'you'
    s = s:gsub('%[([^%[%]|]*)|([^%[%]|]*)%]', function(a, b) return mine and a or b end)
  end
  return (s:gsub('{(%a+)}', function(k)
    if k == 'name' then return B.name() elseif k == 'mark' then return B.mark() end
    if k == 'roll' or k == 'plus' or k == 'need' then return tostring(B.S[k]) end
    if k == 'total' then return tostring(B.S.roll + B.S.plus) end
    return B.hook.word and B.hook.word(k) or nil
  end))
end
B.fill = fill

-- page: code, plate, cap, kind, title, note, items, choices, turn, tag
local cache
function B.page(at)
  at = at or B.S.at
  if cache and cache.code == at then return cache end
  local s = open(at:sub(1, 2), at:sub(3))
  local lines = s.pages[at:sub(3)]
  if not lines then error('no page ' .. at) end
  local p = { code = at, title = s.title, note = s.note, items = {}, choices = {}, tag = {} }
  local told = {}
  for _i, l in ipairs(lines) do
    local k, t = l:sub(1, 1), l:sub(2)
    if k == '#' then
      local _c, plate, cap, kind = t:match('^(%w+)\t(%w*)\t(%w*)\t(%w*)')
      p.plate, p.cap, p.kind = B.hook.plate and B.hook.plate(plate) or plate, cap, kind      -- a place may have changed
      local face, who = t:match('^%w+\t%w*\t%w*\t%w*\t(%w+)\t(.*)$')
      if face then p.face, p.who, p.plate = B.hook.face and B.hook.face(face) or face, fill(who), '' end      -- and so may somebody's mask
    elseif k == 'p' then p.items[#p.items + 1] = { 'p', fill(t) }
    elseif k == '?' then local c, x = t:match('^([^\t]*)\t(.*)$'); if test(c) then p.items[#p.items + 1] = { 'p', fill(x) } end
    elseif k == '~' then local c, x = t:match('^([^\t]*)\t(.*)$'); if not told[x] and test(c) then told[x] = true; p.items[#p.items + 1] = { 'since', fill(x) } end      -- which earlier choice the next words come from
    elseif k == 'i' then local a, x = t:match('^([^\t]*)\t(.*)$'); p.items[#p.items + 1] = { 'i', fill(x), a }
    elseif k == 'l' then if B.set.lessons then p.items[#p.items + 1] = { 'l', fill(t) } end
    elseif k == 'n' then p.items[#p.items + 1] = { 'n', '' }
    elseif k == '=' then local a, x = t:match('^([^\t]*)\t(.*)$'); p.tag[a] = fill(x)
    elseif k == 'c' then
      local text, go, cond, sets, check, at = t:match('^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t?(.*)$')
      local key, label, rest = text:match('^%[([%w_]+)|?([^%]]*)%](.*)$')      -- only for somebody who can: see T.can
      local tag, whose
      if key and B.hook.can then tag, whose = B.hook.can(key, label) end
      if test(cond) and (not key or tag) then
        local c = { text = fill(rest or text), go = go, sets = sets, key = key, tag = tag, other = tag and whose ~= 'you' }
        if check ~= '' then
          local skill, need, plus, fail = check:match('^(%w+),(%d+),(%d+),(%w+)$')
          if skill then c.check = { skill = skill, need = tonumber(need), plus = tonumber(plus), fail = fail }
          else
            local a, k, n, f, help = check:match('^(%a+)%.(%a+),(%d+),a,(%w+),(.*)$')
            c.check = { attr = a, knack = k, need = tonumber(n), fail = f, help = help }
            c.label = c.text
            c.text = c.text .. ' ' .. B.hook.odds(c.check)
          end
        end
        if at ~= '' then local x, y = at:match('^(%d+),(%d+)$'); c.x, c.y = tonumber(x), tonumber(y) end
        p.choices[#p.choices + 1] = c
      end
    elseif k == '>' then local go, label = t:match('^([%w:]+)\t(.*)$'); p.turn = { go = go, label = label }
    elseif k == '!' then p.sets = p.sets and p.sets .. ',' .. t or t end
  end
  -- three of those at the most: what somebody else could do gives way to what you can
  local many = 0
  for _i, c in ipairs(p.choices) do many = many + (c.tag and 1 or 0) end
  for pass = 1, 2 do for i = #p.choices, 1, -1 do local c = p.choices[i]; if many > 3 and c.tag and (c.other or pass == 2) then table.remove(p.choices, i); many = many - 1 end end end
  p.title = p.tag.title or p.title
  local x = B.S and B.S.trip and B.S.trip.box
  if x and x[1] == at then p.items[#p.items + 1] = { 'i', x[3], x[2] } end
  if B.S and B.hook.felt then for _i, q in ipairs(B.hook.felt(at)) do p.items[#p.items + 1] = q end end      -- who thinks what of you since
  cache = p
  return p
end
-- one more box at the foot of the page that is open, for what happened as it was opened. It is kept with the telling
function B.box(title, text)
  if B.S.trip then B.S.trip.box = title and { B.S.at, title, text } or nil end
  if title and cache and cache.code == B.S.at then cache.items[#cache.items + 1] = { 'i', text, title }; B.laid = nil end
end
function B.forget() cache = nil; B.laid = nil end
-- what may be wanted after this page: the pictures of the pages it leads to, and the scene behind a way out. For P.ahead
function B.ahead()
  local p, l, code = B.page(), {}, B.S.at:sub(1, 2)
  local ways = { p.turn and p.turn.go }
  for _i, c in ipairs(p.choices) do ways[#ways + 1] = c.go; if c.check then ways[#ways + 1] = c.check.fail end end
  for _i, to in ipairs(ways) do
    if to:match('^%d%d$') then to = code .. to end
    local s, n = to:match('^(%w%w)(%d%d)$')
    local fight = to:match('^fight:(%w+)$')
    if fight and B.hook.fight then for _k, x in ipairs(B.hook.fight(fight) or {}) do l[#l + 1] = x end
    elseif s == code and scene.code == code and scene.pages[n] then
      local plate = scene.pages[n][1]:match('^#%w+\t(%w*)')
      plate = plate and plate ~= '' and (B.hook.plate and B.hook.plate(plate) or plate)
      if plate and plate ~= p.plate then l[#l + 1] = plate end
    elseif s and IDX then
      local f = IDX:match(';' .. s .. '=(%d+),')
      if f then l[#l + 1] = string.format('s%02d.txt', tonumber(f)) end
    end
  end
  return l
end

------------------------------------------------------------------ moving on
local since = 0
function B.clock() since = H.now() end
local function log_time()
  local s = B.S
  local t = math.floor(math.max(0, math.min(900, (H.now() - since) / 1000)))
  since = H.now()
  s.secs = s.secs + t
  if B.hook.time then B.hook.time(s.at, t) end
  s.times[#s.times + 1] = s.at .. ':' .. t
  if #s.times > 40 then table.remove(s.times, 1) end
end
function B.go(to, why)
  local s = B.S
  if B.hook.go and B.hook.go(to, why) then return end
  if to:match('^%d%d$') then to = s.at:sub(1, 2) .. to end
  log_time()
  if why then s.hist[#s.hist + 1] = s.at .. '.' .. why; if #s.hist > 30 then table.remove(s.hist, 1) end end
  s.trail[#s.trail + 1] = s.at
  if #s.trail > 30 then table.remove(s.trail, 1) end
  s.at, s.leaf = to, 1
  B.forget()
  local p = B.page()
  if p.sets then apply(p.sets) end
  if B.hook.feel and B.hook.feel(to) then for _i, q in ipairs(B.hook.felt(to)) do p.items[#p.items + 1] = q end B.laid = nil end
end
function B.choose(c, n)
  if c.key and B.hook.does then B.hook.does(c.key) end
  apply(c.sets)
  B.go(c.go, n)
end
-- three small generators added together (Wichmann and Hill): nothing here passes 31 bits
local r1, r2, r3
function B.chance()
  local t = math.floor(H.now())
  if not r1 then r1, r2, r3 = t % 30000 + 1, t // 7 % 30000 + 1, t // 1000 % 30000 + 1 end
  r1 = (r1 * 171 + t % 1009) % 30269; r2 = r2 * 172 % 30307; r3 = r3 * 170 % 30323
  return (r1 / 30269 + r2 / 30307 + r3 / 30323) % 1
end
function B.d20()
  if B.force then return B.force end
  return math.floor(B.chance() * 20) + 1
end

------------------------------------------------------------------ laying a page out on leaves
-- in a box, under its words: a line for each of you, with what they had and what is left. On bone the strokes that are gone have a line through them
-- a small line: which earlier choice this comes from, or who thinks what of you now
local function small_mark(b, gg, late, q)
  if q[4] == 'since' then b:rect(q[2] + 1, q[3] + 12, 13, 3); b:rect(q[2] + 1, q[3] + 5, 3, 10) end      -- it hangs from something further up
  late[#late + 1] = function()
    if q[4] == 'felt' then gg:circle(q[2] + 8, q[3] + 13, 6, q[6] and { fill = true } or { line_width = 2 }) end
    for i, s in ipairs(q[5]) do U.line(gg, q[2] + 22, q[3] + (i - 1) * U.pitch('small'), s, 'small') end
  end
end
local TOLL = 34
local function tolled(b, gg, late, q, wide)
  if not q[8] then return end
  local x, y = 0, q[3] + 40 + #q[6] * q[7] + 6
  for _i, r in ipairs(q[8]) do x = math.max(x, R.width(26, r[1]) or 80) end
  x = q[2] + 14 + x + 16
  for i, r in ipairs(q[8]) do
    local yy, was, now, most = y + (i - 1) * TOLL, r[2], r[3], r[4]
    b:write(26, q[2] + 14, yy + 24, r[1])
    if U.look then
      local each = (most + 29) // 30
      Lk.tally(b, x, yy + 4, now, most)
      for g = (now + each - 1) // each // 5, ((was + each - 1) // each - 1) // 5 do      -- in one piece for each five
        local from, to = math.max(0, (now + each - 1) // each - g * 5), math.min(5, (was + each - 1) // each - g * 5)
        if to > from then b:rect(x + g * 28 + from * 6 - 2, yy + 13, (to - from) * 6 + 1, 4) end
      end
    else
      local w = q[2] + wide - 100 - x
      local a, z = math.max(1, w * now // most), w * was // most
      late[#late + 1] = function()
        gg:rect(x, yy + 8, w, 14, { line_width = 1 })
        gg:rect(x, yy + 8, a, 14, { fill = true })
        for u = x + a + 3, x + z - 1, 5 do gg:line(u, yy + 8, u, yy + 21, { line_width = 1 }) end
      end
    end
    late[#late + 1] = function() U.right(gg, q[2] + wide - 12, yy + 4, was .. ' to ' .. now, 'small') end
  end
end
-- on bone each answer is a piece of its own, but for the list of a place. The last one keeps room for the code of the page
local function choice_rows(p, hub, pitch)
  local rows, h = {}, 0
  local hung = U.look and not hub
  local code = U.look and B.set.codes and kit.width(kit.font('small'), p.code .. 'b') + 6 or 0
  for i, c in ipairs(p.choices) do
    local w = U.look and 386 - (i == #p.choices and code or 0) or U.w - 36
    local lead = c.tag and (R.width(26, c.tag) or 90) + 12      -- what it is that you can do, in the lettering, and the words after it
    local l = lead and U.wrap(c.text, w, nil, lead, 1) or U.wrap(c.text, w)
    local rh = hung and math.max(46, #l * pitch + 12) or hub and U.look and math.max(45, #l * pitch + 8) or math.max(48, #l * pitch + 10)
    rows[i] = { lines = l, h = rh, c = c, pitch = pitch, lead = lead }
    h = h + rh + (hung and 10 or 0)
  end
  return rows, h
end
-- over: the thing that is to begin a new leaf. apart: no paragraph is kept whole. keep: the picture or the mask is on every leaf (he asked, 28 December 2026)
-- none: no picture at all, so that the words and what they ask for are on one leaf (he allowed it, 29 December 2026)
local function lay(p, bone, pitch, GAP, over, apart, keep, none)
  local LEFT, WIDE, under = U.l, U.w, bone and 26 or 14
  local plate = none and '' or p.plate
  local top = plate ~= '' and U.TOP + 300 + under - (bone and 0 or 2) or U.TOP + under
  local hub = p.kind == 'hub'
  -- a face is 180 by 210 at the left; the name and the first lines stand beside it
  local FACE_B, side = p.face and U.TOP + 10 + 214 or 0, 190
  if p.face then top = U.TOP + 46 end
  if p.face and bone then FACE_B, side, top = 264, 180, 154 end        -- on bone the words begin lower, on a piece that stands out to the right
  local rows, ch = choice_rows(p, hub, pitch)
  local floor_turn, floor_choice = bone and (plate == '' and 724 or U.low) or U.FOOT - 8, (hub and U.low - (bone and 0 or 6) or bone and 802 or 766) - ch
  local leaves, leaf, y = {}, nil, top
  local bare, now, mid = none and p.plate ~= '', 1, false       -- bare: there is no picture on this leaf
  local function new()
    if leaf then
      leaf.bottom = y
      if p.face and not keep then top = U.TOP + under; FACE_B = 0 end
      if not hub and plate ~= '' and not keep then top, floor_turn, bare = U.TOP + under, bone and 724 or floor_turn, true end
    end
    leaf = { top = top, bare = bare, face = p.face and FACE_B > 0 or nil, from = now, mid = mid }; leaves[#leaves + 1] = leaf; y = top
  end
  local function under_it() new(); if y < FACE_B then y = FACE_B end end      -- what cannot stand beside a mask begins below it
  new()
  for n, it in ipairs(p.items) do
    local kind = it[1]
    now, mid = n, false
    if n == over then new() end
    if y > top then y = y + GAP end
    if kind ~= 'p' and y < FACE_B then y = FACE_B end
    if bone and FACE_B > 0 and y < 274 and y + pitch // 2 >= 262 then y = 274 end        -- too low to stand beside
    if kind == 'p' then
      local text = it[2]
      -- the page says that it wants a cut initial, and the words that are really there say which one
      local cap = n == 1 and p.cap ~= '' and text:match('^%u') or nil
      if cap then text = text:sub(2) end
      -- a cut initial is 66 px and stands beside as many lines as it covers
      local beside = cap and math.ceil(72 / pitch) or 0
      local by = y < FACE_B and math.ceil((FACE_B - y) / pitch) or 0
      local lines = cap and U.wrap(text, WIDE, nil, 76, beside) or by > 0 and U.wrap(text, WIDE, nil, bone and 178 or side, by) or U.wrap(text, WIDE)
      -- a paragraph is not broken over two leaves when it can begin the next one whole
      local left = (floor_turn - y) // pitch
      if not apart and #lines > left and #lines < 16 and by == 0 and y > top and ((y - top) * 3 >= (floor_turn - top) * 2 or left < 3 or #lines - left < 2) then
        new()
        if y < FACE_B then by = math.ceil((FACE_B - y) / pitch); lines = U.wrap(text, WIDE, nil, bone and 178 or side, by) end
      end
      if cap then leaf[#leaf + 1] = { 'cap', LEFT, y + 4, cap } end
      local y0 = y
      local i = 1
      while lines[i] do
        mid = i > 1 or mid
        if y + pitch > floor_turn then
          local rest = i > 1 and table.concat(lines, ' ', i)
          new()
          if rest and y < FACE_B then          -- there is a mask on this leaf as well: what is left stands beside it, and not under it
            by, beside, i = math.ceil((FACE_B - y) / pitch), 0, 1
            lines = U.wrap(rest, WIDE, nil, bone and 178 or side, by)
          end
        end
        if bone and by > 0 and i == by + 1 and y < 274 then y = 274 end
        leaf[#leaf + 1] = { 'line', (cap and i <= beside) and LEFT + 76 or i <= by and LEFT + side or LEFT, y, lines[i] }
        y, i = y + pitch, i + 1
      end
      if cap and y < y0 + 74 then y = y0 + 74 end
    elseif kind == 'n' then
      if y + 62 + U.pitch('small') > floor_turn then under_it() end
      leaf[#leaf + 1] = { 'field', LEFT, y, 58 }; y = y + 60 + U.pitch('small')
    elseif kind == 'i' then
      local l = U.wrap(it[2], WIDE - 28)
      local toll = B.hook.toll and B.hook.toll(it[3])      -- who has lost what, a line for each
      local h = 40 + #l * pitch + 10 + (toll and #toll * TOLL + 4 or 0)
      if y + h > floor_turn then under_it() end
      leaf[#leaf + 1] = { 'item', LEFT, y, h, it[3], l, pitch, toll }; y = y + h
    elseif kind == 'since' or kind == 'felt' then
      local l = U.wrap(it[2], WIDE - 22, 'small')
      local h = #l * U.pitch('small')
      if y + h > floor_turn or kind == 'since' and y + h + 2 * pitch > floor_turn then under_it() end
      if kind == 'felt' and p.items[n - 1] and p.items[n - 1][1] == 'felt' then y = y - GAP end
      leaf[#leaf + 1] = { 'small', LEFT, y, kind, l, it[3] }; y = y + h - (kind == 'since' and GAP - 3 or 0)
    elseif kind == 'l' then
      local h = U.note_h(it[2], WIDE)
      if y + h > floor_turn then under_it() end
      leaf[#leaf + 1] = { 'note', LEFT, y, it[2] }; y = y + h + 4
    end
  end
  if leaf.face and y < FACE_B then y = FACE_B end
  if #rows > 0 then
    local least = bone and not hub and (plate ~= '' and U.TOP + 300 + 80 or p.face and 326) or 0
    if y + 6 > floor_choice or #leaves > 1 and leaf.face and least + ch > 800 then
      under_it()
      if keep and not hub and (y + 6 > floor_choice or least + ch > 800) then        -- more answers than there is room for beside any picture
        top, FACE_B = U.TOP + under, 0
        leaf.top, leaf.bare, leaf.face, leaf.many, y = top, true, nil, true, top
      end
    end
    local cy = math.min(y + 8, floor_choice)
    if bone and not hub then                   -- where the words end, and the first answer hangs
      leaf.foot = math.max(math.min(y + 8, 800 - ch), plate ~= '' and not leaf.bare and U.TOP + 300 + 80 or leaf.face and 326 or math.max(U.TOP + 90, math.min(326, 794 - ch)))
      cy = leaf.foot + 6
    end
    leaf.rows, leaf.rows_y, y = rows, cy, cy + ch
  end
  leaf.bottom = y
  return leaves
end
-- the picture stays for as long as the page does, on every leaf of it, and so does a mask. A page that is over by a line or two is set
-- a little closer, so that it stays on one leaf. One that would need a third is set closer as well, and its paragraphs may be broken
function B.layout(p)
  local bone = U.look and true or false
  local key = p.code .. (bone and 'b' or '') .. (B.set.codes and 'c' or '') .. U.size .. (B.set.lessons and 1 or 0) .. (U.straight and 1 or 0) .. B.name()
  if B.laid and B.laid.key == key then return B.laid end
  local medium = U.size == 'medium'
  local leaves, by, apart, keep = nil, 0, nil, true
  local function set(i, a, k, over) return lay(p, bone, U.pitch() - i, 12 - 2 * i, over, a, k) end
  for i = 0, medium and 3 or 0 do
    local l = set(i, nil, true)
    if i == 0 or #l == 1 then leaves, by = l, i; if #l == 1 then break end end
  end
  for _i, i in ipairs(medium and { 0, 2, 3 } or { 0, 2 }) do
    if #leaves < 3 then break end
    local l = set(i, true, true)
    if #l < #leaves then leaves, by, apart = l, i, true end
  end
  if #leaves > 2 then                          -- it does not fit with the picture: then the picture is on the first leaf only
    local l = set(0, nil, nil)
    if #l > 2 then l = set(0, true, nil); apart = true else apart = nil end
    leaves, by, keep = l, 0, nil
  end
  -- what is asked for stands with the words about it. A player wrote her name on one leaf, read on the next what she is called if she writes
  -- none, and thought that it had not been taken. So the picture goes when that brings the two together, and not otherwise
  local writes, alone, none = false, false, nil
  for _i, it in ipairs(p.items) do writes = writes or it[1] == 'n' end
  if leaves[#leaves].rows and p.kind ~= 'hub' then alone = true; for _i, q in ipairs(leaves[#leaves]) do if q[1] == 'line' or q[1] == 'item' then alone = false end end end
  if #leaves > 1 and (writes or alone) and p.plate ~= '' and not p.face then
    for i = 0, medium and 3 or 0 do
      local l = lay(p, bone, U.pitch() - i, 12 - 2 * i, nil, nil, nil, true)
      if #l == 1 then leaves, by, none = l, i, true; break end
    end
  end
  -- when next to nothing would be left for the last leaf, the last paragraph goes with it
  local pitch, last = U.pitch() - by, leaves[#leaves]
  local said = false
  for _i, q in ipairs(last) do said = said or q[1] == 'line' end
  local bald = last.rows and #last == 0                 -- nothing but answers, and an empty piece of bone over them
  if #leaves > 1 and (bald or not last.rows and (not said or last.bottom - last.top < 5 * pitch)) then
    local k = bald and #p.items + 1 or last.from
    if bald or not last.mid then repeat k = k - 1 until k < 2 or p.items[k][1] == 'p' end
    if k > 1 then local l = set(by, apart, keep, k); if #l == #leaves then leaves = l end end
  end
  last = leaves[#leaves]
  if #leaves > 1 and last.rows and #last == 0 and (bone or last.bottom < 710) then
    last[1] = { 'ask', U.l, last.face and (bone and 272 or U.TOP + 224) or last.top }      -- under a mask, when there is one
    if not bone or p.kind == 'hub' then last.rows_y, last.bottom = last.rows_y + 52, last.bottom + 52 end
  end      -- so many answers that there is no room for a word above them
  B.laid = { key = key, leaves = leaves, none = none, lost = not keep and (p.plate ~= '' or p.face) and true or nil }
  return B.laid
end

------------------------------------------------------------------ drawing a page
-- the line for the name. What is under it is true before a name has been written and after
local function field(b, gg, late, q, WIDE, o)
  local wide = (R.width(38, B.name()) or 0) > WIDE - 8        -- fourteen letters can be very broad
  b:write(wide and 26 or 38, q[2] + 4, q[3] + (wide and 40 or 42), B.name()); b:rect(q[2], q[3] + 55, WIDE, 3)
  late[#late + 1] = function() U.line(gg, q[2] + 4, q[3] + 60, B.S.name ~= '' and 'Tap the name to change it' or 'Tap the name to write your own', 'small') end
  U.hit(q[2], q[3] - 6, WIDE, 72 + U.pitch('small'), o.field)
end
local function numbers(p, rows, late, gg, o)  -- the same number on the picture
  for i, r in ipairs(rows) do
    if r.c.x then
      local x, yy = r.c.x, U.TOP + r.c.y
      late[#late + 1] = function()
        gg:circle(x, yy, 14, { fill = true, color = 0 }); gg:circle(x, yy, 13, { line_width = 3 })
        U.mid(gg, x - 12, yy - 13, 24, tostring(i), 'small')
      end
      U.hit(x - 26, yy - 26, 52, 52, function() return o.pick(r.c, i) end)
    end
  end
end
-- the page on bone: one piece for the words, the answers hanging from it, or a button
local function draw_bone(gg, o, p, l, leaf, n)
  local plate = p.plate ~= '' and not leaf.bare
  local LEFT, WIDE, top, hub = U.l, U.w, plate and U.TOP + 300 or U.TOP, p.kind == 'hub'
  local face, rows, more = leaf.face, leaf.rows, n < #l.leaves
  Lk.head(gg, p.title, p.note, o.menu)
  local b, late, ys = U.band('page', top, 800 - top), {}, nil
  local label = not rows and ((more or not p.turn) and 'Turn the page' or B.hook.label and B.hook.label(p) or p.turn.label)
  local base
  -- a place has one leaf. Should it ever have two, there is a way to the second: without one, somebody stood in the town at night and could do nothing (0.10.1)
  local feet = hub and (more and { { 'Turn the page', function() return B.turn(1, o) end } } or o.feet(p))
  if hub then
    base = Lk.sheet(top, #feet)
  elseif rows then
    local hs = {}
    for i, r in ipairs(rows) do hs[i] = r.h end
    base, ys = Lk.story(top, face, leaf.foot, hs)
  elseif top == U.TOP then                   -- as long as the words are, and the water under it
    base = Lk.story(top, face, math.max(326, math.min(728, leaf.bottom + 8)), {}, true)
    Lk.go(b, label, function() return B.turn(1, o) end)
  else
    base = Lk.sheet(top, 1)
    Lk.foot(b, { { label, function() return B.turn(1, o) end } })
  end
  b:under(base)
  if face then Lk.face(b, p.face:sub(2)); b:write(26, LEFT + 180, 147, p.who) end
  for _i, q in ipairs(leaf) do
    local k = q[1]
    if k == 'item' then Lk.mark(b, q[2] - 6, q[3] - 4, WIDE + 12, q[4] + 6); b:write(26, q[2] + 14, q[3] + 30, q[5]); tolled(b, gg, late, q, WIDE)
    elseif k == 'note' then late[#late + 1] = (U.note(b, gg, q[2], q[3], WIDE, q[4]))
    elseif k == 'small' then small_mark(b, gg, late, q)
    elseif k == 'ask' then b:write(38, q[2], q[3] + 38, 'What do you do?')
    elseif k == 'field' then
      field(b, gg, late, q, WIDE, o)
    end
  end
  local y = leaf.rows_y
  for i, r in ipairs(rows or {}) do
    r.y = ys and ys[i] or y
    b:write(26, 32, r.y + r.h // 2 + 9, tostring(i))
    if r.lead then b:write(26, 62, r.y + (r.h - #r.lines * r.pitch) // 2 + r.pitch // 2 + 9, r.c.tag) end
    if hub and i < #rows then b:rect(LEFT, y + r.h - 1, WIDE, 1) end
    if hub then U.hit(0, y, W, r.h, function() return o.pick(r.c, i) end) else U.hit(0, r.y - 4, W, r.h + 10, function() return o.pick(r.c, i) end) end
    y = y + r.h
    if i == #rows then Lk.spare = { x = 450, y = r.y + r.h // 2, w = 90 } end
  end
  if hub then
    local spare = Lk.spare
    Lk.foot(b, feet)
    Lk.spare = spare or Lk.spare
  end
  b:draw(gg)
  if plate and not P.pic(gg, 'plate', p.plate, 0, U.TOP) then gg:rect(20, U.TOP + 20, W - 40, 260, { line_width = 1 }) end
  if rows and plate then numbers(p, rows, late, gg, o) end
  for _i, q in ipairs(leaf) do
    local k = q[1]
    if k == 'line' then U.line(gg, q[2], q[3], q[4])
    elseif k == 'cap' then if not P.pic(gg, 'cap', 'init' .. q[4], q[2], q[3]) then gg:text(q[2] + 18, q[3] + 16, q[4], { font = kit.font('large') }) end
    elseif k == 'item' then for i, t in ipairs(q[6]) do U.line(gg, q[2] + 14, q[3] + 36 + (i - 1) * q[7], t) end end
  end
  for _i, f in ipairs(late) do f() end
  for _i, r in ipairs(rows or {}) do
    local yy = r.y + (r.h - #r.lines * r.pitch) // 2
    for i, t in ipairs(r.lines) do U.line(gg, 62 + (i == 1 and r.lead or 0), yy + (i - 1) * r.pitch, t) end
  end
  B.foot(gg, #l.leaves > 1 and n or nil)
end
-- o: menu(), turn(), pick(choice, n), field()
function B.draw(gg, o)
  local p = B.page()
  local l = B.layout(p)
  local n = math.max(1, math.min(B.S.leaf, #l.leaves))
  B.S.leaf = n
  local leaf = l.leaves[n]
  if U.look then return draw_bone(gg, o, p, l, leaf, n) end
  local LEFT, WIDE = U.l, U.w
  U.head(gg, p.title, p.note, o.menu)
  if p.plate ~= '' and not leaf.bare then
    if not P.pic(gg, 'plate', p.plate, 0, U.TOP) then gg:rect(20, U.TOP + 20, W - 40, 260, { line_width = 1 }) end
  end
  local y0 = p.plate ~= '' and not leaf.bare and U.TOP + 300 or U.TOP
  if leaf.face then
    P.pic(gg, 'face', p.face, 14, U.TOP + 10)
    local w = U.band('who', U.TOP + 8, 34, 204, 272)
    w:write(26, 210, U.TOP + 34, p.who); w:draw(gg)
  end
  local fy = leaf.face and U.TOP + 222 or y0
  local b = U.band('page', fy, 800 - fy)
  local late, subs = {}, nil
  for _i, q in ipairs(leaf) do
    local k = q[1]
    if k == 'item' then
      b:rect(q[2], q[3], WIDE, 3); b:rect(q[2], q[3] + q[4] - 3, WIDE, 3)
      b:rect(q[2], q[3], 1, q[4]); b:rect(q[2] + WIDE - 1, q[3], 1, q[4])
      b:write(26, q[2] + 14, q[3] + 30, q[5]); tolled(b, gg, late, q, WIDE)
    elseif k == 'note' then late[#late + 1] = (U.note(b, gg, q[2], q[3], WIDE, q[4]))
    elseif k == 'small' then small_mark(b, gg, late, q)
    elseif k == 'ask' then b:write(38, q[2], q[3] + 38, 'What do you do?')
    elseif k == 'field' then
      field(b, gg, late, q, WIDE, o)
    end
  end
  if leaf.rows then
    local y = leaf.rows_y
    for i, r in ipairs(leaf.rows) do
      r.y = y
      b:write(26, LEFT + 2, y + r.h // 2 + 9, tostring(i))
      if r.lead then b:write(26, LEFT + 36, y + (r.h - #r.lines * r.pitch) // 2 + r.pitch // 2 + 9, r.c.tag) end
      if i < #leaf.rows then b:rect(LEFT, y + r.h - 1, WIDE, 1) end
      U.hit(0, y, W, r.h, function() return o.pick(r.c, i) end)
      y = y + r.h
    end
    if p.plate ~= '' and not leaf.bare then numbers(p, leaf.rows, late, gg, o) end
  end
  if p.kind == 'hub' and o.feet and n >= #l.leaves then subs = U.buttons(b, o.feet(p), U.FOOT)
  elseif not leaf.rows then
    local label = (n < #l.leaves or not p.turn) and 'Turn the page' or B.hook.label and B.hook.label(p) or p.turn.label
    subs = U.buttons(b, { { label, function() return B.turn(1, o) end } }, U.FOOT)
  end
  b:draw(gg)
  for _i, q in ipairs(leaf) do
    local k = q[1]
    if k == 'line' then U.line(gg, q[2], q[3], q[4])
    elseif k == 'cap' then if not P.pic(gg, 'cap', 'init' .. q[4], q[2], q[3]) then gg:text(q[2] + 18, q[3] + 16, q[4], { font = kit.font('large') }) end
    elseif k == 'item' then for i, t in ipairs(q[6]) do U.line(gg, q[2] + 14, q[3] + 36 + (i - 1) * q[7], t) end end
  end
  for _i, f in ipairs(late) do f() end
  if leaf.rows then
    for _i, r in ipairs(leaf.rows) do
      local y = r.y + (r.h - #r.lines * r.pitch) // 2
      for i, t in ipairs(r.lines) do U.line(gg, LEFT + 36 + (i == 1 and r.lead or 0), y + (i - 1) * r.pitch, t) end
    end
  end
  B.foot(gg, #l.leaves > 1 and n or nil)
end
function B.foot(gg, leaf)
  if not B.set.codes or not B.S then return end
  if U.look then Lk.code(gg, B.S.at .. (leaf and leaf > 1 and ({ 'b', 'c', 'd' })[leaf - 1] or '')) else U.right(gg, 464, 772, B.S.at .. (leaf and ' ' .. leaf or ''), 'small') end
end
-- d: 1 onward, -1 back a leaf. False when there is nowhere to go
function B.turn(d, o)
  local p = B.page()
  local l, s = B.layout(p), B.S
  if d > 0 then
    if s.leaf < #l.leaves then s.leaf = s.leaf + 1; return true end
    if #p.choices > 0 or not p.turn then return false end
    B.go(p.turn.go)
    return true
  end
  if s.leaf > 1 then s.leaf = s.leaf - 1; return true end
  return false
end
return B
