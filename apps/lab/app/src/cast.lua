-- Who fights in the Lab, and where. All of it invented for the Practice Shore: nobody here is in the game.
local F = require('fight')
require('foes')
local K = F.KIND
-- level 3. Life 10 + 2 Brawn + 2 a level, Guard 9 + Grace + armor
K.you = { side = 1, fig = 20, name = 'you', title = 'You', trade = 'Bellringer', level = 3, brawn = 3, grace = 2, wits = 3, nerve = 4, voice = 4,
  life = 22, guard = 14, move = 3, breath = 7, does = { 'bell', 'toll', 'steady' }, breaker = 'peal',
  about = 'Bell: 5 harm and a shove. Toll: foes standing in brine lose their turn. Steady: 7 life back, or up from under.',
  rest = 'Toll: foes standing in brine lose their turn. Steady: 7 life back, or up from under.' }
K.tam = { side = 1, fig = 1, name = 'Tam', title = 'Tam', trade = 'Harpooner', level = 3, brawn = 5, grace = 4, wits = 2, nerve = 2, voice = 3,
  life = 26, guard = 15, move = 3, gift = true, does = { 'throw', 'haul', 'pin' }, breaker = 'line',
  about = 'Throw: 7 harm from 3 squares, and they come one nearer. Haul: drag anybody 2 squares. Pin: 4 harm, and they cannot walk.',
  rest = 'Haul: drag anybody 2 squares. Pin: 4 harm, and they cannot walk.' }
K.tallow = { side = 1, fig = 2, name = 'Mrs Tallow', title = 'Mrs Tallow', trade = 'Lampwright', level = 3, brawn = 2, grace = 3, wits = 5, nerve = 4, voice = 2,
  life = 20, guard = 14, move = 3, breath = 7, lamp = true, does = { 'lamp', 'flare', 'leave' }, breaker = 'day',
  about = 'Lamp: 5 harm from 2 squares, and it lights oil. Set light: burn a pool, or fog one. Night light: a friend who falls gets up.',
  rest = 'Set light: burn a pool, or fog one. Night light: a friend who falls gets up.' }
K.copy = { side = 1, fig = 3, name = 'Fair Copy', title = 'Fair Copy', trade = 'Breakwater', level = 3, brawn = 5, grace = 2, wits = 2, nerve = 4, voice = 3,
  life = 30, guard = 16, move = 3, oak = true, does = { 'lead', 'stand', 'ram' }, breaker = 'no',
  about = 'Strike: 5 harm. Stand: take the blows meant for your neighbors. Ram: 3 harm, and they go 2 squares.',
  rest = 'Stand: take the blows meant for your neighbors. Ram: 3 harm, and they go 2 squares.' }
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
return C
