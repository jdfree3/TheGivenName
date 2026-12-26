-- The Lab at the size of the finished game: opens pages from all over it, one after another by itself, and says how long each took.
-- What it opens is made by apps/lab/full.py, and means nothing. Without that there is nothing here to press.
local H, P, U, B = require('host'), require('pics'), require('ui'), require('book')
local Fu = { on = false }
local list, about
function Fu.have()
  if list == nil then
    list = false
    local l = {}
    if pcall(P.each, 'full.txt', function(s) l[#l + 1] = s end) and #l > 0 then list = l end
    pcall(P.each, 'fullby.txt', function(s) about = s end)
  end
  return list and true or false
end
function Fu.about() local w, p, n = (about or ''):match('(%d+) (%d+) (%d+)'); return tonumber(w) or 0, tonumber(p) or 0, tonumber(n) or 0 end
local at, T, drawn, extra, begun
local function ms(k, v) local l = T[k]; l[#l + 1] = v end
local function said(k)
  local l = T[k]
  table.sort(l)
  return #l == 0 and 'none' or math.floor(l[#l // 2 + 1]) .. ' to ' .. math.floor(l[#l])
end
local function clock(f) local a = H.now(); local ok, v = pcall(f); return ok and math.floor(H.now() - a) .. ' ms' or 'no', v end
-- things that are done once: more code, a long list of answers, and a save as long as they will get
local function once()
  local need = rawget(_G, 'require')
  local was = H.memory() or 0
  local code, big = clock(function() return need('ballast') end)
  local much = big and type(big) == 'table' and big.n and big.n // 1024 .. ' KB in ' .. code or 'no'
  local with = H.memory() or 0
  local n = 0
  local ask = clock(function() P.each('zasks.txt', function(l) local w, words = l:match('^([^\t]*)\t([^\t]*)\t'); if w == 'who7' and words:find('word1207', 1, true) then n = n + 1 end end) end)
  local s = {}
  for i = 1, 700 do s[i] = 'f_made_up' .. i .. '=' .. i end
  s = table.concat(s, '\n')
  local put = clock(function() kit.write('zbig.txt', s) end)
  local back = false
  local get = clock(function() back = kit.read('zbig.txt') == s end)
  extra = 'More code ' .. much .. '. Memory ' .. was .. ' KB, then ' .. with .. '. An answer in ' .. ask .. '. A save of ' .. #s // 1024 .. ' KB: ' .. put .. ', and back in ' .. (back and get or 'no') .. '.'
end
function Fu.start() at, T, drawn, extra, Fu.on, begun = 1, { words = {}, pics = {}, whole = {} }, 0, nil, true, H.now(); Fu.t0 = H.now() end
function Fu.stop() Fu.on = false end
local function tell(done, rest)
  local w, p, n = Fu.about()
  done('full', w .. ' words, ' .. p .. ' pages, ' .. n .. ' pictures. ' .. #T.whole .. ' of ' .. #list .. ' opened. Words ' .. said('words') .. ' ms, pictures ' .. said('pics') .. ', all of it ' .. said('whole') .. '. ' .. (P.why and 'Trouble ' .. P.why .. '. ' or '') .. rest)
  H.dirty = true
end
-- the times are written down and saved first, and only then is the rest tried: a fault in it cannot lose them (0.6.1 did)
local function finish(done)
  Fu.on = false
  tell(done, 'The rest is not known yet: wait three seconds.')
  local mine = T
  H.after(2500, function()
    if T ~= mine then return end                -- begun again meanwhile
    local ok, e = pcall(once)
    tell(done, extra or 'The rest did not run' .. (ok and '.' or ': ' .. tostring(e):sub(1, 60) .. '.'))
    H.refresh(true)
  end)
end
-- one page of it. done(key, text) is called at the end, with what to write down
function Fu.draw(gg, done)
  local code, pic = list[at]:match('^(%w+) (%w+)$')
  U.head(gg, 'The full size', at .. ' of ' .. #list, nil)
  local a = H.now()
  local ok, page = pcall(B.page, code)
  local b = H.now()
  local shown = P.show(gg, 'plate', pic, 0, 48, function() return (P.bytes(pic)) end)
  local c = H.now()
  local y = 360
  if ok then for _i, q in ipairs(page.items) do if y < 690 then y = U.para(gg, 20, y, 440, q[2], 'small') + 8 end end else P.why = 'page ' .. code .. ' ' .. tostring(page):sub(1, 40) end
  U.mid(gg, 0, 772, 480, 'By itself. Tap to stop.', 'small')
  U.hit(0, 0, 480, 800, Fu.stop)
  if drawn ~= at then
    drawn = at
    if ok then ms('words', b - a) end
    if shown then ms('pics', c - b) end
    ms('whole', H.now() - Fu.t0)
    local this = at
    H.after(600, function()                     -- long enough for the paper to have finished with this one
      if not Fu.on or at ~= this then return end
      if at < #list then at = at + 1; Fu.t0 = H.now() else finish(done) end
      H.refresh(true)
    end)
  end
end
function Fu.at() return Fu.on and at or 0 end
return Fu
