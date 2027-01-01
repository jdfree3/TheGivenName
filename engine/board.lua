-- The fight on the page: the board as one picture, your turn beneath it, and theirs as a numbered plate.
-- The picture is built again only when something on the board has changed; choosing costs nothing.
local H, P, R, U, F, W, Rd, Lk = require('host'), require('pics'), require('raster'), require('ui'), require('fight'), require('words'), require('read'), require('look')
local Al = require('aloud')
local G = { S = nil }
-- The board is seen from a corner. CX, CY: what a column adds, across and down. RX, RY: what a row adds. OX, OY: the
-- middle of square 0, 0, the corner at the left. Columns go off to the right and a little up, rows come down toward you and
-- a little right: your side is the left edge. sealed/workshop/art/iso.py has the same six numbers.
local CX, CY, RX, RY, OX, OY = 61, -17, 22, 47, 43, 174
local BY, BH = 46, 408
local WALLX, WALLY = 44, 80                    -- the middle of the square, in the picture of a square of building (sealed/workshop/art/boards.py)
local floor = math.floor
G.BOTTOM = BY + BH
local function centre(c, r) return OX + CX * c + RX * r, OY + CY * c + RY * r end
local function depth(q) return CY * q.c + RY * q.r end      -- how near the eye
G.centre = centre
local function square_at(x, y)                 -- the square under a finger, or nil. y is counted from the top of the board
  local d = CX * RY - RX * CY
  x, y = x - OX, y - OY
  local c, r = floor((x * RY - y * RX) / d + 0.5), floor((y * CX - x * CY) / d + 0.5)
  if F.on(c, r) then return c, r end
end
G.square_at = square_at
-- who stands in the square just in front: their head comes up into the right of this one
local function behind(c, r) return F.wall(c, r + 1) end      -- a building stands in front of this square, and hides most of it
local function hidden(S, c, r)
  local u = F.on(c, r + 1) and F.at(S, c, r + 1)
  return u and u.side ~= 0 and not u.under and not F.kind(u).low and u or nil
end
-- everybody turns to the nearest of the other side. With nobody to one side or the other, yours look right and theirs left
local function looks_right(S, u)
  local best, dx = 99, 0
  for _i, o in ipairs(S.units) do
    if o.side ~= 0 and o.side ~= u.side and F.up(o) then
      local d, x = F.dist(u, o), CX * (o.c - u.c) + RX * (o.r - u.r)
      if d < best or (d == best and (x > 0) == (u.side == 1)) then best, dx = d, x end
    end
  end
  if dx == 0 then return u.side == 1 end
  return dx > 0
end
G.looks_right = looks_right

-- what foes mean to do and where a hero can walk are worked out once for each state of the board
local ver, memo = 0, {}
local function changed() ver = ver + 1; memo = {} end
G.changed = changed
local function intent(S, f)
  local k = 'i' .. f.id
  if not memo[k] then memo[k] = F.intent(S, f) end
  return memo[k]
end
local function reach(S, u)
  local k = 'r' .. u.id
  if not memo[k] then memo[k] = F.reach(S, u) end
  return memo[k]
end

------------------------------------------------------------------ the picture
local spr, nspr = {}, 0                        -- figures stay unpacked while a fight is on
local function figure(name)
  local s = spr[name]
  if not s then local b, e = P.bytes(name); s = { b, e }; spr[name] = s; nspr = nspr + 1 end
  return s[1], s[2]
end
local TILE = { salt = 3, fog = 2, brine = 0, oil = 1, fire = 1 }      -- 4: the foot of a stair
local LAYERS = { 'salt', 'fog', 'brine', 'oil' }
local ground, ground_key
local corner                                  -- the lower left of the board as it was last made, for the portrait to stand on
local PX, PW, PH = 1, 80, 87
-- what lies on each square, one character a square. Fire is drawn on the oil it burns, so it changes nothing here
local function ground_of(S)
  local o = {}
  for i = 1, F.W * F.H do local g = S.ground[i]; o[i] = g and TILE[g.k] or '.' end
  if S.out then o[F.key(S.out.c, S.out.r)] = 4 end
  return table.concat(o) .. (S.lesson and 'y' or '') .. (S.slab or '') .. '/' .. (F.walls or '') .. (U.look or '') .. (S.rise and S.rise >= 0 and '|' .. S.rise or '')
end
-- a square of building, by which of its neighbors are building too
local function house(cv, c, r)
  local b, e = figure(string.format('w%02d', (F.wall(c, r - 1) and 1 or 0) + (F.wall(c + 1, r) and 2 or 0) + (F.wall(c, r + 1) and 4 or 0) + (F.wall(c - 1, r) and 8 or 0)))
  local x, y = centre(c, r)
  R.stamp(cv, b, e, x - WALLX, y - WALLY)
end
-- the slab, and the ground that lies on it, and the buildings, which stay where they are
local function lay_ground(S, key)
  local cv = R.from((P.bytes((U.look or '') .. 'slab' .. (S.slab or ''))))
  local function is(c, r, n) return F.on(c, r) and key:sub(F.key(c, r), F.key(c, r)) == n end
  for _i, l in ipairs(LAYERS) do
    local n = tostring(TILE[l])
    for r = 0, F.H - 1 do
      for c = 0, F.W - 1 do
        if is(c, r, n) then
          local b = (is(c, r - 1, n) and 1 or 0) + (is(c + 1, r, n) and 2 or 0) + (is(c, r + 1, n) and 4 or 0) + (is(c - 1, r, n) and 8 or 0)
          local d, e = P.bytes(string.format('g%s%02d', n, b))
          local x, y = centre(c, r)
          R.stamp(cv, d, e, x - (CX + RX + 2) // 2, y - (RY - CY + 2) // 2)
        end
      end
    end
  end
  local next_ = tonumber(key:match('|(%d)$') or '')      -- where the water will be at the end of this round: three waves on each square
  for r = 0, next_ and F.H - 1 or -1 do
    if is(next_, r, '.') then local d, e = P.bytes('gnext'); local x, y = centre(next_, r); R.stamp(cv, d, e, x - (CX + RX + 2) // 2, y - (RY - CY + 2) // 2) end
  end
  local at = key:find('4', 1, true)
  if at and at <= F.W * F.H then
    local x, y = centre((at - 1) % F.W, (at - 1) // F.W)
    for i = 0, 1 do local d, e = P.bytes('stair' .. i); R.stamp(cv, d, e, x - 88 + 96 * i, y - 157) end      -- in two pieces: it is wider than a stamp may be
  end
  local l = {}
  for _i, u in ipairs(S.units) do if F.kind(u).tall then l[#l + 1] = u end end
  table.sort(l, function(a, b) return depth(a) < depth(b) end)
  for _i, u in ipairs(l) do house(cv, u.c, u.r) end
  return R.bmp(cv)
end
-- words, bars and numbers are drawn by the host on top, so a blow that moves nobody costs no new picture
local WHITE = { fill = true, color = 0 }
-- what each foe means to do, in a box near its head, with its life along the bottom. The boxes keep off each other, and
-- off everybody's head and body as well as they can; one that had to go to the side is joined to its owner by a line.
-- Worked out once for each state of the board
local SPOTS = { { 0, 0, 0 }, { 28, 0, 3 }, { -28, 0, 3 }, { 0, -14, 3 }, { 48, 4, 6 }, { -48, 4, 6 }, { 62, 22, 8 }, { -62, 22, 8 }, { 66, 40, 11 }, { -66, 40, 11 },
  { 40, -26, 9 }, { -40, -26, 9 }, { 78, 0, 13 }, { -78, 0, 13 }, { 0, -40, 13 }, { 100, 14, 18 }, { -100, 14, 18 } }
local function bodies(S)
  local people = {}
  for _i, u in ipairs(S.units) do
    if F.up(u) and u.side ~= 0 then local x, y = centre(u.c, u.r); people[#people + 1] = { x - 17, y + BY - (F.kind(u).low and 40 or 58), x + 17, y + BY + 8 } end
  end
  return people
end
local function labels(S)
  if memo.labels then return memo.labels end
  local out, people, f = {}, bodies(S), kit.font('small')
  if U.look then people[#people + 1] = { 0, G.BOTTOM - PH, PW, G.BOTTOM } end
  local foes = F.foes(S)
  for _i, u in ipairs(S.units) do if F.up(u) and (u.hid or u.side == 3) then foes[#foes + 1] = u end end      -- and yours who cannot be seen, and whoever is standing in for one of you
  table.sort(foes, function(a, b) return depth(a) < depth(b) end)
  for _i, t in ipairs(foes) do
    local word = t.side == 1 and 'hidden' or t.side == 3 and 'standing in' or W.label(intent(S, t))
    local w = kit.width(f, word) + 8
    local cx, cy = centre(t.c, t.r)
    local head = cy + BY - (F.kind(t).low and 40 or 58)
    local best, cost
    for _k, d in ipairs(SPOTS) do
      if not cost or d[3] < cost then
        local x, y = cx - w // 2 + d[1], head - 30 + d[2]
        local c = d[3] + math.max(0, 1 - x) + math.max(0, x + w - 479) + math.max(0, BY + 1 - y)
        x, y = math.max(1, math.min(479 - w, x)), math.max(BY + 1, y)
        for _j, q in ipairs(out) do if x < q.x + q.w + 2 and x + w + 2 > q.x and y < q.y + 30 and y + 30 > q.y then c = c + 60 end end
        for _j, q in ipairs(people) do
          local across, down = math.min(x + w, q[3]) - math.max(x, q[1]), math.min(y + 28, q[4]) - math.max(y, q[2])
          if across > 0 and down > 0 then c = c + across * down / 60 + (y < q[2] + 20 and 9 or 0) end
        end
        if not cost or c < cost then best, cost = { x = x, y = y, w = w, word = word, cx = cx, head = head, off = d[1] ~= 0, life = t.side == 2 and t.hp / t.max }, c end
      end
    end
    out[#out + 1] = best
  end
  memo.labels = out
  return out
end
local function draw_labels(gg, S)
  local f = kit.font('small')
  local list = labels(S)
  for _i, q in ipairs(list) do
    if q.off and U.look then gg:line(q.cx, q.head + 6, math.max(q.x + 6, math.min(q.x + q.w - 6, q.cx)), q.y + 14, { line_width = 7, color = 0 }) end
    if q.off then gg:line(q.cx, q.head + 6, math.max(q.x + 6, math.min(q.x + q.w - 6, q.cx)), q.y + 14, { line_width = 3 }) end
  end
  for _i, q in ipairs(list) do
    if U.look then gg:rect(q.x - 2, q.y - 2, q.w + 4, 32, WHITE) end   -- a rim, so that it stands off the dark
    gg:rect(q.x, q.y, q.w, 28, WHITE); gg:rect(q.x, q.y, q.w, 28, { line_width = 2 })
    if q.life then gg:rect(q.x, q.y + 21, math.max(3, floor(q.w * q.life + 0.5)), 7, { fill = true }) end
    gg:text(q.x + 4, q.y + (q.life and 1 or 4), q.word, { font = f })
  end
end
local function disc(gg, x, y, n)               -- a number for the plate
  x = math.max(15, math.min(464, x)); y = math.max(BY + 15, math.min(BY + BH - 15, y))
  gg:circle(x, y, 15, WHITE); gg:circle(x, y, 13, { line_width = 3 })
  local f, s = kit.font('small'), tostring(n)
  gg:text(x - kit.width(f, s) // 2, y - 10, s, { font = f })
end
-- no two in a fight stand alike. Those who come in numbers are drawn three ways, and take them in turn
local THREE = { '', 'b', 'c' }
local WAYS = { [4] = THREE, [6] = THREE, [12] = THREE, [19] = { '', 'b', 'c', 'd' }, [29] = { '', 'b', 'c', 'd' }, [43] = { '', 'b', 'c', 'd' }, [46] = { '', 'b', 'c', 'd' }, [36] = THREE, [38] = { '', 'b' }, [53] = THREE, [5] = { '', 'b' }, [7] = THREE, [55] = THREE, [56] = { '', 'b', 'c', 'd' } }       -- 19: a hand, where somebody has gone under
local function shape(S, u, right)
  local look = not u.under and u.kind and F.kind(u).look        -- the player: a picture for every people with every trade. And companions who were given another
  if look then return 'y' .. look .. (right and 'r' or '') end
  local fig, n = u.under and 19 or u.has and F.kind(u).figs or F.kind(u).fig, 1
  if not WAYS[fig] then return string.format('f%02d%s', fig, right and 'r' or '') end
  for _i, o in ipairs(S.units) do
    if o == u then break end
    if u.under and o.under or not u.under and F.kind(o).fig == fig then n = n + 1 end
  end
  return string.format('f%02d%s%s', fig, WAYS[fig][(n - 1) % #WAYS[fig] + 1], right and 'r' or '')
end
local function build(S)
  local key = ground_of(S)
  if ground_key ~= key then ground = lay_ground(S, key); ground_key = key end
  local cv, order = R.from(ground), {}
  for _i, u in ipairs(S.units) do if not u.gone and not F.kind(u).tall then order[#order + 1] = u end end
  for _i, u in ipairs(S.units) do              -- a building is drawn again only over somebody who stands behind it
    if F.kind(u).tall then
      local x, y = centre(u.c, u.r)
      local g = F.ground(S, u.c, u.r - 1)
      if u.r > 0 and (g == 'fog' or g == 'fire') then order[#order + 1] = u end
      for _j, o in ipairs(S.units) do
        if not o.gone and not F.kind(o).tall and depth(o) < depth(u) then
          local a, b = centre(o.c, o.r)
          if math.abs(a - x) < 66 and y - b < 84 then order[#order + 1] = u break end
        end
      end
    end
  end
  for i = 1, F.W * F.H do
    local g = S.ground[i]
    if g and (g.k == 'fire' or g.k == 'fog' and F.at(S, (i - 1) % F.W, (i - 1) // F.W)) then order[#order + 1] = { c = (i - 1) % F.W, r = (i - 1) // F.W, fire = g.k == 'fire', fog = g.k == 'fog', id = 0 } end
  end
  table.sort(order, function(a, b)              -- from the far corner to the near one
    local p, q = depth(a), depth(b)
    if p ~= q then return p < q end
    return (a.fire and 0 or a.fog and 2 or 1) < (b.fire and 0 or b.fog and 2 or 1)   -- they stand in front of a fire, and behind fog
  end)
  -- what they stand on says whose they are: white is yours, or somebody standing in for one of yours, black is theirs, gray is somebody who is nobody's
  for _i, u in ipairs(order) do
    if u.kind and not u.under then
      local k = F.kind(u)
      local base = (u.side == 1 or u.side == 3) and 'basew' or u.side == 2 and 'baseb' or k.person and 'baseg'
      if base then
        if k.low then base = base .. 'big' end
        local x, y = centre(u.c, u.r)
        local b, e = figure(base)
        R.stamp(cv, b, e, x - (k.low and 42 or 29), y - (k.low and 33 or 24))
      end
    end
  end
  for _i, u in ipairs(order) do
    local x, y = centre(u.c, u.r)
    if u.kind and F.kind(u).tall then house(cv, u.c, u.r)
    else
      local right = u.kind and not u.under and (u.side == 0 and u.kind == 'rock' and u.c > 2 or u.side ~= 0 and looks_right(S, u))
      local name = u.fire and 'f22' or u.fog and 'bank' or shape(S, u, right)
      local b, e = figure(name)
      if name:byte() == 121 then               -- y: these have 12 more on every side, and 14 above and below
        x, y = x - 57, y - 89
        R.stamp(cv, b, e, x, y)
        if Lk.worn and u.kind == 'you' then Lk.worn(cv, figure, F.kind(u).look, right, x, y) end
      else R.stamp(cv, b, e, x - 45, y - (u.fire and 82 or u.fog and 44 or 75)) end
    end
  end
  corner = U.look and R.edge(cv, BH - PH, PW, PH) or nil
  return R.bmp(cv)
end
G.build, G.shape = build, shape
local function stamp_of(S)                     -- what the picture depends on
  if memo.s then return memo.s end
  local k = { U.look or '', S.gver, Lk.worn and Lk.worn() or '' }
  for _i, u in ipairs(S.units) do if u.gone then k[#k + 1] = 'x' else k[#k + 1] = u.kind:sub(1, 3) .. u.c .. u.r .. (u.under and 'u' or '') end end
  memo.s = table.concat(k, '.')
  return memo.s
end
-- whoever is to act, looking out from behind the bone at the lower left. Nothing of the board lies there but water
local function portrait(gg, S, u)
  if not U.look or not corner then return end
  local b = U.band('me', G.BOTTOM - PH, PH, 0, PW)
  b:over(stamp_of(S), corner)
  Lk.small(b, u.kind, PX, G.BOTTOM - PH)
  b:draw(gg)
end
-- o: labels (the words over the foes), discs = { { x, y, n } }, me: whose portrait stands at the lower left
function G.picture(gg, S, o)
  o = o or {}
  if P.show(gg, 'plate', 'B' .. stamp_of(S), 0, BY, function() return build(S) end) then
    if o.me then portrait(gg, S, o.me) end       -- before the bars: one may reach a little way over it
    for _i, u in ipairs(S.units) do
      if F.up(u) and u.side == 1 then            -- a foe's life is under its word
        local x, y = centre(u.c, u.r)
        x, y = x - (hidden(S, u.c, u.r) and 14 or 0), y + BY + 18   -- at the feet, and to the left if somebody is in front
        gg:rect(x - 20, y - 2, 40, 10, WHITE); gg:rect(x - 18, y, 36, 6, { line_width = 1 })
        gg:rect(x - 18, y, math.max(1, floor(36 * u.hp / u.max + 0.5)), 6, { fill = true })
      end
    end
    if o.labels then draw_labels(gg, S) end
    for _i, d in ipairs(o.discs or {}) do disc(gg, d[1], d[2] + BY, d[3]) end
    return true
  end
  -- no pictures: letters on a grid
  for _i, u in ipairs(S.units) do
    if not u.gone then
      local x, y = centre(u.c, u.r)
      gg:rect(x - 28, y + BY - 18, 56, 36, WHITE); gg:rect(x - 28, y + BY - 18, 56, 36, { line_width = u.side == 1 and 3 or 1 })
      gg:text(x - 23, y + BY - 17, W.cap(F.kind(u).name:gsub('^the ', ''):gsub('^an? ', '')):sub(1, 4), { font = kit.font('small') })
      if u.side > 0 then gg:text(x - 23, y + BY - 3, tostring(floor(u.hp)), { font = kit.font('small') }) end
    end
  end
  return false
end
function G.free() spr, nspr = {}, 0; ground, ground_key, corner = nil, nil, nil; Rd.drop(); changed() end

------------------------------------------------------------------ marks drawn on top, by the host
-- a thick ring lying on the square, with white round it. It moves over a little when somebody's head is in the way
local INK = { fill = true }
local function flat(gg, x, y, dx, r, how) gg:circle(x - dx, y, r, how); gg:circle(x + dx, y, r, how); gg:rect(x - dx, y - r, 2 * dx + 1, 2 * r + 1, how) end
local function ring_at(S, q)
  local x, y = centre(q.c, q.r)
  if S and behind(q.c, q.r) then return x - 7, y + BY - 12 end
  if S and hidden(S, q.c, q.r) then return x - 6, y + BY - 4 end
  return x, y + BY
end
local function ring(gg, q, big, S)
  local x, y = ring_at(S, q)
  local r, dx = big and 17 or 13, 2
  -- what the player holds may reach over the next square. There, on clear ground, the ring is a line and wipes nothing out
  for _i, u in ipairs(S and not S.ground[F.key(q.c, q.r)] and S.units or {}) do
    if not u.gone and not u.under and u.kind and F.kind(u).look then
      local a, b = centre(u.c, u.r)
      if math.abs(x - a) < 64 and y - BY - b < 8 and y - BY - b > -96 then
        for s = -1, 1 do gg:circle(x + s, y, r + 1, { line_width = 4 }) end
        if q.harm and q.harm > 0 then gg:circle(x, y, 2, INK) end
        return
      end
    end
  end
  flat(gg, x, y, dx, r + 3, WHITE); flat(gg, x, y, dx, r, INK); flat(gg, x, y, dx, r - 4, WHITE)
  if q.harm and q.harm > 0 then gg:circle(x, y, 2, INK) end
end
G.ring = ring
local function brackets(gg, u)                 -- the four corners of the square
  local x, y = centre(u.c, u.r)
  y = y + BY
  local e, k = 0.455, 0.25
  for _i, q in ipairs({ { -1, -1 }, { 1, 1 }, { -1, 1 } }) do   -- not the far one: they are standing in front of it
    local p = {}
    for _j, m in ipairs({ { e - k, e }, { e, e }, { e, e - k } }) do
      local a, b = q[1] * m[1], q[2] * m[2]
      p[#p + 1] = floor(x + CX * a + RX * b + 0.5); p[#p + 1] = floor(y + CY * a + RY * b + 0.5)
    end
    gg:polyline(p, { line_width = 4 })
  end
end
G.brackets = brackets
-- an arrow over the board from one place to another, stopping at the feet of whoever is there. dots: what a foe means to do.
-- Without: where somebody will be moved to. white under it, so that it shows on the dark rings
local function pointer(gg, a, z, dots, land)
  local ax, ay = centre(a.c, a.r)
  local bx, by = centre(z.c, z.r)
  ay, by = ay + BY, by + BY
  local d = math.max(1, math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2))
  local ux, uy = (bx - ax) / d, (by - ay) / d
  local tip = land and d or d - 27
  local from = math.min(land and 26 or 40, tip - 15)
  local function pt(i, side) return floor(ax + ux * i - uy * side + 0.5), floor(ay + uy * i + ux * side + 0.5) end
  local function line(i, j, si, sj, w, c)
    local x, y = pt(i, si); local xx, yy = pt(j, sj)
    gg:line(x, y, xx, yy, c and { line_width = w, color = c } or { line_width = w })
  end
  if dots then for i = from, tip - 8, 14 do line(i, math.min(i + 7, tip - 3), 0, 0, 3) end
  elseif tip - from > 8 then line(from, tip - 4, 0, 0, 9, 0); line(from, tip - 4, 0, 0, 5) end
  for _i, w in ipairs({ 9, 5 }) do
    local c = w == 9 and 0 or nil
    line(tip - 13, tip, 9, 0, w, c); line(tip - 13, tip, -9, 0, w, c)
  end
end
G.pointer = pointer
local function footprints(gg, S, u, q)         -- the way somebody would walk, and the square they would stop on
  local x, y = centre(u.c, u.r)
  local l, left = F.way(S, u, q), 1
  for k, s in ipairs(l) do
    local xx, yy = centre(s.c, s.r)
    local d = math.sqrt((xx - x) ^ 2 + (yy - y) ^ 2)
    local ux, uy = (xx - x) / d, (yy - y) / d
    for i = k == 1 and 34 or 6, d - (k == #l and 26 or 6), 13 do
      left = -left
      local px, py = x + ux * i - uy * 5 * left, y + BY + uy * i + ux * 5 * left
      local ax, ay, bx, by = floor(px - ux * 3.5), floor(py - uy * 3.5), floor(px + ux * 3.5), floor(py + uy * 3.5)
      gg:line(ax, ay, bx, by, { line_width = 9, color = 0 }); gg:line(ax, ay, bx, by, { line_width = 5 })
    end
    x, y = xx, yy
  end
  ring(gg, q, true, S); brackets(gg, q)
end
local function oval(gg, u, w)
  local x, y = centre(u.c, u.r)
  local p = {}
  for i = 0, 24 do local a = (i / 24 * 1.5 - 0.25) * math.pi; p[#p + 1] = floor(x + 34 * math.cos(a) + 0.5); p[#p + 1] = floor(y + BY + 28 * math.sin(a) + 0.5) end
  gg:polyline(p, { line_width = w or 3 })
end
G.oval = oval

-- where a finger counts, last one first: a ring, then a body, nearest the eye first, then whatever square is under it.
-- list: { c, r, fn, ring = true, body = true }
local function touch(S, list)
  local sq = {}
  for _i, q in ipairs(list) do sq[F.key(q.c, q.r)] = q end
  U.hit(0, BY, 480, BH, function(x, y)
    local c, r = square_at(x, y - BY)
    local q = c and sq[F.key(c, r)]
    if not q then return false end
    return q.fn()
  end)
  table.sort(list, function(a, b) return depth(a) < depth(b) end)
  for _i, q in ipairs(list) do if q.body then local x, y = centre(q.c, q.r); U.hit(x - 19, y + BY - (q.low and 40 or 64), 38, (q.low and 40 or 64) + 18, q.fn) end end
  for _i, q in ipairs(list) do if q.ring then local x, y = ring_at(S, q); U.hit(x - 20, y - 18, 40, 36, q.fn) end end
end
G.touch = touch

------------------------------------------------------------------ a fight in play
-- mode: act, more, pick (a friend or a square), speak, foes (their turn), over
local function sel() return G.S.units[G.sel] end
local function tgt() local t = G.tgt and G.S.units[G.tgt]; return t and not t.gone and t or nil end
local function first_ready(S, after)
  local l = F.heroes(S)
  for i = 1, #l do if l[i].acts > 0 and l[i].id > (after or 0) then return l[i] end end
  for i = 1, #l do if l[i].acts > 0 then return l[i] end end
  return l[1]
end
local function aim()                           -- somebody sensible to point at: in reach, then nearest
  local S, u = G.S, sel()
  local t = tgt()
  if t and t.side == 2 and F.up(t) then return end
  G.tgt = nil
  local foes = F.foes(S)
  local best = {}
  for _i, f in ipairs(foes) do if F.can(S, u, F.kind(u).does[1], f) then best[#best + 1] = f end end
  local n = F.nearest(S, u, #best > 0 and best or foes)
  G.tgt = n and n.id or nil
end
-- the pictures that the first page of a fight is made of, one of each file: for P.ahead
function G.needs(def, look, party)      -- party: who is with you, when it is not everybody in def.units
  local l, foe, house = { look and look .. 'who' or 'slab' .. (def.slab or ''), 'basew' }, {}, def.rise
  local mine = {}
  for _i, q in ipairs(def.units) do
    local k = F.KIND[q[1]]
    if k and k.side ~= 1 and k.fig then foe[#foe + 1] = string.format('f%02d', k.fig) end
    if k and k.tall then house = true end
  end
  for _i, n in ipairs(party or { 'you' }) do
    local k = F.KIND[n]
    if k and k.look then mine[#mine + 1] = 'y' .. k.look; mine[#mine + 1] = 'y' .. k.look .. 'r' end
  end
  l[#l + 1] = foe[1]
  if look and def.slab then l[#l + 1] = look .. 'slab' .. def.slab end
  if next(def.ground or {}) then l[#l + 1] = 'g000' end
  if house then l[#l + 1] = 'w00' end
  for i = 2, #foe do l[#l + 1] = foe[i] end    -- those in one file with the first cost nothing
  for i, n in ipairs(mine) do table.insert(l, i, n) end   -- first: P.ahead unpacks them, and does not need their files any more
  return l
end
function G.begin(def, depth, seed, party)
  G.S = F.new(def, depth, seed, party)
  changed()
  G.def, G.mode, G.say, G.sure, G.events = def, 'act', nil, false, nil
  G.plan = nil
  G.time, G.since, G.taps, G.fresh = 0, H.now(), 0, true
  G.sel = first_ready(G.S).id
  G.tgt = nil
  aim()
  G.say = F.says(F.kind(sel()))
end
function G.sides()                              -- who is on your side in this one, by kind
  local o = {}
  for _i, u in ipairs(G.S.units) do if u.side == 1 then o[#o + 1] = u.kind end end
  return o
end
function G.save()
  if not G.S or G.S.lesson then return nil end
  local t = G.S
  t.time = floor(G.elapsed()); t.taps = G.taps; t.sel = G.sel
  return F.pack(t)
end
function G.resume(def, text)
  local S = F.unpack(text)
  if not S or S.v ~= 1 or not S.units or S.id ~= def.id then return false end
  for _i, u in ipairs(S.units) do if not F.KIND[u.kind] then return false end end
  S.log = S.log or {}
  F.map(S)
  changed()
  G.plan = nil
  G.S, G.def, G.mode, G.say, G.sure, G.events = S, def, S.over and 'over' or 'act', nil, false, nil
  G.time, G.since, G.taps, G.fresh = S.time or 0, H.now(), S.taps or 0, true
  local u = S.sel and S.units[S.sel]
  G.sel = u and F.up(u) and u.id or (first_ready(S) or S.units[1]).id
  G.tgt = nil
  if not S.over then aim() end
  if S.choose then G.wait() end
  return true
end
-- seconds of play, not counting long pauses
function G.elapsed() return (G.time or 0) end
local function tick()
  if G.plan then G.plan, G.say = nil, nil end  -- a walk that was only being shown
  local t = H.now(); G.time = (G.time or 0) + math.max(0, math.min(60, (t - (G.since or t)) / 1000)); G.since = t; G.taps = (G.taps or 0) + 1
end

-- r: the throw it came to, if there was one. It is shown as a die beside the words
local function finish_action(lines, r)
  local S = G.S
  changed()
  for _i, l in ipairs(W.notes(S, F.take_log(S))) do lines[#lines + 1] = l end
  if S.again then lines[#lines + 1] = 'That roll may be thrown again, once a fight.' end
  G.say, G.told, G.all, G.part = nil, nil, nil, 1
  if #lines > 0 then                           -- there are three small lines of room under a name. More than that gets the whole piece of bone
    local w = S.look and (r and 358 or 431) or r and 374 or 448      -- the bone is a little narrower than the page
    local function long() return #U.wrap(table.concat(lines, ' '), w, 'small') > 3 end
    local whole = lines[1]
    if r and S.look and long() then lines[1] = lines[1]:gsub('^%d+ and %d+ is (%d+), and', '%1, and') end      -- the die beside it says the rest
    if r and long() then lines[1] = W.short_roll(S.roll) end
    if long() then lines[1] = whole end        -- there is room for the sum as well, then
    G.all = table.concat(lines, ' ')
    if long() then G.told = G.all else G.say = G.all end
  end
  G.die = r and { d = r.d, say = G.say, told = G.told, how = r.twenty and 2 or r.one and 3 or 0 } or nil
  G.sure = false
  G.mode = G.told and 'told' or 'act'
  if S.over then
    G.mode = 'last'                             -- the board as it ended, and what ended it
    if G.ended then G.ended() end
    return
  end
  if not F.up(sel()) or (sel().acts < 1 and not S.again) then
    local n = first_ready(S, G.sel)
    if n and n.acts > 0 then G.sel = n.id end
  end
  aim()
end
G.finish = finish_action                       -- the tests say everything that can be said
-- it has landed, and there is something to choose before anything else is done. S.choose is kept with the fight, so it can wait
local function ask_which(lines)
  local S = G.S
  changed()
  for _i, l in ipairs(W.notes(S, F.take_log(S))) do lines[#lines + 1] = l end
  G.sel, G.tgt = S.choose.u, S.choose.t
  G.mode, G.sure, G.told, G.say = 'choose', false, nil, table.concat(lines, ' ')
  local r = S.roll
  G.die = r and #lines > 0 and { d = r.d, say = G.say, how = r.twenty and 2 or r.one and 3 or 0 } or nil
end
function G.wait() ask_which({}) end
local function did(name, t)                    -- a skill, at t
  local S, u = G.S, sel()
  F.take_log(S)
  if not F.act(S, u, name, t) then return false end
  local lines = {}
  if S.roll then lines[1] = W.roll(S.roll); lines[2] = W.twist(S, S.roll) end
  if S.choose then return ask_which(lines) end
  finish_action(lines, S.roll)
end
local function fits_three(s) return #U.wrap(s, U.look and 431 or 448, 'small') <= 3 end
local function plan_says(S, u, t, name, q)     -- what the second tap will do
  local s, you, n = F.SKILL[name], u.kind == 'you', #F.way(S, u, q)
  local a = W.cap(W.name(u)) .. (you and ' walk ' or ' walks ') .. n .. (n == 1 and ' square' or ' squares') .. ' first, then ' .. s.name .. ', ' .. F.odds(S, u, t, s.attr, s) .. ' in 20.'
  local went, _land, how
  if not s.choice then went, _land, how = F.would(S, u, name, t, q) end
  local b = went and ' If it lands, they are ' .. (how == 'shoves' and 'shoved ' or how == 'throws' and 'thrown ' or 'dragged ') .. went .. (went == 1 and ' square.' or ' squares.') or ''
  local on_a_button = false
  for _i, d in ipairs(F.kind(u).does) do on_a_button = on_a_button or d == name end
  local z = on_a_button and ' Tap ' .. s.name .. ' again to do it.' or ' Tap the ring to do it.'
  for _i, l in ipairs({ a .. b .. ' That is both actions.' .. z, a .. b .. z }) do if fits_three(l) then return l end end
  return a .. z
end
local function press(name)                     -- a skill button
  local shown = G.plan
  tick()
  local S, u, s = G.S, sel(), F.SKILL[name]
  if u.lost and u.lost[name] then G.say = s.name .. ' is hanging on a post. Take it down to have it back: stand beside the post, tap it, and tap Take down.' return end
  if s.on == 'self' then return did(name) end
  if s.on == 'square' then
    local l = {}
    for i = 1, F.W * F.H do
      local q = { c = (i - 1) % F.W, r = (i - 1) // F.W }
      if F.can(S, u, name, q) then l[#l + 1] = q end
    end
    if #l == 0 then local _ok, why = F.can(S, u, name, { c = u.c, r = u.r }); G.say = u.acts < s.cost and 'No actions.' or why == 'No Breath' and 'No Breath.' or s.none or 'There is nowhere near enough for that.' return end
    G.mode, G.pick = 'pick', { list = l, ask = s.ask, go = function(q) did(name, q) end }
    return
  end
  if s.on == 'friend' or s.on == 'any' or s.on == 'other' then
    local l = {}
    for _i, t in ipairs(S.units) do if F.can(S, u, name, t) then l[#l + 1] = t end end
    if #l == 0 then G.say = 'Nobody near enough needs that.' return end
    if s.on == 'any' and tgt() and F.can(S, u, name, tgt()) and #l == 1 then return did(name, tgt()) end
    G.mode, G.pick = 'pick', { list = l, ask = s.name .. ': who? Tap one of the rings.' .. (s.moves and ' The arrows show where they would be moved to.' or ''), skill = s.moves and name, go = function(q) did(name, q) end }
    return
  end
  local t = tgt()
  if not t then return false end
  if F.can(S, u, name, t) then return did(name, t) end
  -- too far, but a walk would do it. The first tap shows the way, the second goes
  local q = F.first_to(S, u, name, t)
  if q then
    if not (shown and shown.name == name and shown.u == u.id and shown.t == t.id) then
      G.plan = { name = name, u = u.id, t = t.id, q = q }
      G.say = plan_says(S, u, t, name, q)
      return
    end
    F.take_log(S)
    F.move(S, u, q)
    if F.up(u) and F.can(S, u, name, t) then return did(name, t) end
    return finish_action({})
  end
  local _ok, why = F.can(S, u, name, t)
  G.say = why .. '.'
end
local function under_button(name, room)        -- the small line on a skill button, however long it is
  local S, u, s, t = G.S, sel(), F.SKILL[name], tgt()
  local function first(l)                      -- the fullest of them that there is room for
    for i = 1, #l - 1 do if kit.width(kit.font('small'), l[i]) <= room then return l[i] end end
    return l[#l]
  end
  if u.lost and u.lost[name] then return 'On a post' end
  if u.acts < 1 then return 'No actions' end
  if s.on ~= 'foe' then
    if s.breath and (u.breath or 0) < F.breath(u, s) then return 'No Breath' end
    if s.once and u.once and u.once[name] then return 'Done' end
    if s.on == 'self' and s.ok then local ok, why = s.ok(S, u); if not ok then return why end end
    if s.lit and u.dark then return 'Covered' end
    if name == 'haul' then return first({ 'Drags, no roll', 'Drags' }) end
    return s.less and F.has(u, s.less) and 'Breath ' .. F.breath(u, s) or s.sub or ''
  end
  if not t or t.side ~= 2 then return 'Nobody' end
  local ok, why = F.can(S, u, name, t)
  if ok and not s.attr then return 'No roll' end
  if ok then
    local o = F.odds(S, u, t, s.attr, s)
    local n = s.harm and F.span(F.range(S, u, s, t))
    local seen = F.foretold(S, u, name, t)         -- somebody has looked at the die already
    if seen then return n and first({ seen .. ', ' .. n, seen }) or seen end
    if F.sure(S, u, s) then return n and first({ 'Sure, ' .. n, 'Cannot miss' }) or 'Cannot miss' end
    local went, _land, how
    if not s.choice then went, _land, how = F.would(S, u, name, t) end
    return went and first({ o .. ' in 20, ' .. how, o .. ', ' .. how, o .. ', ' .. how:gsub('s$', '') }) or n and first({ o .. ' in 20, ' .. n, o .. ' in 20' }) or o .. ' in 20'
  end
  if F.first_to(S, u, name, t) then return G.plan and G.plan.name == name and 'Tap again' or 'Walk first' end
  return why
end
-- what is said instead when the reader's letters make it too wide for the bone. His photo of 26 December 2026 had one over the edge
local LESS = { ['No actions'] = 'Next turn', ['Cannot miss'] = 'Sure hit', ['No Breath'] = 'Winded', ['Out of reach'] = 'Too far', ['No friend by it'] = 'No friend', ['Not a friend'] = 'No friend',
  ['None in brine'] = 'No brine', ['Not in brine'] = 'No brine', ['No way there'] = 'No way', ['Nothing on it'] = 'Nothing', ['Nobody near'] = 'Nobody', ['On your side'] = 'A friend', ['Once a fight'] = 'Just once',
  ['Not this one'] = 'Not them', ['Two actions'] = 'Needs two', ['Both actions'] = 'Needs two', ['Gone under'] = 'Under', ['Beside you'] = 'Too near', ['The next one lands'] = 'Next hits', ['Guard, unmoved'] = 'Guard', ['More Guard'] = 'Guard',
  ['You and a friend'] = 'With a friend', ['Foes roll 3 worse'] = 'Foes 3 worse', ['Keeps foes off'] = 'Bars foes', ['Three squares'] = '3 squares', ['Gives an action'] = '1 action',
  ['Shoves, no roll'] = 'Shoves', ['Drags, no roll'] = 'Drags', ['Heard one'] = 'Lied to' }
local function under(name, room)
  local s = under_button(name, room)
  if kit.width(kit.font('small'), s) > room then s = LESS[s] or s:find(', 1 Salt', 1, true) and (room > 120 and s:gsub('1 Salt', 'Salt') or 'Costs Salt') or s end
  if kit.width(kit.font('small'), s) > room + 4 then G.long = s end      -- the tests look at this
  return s
end
local function describe(t)                     -- what is known of the one you are looking at
  local S, k = G.S, F.kind(t)
  if t.side == 0 then
    if k.says_of then return k.says_of(S, t) end
    if F.kind(t).take then return t.has and F.SKILL[t.has].name .. ' is hanging on it. It came off ' .. W.name(S.units[t.of]) .. '. Anybody who stands beside it can take it down.' or 'A post, with nothing on it yet.' end
    if t.kind == 'barrel' then return 'A barrel of lamp oil. Stand beside it and push, and it goes over.' end
    return W.cap(k.name) .. '. ' .. (k.there or 'It is in the way.')
  end
  return W.cap(W.name(t)) .. ', ' .. floor(t.hp) .. ' of ' .. t.max .. '. ' .. W.means(S, t, intent(S, t)) .. (k.wrapped and ' Nothing hurts it yet.' or '')
end
local function end_turn()
  tick()
  local S = G.S
  local left = 0
  for _i, u in ipairs(F.heroes(S)) do left = left + u.acts end
  if left > 1 and not G.sure then G.sure = true; G.say = 'You have ' .. left .. ' actions left between you. Tap Done again to let them go.' return end
  G.sure = false
  local ev = F.their_turn(S, true)
  changed()
  G.events = {}
  local n, people = 0, bodies(S)
  for _i, e in ipairs(ev) do
    local text = W.event(S, e)
    if text ~= '' then
      n = n + 1
      local x, y
      if e.f then
        local at = S.units[e.f].gone and e.from or e.to
        local cx, cy = centre(at.c, at.r)
        local cost
        for k, d in ipairs({ { -32, -48 }, { 32, -48 }, { -32, -20 }, { 32, -20 }, { 0, -74 }, { -30, 14 }, { 30, 14 }, { 0, 24 } }) do
          local xx, yy = math.max(15, math.min(464, cx + d[1])), math.max(15, math.min(BH - 15, cy + d[2]))
          local v = k
          for i = 1, n - 1 do local q = G.events[i]; if q.x and math.abs(q.x - xx) < 32 and math.abs(q.y - yy) < 32 then v = v + 50 end end
          for _j, q in ipairs(people) do   -- a face matters more than a coat
            if xx + 13 > q[1] and xx - 13 < q[3] and yy + BY + 13 > q[2] and yy + BY - 13 < q[4] then v = v + (yy + BY - 13 < q[2] + 20 and 14 or 5) end
          end
          if not cost or v < cost then x, y, cost = xx, yy, v end
        end
      end
      G.events[n] = { n = n, text = text, x = x, y = y, from = e.from, to = e.to, f = e.f, d = e.d, t = e.t, hurt = e.n or 0, now = e.now }
    end
  end
  G.mode, G.leaf, G.say = 'foes', 1, nil
  G.step = G.steps and n > 0 and 1 or nil      -- G.steps: they are shown one by one. A setting, kept by the app
  if S.over and G.ended then G.ended() end
end
G.end_turn = end_turn

------------------------------------------------------------------ reading, in the middle of it all: nothing is spent
local function read(at)
  local p, s = G.plan, G.say
  tick(); G.plan, G.say = p, s
  G.was, G.mode = G.mode, 'read'; Rd.open(at)
end
local function read_on() if Rd.at and Rd.at.from then Rd.at = Rd.at.from; Rd.laid = nil else G.mode = G.was or 'act'; Rd.drop() end end
local function about(u) return read({ skill = F.kind(u).does[1], u = u }) end
G.about = about
-- the last buttons to be drawn can be held as well as tapped. list: a function or false for each
local function hold_buttons(list)
  local n = #U.hits - #list
  for i, fn in ipairs(list) do local q = U.hits[n + i]; if fn then U.held(q[1], q[2], q[3], q[4], fn) end end
end
-- anybody on the board, or what they are standing on
local function hold_board(S)
  U.held(0, BY, 480, BH, function(x, y)
    local best, near
    for _i, o in ipairs(S.units) do
      if not o.gone then
        local cx, cy = centre(o.c, o.r)
        local tall = (o.under or o.side == 0 or F.kind(o).low) and 40 or 64
        if x >= cx - 19 and x < cx + 19 and y - BY >= cy - tall and y - BY < cy + 18 and (not near or depth(o) > near) then best, near = o, depth(o) end
      end
    end
    local c, r = square_at(x, y - BY)
    best = best or c and F.at(S, c, r)
    if best and best.side >= 2 then return read({ foe = best }) end
    if best and best.side == 1 then return about(best) end
    if best and Rd.text('f.' .. best.kind) ~= '' then return read({ term = 'f.' .. best.kind }) end
    if best and F.kind(best).push then return read({ term = 's.push' }) end
    if best and F.kind(best).take then return read({ term = F.kind(best).term or 's.takedown' }) end
    if best and F.kind(best).tall then return read({ term = 't.wall' }) end
    local k = c and F.ground(S, c, r)
    if not best and k then return read({ term = 't.' .. k }) end
    return false
  end)
end

------------------------------------------------------------------ the panels
local TOP = BY + BH                            -- 454
-- nothing is ever cut off: what does not fit even in small letters ends in a word that can be tapped, and is then told in full
local function fit(gg, x, y, w, h, s)          -- body text at your size, or smaller if it must
  local size = U.size
  local l = U.wrap(s, w, size)
  if #l * U.pitch(size) > h then size = 'small'; l = U.wrap(s, w, size) end
  local pitch = #l * U.pitch(size) > h and 22 or U.pitch(size)
  if #l * pitch > h then
    G.lost = s                                   -- the tests look at this
    local n, f = h // pitch, kit.font(size)
    l = { table.unpack(l, 1, n) }                -- the wrapped lines are kept, so not in place
    while l[n]:find(' ') and kit.width(f, l[n] .. ' \u{2026} more') > w do l[n] = l[n]:gsub(' [^ ]*$', '') end
    l[n] = l[n] .. ' \u{2026} more'
    U.hit(x, y, w, h, function() tick(); G.told, G.part, G.mode = s, 1, 'told' end)
  end
  for i, t in ipairs(l) do if i * pitch <= h then gg:text(x, y + (pitch - kit.line_h(size)) // 2, t, { font = kit.font(size) }) end y = y + pitch end
end
local function panel(gg, h)
  if U.look then return Lk.big('panel', TOP, 1) end
  local b = U.band('panel', TOP, 800 - TOP); b:rect(0, TOP, 480, 3); return b
end
local SM = 'small'

-- one thing to know a round, while there is still something to learn
local HINTS = { 'Tap a ring to walk, a foe to look at it.', 'Hold a finger on anything to read about it.', 'Tap a friend to act with them next.', 'You can talk to most of them, from 3 squares.' }
-- what the buttons of a turn say and do, and what can be read about each
local function skill_buttons(S, u, t)
  local k, names, holds = F.kind(u), {}, {}
  for i, n in ipairs(k.does) do
    local title = F.SKILL[n].name
    names[i] = { title, function() return press(n) end, G.plan and G.plan.name == n, 1, under(n, not U.look and 138 or (R.width(26, title) or 90) <= 100 and 100 or 146), n }
  end
  if S.again and S.again.u == u.id then
    names[1] = { 'Roll again', function() tick(); F.take_log(S); F.again(S); if S.choose then return ask_which({ W.roll(S.roll), W.twist(S, S.roll) }) end finish_action({ W.roll(S.roll), W.twist(S, S.roll) }, S.roll) end, true, 1, 'Once a fight', k.does[1] }
  elseif t and t.side == 0 and F.hand(S, t) then
    local ok, why = F.can_push(S, u, t)
    names[1] = { F.hand(S, t), function() tick(); F.take_log(S); if F.push(S, u, t) then G.tgt = nil; finish_action({}) else G.say = why .. '.' end end, true, 1, ok and (F.would(S, u, 'push', t) and 'Shoves, no roll' or 'No roll') or why, 'push' }
  end
  for i, n in ipairs(k.does) do holds[i] = function() return read(names[i][1] == 'Push' and { term = 's.push' } or names[i][1] == 'Take down' and { term = 's.takedown' } or t and t.side == 0 and i == 1 and F.kind(t).term and { term = F.kind(t).term } or { skill = n, u = u }) end end
  return names, holds
end
local function other_buttons(S, u, t)
  local k = F.kind(u)
  local br = F.SKILL[k.breaker]
  local full, used = F.swell_full(u), F.spent(u)
  local climb = S.out and u.c == S.out.c and u.r == S.out.r and F.up(u)
  return {
    { full and br.name or 'Swell ' .. (used and 'spent' or (u.swell or 0) .. ' of 6'), function()
      if full then return press(k.breaker) end
      tick(); G.say = used and 'That was the last for this fight.' or 'It fills when you are hurt, when a friend goes under, and by your trade. At 6: ' .. F.tell(k, br.gives) .. '.'
    end, full, 1.3 },
    climb and { 'Go up', function()
      tick()
      if F.can_climb(S, u) then F.take_log(S); F.climb(S, u); G.tgt = nil; finish_action({}) else local _ok, why = F.can_climb(S, u); G.say = why == 'Held' and 'You are held, and cannot go up.' or 'Going up the stair takes both actions. Stand here, and go up next turn.' end
    end, F.can_climb(S, u), 1.15 } or { t and F.can_speak(S, u, t) and 'Talk, more' or F.kind(u).more and 'Craft' or 'More', function() tick(); G.mode, G.list_of = 'more', nil end, false, 1.15 },
    { 'Done', end_turn, S.over ~= nil or first_ready(S) == nil or first_ready(S).acts < 1 } }, full
end
-- your turn in the bone look: the bone is stored with its background in three strips, and only the marks are cut here
local function bone_act(gg, S, u, t, others, turn_to)
  local k, night = F.kind(u), U.look == 'n'
  local b = U.band('who', TOP, 124)
  b:under({ Lk.s('who', 0, 124) })
  b:write(26, 28, TOP + 39, k.title)
  local ask = 28 + (R.width(26, k.title) or 100) + 20
  local x = Lk.tally(b, ask + 20, TOP + 22, u.hp, u.max)
  local die = G.die and G.say and G.die.say == G.say and G.die.d
  if die then b:die(27, TOP + 50, die, G.die.how) end
  b:draw(gg)
  gg:circle(ask, TOP + 31, 12, { line_width = 2 })
  gg:text(ask - kit.width(kit.font(SM), '?') // 2, TOP + 21, '?', { font = kit.font(SM) })
  U.hit(ask - 26, TOP + 8, 52, 42, function() return about(u) end)
  U.hit(0, TOP - PH, PW, PH, function() return about(u) end)      -- and so does the portrait
  for i = 1, 2 do Lk.bead(gg, 426 + (i - 1) * 23, TOP + 31, 9, i <= u.acts) end
  local hp = tostring(floor(u.hp))             -- as much of it as there is room for
  for _i, l in ipairs({ hp .. (u.breath and ', Breath ' .. u.breath or '') .. (u.held and ', held' or ''), hp .. (u.held and ', held' or ''), hp }) do
    if x + 10 + kit.width(kit.font(SM), l) <= 412 then U.line(gg, x + 10, TOP + 18, l, SM); break end
  end
  fit(gg, die and 98 or 25, TOP + 46, die and 358 or 431, 68, G.say or (t and describe(t)) or '')
  -- what they can do
  b = U.band('panel', TOP + 124, 124)
  b:under({ Lk.s('skl', 0, 124) })
  local names, holds = skill_buttons(S, u, t)
  for i, q in ipairs(names) do
    local at = 10 + (i - 1) * 155
    if q[3] then Lk.mark(b, at, 584, 150, 60) end
    local w = R.width(26, q[1]) or 90
    if w <= 100 then b:stamp('i' .. q[6], at + 8, 594); b:write(26, at + 44, 611, q[1], 'c', 102) else b:write(26, at, 611, q[1], 'c', 150) end
    U.hit(at, 578, 150, 70, q[2])
  end
  hold_buttons(holds)
  local rest, full = other_buttons(S, u, t)
  if full then b:rect(20, 658, 150, 2); b:rect(20, 689, 142, 2); b:write(26, 12, 682, rest[1][1], 'c', 172)
  elseif F.spent(u) then b:write(26, 24, 682, rest[1][1])
  else
    b:write(26, 17, 682, 'Swell')
    for i = 1, 6 do if i > 1 then b:stamp('sw' .. i .. 'g', 10, 650) end if i <= (u.swell or 0) then b:stamp('sw' .. i, 10, 650) end end
  end
  b:write(26, 212, 682, rest[2][1], 'c', 142); b:write(26, 362, 682, rest[3][1], 'c', 108)
  if rest[3][3] then Lk.mark(b, 362, 652, 108, 42) end
  for i, q in ipairs({ { 6, 200 }, { 208, 150 }, { 360, 116 } }) do U.hit(q[1], 649, q[2], 50, rest[i][2]) end
  hold_buttons({ function() return read({ skill = k.breaker, u = u }) end, false, false })
  b:draw(gg)
  for i, q in ipairs(names) do local at = 10 + (i - 1) * 155; if (R.width(26, q[1]) or 90) <= 100 then U.mid(gg, at + 44, 616, 102, q[5], SM) else U.mid(gg, at, 616, 150, q[5], SM) end end
  -- the others, by their masks
  b = U.band('party', TOP + 248, 98)
  b:under({ Lk.s(#others < 3 and 'pty' .. math.max(1, #others) or 'pty', 0, 98) })
  for i, o in ipairs(others) do
    local name = F.kind(o).title                -- in the letters of the book; a long one leaves off its Mrs
    if (R.width(24, name) or 0) > 82 then name = name:gsub('^%u%l+ ', '') end
    if (R.width(24, name) or 0) > 82 then G.long = name end
    b:write(24, 157 * (i - 1) + 73, 757, name)
    Lk.small(b, o.kind, 157 * (i - 1) - 2, 713); U.hit(157 * (i - 1), 702, 157, 98, function() return turn_to(o) end)
  end
  b:draw(gg)
  for i, o in ipairs(others) do
    local at = 157 * (i - 1)
    U.line(gg, at + 74, 763, o.under and 'Under, ' .. o.under or floor(o.hp) .. ' of ' .. o.max, SM)
    for q = 1, 2 do Lk.bead(gg, at + 118 + q * 18, 724, 7, q <= o.acts, night) end
  end
end
local function draw_act(gg)
  local S, u, t = G.S, sel(), tgt()
  -- on the board: where you can walk, who you are, who you are looking at
  local walk = u.acts > 0 and reach(S, u) or {}
  local p = G.plan
  if p and (p.u ~= u.id or not t or p.t ~= t.id) then p = nil end
  if not p then for _i, q in ipairs(walk) do ring(gg, q, false, S) end end
  if t then
    oval(gg, t)
    if p then                                  -- the way there, and where the other one ends up
      footprints(gg, S, u, p.q)
      local went, land = F.would(S, u, p.name, t, p.q)
      if went and not F.SKILL[p.name].choice then pointer(gg, t, land, false, true) end
    elseif t.side == 2 then
      local it = intent(S, t)
      if it.t and it.n then pointer(gg, t, F.lands_on(S, it), true) end
    end
  end
  local eye = F.LOOKS and F.LOOKS(S, u)        -- in some fights it matters who is looking at what
  if eye and not p then pointer(gg, u, eye, true) end
  brackets(gg, u)
  local spots = {}
  for _i, q in ipairs(walk) do                 -- while a walk is being shown its ring goes, and any other square leaves it
    spots[#spots + 1] = { c = q.c, r = q.r, ring = not p or q.c == p.q.c and q.r == p.q.r, fn = function()
      if p then if q.c == p.q.c and q.r == p.q.r then return press(p.name) end tick() return end
      tick(); F.take_log(S); F.move(S, u, q); finish_action({})
    end }
  end
  for _i, o in ipairs(S.units) do
    if not o.gone then
      spots[#spots + 1] = { c = o.c, r = o.r, body = true, low = o.under or o.side == 0 or F.kind(o).low, fn = function()
        tick(); G.sure = false
        if o.side == 1 then
          if o.under then G.say = W.cap(W.name(o)) .. (o.kind == 'you' and ' have ' or ' has ') .. o.under .. (o.under == 1 and ' round left.' or ' rounds left.') .. ' Reach them with a bandage, or steady them.' return end
          if o.id == G.sel then return false end
          G.sel = o.id; G.say = S.round <= 2 and F.says(F.kind(o)) or nil; aim()
        else G.tgt = o.id; G.say = describe(o) end
      end }
    end
  end
  touch(S, spots)
  hold_board(S)
  local others, n = {}, 0
  for _i, o in ipairs(S.units) do if o.side == 1 and o.id ~= u.id and o.gone == nil then n = n + 1; others[n] = o end end
  local function turn_to(o)                    -- somebody else is to act
    tick(); G.sure = false
    if o.under then G.say = W.cap(W.name(o)) .. (o.kind == 'you' and ' have ' or ' has ') .. o.under .. (o.under == 1 and ' round left.' or ' rounds left.') return end
    G.sel = o.id; G.say = S.round <= 2 and F.says(F.kind(o)) or nil; aim()
  end
  if U.look then return bone_act(gg, S, u, t, others, turn_to) end
  local b, k = U.band('who', TOP, 38), F.kind(u)
  b:rect(0, TOP, 480, 3); b:write(26, 16, TOP + 30, k.title)
  b:draw(gg)
  local ask = 16 + (R.width(26, k.title) or kit.width(kit.font('medium'), k.title)) + 22   -- a question mark: what they can do
  gg:circle(ask, TOP + 22, 12, { line_width = 2 })
  gg:text(ask - kit.width(kit.font(SM), '?') // 2, TOP + 12, '?', { font = kit.font(SM) })
  U.hit(ask - 26, TOP + 3, 52, 37, function() return about(u) end)
  for i = 1, 2 do gg:circle(436 + (i - 1) * 22, TOP + 22, 8, i <= u.acts and { fill = true } or { line_width = 2 }) end
  b = U.band('panel', TOP + 106, 125)
  local names, holds = skill_buttons(S, u, t)
  local subs = U.buttons(b, names, TOP + 108, 56, 12, 456, 8)
  hold_buttons(holds)
  local rest, full = other_buttons(S, u, t)
  rest[1][4] = full and 1.5 or 1.3
  U.buttons(b, rest, TOP + 172, 48, 12, 456, 8)
  hold_buttons({ function() return read({ skill = k.breaker, u = u }) end, false, false })
  b:rect(12, TOP + 230, 456, 1)
  for i, o in ipairs(others) do U.hit(12 + (i - 1) * 156, TOP + 232, 152, 66, function() return turn_to(o) end) end
  b:draw(gg)
  local state = floor(u.hp) .. ' of ' .. u.max .. (u.breath and ', Breath ' .. u.breath or '') .. (u.held and ', held' or '')
  if kit.width(kit.font(SM), 'Life ' .. state) < 420 - ask - 16 then state = 'Life ' .. state end
  U.right(gg, 420, TOP + 9, state, SM)
  if G.die and G.say and G.die.say == G.say then
    local d = U.band('die', TOP + 40, 64, 14, 72)
    d:die(15, TOP + 41, G.die.d, G.die.how); d:draw(gg)
    fit(gg, 90, TOP + 40, 374, 66, G.say)
  else fit(gg, 16, TOP + 40, 448, 66, G.say or (t and describe(t)) or '') end
  U.subs(gg, subs)
  for i, o in ipairs(others) do
    local x = 14 + (i - 1) * 156
    U.line(gg, x, TOP + 237, F.kind(o).title, SM)
    for q = 1, o.acts do gg:circle(x + 109 + q * 16, TOP + 251, 6, { fill = true }) end
    U.line(gg, x, TOP + 263, o.under and 'Under, ' .. o.under or floor(o.hp) .. ' of ' .. o.max, SM)
  end
  local hint = HINTS[S.round]
  if hint then U.mid(gg, 0, TOP + 296, 480, hint, SM) end
end

-- a list in place of the panel: { { text, sub, fn }, .. }
local function draw_list(gg, title, rows, back)
  if G.list_of ~= title then G.list_of, G.list_leaf = title, 1 end
  local b = panel(gg)
  local look = U.look
  local x0, x1, last = look and 30 or 20, look and 450 or 460, look and Lk.IN[3] or 800 - 58
  b:write(26, look and 28 or 16, TOP + (look and 44 or 30), title)
  local y, h = TOP + (look and 54 or 42), 0
  for i, r in ipairs(rows) do r.l = U.wrap(r[1], r[2] and x1 - x0 - math.max(130, kit.width(kit.font(SM), U.q(r[2])) + 14) or x1 - x0, SM); r.h = math.max(44, #r.l * 24 + 10); h = h + r.h end
  local leaves, at = 1, y                      -- more than there is room for goes on another leaf
  for _i, r in ipairs(rows) do if at + r.h > last then leaves, at = leaves + 1, y end r.leaf = leaves; at = at + r.h end
  if G.list_leaf > leaves then G.list_leaf = 1 end
  for i, r in ipairs(rows) do
    if r.leaf == G.list_leaf then
      r.y = y
      if rows[i + 1] and rows[i + 1].leaf == r.leaf then b:rect(x0 - 4, y + r.h - 1, x1 - x0 + 8, 1) end
      if r[3] then U.hit(0, y, 480, r.h, r[3]) end
      if r[4] then U.held(0, y, 480, r.h, function() return read({ term = r[4] }) end) end
      y = y + r.h
    end
  end
  local out = { { 'Back', back or function() G.mode = 'act' end } }
  if leaves > 1 then out[2] = { G.list_leaf < leaves and 'Go on' or 'The start', function() tick(); G.list_leaf = G.list_leaf % leaves + 1 end, G.list_leaf < leaves } end
  if look then Lk.foot(b, out) else U.buttons(b, out, 800 - 54, 46) end
  b:draw(gg)
  for _i, r in ipairs(rows) do
    if r.y then
      for i, t in ipairs(r.l) do U.line(gg, x0, r.y + (r.h - #r.l * 24) // 2 - 1 + (i - 1) * 24, t, SM) end
      if r[2] then U.right(gg, x1, r.y + r.h // 2 - 13, r[2], SM) end
    end
  end
end
-- the reader's own keyboard. The fight waits as it is
function G.type(title, fn)
  local ok, e = pcall(function()
    ctx.input:text({ title = title, text = '' }, function(_c, s)
      s = tostring(s or ''):gsub('[%c|{}=]', ' '):gsub('^ +', ''):gsub(' +$', ''):sub(1, 60)
      if s ~= '' then fn(s); H.dirty = true; H.refresh(true) end
    end)
  end)
  if not ok then H.err = 'keyboard ' .. tostring(e) end
end
local function draw_more(gg)
  local S, u, t = G.S, sel(), tgt()
  local rows = {}
  local function add(text, sub, fn, term) rows[#rows + 1] = { text, sub, fn, term } end
  local function squares(item, ask)
    local l = {}
    for r = 0, F.H - 1 do for c = 0, F.W - 1 do local q = { c = c, r = r }; if F.can_use(S, u, item, q) then l[#l + 1] = q end end end
    G.mode, G.pick = 'pick', { list = l, ask = ask, go = function(q) F.take_log(S); F.use(S, u, item, q); finish_action({}) end }
  end
  if #Al.NAMES > 0 or G.names then
    local ok, why = Al.can(S, u)
    local function say(s)                      -- what was typed, or a name that has been kept for you
      if not G.S or G.S ~= S or not Al.can(S, sel()) then return end
      tick(); F.take_log(S)
      local key, x, name = Al.say(S, sel(), s)
      local line = key and W.pick(S, key, { U = sel(), T = key:match('^aloud%.[sf]') and x or nil, F = x }) or 'Nobody answers.'
      if name and key ~= 'aloud.again' and G.heard then G.heard(name) end
      local came = key and (name and key ~= 'aloud.again' or key:sub(1, 6) == 'truth.')
      finish_action({ line })
      G.told = G.all                           -- a name that was answered has the page to itself for a moment, with all that came of it
      if came then G.say = nil; if G.mode == 'act' then G.mode = 'told' end end
    end
    add('Say a name aloud', ok and 'You type it' or why, ok and function() tick(); G.type('Say which name?', say) end or nil, 's.aloud')
    for _i, q in ipairs(Al.NAMES) do
      if G.names and G.names(q[1], S) and not (S.called and S.called[q[1]]) then add('Say: ' .. q[2], ok and 'Kept for you' or why, ok and function() say(q[2]) end or nil, 's.aloud') end
    end
  end
  local k = F.kind(u)
  if k.more and #k.more > 0 then
    add('Craft and callings', #k.more .. (#k.more == 1 and ' thing' or ' things'), function() tick(); G.mode = 'craft' end)
  end
  if t and t.side == 2 then
    local ok, why = F.can_speak(S, u, t)
    add('Speak to ' .. W.name(t), ok and #F.lines(S, u, t) .. ' things to say' or why, ok and function() tick(); G.mode = 'speak' end or nil, 's.speak')
  end
  for _i, o in ipairs(S.units) do
    if not o.gone and o.id ~= u.id and F.dist(o, u) == 1 then
      local ok = F.can_push(S, u, o)
      if ok and F.kind(o).take then add(F.hand(S, o) .. ' ' .. (o.has and F.SKILL[o.has] and F.SKILL[o.has].name or W.name(o)), 'No roll', function() tick(); F.take_log(S); F.push(S, u, o); finish_action({}) end, not o.has and F.kind(o).term or 's.takedown')
      elseif ok then add('Push ' .. W.name(o), 'One square, no roll', function() tick(); F.take_log(S); F.push(S, u, o); finish_action({}) end, 's.push') end
    end
  end
  for _i, it in ipairs({ 'bandage', 'pitch' }) do
    local best
    for _k, o in ipairs(S.units) do if F.can_use(S, u, it, o) and (not best or o.hp < best.hp) then best = o end end
    if best then add(F.ITEM[it].name .. ' for ' .. W.name(best), S.bag[it] .. ' left', function() tick(); F.take_log(S); F.use(S, u, it, best); finish_action({}) end, 's.' .. it) end
  end
  if (S.bag.oil or 0) > 0 then add('Break a flask of oil', u.acts > 0 and S.bag.oil .. ' left' or 'No actions', u.acts > 0 and function() tick(); squares('oil', 'Where? Oil carries fire, and nobody keeps their feet on it.') end or nil, 's.oil') end
  if (S.bag.salt or 0) > 0 then add('Spill a bag of salt', u.acts > 0 and S.bag.salt .. ' left' or 'No actions', u.acts > 0 and function() tick(); squares('salt', 'Where? Salt puts out fire, and the drowned will not cross it.') end or nil, 's.salt') end
  if F.kind(u).lamp then
    add(u.dark and 'Uncover the lamp' or 'Cover the lamp', u.acts > 0 and 'Some things hunt by light' or 'No actions', u.acts > 0 and function() tick(); F.take_log(S); F.cover(S, u); finish_action({}) end or nil, 's.cover')
  end
  draw_list(gg, 'What else, ' .. F.kind(u).title:gsub('^You$', 'then') .. '?', rows)
end
-- what they have besides the three on the buttons: from their calling, a school, a second trade
local function draw_craft(gg)
  local u, rows = sel(), {}
  for i, n in ipairs(F.kind(u).more or {}) do
    rows[i] = { F.SKILL[n].name, under_button(n, 170), function()
      G.mode = 'act'
      if press(n) == false then local _ok, why = F.can(G.S, u, n, tgt()); G.say = F.SKILL[n].name .. ': ' .. (why or 'Nobody'):lower() .. '.' end
    end, 's.' .. n }
  end
  local t = tgt()
  if t then oval(gg, t) end
  brackets(gg, u)
  draw_list(gg, F.kind(u).title, rows, function() G.mode = 'more' end)
end
local function draw_speak(gg)
  local S, u, t = G.S, sel(), tgt()
  if not t then G.mode = 'act'; return draw_act(gg) end
  local rows = {}
  for _i, l in ipairs(F.lines(S, u, t)) do
    rows[#rows + 1] = { l.l.text, l.need and W.cap(l.l.attr) .. ', ' .. (21 - l.need) .. ' in 20' or 'No roll', function()
      tick(); F.take_log(S)
      local _d, _ok, key = F.speak(S, u, t, l)
      if t.gone and t.paid then key = 'paidup' end
      local lines = {}
      if S.roll then lines[1] = W.roll(S.roll) end           -- what they say to it is the rest of it
      lines[#lines + 1] = key and W.pick(S, 'say.' .. key, { U = u, F = t }) or nil
      finish_action(lines, S.roll)
    end }
  end
  oval(gg, t); brackets(gg, u)
  draw_list(gg, 'To ' .. W.name(t), rows, function() G.mode = 'more' end)
end
local function draw_pick(gg)
  local p, spots = G.pick, {}
  for i, q in ipairs(p.list) do
    if q.id then oval(gg, q, 5) else ring(gg, q, true, G.S) end -- people get theirs at their feet
    spots[i] = { c = q.c, r = q.r, body = q.id and true, ring = not q.id, low = q.under, fn = function() tick(); return p.go(q) end }
  end
  for _i, q in ipairs(p.skill and p.list or {}) do
    local went, land = F.would(G.S, sel(), p.skill, q)
    if went then pointer(gg, q, land, false, true) end
  end
  touch(G.S, spots)
  brackets(gg, sel())
  local b = panel(gg)
  local out = { { 'Back', function() G.mode = 'act' end } }
  if U.look then Lk.foot(b, out) else U.buttons(b, out, U.FOOT) end
  b:draw(gg)
  if U.look then fit(gg, 28, TOP + 28, 424, 130, p.ask) else fit(gg, 16, TOP + 16, 448, 130, p.ask) end
end

-- a hit that asks something: what happened, what there is to choose between, and a button for each
local function draw_choose(gg)
  local S = G.S
  local s, l = F.SKILL[S.choose.name], F.choices(S)
  local u, t = S.units[S.choose.u], S.units[S.choose.t]
  oval(gg, t)
  local went, land = F.would(S, u, S.choose.name, t)
  if went then pointer(gg, t, land, false, true) end
  brackets(gg, u)
  hold_board(S)
  local b = panel(gg)
  local x, y, w = U.look and 28 or 16, TOP + (U.look and 26 or 16), U.look and 424 or 448
  local die = G.die and G.say and G.say ~= '' and G.die.say == G.say and G.die.d
  if die then b:die(x, y, die, G.die.how) end
  local out = {}
  for i, c in ipairs(l) do out[i] = { c[2].name, function() tick(); F.take_log(S); F.choose(S, c[1]); G.die, S.roll = nil, nil; finish_action({}) end, true } end
  if U.look then Lk.foot(b, out) else U.buttons(b, out, U.FOOT) end
  b:draw(gg)
  local k, last = F.kind(u), U.look and Lk.IN[3] or U.FOOT - 8
  local size
  local function tall(z)
    local n = G.say ~= '' and math.max(die and 58 or 0, #U.wrap(G.say, die and w - 72 or w, z) * U.pitch(z)) + 6 or 0
    n = n + #U.wrap(s.ask, w, z) * U.pitch(z) + 6
    for _i, c in ipairs(l) do n = n + #U.wrap(F.tell(k, c[2].sub), w - 18, z) * U.pitch(z) end
    return n
  end
  size = y + tall(U.size) <= last and U.size or SM
  if y + tall(size) > last then G.lost = G.say end      -- the tests look at this
  if G.say ~= '' then U.para(gg, die and x + 72 or x, y, die and w - 72 or w, G.say, size); y = y + math.max(die and 58 or 0, #U.wrap(G.say, die and w - 72 or w, size) * U.pitch(size)) + 6 end
  y = U.para(gg, x, y, w, s.ask, size) + 6
  for _i, c in ipairs(l) do
    gg:circle(x + 6, y + U.pitch(size) // 2, 3, { fill = true })
    y = U.para(gg, x + 18, y, w - 18, F.tell(k, c[2].sub), size)
  end
end

-- their turn, as a numbered plate: in your size of letter, a little closer set, on as few leaves as it takes
local FOOT = 738
local function foes_layout(events)
  if G.laid and G.laid.of == events and G.laid.size == U.size and G.laid.look == U.look then return G.laid end
  local best
  local first, last, wide = TOP + 9, FOOT + 2, 426
  if U.look then first, last, wide = TOP + 24, Lk.IN[3] + 2, 398 end
  for _i, z in ipairs({ { U.size, U.size == 'medium' and 28 or U.pitch() }, { SM, 25 } }) do
    local leaf, y = {}, first
    local leaves = { leaf }
    for _k, e in ipairs(events) do
      local l = U.wrap(e.text, e.d and wide - 58 or wide, z[1])
      local h = math.max(e.d and 50 or 0, #l * z[2]) + 5
      if y + h > last and #leaf > 0 then leaf = {}; leaves[#leaves + 1] = leaf; y = first end
      leaf[#leaf + 1] = { e = e, l = l, y = y }; y = y + h
    end
    if not best or #leaves < #best.leaves then best = { of = events, size = U.size, look = U.look, leaves = leaves, font = z[1], pitch = z[2] } end
    if #best.leaves == 1 then break end
  end
  G.laid = best
  return best
end
-- how the board stood when the one that is being shown had finished. The last of them is how it stands now
local function shown() local e = G.step and G.events[G.step]; return e and G.step < #G.events and e.now or G.S end
local function tag(gg, S, u, s)                -- a word over somebody's head
  local f = kit.font('small')
  local x, y = centre(u.c, u.r)
  local w = kit.width(f, s) + 10
  x, y = math.max(3, math.min(476 - w, x - w // 2)), math.max(BY + 3, y + BY - (u.under and 74 or F.kind(u).low and 72 or 92))
  gg:rect(x - 2, y - 2, w + 4, 30, WHITE); gg:rect(x, y, w, 26, WHITE); gg:rect(x, y, w, 26, { line_width = 2 })
  gg:text(x + 5, y + 3, s, { font = f })
end
-- a word in the corner of the board: the next die, when there is somebody who can see it, and the tide, when it matters to somebody
local function corner_word(S)
  local l = {}
  if S.next then l[1] = 'Next die ' .. S.next end
  for _i, u in ipairs(S.units) do if u.side == 1 and F.up(u) then for _j, n in ipairs(F.kind(u).does) do if F.SKILL[n].craft == 'brine' then l[S.next and 2 or 1] = F.tide(S) and 'Tide in' or 'Tide out' end end end end
  return #l > 0 and table.concat(l, ', ') or nil
end
local function set_steps(on)                   -- all of them on one plate, or one by one
  tick()
  G.steps, G.step, G.leaf = on, on and 1 or nil, 1
  changed()
  if G.on_steps then G.on_steps(on) end
end
local function draw_foes(gg)
  local S, e = G.S, G.step and G.events[G.step]
  if e then e.alone = e.alone or { e } end
  local l = foes_layout(e and e.alone or G.events)
  local leaf = l.leaves[G.leaf] or l.leaves[1]
  if e then                                    -- who it was, and who it was done to
    local V = shown()
    local f, t = e.f and V.units[e.f], e.t and V.units[e.t]
    if f and not f.gone then oval(gg, f) end
    if f and t and t ~= f and not t.gone and not f.gone and (e.hurt > 0 or e.d) then
      if F.straight(f, t) > 1 then pointer(gg, f, t, true) end
      tag(gg, V, t, e.hurt > 0 and e.hurt .. ' harm' or 'missed')
    end
  end
  for _i, q in ipairs(e and e.alone or G.events) do
    if q.from and q.to and (q.from.c ~= q.to.c or q.from.r ~= q.to.r) then
      local ax, ay = centre(q.from.c, q.from.r); local bx, by = centre(q.to.c, q.to.r)
      local p = {}
      for i = 0, 10 do local a = i / 10; p[#p + 1] = floor(ax + (bx - ax) * a); p[#p + 1] = floor(ay + (by - ay) * a + BY + 14 - 26 * math.sin(a * math.pi)) end
      gg:polyline(p, { line_width = 2 })
      gg:circle(p[1], p[2], 3, { fill = true })
    end
  end
  local b = panel(gg)
  for _i, q in ipairs(leaf or {}) do
    b:write(26, U.look and 28 or 14, q.y + l.pitch // 2 + 9, tostring(q.e.n))
    if q.e.d then b:die(U.look and 404 or 418, q.y + 1, q.e.d, 1) end
  end
  local more = G.leaf < #l.leaves
  local next_ = e and G.step < #G.events
  local out = { { (more or next_) and (e and 'Next' or 'Go on') or S.over and 'So that is that' or 'Your turn', function()
    tick()
    if more then G.leaf = G.leaf + 1 return end
    if next_ then G.step, G.leaf = G.step + 1, 1; changed() return end
    G.step = nil
    if S.over then G.mode = 'over' return end
    G.mode, G.say, G.events, G.laid = 'act', nil, nil, nil
    changed()
    if not F.up(sel()) then G.sel = first_ready(S).id end
    aim()
  end, true } }
  if #G.events > 1 then table.insert(out, 1, { e and 'All at once' or 'One by one', function() set_steps(not e) end }) end
  if U.look then Lk.foot(b, out) else U.buttons(b, out, FOOT, 52) end
  b:draw(gg)
  for _i, q in ipairs(leaf or {}) do for i, t in ipairs(q.l) do gg:text(U.look and 52 or 40, q.y + (i - 1) * l.pitch + (l.pitch - kit.line_h(l.font)) // 2, t, { font = kit.font(l.font) }) end end
end

-- the fight is decided by something of yours: the board as it is now, the die, and a button. Or somebody has been called, and has come
-- what was said, when it is too long for the few lines under a name, or when the fight is over. As many leaves as it takes
local function draw_last(gg)
  local told = G.mode == 'told' or not G.say and G.told
  local s = told and G.told or G.say or ''
  local die = G.die and (not told or G.die.told == s) and G.die.d
  local x, y, h = U.look and 28 or 16, TOP + (U.look and 28 or 18), U.look and 232 or 204
  local side = die and 76 or 0
  local w = (U.look and 424 or 448) - side
  local size = U.size
  if #U.wrap(s, w, size) * U.pitch(size) > h then size = 'small' end
  local l, pitch = U.wrap(s, w, size), U.pitch(size)
  local per = h // pitch
  local n = math.max(1, (#l + per - 1) // per)
  local part = math.min(G.part or 1, n)
  local b = panel(gg)
  if die then b:die(x, y, die, G.die.how) end
  local function on()
    tick()
    if part < n then G.part = part + 1 else G.part = 1; G.mode = G.mode == 'told' and 'act' or 'over' end
  end
  local out = { { part < n and 'Go on, ' .. part .. ' of ' .. n or G.mode == 'told' and 'Go on' or 'So that is that', on, true } }
  if U.look then Lk.foot(b, out) else U.buttons(b, out, U.FOOT) end
  b:draw(gg)
  for i = 1, per do
    local t = l[(part - 1) * per + i]
    if t then gg:text(x + side, y + (i - 1) * pitch + (pitch - kit.line_h(size)) // 2, t, { font = kit.font(size) }) end
  end
  U.hit(0, TOP, 480, U.FOOT - TOP, on)
end
-- the whole page. menu: what the heading does
function G.draw(gg, menu)
  local S = G.S
  if G.mode == 'read' then return Rd.draw(gg, S, tgt(), read_on) end
  local foes = G.mode == 'foes'
  local of = foes and G.step and G.step .. ' of ' .. #G.events
  if U.look then Lk.head(gg, G.def.title, of or foes and 'Their turn' or 'Round ' .. S.round, menu)
  else U.head(gg, G.def.title, 'Round ' .. (foes and S.round - 1 or S.round) .. (of and ', ' .. of or foes and ', their turn' or ', your turn'), menu) end
  local discs = {}
  if foes and not of then for _i, e in ipairs(G.events) do if e.x then discs[#discs + 1] = { e.x, e.y, e.n } end end end
  local yours = not foes and G.mode ~= 'last'
  local words = G.picture(gg, foes and shown() or S, { discs = discs, me = yours and sel() and F.up(sel()) and sel() or nil }) and yours
  if foes then draw_foes(gg) elseif G.mode == 'more' then draw_more(gg) elseif G.mode == 'craft' then draw_craft(gg) elseif G.mode == 'speak' then draw_speak(gg) elseif G.mode == 'pick' then draw_pick(gg) elseif G.mode == 'choose' then draw_choose(gg) elseif G.mode == 'last' or G.mode == 'told' then draw_last(gg) else draw_act(gg) end
  local w = words and corner_word(S)
  if w then
    local n = kit.width(kit.font(SM), w) + 12
    gg:rect(474 - n, TOP - 35, n + 4, 31, WHITE); gg:rect(476 - n, TOP - 33, n, 27, { line_width = 2 })
    gg:text(482 - n, TOP - 30, w, { font = kit.font(SM) })
  end
  if words then draw_labels(gg, S) end         -- last, so that no ring lies across a word
end
function G.back()
  if G.mode == 'read' then read_on() elseif G.mode == 'speak' or G.mode == 'craft' then G.mode = 'more' elseif G.mode == 'more' or G.mode == 'pick' or G.mode == 'told' then G.mode = 'act' else return false end
  return true
end
function G.place()
  local S = G.S
  if not S then return '' end
  if G.mode == 'read' then return 'read' .. S.round .. '.' .. Rd.place() end
  return (G.mode or '') .. S.round .. '.' .. (G.leaf or 0) .. (G.part or 1) .. (G.step and 's' .. G.step or '') .. '.' .. (G.mode == 'act' and stamp_of(S) .. G.sel .. (G.plan and G.plan.name or '') or '')
end
return G
