-- The scene player. Scenes are text files made by tools/scenes.py, one page after another, each with a
-- code such as 0A03 (scene 0A, page 03). A page that is too long for the paper runs on to another leaf.
local P, U, H = require('pics'), require('ui'), require('host')
local IDX = require('sceneidx')
-- hook: what an app adds. get(k), set(k, v, more) for things that are not flags, go(to) for ways that are not pages,
-- odds(check) for what is added to a die, extra = { name = { pack, unpack } } for tables kept with the save
local B = { S = nil, start = '0A01', hook = {}, extra = {} }
local W, LEFT, WIDE = 480, 20, 440

------------------------------------------------------------------ the telling: everything that is saved
function B.fresh()
  return { at = B.start, leaf = 1, name = '', mark = '', eyes = 4, ink = '', flags = {}, hist = {}, trail = {}, secs = 0, times = {}, roll = 0, plus = 0, need = 0 }
end
B.set = { lessons = true, codes = true, live = false, size = 'medium', quotes = 'auto' }

local function words(t) local o = {}; for k, v in pairs(t) do o[#o + 1] = k .. ':' .. tostring(v) end table.sort(o); return table.concat(o, ',') end
local function clean(s) return (tostring(s or ''):gsub('[%c]', ' ')) end
function B.save_text()
  local s, o = B.S, { 'v=1' }
  for _i, k in ipairs({ 'at', 'leaf', 'name', 'mark', 'eyes', 'ink', 'roll', 'plus', 'need' }) do o[#o + 1] = k .. '=' .. clean(s[k]) end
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
  for _i, n in ipairs({ 'leaf', 'eyes', 'roll', 'plus', 'need', 'secs' }) do s[n] = tonumber(k[n]) or s[n] end
  for _i, w in ipairs(list(k.flags)) do local a, b = w:match('^(.-):(%-?%d+)$'); if a then s.flags[a] = tonumber(b) end end
  for n, x in pairs(B.extra) do if k[n] then s[n] = x.unpack(k[n]) end end
  s.hist, s.trail, s.times = list(k.hist), list(k.trail), list(k.times)
  return s
end
-- two copies in turn, so that a write that is cut short never costs more than the last page
local copy = 1
function B.save()
  if not B.S then return end
  local t = B.save_text()
  B.save_size = #t
  copy = 3 - copy
  B.stamp = (B.stamp or 0) + 1
  kit.write('save' .. copy .. '.txt', 'n=' .. B.stamp .. '\n' .. t)
end
function B.load()
  local best, bn
  for i = 1, 2 do
    local t = kit.read('save' .. i .. '.txt')
    local s = t and B.load_text(t)
    local n = s and tonumber(kit.kv(t).n) or 0
    if s and (not bn or n > bn) then best, bn, copy = s, n, i end
  end
  B.S, B.stamp = best, bn or 0
  return best ~= nil
end
function B.save_set()
  local s = B.set
  kit.write('settings.txt', table.concat({ 'lessons=' .. (s.lessons and 1 or 0), 'codes=' .. (s.codes and 1 or 0), 'live=' .. (s.live and 1 or 0), 'size=' .. s.size, 'quotes=' .. s.quotes }, '\n') .. '\n')
end
function B.load_set()
  local k, s = kit.kv(kit.read('settings.txt')), B.set
  for _i, n in ipairs({ 'lessons', 'codes', 'live' }) do if k[n] then s[n] = k[n] == '1' end end
  if k.size == 'medium' or k.size == 'small' then s.size = k.size end
  if k.quotes == 'curly' or k.quotes == 'plain' then s.quotes = k.quotes end
end

------------------------------------------------------------------ pages
local scene = {}                               -- the open scene: code, title, note, pages = code -> lines
local function open(code)
  if scene.code == code then return scene end
  local f = IDX:match(';' .. code .. '=(%d+);')
  if not f then error('no scene ' .. tostring(code)) end
  local s, page = { pages = {} }, nil
  P.each(string.format('s%02d.txt', tonumber(f)), function(l)
    local k = l:sub(1, 1)
    if k == '@' then
      if s.code then return true end
      local c, t, n = l:match('^@(%w+)\t([^\t]*)\t([^\t]*)')
      if c == code then s.code, s.title, s.note = c, t, n end
    elseif s.code then
      if k == '#' then page = {}; s.pages[l:match('^#(%w+)')] = page end
      if k == '+' then page[#page] = page[#page] .. ' ' .. l:sub(2) else page[#page + 1] = l end
    end
  end)
  if not s.code then error('scene ' .. code .. ' not found') end
  scene = s
  return s
end

function B.value(k)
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
function B.name() return B.S.name ~= '' and B.S.name or 'Wyn' end
function B.mark() return B.S.mark ~= '' and B.S.mark or 'smudge' end
local function fill(s)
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
  local s = open(at:sub(1, 2))
  local lines = s.pages[at:sub(3)]
  if not lines then error('no page ' .. at) end
  local p = { code = at, title = s.title, note = s.note, items = {}, choices = {}, tag = {} }
  for _i, l in ipairs(lines) do
    local k, t = l:sub(1, 1), l:sub(2)
    if k == '#' then
      local _c, plate, cap, kind = t:match('^(%w+)\t(%w*)\t(%w*)\t(%w*)')
      p.plate, p.cap, p.kind = B.hook.plate and B.hook.plate(plate) or plate, cap, kind      -- a place may have changed
      p.where = plate
      local face, who = t:match('^%w+\t%w*\t%w*\t%w*\t(%w+)\t(.*)$')
      if face then p.face, p.who, p.plate, p.where = face, fill(who), '', '' end
    elseif k == 'p' then p.items[#p.items + 1] = { 'p', fill(t) }
    elseif k == '?' then local c, x = t:match('^([^\t]*)\t(.*)$'); if test(c) then p.items[#p.items + 1] = { 'p', fill(x) } end
    elseif k == 'i' then local a, x = t:match('^([^\t]*)\t(.*)$'); p.items[#p.items + 1] = { 'i', fill(x), a }
    elseif k == 'l' then if B.set.lessons then p.items[#p.items + 1] = { 'l', fill(t) } end
    elseif k == 'n' then p.items[#p.items + 1] = { 'n', '' }
    elseif k == '=' then local a, x = t:match('^([^\t]*)\t(.*)$'); p.tag[a] = fill(x)
    elseif k == 'c' then
      local text, go, cond, sets, check, at = t:match('^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t?(.*)$')
      if test(cond) then
        local c = { text = fill(text), go = go, sets = sets }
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
  cache = p
  return p
end
function B.forget() cache = nil; B.laid = nil end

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
  local ok, was = pcall(B.page)                -- what was on the paper until now
  B.shown = ok and was.where or nil
  s.trail[#s.trail + 1] = s.at
  if #s.trail > 30 then table.remove(s.trail, 1) end
  s.at, s.leaf = to, 1
  B.forget()
  local p = B.page()
  if p.sets then apply(p.sets) end
end
function B.choose(c, n)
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
local GAP = 12
local function choice_rows(p)
  local rows, h = {}, 0
  local pitch = U.pitch()
  for i, c in ipairs(p.choices) do
    local l = U.wrap(c.text, WIDE - 36)
    local rh = math.max(48, #l * pitch + 10)
    rows[i] = { lines = l, h = rh, c = c }
    h = h + rh
  end
  return rows, h
end
-- a picture that was on the page before gives way, when there is not room for it and the words
function B.layout(p)
  local key = p.code .. U.size .. (B.set.lessons and 1 or 0) .. (U.straight and 1 or 0) .. B.name()
  if B.laid and B.laid.key == key and not (p.gave and not B.laid.gave) then return B.laid end
  local pitch = U.pitch()
  local top = p.plate ~= '' and U.TOP + 300 + 12 or U.TOP + 14
  local hub = p.kind == 'hub'
  -- a face is 180 by 210 at the left; the name and the first lines stand beside it
  local FACE_B = p.face and U.TOP + 10 + 214 or 0
  if p.face then top = U.TOP + 46 end
  local rows, ch = choice_rows(p)
  local floor_turn, floor_choice = U.FOOT - 8, (hub and U.FOOT - 6 or 766) - ch
  local leaves, leaf, y = {}, nil, top
  local function new() if leaf and p.face then top = U.TOP + 14; FACE_B = 0 end leaf = { top = top }; leaves[#leaves + 1] = leaf; y = top end
  new()
  for n, it in ipairs(p.items) do
    local kind = it[1]
    if y > top then y = y + GAP end
    if kind ~= 'p' and y < FACE_B then y = FACE_B end
    if kind == 'p' then
      local cap = n == 1 and p.cap ~= '' and p.cap or nil
      local text = it[2]
      if cap then text = text:gsub('^' .. cap, '', 1) end
      -- a cut initial is 66 px and stands beside as many lines as it covers
      local beside = cap and math.ceil(72 / pitch) or 0
      local by = y < FACE_B and math.ceil((FACE_B - y) / pitch) or 0
      local lines = cap and U.wrap(text, WIDE, nil, 76, beside) or by > 0 and U.wrap(text, WIDE, nil, 190, by) or U.wrap(text, WIDE)
      if cap then leaf[#leaf + 1] = { 'cap', LEFT, y + 4, cap } end
      local y0 = y
      for i, l in ipairs(lines) do
        if y + pitch > floor_turn then new() end
        leaf[#leaf + 1] = { 'line', (cap and i <= beside) and LEFT + 76 or i <= by and LEFT + 190 or LEFT, y, l }
        y = y + pitch
      end
      if cap and y < y0 + 74 then y = y0 + 74 end
    elseif kind == 'n' then
      if y + 62 > floor_turn then new() end
      leaf[#leaf + 1] = { 'field', LEFT, y, 58 }; y = y + 60
    elseif kind == 'i' then
      local l = U.wrap(it[2], WIDE - 28)
      local h = 40 + #l * pitch + 10
      if y + h > floor_turn then new() end
      leaf[#leaf + 1] = { 'item', LEFT, y, h, it[3], l }; y = y + h
    elseif kind == 'l' then
      local h = U.note_h(it[2], WIDE)
      if y + h > floor_turn then new() end
      leaf[#leaf + 1] = { 'note', LEFT, y, it[2] }; y = y + h + 4
    end
  end
  if leaf.top == top and p.face and #leaves == 1 and y < FACE_B then y = FACE_B end
  if #rows > 0 then
    if y + 6 > floor_choice then new() end
    local cy = math.min(y + 8, floor_choice)
    leaf.rows, leaf.rows_y, y = rows, cy, cy + ch
  end
  leaf.bottom = y
  B.laid = { key = key, leaves = leaves, gave = p.gave }
  if #leaves > 1 and p.plate ~= '' and p.plate ~= 'blank' and p.where == B.shown and not hub then
    p.plate, p.gave = '', p.plate
    return B.layout(p)
  end
  return B.laid
end

------------------------------------------------------------------ drawing a page
-- o: menu(), turn(), pick(choice, n), field()
function B.draw(gg, o)
  local p = B.page()
  local l = B.layout(p)
  local n = math.max(1, math.min(B.S.leaf, #l.leaves))
  B.S.leaf = n
  local leaf = l.leaves[n]
  U.head(gg, p.title, p.note, o.menu)
  if p.plate == 'blank' then gg:rect(0, U.TOP + 214, W, 1, { fill = true })
  elseif p.plate ~= '' then
    if not P.pic(gg, 'plate', p.plate, 0, U.TOP) then gg:rect(20, U.TOP + 20, W - 40, 260, { line_width = 1 }) end
  end
  local y0 = p.plate ~= '' and U.TOP + 300 or U.TOP
  if p.face and n == 1 then
    P.pic(gg, 'face', p.face, 14, U.TOP + 10)
    local w = U.band('who', U.TOP + 8, 34, 204, 272)
    w:write(26, 210, U.TOP + 34, p.who); w:draw(gg)
  end
  local fy = (p.face and n == 1) and U.TOP + 222 or y0
  local b = U.band('page', fy, 800 - fy)
  local late, subs = {}, nil
  for _i, q in ipairs(leaf) do
    local k = q[1]
    if k == 'item' then
      b:rect(q[2], q[3], WIDE, 3); b:rect(q[2], q[3] + q[4] - 3, WIDE, 3)
      b:rect(q[2], q[3], 1, q[4]); b:rect(q[2] + WIDE - 1, q[3], 1, q[4])
      b:write(26, q[2] + 14, q[3] + 30, q[5])
    elseif k == 'note' then late[#late + 1] = (U.note(b, gg, q[2], q[3], WIDE, q[4]))
    elseif k == 'field' then
      b:write(38, q[2] + 4, q[3] + 42, B.name()); b:rect(q[2], q[3] + 55, WIDE, 3)
      U.hit(q[2], q[3] - 6, WIDE, 72, o.field)
    end
  end
  if leaf.rows then
    local y = leaf.rows_y
    for i, r in ipairs(leaf.rows) do
      r.y = y
      b:write(26, LEFT + 2, y + r.h // 2 + 9, tostring(i))
      if i < #leaf.rows then b:rect(LEFT, y + r.h - 1, WIDE, 1) end
      U.hit(0, y, W, r.h, function() return o.pick(r.c, i) end)
      if r.c.x and n == 1 and p.plate ~= '' then   -- the same number on the picture
        local x, yy = r.c.x, U.TOP + r.c.y
        late[#late + 1] = function()
          gg:circle(x, yy, 14, { fill = true, color = 0 }); gg:circle(x, yy, 13, { line_width = 3 })
          U.mid(gg, x - 12, yy - 13, 24, tostring(i), 'small')
        end
        U.hit(x - 26, yy - 26, 52, 52, function() return o.pick(r.c, i) end)
      end
      y = y + r.h
    end
  end
  if p.kind == 'hub' and o.feet then subs = U.buttons(b, o.feet(p), U.FOOT)
  elseif not leaf.rows then
    local label = (n < #l.leaves or not p.turn) and 'Turn the page' or p.turn.label
    subs = U.buttons(b, { { label, function() return B.turn(1, o) end } }, U.FOOT)
  end
  b:draw(gg)
  for _i, q in ipairs(leaf) do
    local k = q[1]
    if k == 'line' then U.line(gg, q[2], q[3], q[4])
    elseif k == 'cap' then if not P.pic(gg, 'cap', 'init' .. q[4], q[2], q[3]) then gg:text(q[2] + 18, q[3] + 16, q[4], { font = kit.font('large') }) end
    elseif k == 'item' then for i, t in ipairs(q[6]) do U.line(gg, q[2] + 14, q[3] + 36 + (i - 1) * U.pitch(), t) end end
  end
  for _i, f in ipairs(late) do f() end
  if leaf.rows then
    for _i, r in ipairs(leaf.rows) do
      local y = r.y + (r.h - #r.lines * U.pitch()) // 2
      for i, t in ipairs(r.lines) do U.line(gg, LEFT + 36, y + (i - 1) * U.pitch(), t) end
    end
  end
  B.foot(gg, #l.leaves > 1 and n or nil)
end
function B.foot(gg, leaf)
  if B.set.codes and B.S then U.right(gg, 464, 772, B.S.at .. (leaf and ' ' .. leaf or ''), 'small') end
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
