-- What happened in a fight, as sentences. The foes' own lines come from words.txt; the plain ones are here.
local F, P = require('fight'), require('pics')
local W = { bank = nil }
function W.load(name)
  if W.bank then return end
  local b = {}
  P.each(name or 'words.txt', function(l)
    local k, t = l:match('^([^\t#]+)\t(.*)$')
    if k then b[k] = b[k] or {}; local q = b[k]; q[#q + 1] = t end
  end)
  W.bank = b
end
function W.drop() W.bank, W.extra = nil, nil end
-- what is only said in the fights of a later act. It is there for as long as one of those lasts
function W.more(name)
  if W.extra == name then return end
  for k, n in pairs(W.had or {}) do for i = #W.bank[k], n + 1, -1 do W.bank[k][i] = nil end if n == 0 then W.bank[k] = nil end end
  W.had, W.extra = nil, name
  if not name then return end
  local had = {}
  P.each(name, function(l)
    local k, t = l:match('^([^\t#]+)\t(.*)$')
    if k then W.bank[k] = W.bank[k] or {}; local q = W.bank[k]; had[k] = had[k] or #q; q[#q + 1] = t end
  end)
  W.had = had
end

local function cap(s)                          -- the first letter, past an opening quote
  local q = s:sub(1, 3) == '\u{201C}' and s:sub(1, 3) or ''
  local r = s:sub(#q + 1)
  return q .. r:sub(1, 1):upper() .. r:sub(2)
end
W.cap = cap
function W.name(u) return u and (u.name or F.kind(u).name) or 'nobody' end
local function you(u) return u and u.kind == 'you' end
-- {T} and so on, and [a|b]: a for you, b for anybody else
local function fill(s, S, v)
  local who, at = v.T or v.U or v.A, 1
  s = s:gsub('()%[([^|%]]*)|([^%]]*)%]', function(p, a, b)      -- the verb goes with whoever was named last before it
    local x
    for k in s:sub(at, p):gmatch('{(%u)s?}') do x = v[k] or x end
    who, at = x or who, p
    return you(who) and a or b
  end)
  s = s:gsub('{(%a+)}', function(k)
    if k == 'Ts' then return you(v.T) and 'your' or W.name(v.T) .. '\u{2019}s' end
    if k == 'n' or k == 'm' then return tostring(v[k] or 0) end
    if k == 's' then return v.s or '' end
    local x = v[k]
    return x and W.name(x) or ''
  end)
  s = s:gsub('([%.%?] )(%l)', function(a, b) return a .. b:upper() end)      -- a name that begins a sentence
  return cap(s)
end
W.fill = fill
-- a line from the bank: each is used once before any is used again
function W.pick(S, key, v)
  local l = W.bank and W.bank[key]
  if not l then return nil end
  S.said = S.said or {}
  local at = S.said[key]
  if not at then at = (S.round * 7 + #key * 3 + (S.ended and #S.ended or 0)) % #l end
  at = at % #l + 1
  S.said[key] = at
  return fill(l[at], S, v or {})
end
function W.has(key) return W.bank and W.bank[key] ~= nil end
function W.all(key) return W.bank and W.bank[key] or {} end

local PLAIN = {
  spared = 'Not this round. {A} [are|is] not touched.',
  lit = '{A} [go|goes] down, and the light is still on, so {A} [get|gets] up again.',
  stood = '{B} gets in the way of it. {A} [are|is] still up.',
  under = '{A} [go|goes] under.',
  rose = '{A} [get|gets] up.',
  burned = 'Fire: {n} harm to {A}.',
  alight = 'The oil goes up, all {n} squares of it.',
  fogged = 'The brine goes up as fog.',
  doused = 'The link goes out in the wet.',
  struck = '{A} [go|goes] into {B}. 3 each.',
  slipped = '{A} [slip|slips] on the oil, and [go|goes] on.',
  spilled = 'The barrel goes over, and comes open.',
  pushed = '{A} [shove|shoves] {B} along.',
  stands = '{A} [stand|stands], with {n} more Guard. A blow meant for a neighbor will fall on {A} instead.',
  pinned = '{A} [are|is] pinned, and will not walk.',
  opened = '{A} [are|is] opened up: 2 easier to hit from now on.',
  twice = '{A} may cut again, for nothing.',
  shamed = '{A} [are|is] ashamed, and will sit the next turn out.',
  light = '{A} [leave|leaves] a light on for {B}.',
  tolled = 'Standing in brine, and listening now: {n}.',
  steadied = '{A} [steady|steadies] {B}. {n} life back.',
  used_bandage = '{A} [bandage|bandages] {B}. {n} life back.',
  used_pitch = '{A} [see|sees] to {B} with nails and pitch. {n} life back.',
  used_oil = 'The flask breaks, and the oil gets on with it.',
  used_salt = 'Salt goes down. The drowned will not cross it.',
  covered = '{A} [cover|covers] the lamp. It is darker than anyone expected.',
  uncovered = '{A} [take|takes] the cover off the lamp.',
  taken = '{A} [have|has] been under too long, and [are|is] out of this fight.',
  warded = 'The ward takes {n} of it for {A}.',
  bonded = 'It is the same bone. {A} [take|takes] {n} as well.',
  bled = 'The barb is still in. {n} harm to {A}.',
  worn = 'It goes on wearing away: {n} harm to {A}.',
  knits = '{A} [knit|knits] a little more. {n} life back.',
  patched = '{A} [have|has] {n} life back.',
  wrapped = 'It goes into {A}, and nothing comes of it.',
  rises = 'The water comes up another row.',
  climbed = '{A} [go|goes] up the stair, and [do|does] not look round.',
  entered = 'It goes in the book: {n}.',
  settled = 'That settles the account of {A}. Still open: {n}.',
  cut_one = '{A} [cut|cuts] a corner of the line. {n} more to go, before he ties it up again.', cut_all = '{A} [cut|cuts] the last corner of the line.',
  roped = '{A} [tie|ties] {B} on. {n} still to do.', welled = '{A} [go|goes] over the edge, and down, holding on to a hat.', soused = '{A} [go|goes] right under, and [come|comes] up again. {n} harm.',
  distrained = 'It takes {s} from {A}.', gotback = '{A} [drop|drops] {s}, and you have it back.',
  dropped = '{A} [drop|drops] it, and it goes back on its peg.', yields = '{A} [have|has] had enough, and [sit|sits] down.',
  pegged = '{s} comes off {A}, and is hung on a post.',
  mine = '{A} [take|takes] {s} down off the post, and [have|has] it back.',
  redeemed = '{A} [take|takes] {s} down off the post, and {B} [have|has] it back.',
  given = '{A} [have|has] {s} back.',
  rested = '{A} [come|comes] back on, {n} life better for the rest.',
  salted = 'It leaves some of itself behind. {A} [have|has] 1 more Salt.',
  ripped = 'It comes out again, and not the way that it went in. {n} more harm.',
  chimed = '{A} [hear|hears] it, and [have|has] {n} life back.',
  catches = '{A} [are|is] alight now, and will burn for 2 rounds.',
  burning = '{A} [are|is] still alight: {n} harm.',
  quenched = 'That puts out the fire on {A}.',
  soaked = 'Without the shield it would have been {n} more.',
  open = '{A} [are|is] off balance: 3 easier to hit for a turn.',
  back = '{A} [hit|hits] {B} back. {n} harm.',
  jumped = 'It does not stop there. It jumps to {n} more, for {m}.',
  hailed = 'Hail, the size of plums. Underneath it: {n}. Harm, all told: {m}.',
  squalled = 'The wind gets in under their coats. Blown back: {n}.',
  forked = 'It comes down in a fork. Struck: {n}. Harm, all told: {m}.',
  kites = '{A} [send|sends] something up into the weather on a string, and [give|gives] {B} the end to hold.',
  kited = '{A} [hit|hits] {B}, and something comes down the string. {n} harm to {A}.',
  snapped = 'It is the coldest night of the year, on five squares only. Frozen to the ground: {n}.',
  fished = 'It rains fish. It has to be said that nobody was ready for it. Too surprised to move: {n}.',
  heaved = '{A} [put|puts] {B} down on the other side of things, by way of one shoulder.',
  riled = '{A} [put|puts] something heavy down, and [ask|asks] who is first. Coming to see about it: {n}.',
  butted = '{A} [are|is] dazed. It is a little catching: you lose 2 for it.',
  swung = '{A} [turn|turns] all the way round, with {B} by the ankles. Also struck: {n}, for {m}.',
  hoisted = '{A} [throw|throws] {B} at the trouble. {B} [land|lands] well, and will do 3 more harm with every blow.',
  b_weather = '{A} [look|looks] up, and [ask|asks] for all of it. All of it comes, except the rain. Harm, all told: {m}.',
  b_unload = 'There is a ship to be emptied, and one pair of hands. {A} [spit|spits] on them. Six blows. Harm, all told: {m}.',
  hides = '{A} [are|is] not there any more. Nobody saw anybody go.',
  fooled = '{A} [have|has] been told something, and now [look|looks] at a friend in a new way.',
  found_bandage = '{A} also [find|finds] a bandage in there.',
  found_oil = '{A} also [find|finds] a flask of oil in there.',
  found_salt = '{A} also [find|finds] a bag of salt in there.',
  flooded = 'Brine comes up through the ground: {n} squares of it.',
  borrowed = '{A} [borrow|borrows] {n} life for {B}.',
  lent = 'It has to come from somewhere. {A} [lose|loses] {n}.',
  weakened = '{A} [hit|hits] 3 less hard from now on.',
  set_ = '{A} [set|sets] {B} straight, with a noise. {n} life back, and a limp.',
  oxed = '{A} [have|has] the shoulders of an ox: 3 more harm until your next turn.',
  marked = '{A} [have|has] been hooked by the collar. The next friend to try finds it 3 easier.',
  ordered = '{A} [point|points], and {B} [have|has] another action.',
  belayed = '{A} [have|has] lost hold of the idea, and will do nothing but walk.',
  braced = '{A} [are|is] braced: {n} more Guard, and not to be moved.',
  gated = '{A} [hold|holds] the gate. No foe will step in beside [you|them] until your next turn.',
  tied = '{A} [are|is] tied, and will not walk for 2 turns.',
  swept = 'The rope goes round at the height of an ankle. {n} of them sit down.',
  aims = '{A} [take|takes] a long time over it. The next one will land, for 4 more.',
  barbed = 'The barb stays in {A}, who will bleed for 3 rounds.',
  greased = 'Three squares of oil, laid quite neatly.',
  lured = 'There is a light over there now. Anybody would go and look.',
  switched = '{A} and {B} have changed places, and only one of them meant to.',
  guarded = 'The next {n} harm will not reach {A}.',
  homed = 'The light is on, and {A} [come|comes] in to it.',
  branded = 'The ground under {A} is alight.',
  kegged = '{A} [set|sets] a barrel down, and [stand|stands] back from it.',
  woken = '{A} [ring|rings] once, and {B} [get|gets] up. {n} life back.',
  cried = '{A} [shout|shouts]. {n} of them look round, and have eyes for nobody else.',
  shouted = '{A} [have|has] been called by [your|the] full name, and [stop|stops].',
  waved = 'It comes in once, all along the ground, and {n} of them go with it.',
  ebbed = 'The brine goes. {A} [have|has] {n} life back out of it.',
  stitched = '{A} [stitch|stitches] {B}. {n} life back.',
  grafted = '{A} [graft|grafts] a piece on to {B}: 6 more life than there was.',
  lamed = '{A} [have|has] a bad knee now, and will walk 1 square at a time.',
  cleft = 'It goes on, and through {A} too. {n} harm.',
  changed = '{A} and {B} are each where the other was.',
  watches = '{A} [see|sees] it coming. All their rolls are 3 worse this turn.',
  pressed = '{A} [get|gets] a blow in at {B}. {n} harm.',
  volleyed = '{A} [hit|hits] {B}, for {n}.',
  volley_miss = '{A} [miss|misses].',
  glared = '{A} [are|is] looking straight into it, and will do nothing this turn.',
  shows = 'Everything has an edge to it. Every foe is 3 easier to hit this turn.',
  candled = 'Everybody near the candle has {n} more Guard until your next turn.',
  warmed = '{A} [warm|warms] {B} through. {n} life back.',
  truth = 'You can all see exactly what {A} [are|is]: 4 easier to hit, and 6 easier to talk to.',
  noon = 'It is noon. It is noon everywhere, for as long as it takes to say so. Harm, all told: {m}.',
  hushed_ = '{A} [have|has] been hushed, and [hit|hits] 6 less hard from now on.',
  hurried = '{B} [have|has] 2 more actions, and [do|does] not stop to ask.',
  scared = '{A} [remember|remembers] being small, and will get as far away as {A} can.',
  cleared = 'All clear. Nobody of yours is held, or lame, or bleeding, and the fog has settled.',
  passed = 'The bell is for {A}, who [listen|listens], and [put|puts] everything down, and [go|goes].',
  backward = '{A} [ring|rings] it backward. Whatever your side lost since the turn before this one, it has not lost.',
  swims = '{A} [walk|walks] brine as if it were dry, and 2 squares farther, until the end of your next turn.',
  fogbank = 'Fog comes up where there was none.',
  rusted = 'It has got into the joints. {A} [are|is] 3 easier to hit.',
  wearing = '{A} [have|has] begun to wear away, a little at the end of every round.',
  slack = 'The tide stands still, and so does everything it sent.',
  hared = '{A} [have|has] the legs of a hare until your next turn: 3 squares farther, and past anybody.',
  shelled = '{A} [have|has] a shell until your next turn: {n} more Guard.',
  knitting = '{A} [have|has] begun to knit: a little life at the end of each of 3 rounds.',
  splinted = '{A} [are|is] splinted: straight again, with {n} more Guard for this fight.',
  bear = '{A} [put|puts] on the bear. 10 more life, and 5 more harm, for 3 rounds.',
  bond = 'It is the same bone now. What {A} [take|takes], {B} [take|takes].',
  b_lights = '{A} [put|puts] every light out at once. When you can see again there is nobody of yours to be seen.',
  b_high = '{A} [call|calls] it in. It comes up to the knee, everywhere, and takes them back with it.',
  b_bones = '{A} [know|knows] the name of every bone there is, and [say|says] them all to {B}. {n} harm.',
  b_hands = '“All hands,” {A} [say|says], not loudly. Everybody has another action, and is 3 better at everything.',
  b_no = '{A} [say|says] no. It is not loud. Until your next turn nothing hurts anybody.',
  b_line = '{A} [throw|throws], and [let|lets] out all the line there is, and then [take|takes] it in. {n} harm.',
  b_day = '{A} [take|takes] the shutters off. For a moment it is noon, and everybody has been caught at something.',
  b_peal = '{A} [ring|rings] the long one, for everybody. Those who are down get up. The drowned stand still for it.',
}
W.PLAIN = PLAIN                                -- an app may have more to say
-- one note from the log. Dead foes speak from the bank
function W.note(S, l)
  local a, b = l.a and S.units[l.a], l.b and S.units[l.b]
  if l.what == 'dead' then return W.pick(S, a.kind .. '.dead', { T = a }) or fill('{A} [are|is] dead.', S, { A = a }) end
  if l.what == 'tolled' and (l.n or 0) == 0 then return 'Nobody was standing in brine. It is a good bell, though.' end
  if l.what == 'stills' then return 'That is ' .. l.n .. ' of ' .. F.DEPTH[S.depth].waits .. '.' end
  if l.what == 'more' then return l.n == 1 and 'Somebody has come in with it.' or 'Some more have come in with it.' end
  if l.what == 'dragged' then return fill(l.n == 1 and '{A} [come|comes] a square nearer.' or '{A} [come|comes] {n} squares nearer.', S, { A = a, n = l.n }) end
  if l.what == 'burned' and (l.n or 0) == 0 then return nil end
  local t = PLAIN[l.what]
  return t and fill(t, S, { A = a, B = b, n = l.n, m = l.m, s = l.s and (F.SKILL[l.s] and F.SKILL[l.s].name or l.s) }) or nil
end
function W.notes(S, log)
  local o, burned = {}, {}
  for _i, l in ipairs(log or {}) do
    if l.what == 'burned' and (l.n or 0) == 4 then
      if #burned == 0 then o[#o + 1] = '' ; burned.at = #o end
      burned[#burned + 1] = W.name(S.units[l.a])
    else local t = W.note(S, l); if t then o[#o + 1] = t end end
  end
  if #burned > 0 then                          -- one fire, one sentence
    local s = burned[1]
    for i = 2, #burned do s = s .. (i == #burned and ' and ' or ', ') .. burned[i] end
    o[burned.at] = 'Fire: 4 harm to ' .. s .. '.'
  end
  return o
end
-- how the die fell
function W.roll(r)
  if not r then return nil end
  local more = r.leapt and ' That was as hard as it could strike, so it struck again.' or ''
  local s = r.d .. ' and ' .. r.a .. ' is ' .. (r.d + r.a) .. ', and it needed ' .. r.need .. '.'
  if r.twenty then return (r.d == 18 and 'An ' or 'A ') .. r.d .. ', and a critical ' .. ((r.talk or r.bare) and 'success. It costs no action.' or 'hit. ' .. r.n .. ' harm.' .. more) end
  if r.one then return 'A 1, and a critical miss.' end
  if r.sure then return 'It could not miss. ' .. r.n .. ' harm.' end
  if r.talk then return s end
  if r.bare then return s .. (r.hit and '' or ' It does not take.') end
  return s .. (r.hit and ' ' .. r.n .. ' harm.' .. more or ' A miss.')
end
function W.short_roll(r)                       -- when there is more to say than room to say it
  if r.twenty then return (r.talk or r.bare) and 'A critical success. It costs no action.' or 'A critical hit, for ' .. r.n .. '.' end
  if r.one then return 'A critical miss.' end
  if r.talk or r.bare then return (r.d + r.a) .. ', and it needed ' .. r.need .. '.' end
  return r.hit and 'Hit, for ' .. r.n .. '.' or 'A miss.'
end
-- and what it looked like, when it was a critical one
function W.twist(S, r)
  if not r or not (r.twenty or r.one) then return nil end
  local k = r.one and 'slip.' or 'crit.'
  local key = k .. (r.talk and 'talk' or r.bare and 'bare' or r.sort or 'bare')
  if not W.has(key) then key = k .. 'any' end
  return W.pick(S, key, { U = S.units[r.u], T = S.units[r.t] })
end
-- one entry of the foes' turn
function W.event(S, e)
  if e.what == 'ground' then return table.concat(W.notes(S, e.more), ' ') end
  local f = S.units[e.f]
  local t = e.t and S.units[e.t] or nil
  local key = f.kind .. '.' .. e.what
  if not (W.has(key) or W.has(key .. '.hit')) then key = 'any.' .. e.what end      -- what can be done to any of them
  if W.has(key .. '.hit') then key = key .. (e.n > 0 and '.hit' or '.miss') end
  local o = { W.pick(S, key, { T = t, F = f }) or '' }
  if e.d == 20 and e.n > 0 then o[1] = 'A critical hit. ' .. o[1] end
  if e.n > 0 and e.what ~= 'waits' and e.what ~= 'drifts' then o[1] = o[1] .. ' ' .. e.n .. ' harm.' .. (e.held and t and t.held and ' Held.' or '') end
  if e.instead and e.n > 0 then o[#o + 1] = fill('It was meant for {T}.', S, { T = S.units[e.meant] }) end
  for _i, x in ipairs(W.notes(S, e.more)) do o[#o + 1] = x end
  return table.concat(o, ' ')
end

------------------------------------------------------------------ the word over a head, and the same thing said in full
local SHORT = { turns = 'at its own', spoiled = 'lost', flees = 'flees', lured = 'looks', squeeze = 'holds', attends = 'pecks', lights = 'fire', cuts = 'cuts', home = 'leaves', drifts = 'dark', keeps = 'watched', signs = 'signs',
  floods = 'runs', distrains = 'takes', homeward = 'leaves', unhooks = 'takes it', carries = 'to the cart', loads = 'the cart', yokes = 'yoke', nears = 'comes', after = 'to a peg', hangs = 'hangs up' }
function W.label(it)
  local s = SHORT[it.what] or it.what
  if it.n then s = s .. ' ' .. it.n end
  return s
end
local MEANS = {
  turns = 'It has heard something about {T}, and will act on it: {n} harm.', spoiled = 'It has lost hold of what it was going to do.', flees = 'It is going to get away from all of you.', lured = 'It has seen a light, and is going to look.',
  grip = 'It means to take hold of {T}, for {n}.', squeeze = 'It has {T}, and will squeeze for {n}.', grasp = 'It has come for {T}: {n} harm.',
  calls = 'It means to call {T} nearer, for {n}.', attends = 'It means to attend to {T}, for {n}.', cuts = 'He means to cut {T}, for {n}.',
  throws = 'He means to throw fire at {T}, for {n}.', lights = 'He means to light the oil {T} [are|is] standing in.', bites = 'It has seen {T}, and bites for {n}.',
  runs = 'He is about to run for it.', home = 'He is about to go home.', dazed = 'It will do nothing this turn.', drifts = 'It can see no light. That is {n} of 2.',
}
function W.means(S, f, it)
  local t = it.t and S.units[it.t]
  local own = F.kind(f).means and not MEANS[it.what] and F.kind(f).means(S, f, it, fill)      -- some have more to say for themselves
  if own then return own end
  if it.what == 'waits' then return it.n and 'It is waiting for somebody to be poorly. That is ' .. it.n .. ' of ' .. F.DEPTH[S.depth].waits .. '.' or 'It waits.' end
  if it.what == 'comes' then return t and fill('Coming for {T}, and not there yet.', S, { T = t }) or 'Keeping its distance.' end
  local s, other = fill(MEANS[it.what] or '', S, { T = t, n = it.n }), F.lands_on(S, it)
  if other and other ~= t then s = s .. fill(' {A} [are|is] in the way, and will take it.', S, { A = other }):gsub('^ (%l)', function(c) return ' ' .. c:upper() end) end
  return s
end
return W
