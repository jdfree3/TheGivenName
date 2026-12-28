-- Five more fights with a rule of their own: a line that can be cut down, somebody who leads you off by the hand, things that are
-- carried away, water that runs along a row, and a collector who does no harm at all. All of it invented for the Practice Shore:
-- nobody and nothing here is in the game. The rules themselves are in boss.lua.
local F, B = require('fight'), require('boss')
local K = F.KIND
local MOVES = require('read').MOVES
local V = {}
F.BLOW.leads, F.BLOW.yokes = true, true
MOVES.sleeper, MOVES.remover, MOVES.overflow, MOVES.collector = 'leads', 'unhooks,loads,yokes', 'floods', 'distrains,homeward'

------------------------------------------------------------------ Mr Lend again, with an awning on four posts
K.lend.dusk = function(S) for _i, o in ipairs(S.units) do if F.kind(o).corner and o.cut == S.round then return { what = 'ties' } end end return nil end

------------------------------------------------------------------ Sleepwalkers: they take whoever is by themselves for a walk
K.sleeper = B.led({ fig = 43, name = 'a Sleepwalker', family = 'sleepers', life = 30, guard = 13, atk = 10, move = 3, hits = 9,
  says = {
    { text = 'Turn it round, and point it home.', near = 1, attr = 'voice', dc = function(S, u) return B.fast(S, u) and 9 or 15 end, pass = function(S, _u, t) F.leave(S, t, 'left') end, yes = 'home', no = 'nohome' },
    { text = 'Cough.', attr = 'wits', dc = 14, pass = function(_S, _u, t) t.stun = true end, yes = 'cough', no = 'nocough' },
  } })

------------------------------------------------------------------ Lost Property: they want what is hanging up, and not you
K.umbrella = { side = 0, fig = 47, figs = 48, name = 'a peg', carried = true, start = function(_S, u) u.has = true end,
  says_of = function(_S, t) return t.has and 'An umbrella, on a peg, with a ticket. Somebody is going to come back for it.' or 'A peg, and nothing on it.' end }
K.remover = B.carry({ fig = 12, name = 'a Removal Man', family = 'removers', life = 34, guard = 14, atk = 9, move = 3, hits = 9,
  says = {
    { text = 'Say that it is yours.', near = 4, attr = 'voice', dc = 13, when = function(_S, _u, t) return t.has ~= nil end, pass = function(S, _u, t) B.drop(S, t); t.stun = true end, yes = 'mine', no = 'nomine' },
    { text = 'Ask to see the ticket.', attr = 'wits', dc = 12, when = function(_S, _u, t) return t.has ~= nil end, pass = function(S, _u, t) B.drop(S, t); F.leave(S, t, 'left') end, yes = 'ticket', no = 'noticket' },
  } })

------------------------------------------------------------------ the Overflow: it runs along a row, and takes whoever is not tied on
K.p_lend = B.folk({ fig = 44, name = 'Mr Lend', there = 'He would like to know what the rope will cost him.' })
K.p_treasurer = B.folk({ fig = 45, name = 'the Treasurer', there = 'He is holding the ledger up out of the wet.' })
K.p_porter = B.folk({ fig = 43, name = 'a Night Porter', there = 'It has been on since six, and its candle has gone out.' })
K.overflow = B.current({ fig = 54, name = 'the Overflow', family = 'overflows', life = 150, guard = 13, atk = 9, move = 0, hits = 8, drowned = true, deaf = true, says = {} })

------------------------------------------------------------------ the Collector: it does no harm, and takes things
K.collector = B.distrain({ fig = 5, name = 'the Collector', family = 'collectors', life = 44, guard = 13, atk = 9, move = 3, heavy = true, low = true,
  says = { B.sit('Sit down on what you have. (Your whole turn)') } })
K.collector.boss = nil

local BAG = { bandage = 2, pitch = 1, oil = 1, salt = 1 }
V.places = {
  awning = { id = 'awning', title = 'The Awning', boss = true,
    units = { { 'you', 1, 2 }, { 'tam', 0, 1 }, { 'tallow', 0, 3 }, { 'copy', 0, 2 }, { 'lend', 4, 2 }, { 'wrecker', 4, 3 }, { 'corner', 1, 0 }, { 'corner', 5, 0 }, { 'corner', 1, 4 }, { 'corner', 5, 4 } },
    ground = {}, bag = BAG },
  sleepers = { id = 'sleepers', title = 'The Sleepwalkers', boss = true, hour = 'n',
    units = { { 'you', 1, 2 }, { 'tam', 0, 3 }, { 'tallow', 1, 1 }, { 'copy', 2, 3 }, { 'sleeper', 4, 1 }, { 'sleeper', 5, 3 }, { 'sleeper', 4, 4 }, { 'rock', 0, 0 }, { 'rock', 3, 0 }, { 'barrel', 2, 4 } },
    ground = { fog = { 4, 0, 5, 0, 5, 2, 4, 3, 5, 4 } }, bag = BAG },
  lost = { id = 'lost', title = 'Lost Property', boss = true,
    units = { { 'you', 0, 2 }, { 'tam', 0, 1 }, { 'tallow', 0, 3 }, { 'copy', 1, 4 }, { 'umbrella', 2, 0 }, { 'umbrella', 3, 0 }, { 'umbrella', 4, 0 }, { 'remover', 3, 1 }, { 'remover', 4, 1 }, { 'rock', 2, 4 } },
    ground = { brine = { 1, 2 } }, bag = BAG },
  bath = { id = 'bath', title = 'The Overflow', boss = true,
    units = { { 'you', 1, 2 }, { 'tam', 0, 1 }, { 'tallow', 0, 3 }, { 'copy', 1, 4 }, { 'p_lend', 2, 1 }, { 'p_treasurer', 3, 3 }, { 'p_porter', 3, 2 }, { 'overflow', 0, 2 }, { 'wall', 0, 0 }, { 'wall', 1, 0 }, { 'wall', 4, 0 }, { 'wall', 5, 0 } },
    ground = { brine = { 0, 2, 5, 2, 5, 1, 5, 3 } }, bag = BAG },
  tin = { id = 'tin', title = 'The Collector', boss = true,
    units = { { 'you', 1, 2 }, { 'tam', 0, 1 }, { 'tallow', 0, 3 }, { 'copy', 0, 2 }, { 'collector', 4, 2 }, { 'wrecker', 4, 0 }, { 'wrecker', 5, 4 }, { 'rock', 2, 0 }, { 'rock', 3, 4 } },
    ground = { brine = { 3, 1, 3, 2 } }, bag = BAG },
}
for id, q in pairs(V.places) do if id ~= 'awning' then q.words = 'words2.txt' end end
return V
