-- Puts a fighter together from what they are: a trade, a level, the way their trade turned, a school, a second trade.
-- The numbers are those of docs/late-rules.md. The Lab builds everybody with it; the game will, when its later acts need it.
local F = require('fight')
require('trades')
local P = {}
local LEAN = { lead = { 'brawn', 'nerve' }, harpoon = { 'brawn', 'grace' }, wreck = { 'grace', 'wits' }, lamp = { 'wits', 'nerve' }, bell = { 'voice', 'nerve' }, tide = { 'wits', 'nerve' }, bone = { 'brawn', 'wits' }, pilot = { 'wits', 'voice' }, rain = { 'nerve', 'grace' }, fist = { 'brawn', 'voice' } }
P.LEAN = LEAN
-- the five, and a line for each. What more there is to say of them is in terms.txt, under t.brawn and the rest
P.ATTR = { 'brawn', 'grace', 'wits', 'nerve', 'voice' }
P.FOR = { brawn = 'A heavy hand, and a thick skin', grace = 'A quick blade, and a quiet foot', wits = 'Seeing what a thing is for', nerve = 'Standing there, and breathing', voice = 'Whether people turn round' }
local BODY = { lead = { life = 4, guard = 2, soak = true }, pilot = { reads = true }, fist = { life = 4 }, bone = { life = 3 }, wreck = { life = 3 } }      -- what a trade does to somebody
P.BODY = BODY
local RISE = { 3, 6, 9 }
-- the six peoples, as far as a fight is concerned. What they are called and what is said of them belongs to the app
P.PEOPLE = {
  coast = { gift = true, more = 1 },
  selk = { swims = true, mends = true },
  oak = { oak = true },
  drowned = { swims = true, drowned = true, hush = true },
  benthe = { deep = true },
  hermit = { guard = 2, life = -4 },
}
-- what they begin with: 2 in everything and 5 to place, 3 on what the trade leans on most and 2 on the other
function P.start(trade)
  local l, o = LEAN[trade], { brawn = 2, grace = 2, wits = 2, nerve = 2, voice = 2 }
  o[l[1]], o[l[2]] = o[l[1]] + 3, o[l[2]] + 2
  return o
end
-- the workings learned by this level, in the order they are learned: two plain ones, then the two deep ones. all: every one there is
function P.learned(trade, school, level, all)
  local has, o = {}, {}
  local t = F.TRADES[trade]
  for _i, n in ipairs(t.two) do has[n] = true end
  local s = F.SCHOOLS[school or t.school or '']
  if not s then return o end
  for i, n in ipairs(s) do if not has[n] and (all or i <= 6) then o[#o + 1] = n end end
  if all then return o end
  local l = {}
  for i, at in ipairs({ 2, 4 }) do if level >= at and o[i] then l[#l + 1] = o[i] end end
  for i, at in ipairs({ 7, 8 }) do if level >= at then l[#l + 1] = s[6 + i] end end
  return l
end
-- what may be learned at level 4: the four of your own school that are nobody's trade. A trade without one has a thing from each of the four
function P.offer(trade)
  local t = F.TRADES[trade]
  if not t.school then return { 'candle', 'hurry', 'fogbank', 'splint' } end
  local s = F.SCHOOLS[t.school]
  return { s[3], s[4], s[5], s[6] }
end
-- o.gone: what was left behind by somebody who has walked home, 'matter', 'trade' or 'you'. They are Drowned from then on
-- o: name, title, fig, trade, level, way, school, second, all, salt, armor, attrs, oak, drowned, gift, rest of a KIND
function P.make(kind, o)
  local t = F.TRADES[o.trade]
  local lv, a = o.level or 1, o.attrs or P.start(o.trade)
  local k = { side = 1, trade = t.name, level = lv }
  for n, v in pairs(o) do if k[n] == nil and n ~= 'attrs' then k[n] = v end end
  k.of = o.trade
  if o.gone then k.drowned, k.hush, k.swims = true, true, true; k.strange = o.gone == 'you' or nil end
  local bare = o.gone == 'trade'               -- they still have the hands for it, and none of the rest
  for n, v in pairs(a) do k[n] = v end
  for i, at in ipairs(RISE) do if lv >= at then local n = LEAN[o.trade][(i - 1) % 2 + 1]; k[n] = math.min(8, k[n] + 1) end end
  local pe = P.PEOPLE[o.people or ''] or {}
  for n, v in pairs(pe) do if type(v) == 'boolean' then k[n] = v end end
  if pe.more then local n = LEAN[o.trade][1]; k[n] = math.min(8, k[n] + pe.more) end
  k.life = 10 + 2 * k.brawn + 2 * lv + (BODY[o.trade] and BODY[o.trade].life or 0) + (pe.life or 0)
  k.guard = 9 + k.grace + (o.armor or 2) + (BODY[o.trade] and BODY[o.trade].guard or 0) + (pe.guard or 0)
  k.move = o.move or 3
  k.soak, k.reads = BODY[o.trade] and BODY[o.trade].soak, BODY[o.trade] and BODY[o.trade].reads      -- a shield, and somebody who sees the next die
  k.does, k.more, k.breaker, k.ways = { t.blow, t.two[1], t.two[2] }, {}, t.breaker, nil
  local w = lv >= 3 and not bare and F.WAYS[o.way or t.ways[1]]
  if w then
    k.ways = { [o.way or t.ways[1]] = true }
    k.way, k.always = w.name, w.always
    k.more[1] = w.two[1]
    if lv >= 6 then k.more[2] = w.two[2] end
  end
  local s = F.TRADES[o.second or '']
  if s and lv >= 5 and s ~= t and not bare then k.more[#k.more + 1] = s.blow end
  local craft = t.school
  for _i, n in ipairs(bare and {} or P.learned(o.trade, o.school, lv, o.all)) do k.more[#k.more + 1] = n; craft = true end
  if #k.more == 0 then k.more = nil end
  if craft or (w and F.SKILL[w.two[1]].craft) then k.breath = 3 + k.nerve + (lv >= 5 and 2 or 0) + (lv >= 8 and 2 or 0) else k.breath = nil end
  k.lamp = o.trade == 'lamp' or nil
  k.twice = lv >= 10 or nil
  local salt = o.salt or 0
  k.craft = salt >= 8 and 2 or salt >= 4 and 1 or nil
  k.about = P.about(k)
  k.rest = k.about:gsub('^.-%. ', '', 1)
  F.KIND[kind] = k
  return k
end
-- what the panel says of somebody at the start: their three buttons in a line each
local SAYS = {
  lead = 'Strike: {lead} harm.', stand = 'Stand: take the blows meant for your neighbors.', ram = 'Ram: {ram} harm, and they go 2 squares.',
  throw = 'Throw: {throw} harm from 3 squares, then pull or rip.', haul = 'Haul: drag anybody 2 squares.', pin = 'Pin: {pin} harm, and they cannot walk.',
  lamp = 'Lamp: {lamp} harm from 2 squares, and they burn.', flare = 'Set light: burn a pool, or fog one.', leave = 'Night light: a friend who falls gets up.',
  bell = 'Bell: {bell} harm, a shove, and a friend mends {chime}.', toll = 'Toll: foes in brine lose their turn.', steady = 'Steady: {steady} life, or up from under.',
  knife = 'Knife: {knife} harm, or {sneak} from hiding.', hide = 'Hide: foes cannot find you until you strike.', lie = 'Lie: a foe goes for one of its own.',
  douse = 'Douse: {douse} harm, and it leaves brine.', flood = 'Flood: brine on five squares.', borrow = 'Borrow: {borrow} life for a friend. Somebody pays.',
  crack = 'Crack: {crack} harm, then the arm or the leg.', setit = 'Set: a friend is whole again, and limps.', ox = 'Ox: 3 more harm on a friend’s blows.',
  spark = 'Spark: {spark} harm from 3 squares, and it jumps.', hail = 'Hail: {hail} harm on five squares.', squall = 'Squall: foes near you are blown back.',
  fist = 'Fist: {fist} harm, and harder each time.', heave = 'Heave: {heave} harm, and over your shoulder.', comeon = 'Come on: they go for you, and you hit back.',
  hook = 'Boathook: {hook} harm, and it is easier for a friend.', order = 'Order: a friend has one more action.', belay = 'Belay: a foe forgets its plan.',
}
-- what nobody else can do
P.ONLY = {
  lead = 'Your shield takes {soak} off every blow that lands.',
  harpoon = 'When a Throw lands you choose: pull them in, or rip it out for {rip} more.',
  fist = 'Every Fist on the same foe is harder than the last.',
  bone = 'When a Crack lands you choose: the arm, or the leg.',
  wreck = 'Your Knife is critical on an 18, and on a 15 if a friend is beside them too.',
  pilot = 'You see the first die of every round before it is thrown.',
  lamp = 'Whoever your Lamp hits burns for 2 rounds, {burn} in each.',
  bell = 'When your Bell lands, whoever needs it most mends {chime}.',
  tide = 'The tide is in one round, for 2 more harm, and out the next, for 3 more life.',
  rain = 'A Spark that does the most it can strikes again.',
}
P.SAYS = SAYS
-- the numbers are filled in for whoever it is when it is shown: F.tell
function P.about(k) return SAYS[k.does[1]] .. ' ' .. SAYS[k.does[2]] .. ' ' .. SAYS[k.does[3]] end
return P
