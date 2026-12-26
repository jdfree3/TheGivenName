-- Pictures from the data files. Records are fetched by seeking, or from the top, or from the whole file,
-- whichever works first (Rim Runner 0.18.1). One reader is open at most. Finished pictures are kept in slots.
local P = { off = false, made = 0, fails = 0, way = '', hexway = '' }
local IDX                                      -- where every picture is: read from the package once, not part of the code

function P.index()
  if IDX then return IDX end
  local l, head = {}, nil
  P.each('ixp.txt', function(s) if head then l[#l + 1] = s else head = s end end)
  local s, p = head:match('^(%d+) (%d+)$')
  IDX = { stride = tonumber(s), per = tonumber(p), idx = ';' .. table.concat(l) }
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

-- every line of a text file, without its line end; fn returns true to stop. at: the byte to begin at, if the reader will seek
function P.each(name, fn, at)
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
local way = 1
local function fetch(name, at, rec, n, out)
  local have, errs = #out, {}
  for k = 0, #WAYS - 1 do
    local w = (way - 1 + k) % #WAYS + 1
    local ok, e = pcall(WAYS[w][2], name, at, rec, n, out)
    if ok then way = w; P.way = WAYS[w][1]; return end
    for q = #out, have + 1, -1 do out[q] = nil end
    close()
    errs[#errs + 1] = WAYS[w][1] .. ' ' .. tostring(e):gsub('^.-:%d+: ', '')
  end
  error(table.concat(errs, '; '))
end

-- the text of a picture
function P.text(name)
  local e = P.entry(name)
  if not e then error('no picture ' .. tostring(name)) end
  local rec, n, out = e.rec, e.n, {}
  while n > 0 do
    local f, at = rec // IDX.per, rec % IDX.per
    local k = math.min(n, IDX.per - at)
    fetch(string.format('p%02d.txt', f), at, rec, k, out)
    rec, n = rec + k, n - k
  end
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
      small, held = {}, 0
      P.relief(); P.again = (P.again or 0) + 1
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
