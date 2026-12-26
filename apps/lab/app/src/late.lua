-- The late rules as the Lab has them: three names, three fights with a rule of their own, and what is left behind by
-- somebody who has walked home. All of it invented for the Practice Shore: nobody and nothing here is in the game.
local F, Al = require('fight'), require('aloud')
local K = F.KIND
local up, dist, floor, min, max = F.up, F.dist, math.floor, math.min, math.max
local L = {}

------------------------------------------------------------------ names
L.NAMES = {
  { 'harriet', 'Cold Harriet', words = 'cold harriet,harriet', does = 'Foes standing in brine are frozen into it: nothing this turn, and no walking for two. Yours lose what is left of their turn.',
    when = function(S) for _i, f in ipairs(F.foes(S)) do if F.ground(S, f.c, f.r) == 'brine' then return true end end return false end,
    act = function(S)
      local n = 0
      for _i, f in ipairs(F.foes(S)) do if F.ground(S, f.c, f.r) == 'brine' then f.stun, f.trip, f.tied = true, true, 2; n = n + 1 end end
      for _i, u in ipairs(F.heroes(S)) do if F.ground(S, u.c, u.r) == 'brine' then u.acts = 0 end end
      return n
    end },
  { 'nineteen', 'Nineteen Men', words = 'nineteen men,19 men,nineteen', does = '19 harm, shared out among the foes, the nearest first.',
    act = function(S, u)
      local l = F.foes(S)
      table.sort(l, function(a, b) local p, q = dist(u, a), dist(u, b); if p ~= q then return p < q end return a.id < b.id end)
      local n = #l
      for i, f in ipairs(l) do F.hurt(S, f, 19 // n + (i <= 19 % n and 1 or 0), u, 'blunt') end
      return 19
    end },
  { 'thrift', 'Mother Thrift', words = 'mother thrift,thrift', does = '3 Breath back to everybody who uses it, and a bandage.',
    act = function(S)
      for _i, u in ipairs(F.heroes(S)) do if u.breath then u.breath = u.breath + 3 end end
      S.bag.bandage = (S.bag.bandage or 0) + 1
      return 3
    end },
}
Al.NAMES = L.NAMES
local MOVES = require('read').MOVES
MOVES.sheeted, MOVES.clock, MOVES.understudy = 'strikes,comes', 'strikes,comes', 'copies,mends,mutters'

------------------------------------------------------------------ The Thing Under the Sheet: nothing hurts it until somebody says what it is
local function stroke(S, f) return F.hard(S, min(17, 3 + 2 * ((f.hour or 0) + 1))) end
local function tick_plan(S, f)
  local t = F.nearest(S, f, F.marks(S, f))
  if not t then return { what = 'waits' } end
  local to, can = F.close_in(S, f, t)
  return { what = can and 'strikes' or 'comes', t = t.id, n = can and stroke(S, f) or nil, to = to }
end
local function on_the_hour(_S, f) f.hour = (f.hour or 0) + 1 end
local function do_strikes(S, f, it, e)
  local t
  on_the_hour(S, f)
  e.n, t, e.instead = F.blow(S, f, S.units[it.t], it.n, 'blunt'); e.t = t.id; e.meant = it.t
end
local function tick_means(S, f, it, fill)
  if it.what == 'waits' then return nil end
  if it.what == 'comes' then return fill('It is coming for {T}. Its next stroke is for {n}.', S, { T = S.units[it.t], n = stroke(S, f) }) end
  return fill('It strikes {T} for {n}, and harder each time.', S, { T = S.units[it.t], n = it.n })
end
local COUNT = { 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve' }
L.COUNT = COUNT
K.sheeted = { side = 2, fig = 27, name = 'the Thing Under the Sheet', family = 'removals', boss = true, wrapped = true, heavy = true, life = 46, guard = 12, atk = 10, move = 2,
  truth = 'clock,grandfather clock,longcase clock,long case clock,grandfather,timepiece',
  named = function(S, _u, f) f.kind = 'clock'; f.stun = true; S.gver = S.gver + 1 end,
  plan = tick_plan, do_strikes = do_strikes, do_comes = on_the_hour, means = tick_means,
  says = {
    { text = 'Ask what it is.', near = 5, pass = function(_S, _u, f) f.asked = (f.asked or 0) + 1 end, yes = function(_S, _u, f) return 'sheet' .. min(5, f.asked) end },
    { text = 'Lift a corner of the sheet.', near = 1, attr = 'grace', dc = 13, pass = function(_S, _u, f) f.stun = true end, yes = 'corner', no = 'nocorner' },
  } }
K.clock = { side = 2, fig = 28, name = 'the Clock', family = 'removals', boss = true, heavy = true, life = 46, guard = 12, atk = 10, move = 2,
  plan = tick_plan, do_strikes = do_strikes, do_comes = on_the_hour, means = tick_means,
  says = {
    { text = 'Put a hand on the pendulum.', near = 1, attr = 'grace', dc = 14, pass = function(S, _u, f) F.leave(S, f, 'left') end, yes = 'pendulum', no = 'nopendulum' },
    { text = 'Tell it that it is slow.', attr = 'wits', dc = 13, pass = function(_S, _u, f) f.hour = 0; f.stun = true end, yes = 'slow', no = 'noslow' },
  } }

------------------------------------------------------------------ The Understudies: each is one of you, and does what you did last
local function of(S, f) return S.units[f.of] end
K.understudy = { side = 2, fig = 29, name = 'an Understudy', family = 'players', boss = true, life = 20, guard = 14, atk = 10, move = 3,
  start = function(S, f)
    local n = 0
    for _i, o in ipairs(S.units) do if o.kind == 'understudy' then n = n + 1; if o == f then break end end end
    local h
    for _i, o in ipairs(S.units) do if o.side == 1 then n = n - 1; if n == 0 then h = o end end end
    if not h then f.gone = 'left' return end
    f.of, f.name = h.id, 'the one playing ' .. F.kind(h).name
    f.max = max(8, floor(h.max * 1.05 * F.DEPTH[S.depth].life * (S.soft or 1))); f.hp = f.max
  end,
  plan = function(S, f)
    local h = of(S, f)
    if h.gone then return { what = 'rests' } end
    if h.under then return { what = 'dies', t = h.id } end
    local s = F.SKILL[h.last or '']
    if h.last == 'talk' then return { what = 'mutters', t = h.id } end
    if s and s.harm then
      local t = F.nearest(S, f, F.marks(S, f))
      if not t then return { what = 'waits' } end
      local to, can = F.close_in(S, f, t, min(3, s.reach or 1))
      if can and not F.sees(S, to or f, t) then to, can = F.close_in(S, f, t, 1) end
      return { what = can and 'copies' or 'comes', t = t.id, n = can and F.hard(S, min(12, s.harm + 4)) or nil, to = to }
    end
    if h.last then return { what = 'mends', n = 6 } end
    return { what = 'waits' }
  end,
  do_copies = function(S, f, it, e)
    local t
    f.played = (f.played or 0) + 1
    e.n, t, e.instead = F.blow(S, f, S.units[it.t], it.n, 'blunt'); e.t = t.id; e.meant = it.t
  end,
  do_mutters = function(_S, _f) end,
  do_mends = function(S, f, _it, e)
    local worst
    f.played = (f.played or 0) + 1
    for _i, o in ipairs(F.foes(S)) do if o.hp < o.max and (not worst or o.hp / o.max < worst.hp / worst.max) then worst = o end end
    if worst then F.note(S, 'patched', worst, nil, F.mend(S, worst, 6)) end
    e.n = 0
  end,
  means = function(S, f, it, fill)
    local h = of(S, f)
    if it.what == 'comes' then return fill('It is crossing toward {T}, to do what {A} did last.', S, { A = h, T = S.units[it.t] }) end
    if it.what == 'rests' then return nil end
    if it.what == 'copies' then return fill('It will do what {A} did last, to {T}, for {n}.', S, { A = h, T = S.units[it.t], n = it.n }) end
    if it.what == 'mends' then return fill('It will do what {A} did last, for one of its own: 6 life.', S, { A = h }) end
    if it.what == 'mutters' then return fill('It is saying over what {A} said, and will do nothing else.', S, { A = h }) end
    if it.what == 'dies' then return fill('It is lying down the way {A} did, and will not get up until {A} [do|does].', S, { A = h }) end
    return fill('It is watching {A}, and will do whatever {A} [do|does] last.', S, { A = h })
  end,
  says = {
    { text = 'Applaud. (Your whole turn)', cost = 2, when = function(_S, u, f) return f.of == u.id and (f.played or 0) > 0 end,
      pass = function(S, _u, f) F.leave(S, f, 'left') end, yes = 'applaud' },
    { text = 'Give it the wrong line.', attr = 'wits', dc = 13, pass = function(_S, _u, f) f.stun = true end, yes = 'prompt', no = 'noprompt' },
  } }

------------------------------------------------------------------ where: three more places for the hall
L.places = {
  sheet = { id = 'sheet', title = 'Under the Sheet', boss = true,
    units = { { 'you', 0, 2 }, { 'tam', 0, 1 }, { 'tallow', 0, 4 }, { 'copy', 1, 3 }, { 'sheeted', 4, 2 }, { 'wrecker', 3, 1 }, { 'wrecker', 4, 3 }, { 'rock', 2, 0 }, { 'barrel', 2, 4 } },
    ground = { brine = { 5, 0, 5, 1 } }, bag = { bandage = 2, pitch = 1, oil = 1, salt = 1 } },
  under = { id = 'under', title = 'The Understudies', boss = true,
    units = { { 'you', 0, 2 }, { 'tam', 0, 1 }, { 'tallow', 0, 4 }, { 'copy', 1, 3 }, { 'understudy', 5, 2 }, { 'understudy', 5, 1 }, { 'understudy', 5, 4 }, { 'understudy', 4, 3 }, { 'rock', 2, 1 }, { 'barrel', 3, 0 } },
    ground = { brine = { 2, 4, 3, 4 } }, bag = { bandage = 2, pitch = 1, oil = 1, salt = 1 } },
  stair = { id = 'stair', title = 'The Last Stair', boss = true, out = { 1, 0 }, rise = 5,
    units = { { 'you', 4, 2 }, { 'tam', 4, 1 }, { 'tallow', 3, 4 }, { 'copy', 4, 3 }, { 'wrecker', 1, 1 }, { 'wrecker', 2, 1 }, { 'rock', 3, 1 }, { 'rock', 0, 2 }, { 'barrel', 2, 3 } },
    more = { { 1, 'caller', 5, 2 }, { 2, 'caller', 4, 0 }, { 3, 'caller', 4, 4 }, { 4, 'caller', 2, 1 }, { 5, 'caller', 2, 4 } },
    ground = {}, bag = { bandage = 2, pitch = 1, oil = 1, salt = 1 } },
}

------------------------------------------------------------------ whoever has walked home, and what they left. { the answer you give, what it means from then on }
L.LEFT = {
  you = { { 'Whatever you came out here for.', 'You sit looking at your boots, and cannot think what they were going to.' }, { 'Your trade.', 'You pick up what you fight with. Your hands know which end. That is all they know.' }, { 'The other three.', 'They tell you their names, slowly, one at a time. You say that you are pleased to meet them.' } },
  tam = { { 'The boat he was saving for.', 'Tam turns out his savings, and asks whose they are. Nobody likes to say.' }, { 'His trade.', 'Tam looks along the harpoon, and then along the other end of it, and puts it down.' }, { 'You.', 'Tam shakes your hand. He says that he is Tam, and asks what he should call you.' } },
  tallow = { { 'The lamp she promised to bring back.', 'Mrs Tallow has the lamp in her lap, and wonders aloud who left it there.' }, { 'Her trade.', 'Mrs Tallow turns the lamp up, and down, and up. She used to know what came after that.' }, { 'You.', 'Mrs Tallow asks Tam, behind her hand, who the quiet one is. She means you.' } },
  copy = { { 'The count.', 'Fair Copy looks at the marks on its own arm, and asks if somebody has been keeping score.' }, { 'Its trade.', 'Fair Copy stands in front of you, as it always did, and then cannot think what the next part was.' }, { 'You.', 'Fair Copy has you down as a spare. It is very polite about it.' } },
  loosely = { { 'The spoon he was looking for.', 'Mr Loosely finds the spoon in his own hat. He looks at it for a while, and gives it to you.' }, { 'His trade.', 'Mr Loosely goes to pick your pocket, and only pats it.' }, { 'You.', 'Mr Loosely says that he never forgets a face. He is looking a little to the left of yours.' } },
  spill = { { 'The bucket.', 'Spill has both hands held out in front, as if there was a handle in them.' }, { 'Its trade.', 'Spill whistles at a puddle. The puddle stays where it is.' }, { 'You.', 'Spill asks if you have come about the drains.' } },
  tuck = { { 'The washing.', 'Nan Tuck looks at the clothes pegs on her mask, and asks what they are holding up.' }, { 'Her trade.', 'Nan Tuck takes hold of your elbow, to see to it, and then lets go of it again.' }, { 'You.', 'Nan Tuck tells you that you have your mother’s way of standing. She does not say whose child she thinks you are.' } },
  purl = { { 'The ship.', 'Ensign Purl looks out to sea through the glass, and asks you what people see in it.' }, { 'The trade.', 'Ensign Purl gives an order. Everybody waits to hear the rest of it, and so does the Ensign.' }, { 'You.', 'Ensign Purl salutes you, in case.' } },
}
L.KINDS = { 'matter', 'trade', 'you' }
L.MEANS = { matter = 'It makes no difference in a fight.', trade = 'The three buttons are still there. The calling, the craft and the rest are gone.', you = 'Nothing you do for a friend can be done for them. The others still can.' }
return L
