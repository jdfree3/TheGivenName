-- Who fights in the Lab, and where. All of it invented for the Practice Shore: nobody here is in the game.
local F = require('fight')
require('foes')
local K = F.KIND
-- level 3. Life 10 + 2 Brawn + 2 a level, Guard 9 + Grace + armor
K.you = { side = 1, fig = 20, name = 'you', title = 'You', trade = 'Bellringer', level = 3, brawn = 3, grace = 2, wits = 3, nerve = 4, voice = 4,
  life = 22, guard = 14, move = 3, breath = 7, does = { 'bell', 'toll', 'steady' }, breaker = 'peal',
  about = 'Bell: {bell} harm, a shove, and a friend mends {chime}. Toll: foes in brine lose their turn. Steady: {steady} life, or up from under.',
  rest = 'Toll: foes in brine lose their turn. Steady: {steady} life, or up from under.' }
K.tam = { side = 1, fig = 1, name = 'Tam', title = 'Tam', trade = 'Harpooner', level = 3, brawn = 5, grace = 4, wits = 2, nerve = 2, voice = 3,
  life = 26, guard = 15, move = 3, gift = true, does = { 'throw', 'haul', 'pin' }, breaker = 'line',
  about = 'Throw: {throw} harm from 3 squares, then pull or rip. Haul: drag anybody 2 squares. Pin: {pin} harm, and they cannot walk.',
  rest = 'Haul: drag anybody 2 squares. Pin: {pin} harm, and they cannot walk.' }
K.tallow = { side = 1, fig = 2, name = 'Mrs Tallow', title = 'Mrs Tallow', trade = 'Lampwright', level = 3, brawn = 2, grace = 3, wits = 5, nerve = 4, voice = 2,
  life = 20, guard = 14, move = 3, breath = 7, lamp = true, does = { 'lamp', 'flare', 'leave' }, breaker = 'day',
  about = 'Lamp: {lamp} harm from 2 squares, and they burn. Set light: burn a pool, or fog one. Night light: a friend who falls gets up.',
  rest = 'Set light: burn a pool, or fog one. Night light: a friend who falls gets up.' }
K.copy = { side = 1, fig = 3, name = 'Fair Copy', title = 'Fair Copy', trade = 'Breakwater', level = 3, brawn = 5, grace = 2, wits = 2, nerve = 4, voice = 3,
  life = 30, guard = 16, move = 3, oak = true, soak = true, does = { 'lead', 'stand', 'ram' }, breaker = 'no',
  about = 'Strike: {lead} harm. Stand: take the blows meant for your neighbors. Ram: {ram} harm, and they go 2 squares.',
  rest = 'Stand: take the blows meant for your neighbors. Ram: {ram} harm, and they go 2 squares.' }
local C = { party = { 'you', 'tam', 'tallow', 'copy' } }
C.fights = {
  low = { id = 'low', title = 'The Low Landing',
    units = { { 'you', 0, 3 }, { 'tam', 1, 2 }, { 'tallow', 1, 4 }, { 'copy', 2, 1 }, { 'bailiff', 4, 1 }, { 'caller', 3, 2 }, { 'caller', 5, 2 }, { 'caller', 4, 3 }, { 'curate', 5, 0 },
      { 'rock', 0, 0 }, { 'rock', 5, 4 }, { 'barrel', 2, 3 } },
    ground = { brine = { 3, 1, 4, 1, 4, 2, 3, 2, 5, 2, 4, 3 } }, bag = { bandage = 2, pitch = 1, oil = 1, salt = 1 } },
  light = { id = 'light', title = 'The False Light',
    units = { { 'you', 0, 2 }, { 'tam', 1, 1 }, { 'tallow', 0, 4 }, { 'copy', 1, 3 }, { 'linkman', 4, 0 }, { 'wrecker', 3, 1 }, { 'wrecker', 4, 1 }, { 'wrecker', 4, 3 }, { 'lanternmouth', 5, 2 },
      { 'rock', 2, 0 }, { 'barrel', 3, 3 }, { 'rock', 5, 4 } },
    ground = { oil = { 2, 2, 2, 3 }, brine = { 3, 4, 4, 4 } }, bag = { bandage = 2, pitch = 1, oil = 1, salt = 1 } },
}

------------------------------------------------------------------ the drill hall: any trade, any level, with whoever is about
local P, Late, Five, Six = require('people'), require('late'), require('five'), require('six')
C.LATE, C.FIVE = Late, Five
C.PEOPLE = {
  you = { fig = 20, name = 'you', title = 'You' },
  tam = { fig = 1, name = 'Tam', title = 'Tam', trade = 'harpoon', gift = true, way = 'lineman', second = 'pilot', school = 'bone' },
  tallow = { fig = 2, name = 'Mrs Tallow', title = 'Mrs Tallow', trade = 'lamp', way = 'keeper', second = 'bone', school = 'lamp' },
  copy = { fig = 3, name = 'Fair Copy', title = 'Fair Copy', trade = 'lead', oak = true, way = 'seawall', second = 'bell', school = 'bell' },
  loosely = { fig = 23, name = 'Mr Loosely', title = 'Mr Loosely', trade = 'wreck', way = 'cutpurse', second = 'harpoon', school = 'lamp' },
  spill = { fig = 24, name = 'Spill', title = 'Spill', trade = 'tide', way = 'spring', second = 'lamp', school = 'brine' },
  tuck = { fig = 25, name = 'Nan Tuck', title = 'Nan Tuck', trade = 'bone', way = 'surgeon', second = 'lead', school = 'bone' },
  purl = { fig = 26, name = 'Ensign Purl', title = 'Ensign Purl', trade = 'pilot', way = 'navigator', second = 'wreck', school = 'bell' },
}
C.FRIENDS = { { 'tam', 'tallow', 'copy' }, { 'loosely', 'spill', 'tuck' }, { 'purl', 'tuck', 'copy' }, { 'spill', 'purl', 'tam' }, { 'loosely', 'tallow', 'purl' }, Five.THREE }      -- the sixth is whoever was chosen at the fire
C.TRADES = { 'lead', 'harpoon', 'wreck', 'lamp', 'bell', 'tide', 'bone', 'pilot', 'rain', 'fist' }
-- what you are made of. The hall tries them all: people.lua has the rules
C.PEOPLES = { 'coast', 'selk', 'oak', 'drowned', 'benthe', 'hermit' }
C.KINDS = { coast = { 'Coastfolk', 'A bad roll again, once a fight' }, selk = { 'Selk', 'Swims, and mends in brine' }, oak = { 'Figurehead', 'Blades 2 less, fire 4 more' },
  drowned = { 'Drowned', 'Swims, and is missed once' }, benthe = { 'Benthe', 'Fog and dark hide nobody' }, hermit = { 'Hermit', 'Guard 2 more, Life 4 less' } }
C.LEVELS = { 1, 3, 6, 10 }
C.SCHOOLS = { 'lamp', 'bell', 'brine', 'bone' }
-- everybody as the hall has them. o: trade, way, school, level, all, friends, salt, and home: what each one who has walked home left behind
function C.drill(o)
  local function one(kind, p, me)
    local q = {}
    for k, v in pairs(p) do q[k] = v end
    q.level, q.all, q.gone = o.level, o.all, (o.home or {})[kind]
    if me then q.salt = o.salt; q.people = o.people or q.people; q.trade, q.way, q.school, q.second = o.trade, o.way, o.school, o.trade == 'bell' and 'harpoon' or 'bell' end
    return P.make(kind, q)
  end
  one('you', C.PEOPLE.you, true)
  for _i, n in ipairs(C.FRIENDS[o.friends]) do one(n, C.PEOPLE[n]) end
end
function C.usual()                             -- everybody as they are in the first two fights, and on the day out
  for k, v in pairs(C.BEFORE) do K[k] = v end
end
C.BEFORE = { you = K.you, tam = K.tam, tallow = K.tallow, copy = K.copy }
-- a fight with your four in place of whoever it was written for
function C.hall_fight(id, o)
  local d, n, at = C.fights[id] or C.halls[id], { 'you' }, 0
  for _i, f in ipairs(C.FRIENDS[o.friends]) do n[#n + 1] = f end
  local q, l = {}, {}
  for k, v in pairs(d) do q[k] = v end
  q.units, q.rank = l, o.level - 3
  for _i, u in ipairs(d.units) do
    if C.PEOPLE[u[1]] then
      at = at + 1
      if not (o.out or {})[n[at]] then l[#l + 1] = { n[at], u[2], u[3] } end      -- whoever is still out there is not here
    else l[#l + 1] = u end
  end
  q.id = 'h_' .. id
  local comes = {}
  for _i, k in ipairs(n) do comes[k] = true end
  q.stays = function(S)                        -- the rest have looked after the camp
    for _i, k in ipairs(C.BACK) do if not comes[k] and not (o.out or {})[k] then Five.STAYS[k][2](S) end end
  end
  return q
end
C.HALLS = { 'slip', 'low', 'light', 'sheet', 'under', 'stair', 'shift', 'lend', 'fund', 'guests', 'awning', 'sleepers', 'lost', 'bath', 'tin' }
C.SHORT = { slip = 'The Slipway', low = 'Low Landing', light = 'False Light', sheet = 'Under the Sheet', under = 'Understudies', stair = 'The Last Stair', shift = 'The Night Shift', lend = 'Lend and Sons', fund = 'The Treasurer', guests = 'Stone Guests', awning = 'The Awning', sleepers = 'Sleepwalkers', lost = 'Lost Property', bath = 'The Overflow', tin = 'The Collector' }
C.BACK = { 'you', 'tam', 'tallow', 'copy', 'loosely', 'spill', 'tuck', 'purl' }
C.HEARD = { slip = 'harriet', low = 'nineteen', light = 'thrift' }      -- the name that is said in the page before each
function C.title(id) id = id:gsub('^h_', ''); return (C.fights[id] or C.halls[id] or C.fights.low).title end
C.halls = {
  slip = { id = 'slip', title = 'The Slipway',
    units = { { 'you', 0, 2 }, { 'tam', 0, 1 }, { 'tallow', 0, 4 }, { 'copy', 1, 3 }, { 'caller', 3, 4 }, { 'wrecker', 4, 4 }, { 'wrecker', 3, 0 }, { 'curate', 5, 2 },
      { 'rock', 2, 1 }, { 'barrel', 3, 2 }, { 'rock', 5, 4 } },
    ground = { brine = { 3, 4, 4, 4, 4, 3, 2, 4 }, oil = { 3, 1 } }, bag = { bandage = 2, pitch = 1, oil = 1, salt = 1 } },
}
for k, v in pairs(Late.places) do C.halls[k] = v end
for k, v in pairs(Five.places) do C.halls[k] = v end
for k, v in pairs(Six.places) do C.halls[k] = v end
return C
