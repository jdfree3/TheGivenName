-- Two questions for the reader, asked by a page of the Lab called Room: how much memory there is before it says no, and which way of
-- reading the card is the quickest. What it reads is made by apps/lab/full.py, and means nothing
local H, P = require('host'), require('pics')
local Ca = {}
-- blocks of 32 KB until it says no, or until there are 8 MB. Then all of it is let go
function Ca.room()
  H.collect()
  local t, n, was = {}, 0, H.memory() or 0
  local ok, e = pcall(function() for i = 1, 256 do t[i] = string.rep(string.char(i % 90 + 33), 32768); n = i end end)
  local top = was + n * 32
  t = nil
  H.collect()
  return ok and 'none found below ' .. top .. ' KB' or 'near ' .. top .. ' KB' .. (tostring(e):find('memory') and '' or ', ' .. tostring(e):sub(1, 40))
end
-- { what it is called, what it does } -> how many bytes came
local function lines(name, at, n, opts)
  return function()
    local r = ctx.package:open_text(name, opts)
    if type(r) == 'nil' or type(r) == 'string' then error('not opened') end
    if at > 0 then r:seek(at) end
    local got = 0
    for _i = 1, n do local l = r:read_line(); if not l then break end; got = got + #l end
    r:close()
    return got
  end
end
local function size(v) if type(v) == 'string' then return #v end error('gave ' .. type(v)) end
local WAYS = {
  { 'as now', lines('p03.txt', 24600, 98, { max_bytes = 2000000, max_line_bytes = 512 }) },
  { 'again', lines('p04.txt', 24600, 98, { max_bytes = 2000000, max_line_bytes = 512 }) },
  { '2 KB lines', lines('zl2.txt', 0, 12, { max_bytes = 2000000, max_line_bytes = 4096 }) },
  { '8 KB lines', lines('zl8.txt', 0, 3, { max_bytes = 2000000, max_line_bytes = 16384 }) },
  { 'all of a file', function() return size(ctx.package:read_text('p05.txt')) end },
  { 'read, all', function() return size(ctx.package:read('p06.txt')) end },
  { 'read, a part', function() return size(ctx.package:read('p07.txt', 24600, 24108)) end },
  { 'read, by names', function() return size(ctx.package:read('p08.txt', { offset = 24600, length = 24108 })) end },
  { 'open and close', function() local r = ctx.package:open_text('p09.txt', { max_line_bytes = 512 }); r:close(); return 0 end },
}
function Ca.ways()
  local o = {}
  for _i, w in ipairs(WAYS) do
    local a = H.now()
    local ok, v = pcall(w[2])
    o[#o + 1] = w[1] .. ' ' .. (ok and math.floor(H.now() - a) .. ' ms' .. (v > 0 and ' for ' .. (v + 512) // 1024 .. ' KB' or '') or 'no')
  end
  -- unpacking what was read, and what else a reader can do
  local ok, l = pcall(function() local r = ctx.package:open_text('p03.txt', { max_line_bytes = 512 }); local t = {}; for i = 1, 98 do t[i] = r:read_line():sub(6, 245) end; r:close(); return table.concat(t) end)
  if ok then local a = H.now(); ok = pcall(P.un64, l); o[#o + 1] = 'unpacking 24 KB ' .. (ok and math.floor(H.now() - a) .. ' ms' or 'no') end
  local know = {}
  pcall(function()
    local r = ctx.package:open_text('p03.txt', { max_line_bytes = 512 })
    local from = type(r) == 'table' and r or getmetatable(r).__index
    if type(from) == 'table' then for k in pairs(from) do know[#know + 1] = tostring(k) end end
    r:close()
  end)
  table.sort(know)
  return table.concat(o, ', ') .. '. A reader knows: ' .. (#know > 0 and table.concat(know, ' ') or 'it does not say')
end
return Ca
