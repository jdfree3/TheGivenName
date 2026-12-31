-- Pictures from the data files. Opening a file costs the reader as much as having all of it: 77 ms for 118 KB, and next to nothing
-- after that (Given Lab 0.6.5). So a file is taken whole, and the last three are kept. If the reader will not give one whole, records
-- are fetched by seeking, or from the top (Rim Runner 0.18.1). One reader is open at most. Finished pictures are kept in slots.
local P = { off = false, made = 0, fails = 0, way = '', hexway = '' }
local IDX                                      -- where every picture is: read from the package once, not part of the code

function P.index()
  if IDX then return IDX end
  local l, stride, starts, list = {}, nil, {}, false
  P.each('ixp.txt', function(s)
    if list then l[#l + 1] = s elseif not stride then stride = tonumber(s) elseif s == '=' then list = true
    else for n in s:gmatch('%d+') do starts[#starts + 1] = tonumber(n) end end
  end)
  IDX = { stride = stride, starts = starts, idx = ';' .. table.concat(l) }
  return IDX
end
local found = {}                               -- the list is 47 KB in the finished game: a name is looked for in it only once
function P.entry(name)
  local q = found[name]
  if q ~= nil then return q or nil end
  P.index()
  local at = IDX.idx:find(';' .. name .. '=', 1, true)
  local a, b, c, d, e, f, g
  if at then a, b, c, d, e, f, g = IDX.idx:match('^(%d+),(%d+),(%d+),(%d+),(%d+),(%d+),(%d+);', at + #name + 2) end
  q = a and { rec = tonumber(a), n = tonumber(b), bytes = tonumber(c), w = tonumber(d), h = tonumber(e), ox = tonumber(f), oy = tonumber(g) } or false
  found[name] = q
  return q or nil
end

------------------------------------------------------------------ hex to bytes
local HEX, native
local function table_hex(s)
  if not HEX then HEX = {}; for i = 0, 255 do HEX[string.format('%02x', i)] = string.char(i) end end
  return (s:gsub('%x%x', HEX))
end
P.table_hex = table_hex
-- the host's own decoder, taken only if it gives the same bytes on a sample
local function find_native()
  native = false
  for _i, how in ipairs({ function(s) return ctx.hex:decode(s) end, function(s) return ctx.hex.decode(s) end }) do
    local ok, r = pcall(how, '424d00ff7e0a')
    if ok and r == 'BM\0\255~\n' then native = how; return end
  end
end
function P.unhex(s)
  if native == nil then find_native() end
  if native then
    local ok, r = pcall(native, s)
    if ok and type(r) == 'string' and #r * 2 == #s then P.hexway = 'host'; return r end
    native = false
  end
  P.hexway = 'lua'
  return table_hex(s)
end
function P.rest() HEX = nil end              -- let the table go when nothing is being built

------------------------------------------------------------------ base64 to bytes: how pictures are kept
local ABC = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local function table_64(s)                   -- only if the host will not: about a fifth of a second a plate
  local v = {}
  for i = 1, 64 do v[ABC:sub(i, i)] = i - 1 end
  return (s:gsub('(.)(.)(.)(.)', function(a, b, c, d)
    a, b = v[a] or 0, v[b] or 0
    local e, f = v[c], v[d]
    local n = ((a * 64 + b) * 64 + (e or 0)) * 64 + (f or 0)
    local x, y, z = n // 65536, n // 256 % 256, n % 256
    if not e then return string.char(x) elseif not f then return string.char(x, y) end
    return string.char(x, y, z)
  end))
end
P.table_64 = table_64
local host64
function P.un64(s)
  if host64 == nil then
    local ok, r = pcall(function() return ctx.base64:decode('Qk0A/34K') end)
    host64 = ok and r == 'BM\0\255~\n'
  end
  if host64 then
    local ok, r = pcall(function() return ctx.base64:decode(s) end)
    if ok and type(r) == 'string' and #r >= #s * 3 // 4 - 2 then P.hexway = 'host'; return r end
    host64 = false
  end
  P.hexway = 'lua'
  return table_64(s)
end

------------------------------------------------------------------ reading
local rd, rfile
local function close() if rd then local r = rd; pcall(function() r:close() end) end; rd, rfile = nil, nil end
P.close = close
local OPTS = { { max_bytes = 2000000, max_line_bytes = 512 }, { max_line_bytes = 512 }, false }
local optn = 1
local function reader(name)
  if rd and rfile == name then return rd end
  close()
  local err
  for k = 0, #OPTS - 1 do
    local n = (optn - 1 + k) % #OPTS + 1
    local ok, r, e = pcall(function()
      if OPTS[n] then return ctx.package:open_text(name, OPTS[n]) end
      return ctx.package:open_text(name)
    end)
    if ok and r and type(r) ~= 'string' then rd, rfile, optn = r, name, n; return r end
    err = err or tostring(ok and e or r)
  end
  error('open ' .. name .. ': ' .. tostring(err))
end
P.reader = reader

-- a file as one string, or nil when the reader will not
local files, order, misses = {}, {}, 0
local KEEP = 6                                 -- 118 KB each. The reader has 5 MB, and the finished game holds less than 3
P.reads = 0
function P.whole(name)
  if files[name] then
    for i, n in ipairs(order) do if n == name then table.remove(order, i) break end end
    order[#order + 1] = name
    return files[name]
  end
  if misses >= 3 then return nil end
  close()
  local ok, t = pcall(function() return ctx.package:read(name) end)
  if not ok or type(t) ~= 'string' or t == '' then misses = misses + 1; return nil end
  misses, P.reads = 0, P.reads + 1
  if name:find('^[ps]%d') then                  -- pictures and scenes. The rest is asked for once
    if #order >= KEEP then files[table.remove(order, 1)] = nil end
    order[#order + 1] = name; files[name] = t
  end
  return t
end

-- every line of a text file, without its line end; fn returns true to stop. at: the byte to begin at, if the reader will seek
function P.each(name, fn, at)
  local t = P.whole(name)
  if t then
    local i = (at or 0) + 1
    while i <= #t do
      local j = t:find('\n', i, true) or #t + 1
      if fn((t:sub(i, j - 1):gsub('\r$', ''))) then return end
      i = j + 1
    end
    return
  end
  close()
  local ok, r = pcall(reader, name)
  if ok then
    if at and at > 0 then r:seek(at) end
    while true do
      local l = r:read_line()
      if not l or fn((l:gsub('[\r\n]+$', ''))) then break end
    end
    close()
    return
  end
  local t = ctx.package:read_text(name)
  if type(t) ~= 'string' then error(r, 0) end
  for l in t:gmatch('([^\r\n]*)\r?\n') do if fn(l) then return end end
end

local function good(l, rec) return type(l) == 'string' and #l >= IDX.stride - 1 and tonumber(l:sub(1, 5), 16) == rec end
local WAYS = {
  { 'whole', function(name, at, rec, n, out)
    local t = P.whole(name)
    if not t then error('not given whole') end
    local w = IDX.stride
    if not good(t:sub(at * w + 1, at * w + w - 1), rec) or not good(t:sub((at + n - 1) * w + 1, (at + n) * w - 1), rec + n - 1) then error('not in place') end
    for a = at * w, (at + n - 1) * w, w do out[#out + 1] = t:sub(a + 6, a + w - 1) end
  end },
  { 'seek', function(name, at, rec, n, out)
    local r = reader(name)
    r:seek(at * IDX.stride)
    for k = 0, n - 1 do
      local l = r:read_line()
      if not good(l, rec + k) then error('got ' .. tostring(l):sub(1, 12)) end
      out[#out + 1] = l:sub(6, IDX.stride - 1)
    end
  end },
  { 'scan', function(name, at, rec, n, out)
    close()
    local r = reader(name)
    for _k = 1, at do r:read_line() end
    for k = 0, n - 1 do
      local l = r:read_line()
      if not good(l, rec + k) then error('got ' .. tostring(l):sub(1, 12)) end
      out[#out + 1] = l:sub(6, IDX.stride - 1)
    end
    close()
  end },
  { 'text', function(name, at, rec, n, out)
    close()
    local t, e = ctx.package:read_text(name)
    if type(t) ~= 'string' then error('read ' .. tostring(e)) end
    for k = 0, n - 1 do
      local a = (at + k) * IDX.stride
      local l = t:sub(a + 1, a + IDX.stride - 1)
      if not good(l, rec + k) then error('got ' .. l:sub(1, 12)) end
      out[#out + 1] = l:sub(6)
    end
  end },
}
local way = 2                                   -- the first is always tried; of the others the one that last worked
local function fetch(name, at, rec, n, out)
  local have, errs = #out, {}
  for k = 0, #WAYS - 1 do
    local w = k == 0 and 1 or (way - 2 + k - 1) % (#WAYS - 1) + 2
    local ok, e = pcall(WAYS[w][2], name, at, rec, n, out)
    if ok then if w > 1 then way = w end; P.way = WAYS[w][1]; return end
    for q = #out, have + 1, -1 do out[q] = nil end
    close()
    errs[#errs + 1] = WAYS[w][1] .. ' ' .. tostring(e):gsub('^.-:%d+: ', '')
  end
  error(table.concat(errs, '; '))
end

-- the file a picture is in: the last that begins no later than it does
local function file_of(e)
  local at = P.index().starts
  local a, b = 1, #at
  while a < b do local m = (a + b + 1) // 2; if at[m] <= e.rec then a = m else b = m - 1 end end
  return string.format('p%02d.txt', a - 1), e.rec - at[a]
end
-- the text of a picture
function P.text(name)
  local e = P.entry(name)
  if not e then error('no picture ' .. tostring(name)) end
  local out = {}
  local file, at = file_of(e)
  fetch(file, at, e.rec, e.n, out)
  return table.concat(out), e
end
-- small pieces (a mask, the sign on a button, strokes of a tally) come round with every tap of a fight, so they are kept
-- unpacked instead of being read from the card again: 80 KB at most, and then all are let go
local small, held = {}, 0
function P.bytes(name)
  local q = small[name]
  if q then return q, P.entry(name) end
  local s, e = P.text(name)
  q = P.un64(s):sub(1, e.bytes)
  if #q <= 3000 then
    if held + #q > 80000 then small, held = {}, 0 end
    small[name] = q; held = held + #q
  end
  return q, e
end

-- what the next page is likely to want (names of pictures, or of files), fetched while this one is being read. One file at a time:
-- true when there may be more to do. No more is fetched than is kept. Those that begin with y are unpacked as soon as their file is there,
-- so that three friends with new trades, each in a file of their own, do not push out what lies under everybody
function P.ahead(names)
  local n, been = 0, {}
  for _i, name in ipairs(names) do
    local e = not name:find('.', 1, true) and P.entry(name)
    local file = e and file_of(e) or not e and name:find('.', 1, true) and name or nil
    if name:byte() == 121 then
      if e and not small[name] then
        if not files[file] then return P.whole(file) ~= nil end
        P.bytes(name)
      end
    elseif file and not been[file] then
      been[file] = true; n = n + 1
      if n > KEEP then return false end
      if not files[file] then return P.whole(file) ~= nil end
    end
  end
  return false
end
-- when there is not enough memory: everything that can be read again. From then on fewer files are kept
function P.let_go(short) small, held, files, order = {}, 0, {}, {}; if short then KEEP = math.max(1, KEEP - 2) end end

------------------------------------------------------------------ slots
local slots, frame, bad = {}, 0, {}
function P.begin() frame = frame + 1 end
local function drop(slot) local p = slots[slot]; if p then pcall(function() p.img:release() end); slots[slot] = nil end end
-- release what this frame did not draw (it was drawn in earlier frames only)
function P.sweep()
  local old = {}
  for slot, p in pairs(slots) do if p.frame ~= frame then old[#old + 1] = slot end end
  for _i, slot in ipairs(old) do drop(slot) end
end
-- it is not on this page, but the next one is likely to want it back
function P.keep(slot) if slots[slot] then slots[slot].frame = frame end end
function P.alive() local n = 0; for _k in pairs(slots) do n = n + 1 end return n end
function P.has(slot, key) return slots[slot] and slots[slot].key == key end

-- never more than six open: something from the page before goes first, its picture of a place last
local function room()
  while P.alive() >= 6 do
    local go
    for slot, p in pairs(slots) do if p.frame ~= frame and (not go or go == 'plate' or slot ~= 'plate' and slot < go) then go = slot end end
    if not go then return end
    drop(go)
  end
end
function P.decode(b)
  local img, e = ctx.image:decode(b)
  if type(img) ~= 'table' and type(img) ~= 'userdata' then error('not taken ' .. tostring(img) .. ' ' .. tostring(e)) end
  return img
end

-- draw the picture in a slot, building it when its key changed. False when there is no picture to draw
function P.show(gg, slot, key, x, y, build)
  if P.off then return false end
  local p = slots[slot]
  if not p or p.key ~= key then
    if (bad[key] or 0) >= 3 then return false end
    pcall(function() ctx.budget:extend() end)
    drop(slot)                               -- it was drawn in an earlier frame, so its memory can go first
    room()
    if P.tidy then P.tidy() end
    local function make() return P.decode(build()) end
    local ok, img = pcall(make)
    if not ok and P.relief and tostring(img):find('not enough memory', 1, true) then      -- not enough room: let go of what can be, and again
      P.let_go(true); P.relief(); P.again = (P.again or 0) + 1
      ok, img = pcall(make)
    end
    if not ok then
      P.fails = P.fails + 1
      P.why = tostring(key):sub(1, 12) .. ' ' .. tostring(img):gsub('^.-:%d+: ', '')
      bad[key] = (bad[key] or 0) + 1         -- one failure may be a full heap: three and it is left alone
      if P.made == 0 and P.fails >= 9 then P.off = true end
      return false
    end
    P.fails = 0
    P.made = P.made + 1
    p = { key = key, img = img }
    slots[slot] = p
  end
  p.frame = frame
  gg:image(p.img, x, y)
  return true
end
function P.pic(gg, slot, name, x, y)
  return P.show(gg, slot, name, x, y, function() return (P.bytes(name)) end)
end
return P
