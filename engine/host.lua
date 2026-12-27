-- Redraws, taps and times. The host can lose a redraw that is asked for while it is busy with another one,
-- which leaves the old screen up while the game has moved on. So (as in Rim Runner 0.18.2):
--  * only an event that did something asks for a redraw
--  * the request is repeated from a timer until a frame was drawn after it, and once more after that
--  * a tap is not acted on while a frame is owed, nor just after a new screen was drawn (GUARD ms)
--  * the game is saved from a timer once the frame is out, not before it
local P = require('pics')
local H = { asked = 0, drawn = 0, asked_at = 0, drawn_at = 0, changed = false, ignored = 0, frames = 0, dirty = false, turns = {}, taps = 0 }
local GUARD, OWED_MAX, KEEP = 400, 3000, 12
local app = {}

function H.now() return kit.now_ms() or 0 end
local invalidate
-- a fault in something that was put off is written on the page, like any other. Without this the reader closes the app
function H.after(ms, fn)
  return (pcall(function() ctx:after(ms, function(...)
    local ok, e = pcall(fn, ...)
    if not ok then H.err = tostring(e); invalidate() end
  end) end))
end
function invalidate() pcall(function() ctx:invalidate() end) end

-- app: draw(gg), tap(x, y), pointer(ev) -> true when it took the event, back() -> false to close,
-- swipe(d), place() -> what the player is looking at, code() -> short name for the log, save()
function H.start(a) app = a end

-- memory in use, in KB. ctx.gc.count gives bytes on the reader (docs/device-results.md)
function H.memory()
  local ok, v = pcall(function() return ctx.gc.count(ctx.gc) end)
  if not ok or type(v) ~= 'number' then ok, v = pcall(function() return ctx.gc.count() end) end
  return ok and type(v) == 'number' and v // 1024 or nil
end
-- Clearing up. An app has about 5 MB (Given Lab 0.6.5 found 5194 KB), and Lua by itself lets what is no longer wanted pile up to twice what is. A long string
-- that is asked for then is refused without anything being cleared first: that is how a panel of 0.6.4 was lost. So it is cleared
-- here: once a page is out and somebody is reading it, and before a picture is made when there is little room left
local MORE, FULL = 500, 3700                   -- KB over what was left after the last time; KB in all
H.cleared, H.clear_ms = 0, 0
function H.collect()
  local a = H.now()
  pcall(function() ctx.budget:extend() end)
  if not pcall(function() ctx.gc.collect(ctx.gc) end) then pcall(function() ctx.gc.collect() end) end
  H.cleared, H.clear_ms = H.cleared + 1, math.max(H.clear_ms, H.now() - a)
  H.live = H.memory()
end
function H.tidy(limit)
  local m = H.memory()
  if m and m > (limit or (H.live or 0) + MORE) and m > (H.live or 0) + 100 then H.collect() end
end
P.tidy = function() H.tidy(FULL) end           -- pictures ask before they are made,
P.relief = H.collect                           -- and once more when there was not enough
local function short_of(e) return tostring(e):find('not enough memory', 1, true) end

local function flush()
  if H.dirty then H.dirty = false; if app.save then local ok, e = pcall(app.save); if not ok then H.err = tostring(e) end end end
end
H.flush = flush

local cur                                    -- the turn being timed
local function close_turn()
  if not cur or not cur.t2 then return end
  local l = H.turns
  l[#l + 1] = { code = cur.code, look = cur.look, wait = cur.t1 - cur.t0, draw = cur.t2 - cur.t1, free = cur.t3 and cur.t3 - cur.t2 or 0 }
  if app.noted then app.noted(l[#l]) end
  if #l > KEEP then table.remove(l, 1) end
  cur = nil
end

-- changed: the player now sees something else. light: no second request (used while a line is being drawn)
-- somebody is reading, and the reader has nothing to do: fetch what the next page is likely to want, one file at a time, so that a tap
-- never has to wait for more than one
local function ahead(n, k)
  if n ~= H.asked or (k or 0) > 6 then return end
  local ok, more = pcall(function() local l = app.ahead(); return l and P.ahead(l) end)
  if ok and more then H.fetched = (H.fetched or 0) + 1; H.after(150, function() ahead(n, (k or 0) + 1) end) end
end
function H.refresh(changed, light)
  H.asked = H.asked + 1
  H.asked_at = H.now()
  H.changed = changed
  if changed then close_turn(); cur = { t0 = H.asked_at, n = H.asked } end
  local n, tries, extra = H.asked, 0, 0
  invalidate()
  local function again()
    if n ~= H.asked then return end          -- a newer request has its own timer
    tries = tries + 1
    if H.drawn >= n then
      if cur and cur.t2 and not cur.t3 then cur.t3 = H.now(); close_turn() end
      extra = extra + 1
      if not light then invalidate() end     -- a frame drawn while the panel was busy may not have shown
      if extra == 1 then H.tidy(); flush() end
      if extra < 2 and changed then H.after(700, again) elseif extra >= 2 and app.ahead then H.after(40, function() ahead(n) end) end
    elseif tries < 40 then
      invalidate()
      H.after(tries < 12 and 80 or 250, again)
    end
  end
  if not H.after(60, again) then flush() end
end

function H.owed() return H.drawn < H.asked end
-- true when a tap now would land on a screen the player may not have seen yet
function H.too_early()
  local t = H.now()
  if H.drawn < H.asked then return t - H.asked_at < OWED_MAX and t >= H.asked_at end
  return H.changed and t >= H.drawn_at and t - H.drawn_at < GUARD
end

local blank                                  -- 'white' or 'black': one empty frame before the next page, against shadows
local function fault(gg, s)                    -- two lines at the foot, for a photo
  pcall(function()
    gg:text(12, 748, s:sub(1, 38), { font = kit.font('small') })
    if #s > 38 then gg:text(12, 772, s:sub(39, 76), { font = kit.font('small') }) end
  end)
end
function H.on_draw(gg)
  if not gg then return end
  if blank then                                -- it does not count as drawn, so the page itself is still owed
    local c = blank
    blank = nil
    H.frames = H.frames + 1
    H.blanks = (H.blanks or 0) + 1
    pcall(function() gg:clear(0); if c == 'black' then gg:rect(0, 0, 480, 800, { fill = true }) end end)
    return
  end
  local owed, t1 = H.asked, H.now()
  local ok, e = pcall(app.draw, gg)
  if not ok and short_of(e) then P.let_go(true); H.collect(); ok, e = pcall(app.draw, gg) end      -- it begins with an empty page
  if not ok then
    H.drawerr = tostring(e)
    fault(gg, 'draw ' .. H.drawerr)
  elseif H.err then fault(gg, 'ERR ' .. H.err) end
  H.frames = H.frames + 1
  local t2 = H.now()
  if cur and not cur.t2 and owed >= cur.n then cur.t1, cur.t2 = t1, t2; cur.code = app.code and app.code() or ''; cur.look = app.look and app.look() or nil end
  if H.drawn < owed then H.drawn = owed; H.drawn_at = t2 end
end

local function place() return app.place and app.place() or '' end
local function act(fn, ...)
  H.tidy(math.min(FULL, (H.live or FULL) + 800))       -- a thing that is half done cannot be tried again
  local before = place()
  local scene = app.scene and app.scene()
  local ok, r = pcall(fn, ...)
  if not ok then
    if short_of(r) then P.let_go(true); H.collect() end
    H.err = tostring(r); r = true
  end
  if r ~= false then
    H.dirty = true
    if scene and app.scene() ~= scene then blank = app.clear and app.clear() or nil end
    H.refresh(place() ~= before)
  end
  return r
end
H.act = act

local held = false                           -- a finger that has been read about: its lifting is not a tap
local mine = false                           -- a finger that is drawing belongs to the app until it lifts
function H.on_input(ev)
  if type(ev) ~= 'table' then return false end
  if ev.type == 'pointer' then
    local ph = ev.phase
    if app.pointer then
      if ph == 'down' then
        mine = false
        if not (H.changed and H.too_early()) then
          local ok, r = pcall(app.pointer, ev)
          if not ok then H.err = tostring(r) else mine = r and true or false end
        end
        if mine then return true end
      elseif mine then
        local ok, r = pcall(app.pointer, ev)
        if not ok then H.err = tostring(r) end
        if ph == 'up' then mine = false end
        return true
      end
    end
    -- a finger held on something that can be read about. The reader says so while it is still down (0.3.3),
    -- or, if it does not, calls it a long touch when it lifts. Held on anything else it is only a slow tap
    if ph == 'down' then held = false; return true end
    if ph == 'hold' and app.hold and not held and not H.too_early() then
      flush()
      held = act(app.hold, math.floor(ev.x or 0), math.floor(ev.y or 0)) ~= false
      if held then H.taps = H.taps + 1 end
      return true
    end
    if ph ~= 'up' then return true end
    if held then held = false; return true end
    H.taps = H.taps + 1
    if H.too_early() then
      H.ignored = H.ignored + 1
      if H.owed() then invalidate() end
      return true
    end
    flush()
    local g = tostring(ev.gesture or '')
    if (g == 'long' or g == 'hold') and app.hold and act(app.hold, math.floor(ev.x or 0), math.floor(ev.y or 0)) ~= false then return true end
    if app.swipe and (g == 'swipe_left' or g == 'swipe_right') then act(app.swipe, g == 'swipe_left' and 1 or -1)
    else act(app.tap, math.floor(ev.x or 0), math.floor(ev.y or 0)) end
    return true
  elseif ev.type == 'key' then
    if not kit.key_accepted(ev) then return true end
    if H.too_early() then return true end
    flush()
    if ev.key == 'back' then return act(app.back) ~= false end
    if app.swipe and (ev.key == 'right' or ev.key == 'down') then act(app.swipe, 1); return true end
    if app.swipe and (ev.key == 'left' or ev.key == 'up') then act(app.swipe, -1); return true end
    return false
  end
  return false
end

function H.leave() H.dirty = true; flush() end

-- memory and speed, whatever the host is willing to say
function H.vitals()
  local out = {}
  local function try(name, f)
    local ok, v = pcall(f)
    if ok and v ~= nil then
      if type(v) == 'table' then
        local ks = {}
        for k, x in pairs(v) do if type(x) == 'number' or type(x) == 'string' or type(x) == 'boolean' then ks[#ks + 1] = tostring(k) end end
        table.sort(ks)
        for _i, k in ipairs(ks) do out[#out + 1] = { k, tostring(v[k]) } end
      elseif type(v) ~= 'boolean' then out[#out + 1] = { name, tostring(v) } end
    end
  end
  try('perf', function() return ctx.perf:info() end)
  try('memory KB', H.memory)
  try('cleared', function() return H.cleared .. ' times, ' .. H.clear_ms // 1 .. ' ms at most' end)
  return out
end

return H
