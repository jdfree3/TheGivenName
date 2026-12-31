-- Who goes, and what they are made of. The player is built from what was said to the Reeve.
local F = require('fight')
require('foes')
require('trades')
local Pe = require('people')
local K = F.KIND
local C = { fights = {} }
local ATTR = { 'brawn', 'grace', 'wits', 'nerve', 'voice' }
C.ATTR = ATTR
-- trades. first: where the points go unless you say otherwise. knows: two knacks that come with it
C.TRADE = {
  bell = { only = 'When your Bell lands, whoever needs it most mends {chime}.',
    trade = 'Bellringer', does = { 'bell', 'toll', 'steady' }, breaker = 'peal', craft = true, arm = 'bell2', leans = 'Voice and Nerve', text = 'You ring people home. The dead hear it best, but everybody hears it.', first_blow = 'Bell: {bell} harm, a shove, and a friend mends {chime}.', first = { 3, 2, 2, 4, 4 }, knows = { 'persuade', 'endure' },
    rest = 'Toll: foes in brine lose their turn. Steady: {steady} life, or up from under.' },
  harpoon = { only = 'When a Throw lands you choose: pull them in, or rip it out for {rip} more.',
    trade = 'Harpooner', does = { 'throw', 'haul', 'pin' }, breaker = 'line', arm = 'harpoon2', leans = 'Brawn and Grace', text = 'You are good at getting hold of things that are over there.', first_blow = 'Throw: {throw} harm from 3 squares, then pull or rip.', first = { 5, 4, 2, 2, 2 }, knows = { 'haul', 'handle' },
    rest = 'Haul: drag anybody 2 squares. Pin: {pin} harm, and they cannot walk.' },
  lamp = { only = 'Whoever your Lamp hits burns for 2 rounds, {burn} in each.',
    trade = 'Lampwright', does = { 'lamp', 'flare', 'leave' }, breaker = 'day', craft = true, lamp = true, arm = 'staff', leans = 'Wits and Nerve', text = 'You look after lights, and now and then one gets away from you.', first_blow = 'Lamp: {lamp} harm from 2 squares, and they burn.', first = { 2, 2, 5, 4, 2 }, knows = { 'notice', 'tinker' },
    rest = 'Set light: burn a pool, or fog one. Night light: a friend who falls gets up.' },
  lead = { only = 'Your shield takes {soak} off every blow that lands.',
    trade = 'Breakwater', does = { 'lead', 'stand', 'ram' }, breaker = 'no', life = 4, soak = true, arm = 'lead', leans = 'Brawn and Nerve', text = 'You stand in front of people. It is harder than it looks.', first_blow = 'Strike: {lead} harm.', first = { 5, 2, 2, 4, 2 }, knows = { 'endure', 'menace' },
    rest = 'Stand: take the blows meant for your neighbors. Ram: {ram} harm, and they go 2 squares.' },
  wreck = { only = 'Your Knife is critical on an 18, and on a 15 if a friend is beside them too.',
    trade = 'Wrecker', life = 3, does = { 'knife', 'hide', 'lie' }, breaker = 'lights', arm = 'knife2', leans = 'Grace and Wits', text = 'You look after things that nobody was looking after. People have sometimes taken it the wrong way.', first_blow = 'Knife: {knife} harm, or {sneak} from hiding.', first = { 2, 5, 4, 2, 2 }, knows = { 'sneak', 'deceive' },
    rest = 'Hide: foes cannot find you until you strike. Lie: a foe goes for one of its own.' },
  tide = { only = 'The tide is in one round, for 2 more harm, and out the next, for 3 more life.',
    trade = 'Tidecaller', does = { 'douse', 'flood', 'borrow' }, breaker = 'high', craft = true, arm = 'bucket', leans = 'Wits and Nerve', text = 'You can call the sea. It is some years since it called back.', first_blow = 'Douse: {douse} harm, and it leaves brine.', first = { 2, 2, 5, 4, 2 }, knows = { 'lore', 'endure' },
    rest = 'Flood: brine on five squares. Borrow: {borrow} life for a friend. Somebody pays.' },
  bone = { only = 'When a Crack lands you choose: the arm, or the leg.',
    trade = 'Bonesetter', does = { 'crack', 'setit', 'ox' }, breaker = 'bones', craft = true, life = 3, arm = 'mallet', leans = 'Brawn and Wits', text = 'You put people back together. It helps to know how they come apart.', first_blow = 'Crack: {crack} harm, then the arm or the leg.', first = { 5, 2, 4, 2, 2 }, knows = { 'handle', 'tinker' },
    rest = 'Set: a friend is whole again, and limps. Ox: 3 more harm on a friend’s blows.' },
  pilot = { only = 'You see the first die of every round before it is thrown.',
    trade = 'Pilot', does = { 'hook', 'order', 'belay' }, breaker = 'hands', reads = true, arm = 'boathook', leans = 'Wits and Voice', text = 'You tell people where to go, and they find that they have gone there.', first_blow = 'Boathook: {hook} harm, and it is easier for a friend.', first = { 2, 2, 5, 2, 4 }, knows = { 'notice', 'persuade' },
    rest = 'Order: a friend has one more action. Belay: a foe forgets its plan.' },
  rain = { only = 'A Spark that does the most it can strikes again.',
    trade = 'Rainmaker', does = { 'spark', 'hail', 'squall' }, breaker = 'weather', craft = true, arm = 'vane', leans = 'Nerve and Grace', text = 'You have brought hail, fog, lightning and, once, fish. You are still working on the rain.', first_blow = 'Spark: {spark} harm from 3 squares, and it jumps.', first = { 2, 4, 2, 5, 2 }, knows = { 'endure', 'lore' },
    rest = 'Hail: {hail} harm on five squares. Squall: foes near you are blown back.' },
  fist = { only = 'Every Fist on the same foe is harder than the last.',
    trade = 'Stevedore', does = { 'fist', 'heave', 'comeon' }, breaker = 'unload', life = 4, arm = 'wraps', leans = 'Brawn and Voice', text = 'You empty ships. There have been none for eleven years, and you have a good deal left over.', first_blow = 'Fist: {fist} harm, and harder each time.', first = { 5, 2, 2, 2, 4 }, knows = { 'haul', 'menace' },
    rest = 'Heave: {heave} harm, and over your shoulder. Come on: they go for you, and you hit back.' },
}
C.PEOPLE = {
  coast = { fig = 20, gift = true, more = 1, name = 'Coastfolk', text = 'You are from here, or from somewhere so like it that nobody has ever asked. That is the great thing about it.', gives = 'Once a fight, throw a bad roll again. You also have one more point to place.' },
  selk = { fig = 0, swims = true, mends = true, name = 'Selk', text = 'You were a seal, once, for a very short time. Nobody has ever told you so. You have only wondered why you like the rain.', gives = 'You cross brine as if it were dry, and mend 2 a round while you stand in it.' },
  oak = { fig = 3, oak = true, name = 'Figurehead', text = 'You were carved for the front of a ship, and you woke up when it was lost. You are very patient, and easy to surprise from behind.', gives = 'Blades do 2 less, and fire does 4 more. You are mended with nails and pitch, not bandages.' },
  drowned = { fig = 20, swims = true, drowned = true, hush = true, name = 'Drowned', text = 'You are cold to touch, and you never quite dry. You do not know whose you were. Some towns shut the door at sundown.', gives = 'You cross brine, and mend 2 a round in it. The sea’s own miss you once, out of politeness.' },
  benthe = { fig = 9, deep = true, name = 'Benthe', text = 'Your people lived at the bottom, and were happy there. You are exact, and long lived, and no good in the mornings.', gives = 'Fog and dark do not hide anybody from you.' },
  hermit = { fig = 10, guard = 2, life = -4, name = 'Hermit', text = 'You are the size of a large dog, and you live in whatever fits. At present it is a stove. People step on you.', gives = 'Guard 2 more, for the house. Life 4 less, for what is in it.' },
}
C.PEOPLES = { 'coast', 'selk', 'oak', 'drowned', 'benthe', 'hermit' }
C.TRADES = { 'lead', 'harpoon', 'fist', 'bone', 'wreck', 'pilot', 'lamp', 'bell', 'tide', 'rain' }
local function copy(t) local o = {}; for i, v in ipairs(t) do o[i] = v end return o end
C.base = {}                                    -- everybody as they were before anything was changed: turn.lua asks about it
local function person(id, q, level)
  C.base[id] = q
  local m = C.made and C.made[id] or {}        -- what has been said of them since
  local trade, a = m.trade or q.trade, copy(m.a or q.a)
  local t, p, turned = C.TRADE[trade], C.PEOPLE[q.people or 'coast'], level >= 3 and m.way and F.WAYS[m.way]
  if level >= 3 then for i, n in ipairs(ATTR) do if n == Pe.LEAN[trade][1] then a[i] = math.min(8, a[i] + 1) end end end
  local k = { side = 1, fig = q.fig or p.fig, name = q.name, title = q.title, trade = t.trade, level = level, move = 3, does = copy(t.does), breaker = t.breaker, rest = t.rest, about = t.rest, lamp = t.lamp, soak = t.soak, reads = t.reads }
  for i, n in ipairs(ATTR) do k[n] = a[i] end
  k.of = trade
  if id == 'you' then                          -- drawn as their people and their trade are (sealed/workshop/art/you.h has the same order)
    k.gives = p.gives:gsub(' You also have.*$', '')
    local a, b
    for i, n in ipairs(C.PEOPLES) do if n == q.people then a = i - 1 end end
    for i, n in ipairs(C.TRADES) do if n == trade then b = i - 1 end end
    k.look = a and b and a .. b or nil
  elseif q.drawn and trade ~= q.trade then     -- with a trade that they did not come with: mates.h, a letter for each of them
    for i, n in ipairs(C.TRADES) do if n == trade then k.look = q.drawn .. i - 1 end end
  end
  k.life = 10 + 2 * k.brawn + 2 * level + (t.life or 0) + (p.life or 0)
  k.guard = 9 + k.grace + (p.guard or 0)
  local more = {}
  if turned then k.ways = { [m.way] = true }; k.way, k.always = turned.name, turned.always; more[1] = turned.two[1] end
  if level >= 4 and m.work then more[#more + 1] = m.work end
  k.more = #more > 0 and more or nil
  local craft = t.craft
  for _i, n in ipairs(more) do craft = craft or F.SKILL[n].craft end
  k.breath = craft and 3 + k.nerve or nil
  for _i, f in ipairs({ 'gift', 'swims', 'mends', 'oak', 'drowned', 'hush', 'deep' }) do if p[f] and (f ~= 'gift' or id == 'you') then k[f] = p[f] end end
  K[id] = k
end
C.person = person
function C.make(me, level)
  person('you', { name = 'you', title = 'You', trade = me.trade, people = me.people, a = me.a }, level)
  person('hedra', { name = 'Hedra', title = 'Hedra', trade = 'harpoon', fig = 1, drawn = 'a', a = { 5, 3, 3, 3, 2 } }, level)
  person('jory', { name = 'Jory', title = 'Jory', trade = 'bell', people = 'drowned', fig = 8, drawn = 'b', a = { 3, 2, 2, 4, 4 } }, level)
  person('merrin', { name = 'Merrin', title = 'Merrin', trade = 'lamp', fig = 2, drawn = 'c', a = { 2, 3, 4, 5, 2 } }, level)
  K.jory.hush = nil                            -- they have finished being surprised at him
end
C.make({ trade = 'bell', people = 'coast', a = { 3, 2, 2, 4, 4 } }, 1)
F.KIND.watcher = { side = 0, fig = 1, person = true, name = 'Hedra' }

C.fights.steps = { id = 'steps', title = 'The harbor steps', soft = 0.6, ease = 3, all_for = 'you', lost = '1C20', won = '1C18', talked = '1C19',
  units = { { 'you', 0, 3 }, { 'hedra', 1, 1 }, { 'jory', 2, 3 }, { 'caller', 4, 1 }, { 'caller', 5, 2 }, { 'caller', 4, 4 }, { 'rock', 0, 0 }, { 'barrel', 2, 0 } },
  ground = { brine = { 3, 2, 4, 2, 4, 1, 5, 2, 3, 3, 4, 3 } } }
C.fights.hollow = { id = 'hollow', title = 'Found property', soft = 0.9, ease = 1, lost = 'HO32', won = 'HO30', talked = 'HO31',
  units = { { 'you', 1, 3 }, { 'hedra', 1, 1 }, { 'jory', 0, 2 }, { 'merrin', 0, 4 }, { 'bailiff', 4, 2 }, { 'curate', 5, 0 }, { 'rock', 3, 0 }, { 'rock', 2, 4 }, { 'rock', 5, 4 } },
  ground = { brine = { 3, 2, 3, 3, 4, 3 } } }
C.fights.rock = { id = 'rock', title = 'Under the light', soft = 0.95, ease = 0, lost = 'FS33', won = 'FS31', talked = 'FS32',
  units = { { 'you', 0, 2 }, { 'hedra', 1, 1 }, { 'jory', 0, 4 }, { 'merrin', 1, 3 }, { 'linkman', 5, 1 }, { 'wrecker', 4, 2 }, { 'wrecker', 4, 3 }, { 'rock', 0, 0 }, { 'rock', 3, 0 }, { 'barrel', 3, 4 }, { 'rock', 5, 4 } },
  ground = { oil = { 3, 1, 3, 2 }, brine = { 2, 4 } } }
C.fights.rafters = { id = 'rafters', title = 'Three in the rafters', soft = 1.25, ease = -1, lost = 'RB55', won = 'RB58', talked = 'RB54',
  units = { { 'you', 1, 2 }, { 'hedra', 0, 1 }, { 'jory', 0, 3 }, { 'merrin', 1, 4 }, { 'curate', 5, 1 }, { 'curate', 5, 3 }, { 'curate', 4, 4 }, { 'caller', 3, 1 }, { 'caller', 4, 2 }, { 'barrel', 2, 0 }, { 'barrel', 2, 4 } },
  ground = { brine = { 3, 1, 4, 2, 3, 2, 4, 1 }, oil = { 3, 4 } } }
return C
