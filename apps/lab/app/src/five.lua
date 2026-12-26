-- Four more fights with a rule of their own, on boards that are not all the same shape, and the fire where you choose who comes.
-- All of it invented for the Practice Shore: nobody and nothing here is in the game. The rules themselves are in boss.lua.
local F, B = require('fight'), require('boss')
local K = F.KIND
local up = F.up
local V = {}
local MOVES = require('read').MOVES
MOVES.porter, MOVES.lend, MOVES.treasurer, MOVES.guest = 'relieves,signs', 'takes', 'charges,bills', 'falls'

------------------------------------------------------------------ the Night Shift: each has come to relieve one of you
local function some(S, fn) for _i, u in ipairs(S.units) do if fn(u) then return true end end return false end
K.porter = B.relief({ fig = 43, name = 'a Night Porter', family = 'porters', life = 22, guard = 13, atk = 6, move = 2,
  says = {
    B.report('hurt', 'Report: somebody is hurt.', function(S) return some(S, function(u) return u.side == 1 and not u.gone and u.hp < u.max end) end),
    B.report('barrel', 'Report: the barrel is over.', function(S) return some(S, function(u) return u.kind == 'hull' end) end),
    B.report('fire', 'Report: there is a fire.', function(S) for i = 1, F.W * F.H do local g = S.ground[i]; if g and g.k == 'fire' then return true end end return false end),
    B.report('off', 'Report: somebody has gone off already.', function(S) return some(S, function(u) return u.gone == 'off' end) end),
    { text = 'Report: all quiet.', near = 2, when = function(_S, u, t) return t.want == u.id end, pass = function(_S, _u, t) t.knows = true end, yes = 'untrue' },
  } })

------------------------------------------------------------------ Mr Lend: what he hits comes off, and he hangs it up
local function things(S) local n = 0; for _k, v in pairs(S.bag) do n = n + v end return n end
K.lend = B.pegs({ fig = 44, name = 'Mr Lend', family = 'lenders', life = 36, guard = 14, atk = 9, move = 2, hits = 5, heavy = true,
  says = {
    { text = 'Buy it all back. (Three things from the bag)', near = 1, when = function(S) return things(S) >= 3 and B.hung(S) > 0 end,
      pass = function(S, _u, t)
        for _i = 1, 3 do
          local best
          for _k, k in ipairs({ 'salt', 'oil', 'pitch', 'bandage' }) do if (S.bag[k] or 0) > (best and S.bag[best] or 0) then best = k end end
          S.bag[best] = S.bag[best] - 1
        end
        B.all_down(S); F.leave(S, t, 'left')
      end, yes = 'bought' },
    { text = 'Ask what he would give you for himself.', attr = 'wits', dc = function(S) return 19 - 3 * math.min(3, S.fetched or 0) end,
      pass = function(S, _u, t) B.all_down(S); F.leave(S, t, 'left') end, yes = 'himself', no = 'nohimself' },
  } })

------------------------------------------------------------------ the Treasurer: harm does not hurt him. It is entered, and charged
K.treasurer = B.account({ fig = 45, name = 'the Treasurer', family = 'committee', life = 40, guard = 13, atk = 7, move = 2, hits = 5,
  says = {
    B.in_kind('bandage', 'Settle up. (A bandage)'),
    B.in_kind('salt', 'Settle up. (A bag of salt)'),
    { text = 'Dispute the last item.', attr = 'wits', dc = 14, when = function(_S, _u, t) return (t.owed or 0) > 0 end, pass = function(_S, _u, t) t.owed = t.owed // 2 end, yes = 'dispute', no = 'nodispute' },
  } })

------------------------------------------------------------------ the Stone Guests: what is looked at does not move
K.guest = B.watched({ fig = 46, name = 'a Stone Guest', family = 'guests', life = 34, guard = 14, atk = 9, move = 3, hits = 11, heavy = true,
  says = {
    { text = 'Ask it to dance.', attr = 'voice', dc = 13, pass = function(_S, _u, t) t.stun = true; t.kept = true end, yes = 'dance', no = 'nodance' },
  } })

------------------------------------------------------------------ where
local BAG = { bandage = 2, pitch = 1, oil = 1, salt = 1 }
local CROSS = { '.####.', '######', '######', '######', '.####.' }
local JETTY = { '......', '.####.', '######', '######', '......' }
V.places = {
  shift = { id = 'shift', title = 'The Night Shift', boss = true, hour = 'n',
    units = { { 'you', 0, 2 }, { 'tam', 1, 1 }, { 'tallow', 1, 3 }, { 'copy', 1, 2 }, { 'porter', 5, 1 }, { 'porter', 4, 0 }, { 'porter', 5, 4 }, { 'porter', 5, 2 }, { 'wrecker', 4, 3 }, { 'barrel', 3, 1 }, { 'rock', 2, 4 } },
    ground = {}, bag = BAG },
  lend = { id = 'lend', title = 'Lend and Sons', boss = true,
    units = { { 'you', 0, 2 }, { 'tam', 0, 1 }, { 'tallow', 0, 3 }, { 'copy', 1, 2 }, { 'lend', 4, 2 }, { 'wrecker', 4, 1 }, { 'wrecker', 4, 4 },
      { 'post', 3, 0 }, { 'post', 5, 1 }, { 'post', 5, 4 }, { 'post', 1, 4 }, { 'wall', 1, 0 }, { 'wall', 2, 0 }, { 'wall', 2, 3 }, { 'wall', 3, 3 }, { 'wall', 5, 0 } },
    ground = {}, bag = BAG },
  fund = { id = 'fund', title = 'The Treasurer', boss = true, slab = 'jetty', shape = JETTY,
    units = { { 'you', 0, 2 }, { 'tam', 1, 1 }, { 'tallow', 0, 3 }, { 'copy', 1, 2 }, { 'treasurer', 4, 2 }, { 'wrecker', 4, 1 }, { 'wrecker', 5, 3 }, { 'barrel', 3, 3 } },
    ground = {}, bag = BAG },
  guests = { id = 'guests', title = 'The Stone Guests', boss = true, slab = 'cross', shape = CROSS,
    units = { { 'you', 0, 2 }, { 'tam', 0, 1 }, { 'tallow', 0, 3 }, { 'copy', 1, 3 }, { 'guest', 5, 1 }, { 'guest', 4, 0 }, { 'guest', 4, 4 }, { 'guest', 5, 3 },
      { 'wall', 2, 1 }, { 'wall', 3, 1 }, { 'wall', 2, 2 }, { 'wall', 3, 2 } },
    ground = {}, bag = BAG },
}

------------------------------------------------------------------ the fire: three come with you, and the rest look after the camp
-- what each does if they stay: { said on the page, what it changes when the fight begins }
local function gives(k) return function(S) S.bag[k] = (S.bag[k] or 0) + 1 end end
V.STAYS = {
  tam = { 'Warms some pitch. One more nails and pitch.', gives('pitch') },
  tallow = { 'Fills a flask. One more flask of oil.', gives('oil') },
  copy = { 'Keeps watch while you sleep. 3 more life each.', function(S) for _i, u in ipairs(S.units) do if u.side == 1 then u.max, u.hp = u.max + 3, u.hp + 3 end end end },
  loosely = { 'Finds a bag of salt. Do not ask whose.', gives('salt') },
  spill = { 'Boils the water. 1 more Breath each.', function(S) for _i, u in ipairs(S.units) do if u.side == 1 and u.breath then u.breath = u.breath + 1 end end end },
  tuck = { 'Tears up a sheet. One more bandage.', gives('bandage') },
  purl = { 'Goes ahead to look. 1 more square a walk, in the first round.', function(S) S.fair = true end },
}
-- what they think of it: if they are coming, and if they are not
V.SAYS = {
  tam = { 'Tam is already standing. He has the harpoon in one hand and his supper in the other. “I can eat on the way,” he says.', 'Tam looks into the pot, so that you will not see his face. “Somebody has to see to the pitch,” he says. He has said it twice now.' },
  tallow = { 'Mrs Tallow trims the wick, and picks up the lamp. “We shall want this,” she says. She means that you will want her.', 'Mrs Tallow sets the lamp on a stone, on the side you will be coming back from. “I will leave it on,” she says.' },
  copy = { 'Fair Copy gets up without a word, and goes and stands in front of you, facing the way that you are going to go.', 'Fair Copy sits down by the fire, not too near it. It is made of wood, and has thought about this. “I do not sleep,” it says. “You may as well.”' },
  loosely = { 'Mr Loosely turns out his pockets, to show that he has nothing of yours. One of the things that falls out is yours.', '“Quite right,” says Mr Loosely. “Leave me with the bags.” Everybody moves their bag a little.' },
  spill = { 'Spill wrings out its sleeves. The puddle gets up, more or less, and comes along behind.', 'Spill holds both hands over the pot. The water in it leans toward them. “I shall be here,” says Spill. “So will this.”' },
  tuck = { 'Nan Tuck cracks her knuckles, one at a time, looking at your knees. “You will want me afterward,” she says, “so I had better come.”', 'Nan Tuck takes one end of a sheet in her teeth, and tears it into strips while she listens to you. She nods at the right places.' },
  purl = { 'Ensign Purl salutes. The hat falls off. “That was on purpose,” says Purl, and puts it on again.', 'Ensign Purl unfolds a chart, and turns it the other way up. “I shall go ahead, and come back, and tell you what is there,” says Purl.' },
}
V.THREE = { 'tam', 'tallow', 'copy' }
return V
