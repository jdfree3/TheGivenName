-- Who goes, and what they are made of. The player is built from what was said to the Reeve.
local F = require('fight')
require('foes')
require('trades')
local K = F.KIND
local C = { fights = {} }
local ATTR = { 'brawn', 'grace', 'wits', 'nerve', 'voice' }
C.ATTR = ATTR
-- trades. first: where the points go unless you say otherwise. knows: two knacks that come with it
C.TRADE = {
  bell = { trade = 'Bellringer', does = { 'bell', 'toll', 'steady' }, breaker = 'peal', craft = true, arm = 'bell2', leans = 'Voice and Nerve', text = 'You ring people home. The dead hear it best, but everybody hears it.', first_blow = 'Bell: 5 harm and a shove.', first = { 3, 2, 2, 4, 4 }, knows = { 'persuade', 'endure' },
    rest = 'Toll: foes standing in brine lose their turn. Steady: 6 life back, or up from under.' },
  harpoon = { trade = 'Harpooner', does = { 'throw', 'haul', 'pin' }, breaker = 'line', arm = 'harpoon2', leans = 'Brawn and Grace', text = 'You are good at getting hold of things that are over there.', first_blow = 'Throw: 6 harm from 3 squares, and it drags.', first = { 5, 4, 2, 2, 2 }, knows = { 'haul', 'handle' },
    rest = 'Haul: drag anybody 2 squares. Pin: 4 harm, and they cannot walk.' },
  lamp = { trade = 'Lampwright', does = { 'lamp', 'flare', 'leave' }, breaker = 'day', craft = true, lamp = true, arm = 'staff', leans = 'Wits and Nerve', text = 'You look after lights, and now and then one gets away from you.', first_blow = 'Lamp: 6 harm from 2 squares, and it lights oil.', first = { 2, 2, 5, 4, 2 }, knows = { 'notice', 'tinker' },
    rest = 'Set light: burn a pool, or fog one. Night light: a friend who falls gets up.' },
  lead = { trade = 'Breakwater', does = { 'lead', 'stand', 'ram' }, breaker = 'no', life = 4, arm = 'lead', leans = 'Brawn and Nerve', text = 'You stand in front of people. It is harder than it looks.', first_blow = 'Strike: 6 harm. You have a shield, and 4 more life.', first = { 5, 2, 2, 4, 2 }, knows = { 'endure', 'menace' },
    rest = 'Stand: take the blows meant for your neighbors. Ram: 4 harm, and they go 2 squares.' },
  wreck = { trade = 'Wrecker', life = 3, does = { 'knife', 'hide', 'lie' }, breaker = 'lights', arm = 'knife2', leans = 'Grace and Wits', text = 'You look after things that nobody was looking after. People have sometimes taken it the wrong way.', first_blow = 'Knife: 6 harm, or 12 from hiding.', first = { 2, 5, 4, 2, 2 }, knows = { 'sneak', 'deceive' },
    rest = 'Hide: foes cannot find you until you strike. Lie: a foe goes for one of its own.' },
  tide = { trade = 'Tidecaller', does = { 'douse', 'flood', 'borrow' }, breaker = 'high', craft = true, arm = 'bucket', leans = 'Wits and Nerve', text = 'You can call the sea. It is some years since it called back.', first_blow = 'Douse: 5 harm from 3 squares, and it leaves brine.', first = { 2, 2, 5, 4, 2 }, knows = { 'lore', 'endure' },
    rest = 'Flood: brine on five squares. Borrow: 8 life for a friend, and somebody pays 4.' },
  bone = { trade = 'Bonesetter', does = { 'crack', 'setit', 'ox' }, breaker = 'bones', craft = true, life = 3, arm = 'mallet', leans = 'Brawn and Wits', text = 'You put people back together. It helps to know how they come apart.', first_blow = 'Crack: 5 harm, and they hit less hard.', first = { 5, 2, 4, 2, 2 }, knows = { 'handle', 'tinker' },
    rest = 'Set: a friend is whole again, and limps. Ox: 3 more harm on a friend’s blows.' },
  pilot = { trade = 'Pilot', does = { 'hook', 'order', 'belay' }, breaker = 'hands', arm = 'boathook', leans = 'Wits and Voice', text = 'You tell people where to go, and they find that they have gone there.', first_blow = 'Boathook: 5 harm from 2 squares, and it is easier for a friend.', first = { 2, 2, 5, 2, 4 }, knows = { 'notice', 'persuade' },
    rest = 'Order: a friend has one more action. Belay: a foe forgets its plan.' },
  rain = { trade = 'Rainmaker', does = { 'spark', 'hail', 'squall' }, breaker = 'weather', craft = true, arm = 'vane', leans = 'Nerve and Grace', text = 'You have brought hail, fog, lightning and, once, fish. You are still working on the rain.', first_blow = 'Spark: 4 harm from 3 squares, and 2 to whoever is beside them.', first = { 2, 4, 2, 5, 2 }, knows = { 'endure', 'lore' },
    rest = 'Hail: 5 harm on five squares, to anybody. Squall: foes near you go back 2 squares.' },
  fist = { trade = 'Stevedore', does = { 'fist', 'heave', 'comeon' }, breaker = 'unload', life = 4, arm = 'wraps', leans = 'Brawn and Voice', text = 'You empty ships. There have been no ships for eleven years, and you have a good deal left over.', first_blow = 'Fist: 5 harm, and 2 more for each one before it on the same foe.', first = { 5, 2, 2, 2, 4 }, knows = { 'haul', 'menace' },
    rest = 'Heave: 4 harm, and they come down behind you. Come on: they go for you, and you hit back.' },
}
C.PEOPLE = {
  coast = { fig = 20, gift = true, more = 1, name = 'Coastfolk', text = 'You are from here, or from somewhere so like it that nobody has ever asked. That is the great thing about it.', gives = 'Once a fight, throw a bad roll again. You also have one more point to place.' },
  selk = { fig = 0, swims = true, mends = true, name = 'Selk', text = 'You were a seal, with somewhere else to be. When the water went you had your skin with you, and no use for it.', gives = 'You cross brine as if it were dry, and mend 2 a round while you stand in it.' },
  oak = { fig = 3, oak = true, name = 'Figurehead', text = 'You were carved for the front of a ship, and you woke up when it was lost. You are very patient, and easy to surprise from behind.', gives = 'Blades do 2 less, and fire does 4 more. You are mended with nails and pitch, not bandages.' },
  drowned = { fig = 20, swims = true, drowned = true, hush = true, name = 'Drowned', text = 'You are cold to touch, and you never quite dry. You do not know whose you were. Some towns shut the door at sundown.', gives = 'You cross brine, and mend 2 a round in it. The sea’s own miss you once, out of politeness.' },
  benthe = { fig = 9, deep = true, name = 'Benthe', text = 'Your people lived at the bottom, and were happy there. You are exact, and long lived, and no good in the mornings.', gives = 'Fog and dark do not hide anybody from you.' },
  hermit = { fig = 10, guard = 2, life = -4, name = 'Hermit', text = 'You are the size of a large dog, and you live in whatever fits. At present it is a stove. People step on you.', gives = 'Guard 2 more, for the house. Life 4 less, for what is in it.' },
}
C.PEOPLES = { 'coast', 'selk', 'oak', 'drowned', 'benthe', 'hermit' }
C.TRADES = { 'lead', 'harpoon', 'fist', 'bone', 'wreck', 'pilot', 'lamp', 'bell', 'tide', 'rain' }
local function copy(t) local o = {}; for i, v in ipairs(t) do o[i] = v end return o end
local function person(id, q, level)
  local t, p = C.TRADE[q.trade], C.PEOPLE[q.people or 'coast']
  local k = { side = 1, fig = q.fig or p.fig, name = q.name, title = q.title, trade = t.trade, level = level, move = 3, does = copy(t.does), breaker = t.breaker, rest = t.rest, about = t.rest, lamp = t.lamp }
  for i, a in ipairs(ATTR) do k[a] = q.a[i] end
  if id == 'you' then k.gives = p.gives:gsub(' You also have.*$', '') end
  k.life = 10 + 2 * k.brawn + 2 * level + (t.life or 0) + (p.life or 0)
  k.guard = 9 + k.grace + (p.guard or 0)
  k.breath = t.craft and 3 + k.nerve or nil
  for _i, f in ipairs({ 'gift', 'swims', 'mends', 'oak', 'drowned', 'hush', 'deep' }) do if p[f] and (f ~= 'gift' or id == 'you') then k[f] = p[f] end end
  K[id] = k
end
function C.make(me, level)
  person('you', { name = 'you', title = 'You', trade = me.trade, people = me.people, a = me.a }, level)
  person('hedra', { name = 'Hedra', title = 'Hedra', trade = 'harpoon', fig = 1, a = { 5, 3, 3, 3, 2 } }, level)
  person('jory', { name = 'Jory', title = 'Jory', trade = 'bell', people = 'drowned', fig = 8, a = { 3, 2, 2, 4, 4 } }, level)
  person('merrin', { name = 'Merrin', title = 'Merrin', trade = 'lamp', fig = 2, a = { 2, 3, 4, 5, 2 } }, level)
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
