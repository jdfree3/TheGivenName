-- The Practice Shore: its places, what is sold there, who goes, and what they bring. All of it invented for
-- the Lab. The pages are in ../scenes, what people know in asks.txt, the journal in journal.txt.
local F, T, B = require('gear'), require('trip'), require('book')
require('cast')
local D = {}
D.party = { 'you', 'tam', 'tallow', 'copy' }
D.faces = { you = 'lyou', tam = 'ltam', tallow = 'ltallow', copy = 'lcopy' }
D.hour, D.dusk, D.dark, D.at = 8, 18, 21, 'gate'
D.water = { 20, 16, 12 }
D.tide = { false, 17, 15 }
D.knacks = { persuade = 2, notice = 1, lore = 1, handle = 1 }
D.helps = { knows_tea = 'What you heard about tea' }

------------------------------------------------------------------ the chart
D.chart, D.chart_wet, D.chart_title = 'lchart', 'lflood', 'The shore'
D.chart_text = 'Tap a place to see how far it is, and what it costs to walk there.'
D.order = { 'gate', 'village', 'drop', 'butts', 'wreck' }
D.places = {
  gate = { name = 'The gate', pic = 'lgate', x = 110, y = 62, side = 'right', first = 'GA05', hub = 'GA05', morning = 'GB01', text = 'Miss Crake, a pump, and a board with rules on it.', here = 'You are at the gate.' },
  village = { name = 'The village', pic = 'lvillage', x = 292, y = 152, side = 'right', first = 'VI01', hub = 'VI02', text = 'Three house fronts and a stall. Mrs Nance likes to be paid.', here = 'You are in the village, as far as there is one.' },
  drop = { name = 'The hole', title = 'The Little Drop', pic = 'ldrop', x = 399, y = 269, side = 'left', first = 'DR01', hub = 'DR02', text = 'Forty feet deep, with a rail. Mr Toller minds it.', here = 'You are at the hole.' },
  butts = { name = 'The butts', pic = 'lbutts', x = 104, y = 296, side = 'right', low = true, first = 'BU01', hub = 'BU02', text = 'Targets, and three men who are paid by the day to set upon people.', here = 'You are at the butts.' },
  wreck = { name = 'The wreck', pic = 'lwreck', x = 262, y = 402, side = 'right', low = true, first = 'WR01', hub = 'WR02', text = 'The Second Attempt. Mr Pell would like to be rescued.', here = 'You are at the wreck.' },
}
D.legs = { ['gate village'] = 1, ['gate butts'] = 1, ['gate wreck'] = 2, ['gate drop'] = 2, ['village drop'] = 1, ['village butts'] = 1, ['village wreck'] = 1, ['butts wreck'] = 1, ['drop wreck'] = 1, ['butts drop'] = 2 }
D.road = { 'RO01', 'RO03', 'RO04' }            -- something on the first three walks
D.flood, D.dry, D.camp, D.night = 'RO08', 'RO09', 'CA01', 'NI01'

------------------------------------------------------------------ things
local G = {}
D.goods = G
G.bell = { name = 'A fog bell', low = 'the bell', kind = 'Bell', slot = 'arm', price = 8, pic = 'lbell', skill = 'bell', about = 'Bell: {bell} harm, a shove, and a friend mends {chime}.', short = '{bell} harm, and a shove', facts = { '{bell} harm', 'Reach 1', 'Voice' },
  text = { 'It has a crack in it, and rings a little flat. The one before it had no crack, and nobody ever came to it.', 'A blow with it shoves a foe one square, and whichever of you needs it most hears it, and mends {chime}.' } }
G.staff = { name = 'A lamp staff', low = 'the lamp staff', kind = 'Lamp', slot = 'arm', price = 8, pic = 'lstaff', skill = 'lamp', about = 'Lamp: {lamp} harm from 2 squares, and they burn.', short = '{lamp} harm, and burns', facts = { '{lamp} harm', 'Reach 2', 'Wits' },
  text = { 'Mrs Tallow made the glass. She will tell you which side is the front.', 'Whoever it hits goes on burning for 2 rounds. If they are standing in oil, the oil goes up.' } }
G.harpoon = { name = 'A harpoon', low = 'the harpoon', kind = 'Harpoon', slot = 'arm', price = 10, pic = 'lharpoon', skill = 'throw', about = 'Throw: {throw} harm from 3 squares, then pull or rip.', short = '{throw} harm, pull or rip', facts = { '{throw} harm', 'Reach 3', 'Brawn' },
  text = { 'Tam has had it since he was twelve, when it was taller than he was.', 'When it lands you have the line. Pull, and they come one square nearer. Or rip it out, for {rip} more harm.' } }
G.lead = { name = 'Lead and shield', low = 'the shield', kind = 'Shield', slot = 'arm', price = 8, pic = 'llead', skill = 'lead', guard = 2, about = 'Strike: {lead} harm.', short = '{lead} harm, Guard 2', facts = { '{lead} harm', 'Reach 1', 'Guard 2' },
  text = { 'The lead is off a sounding line, and the shield is off a door. Fair Copy asked the door first.' } }
G.axe = { name = 'A boarding axe', low = 'the axe', kind = 'Axe', slot = 'arm', price = 8, pic = 'laxe', skill = 'hew', about = 'Hew: {hew} harm, and they are 2 easier to hit from then on.', short = '{hew} harm, and opens them', facts = { '{hew} harm', 'Reach 1', 'Brawn' },
  text = { 'For getting on to other people’s ships, and explaining yourself there.', 'Whoever it hits is 2 easier to hit for the rest of the fight, and it can be done twice.' } }
G.gaff = { name = 'A gaff', low = 'the gaff', kind = 'Pole', slot = 'arm', price = 6, pic = 'lgaff', skill = 'trip', about = 'Trip: {trip} harm from 2 squares, and they cannot walk.', short = '{trip} harm, and trips', facts = { '{trip} harm', 'Reach 2', 'Grace' },
  text = { 'It is for fish, who have never been asked.', 'Whoever it hits cannot walk on their next turn.' } }
G.knife = { name = 'A flensing knife', low = 'the knife', kind = 'Knife', slot = 'arm', price = 6, pic = 'lknife', skill = 'cut', about = 'Cut: {cut} harm, and once a turn a hit gives the action back.', short = '{cut} harm, twice', facts = { '{cut} harm', 'Reach 1', 'Grace' },
  text = { 'It has been sharpened so often that it is mostly handle.', 'Once a turn, when it hits, that blow costs no action.' } }
G.sword = { name = 'Practice', low = 'Practice', kind = 'A wooden sword', slot = 'arm', price = 2, pic = 'lsword', skill = 'whack', about = 'Whack: {whack} harm, and a foe who has not been whacked before sits out a turn.', short = '{whack} harm, and shames them', facts = { '{whack} harm', 'Reach 1', 'Grace' },
  text = { 'Every child on the coast has been hit with it, and most have done the hitting.', 'It does next to nothing. But the first time it lands on anybody, they are so ashamed that they sit out a turn.' } }
local oily = { name = 'Oilcloth', low = 'the oilcloth', kind = 'A coat', slot = 'worn', price = 4, pic = 'loilcloth', guard = 2, burns = true, short = 'Guard 2. It burns', facts = { 'Guard 2', 'It burns' },
  text = { 'It keeps out the wet, the wind, and most knives. It smells of whoever had it before.', 'Fire does 1 more harm to anybody inside it.' } }
G.coat1, G.coat2, G.coat3 = oily, oily, oily
G.stays = { name = 'Whalebone stays', low = 'the stays', kind = 'Armor', slot = 'worn', price = 9, pic = 'lstays', guard = 3, short = 'Guard 3', facts = { 'Guard 3', 'Does not burn' },
  text = { 'You cannot slouch in them, or be stabbed in them to speak of.', 'Tam says that he is not going to wear them. He has held them up against himself twice.' } }
G.brass = { name = 'Diver’s brass', low = 'the brass', kind = 'Armor', slot = 'worn', price = 14, pic = 'lbrass', guard = 6, move = 2, short = 'Guard 6. Two squares a walk', facts = { 'Guard 6', 'Two squares a walk' },
  text = { 'Everything that is said to you in it sounds like good news from a long way off.', 'Whoever wears it walks two squares, and not three.' } }
G.button = { name = 'A lucky button', low = 'the button', kind = 'For the cord', slot = 'cord', price = 0, pic = 'lbutton', short = 'It does nothing', facts = { 'It does nothing' },
  text = { 'Nothing has ever gone right because of it. You would not like to see what happens without it.' } }
G.cork = { name = 'A cork', low = 'the cork', kind = 'For the cord', slot = 'cord', price = 4, pic = 'lcork', light = true, short = 'Up again, the first time', facts = { 'Once a fight' },
  text = { 'It says SPARE on it.', 'The first time its owner goes under in a fight, they come straight up again with 1 life.' } }
G.whistle = { name = 'A whistle', low = 'the whistle', kind = 'For the cord', slot = 'cord', price = 6, pic = 'lwhistle', quick = true, short = 'One more action at the start', facts = { 'Once a fight' },
  text = { 'Mr Toller says that there is a trick to it, and that the trick is to mean it.', 'Its owner has one more action in the first round of every fight.' } }
G.rope = { name = 'A rope', low = 'the rope', kind = 'A useful thing', price = 4, pic = 'lrope', facts = { 'Helps' },
  text = { 'Sixty feet of it, and no knots that anybody has admitted to.', 'It is 1 more on the die when a rope would help.' } }
G.jug = { name = 'A jug', low = 'the jug', kind = 'A jug', price = 8, facts = { 'It holds water' }, text = { 'It was somebody’s mother’s.', 'It is, when you look at it properly, a very nice jug.' } }
G.bandage = { name = 'A bandage', kind = 'For the bag', price = 3, bag = 'bandage', facts = { '{bandage} life' }, text = { 'A sheet, once. It has somebody’s initials on it.', '{bandage} life back in a fight, or 9 out of one, and it closes a wound. No use to anybody made of oak.' } }
G.pitch = { name = 'Nails and pitch', kind = 'For the bag', price = 3, bag = 'pitch', facts = { '{pitch} life' }, text = { 'For boats, and for Fair Copy, who would rather not be called one.', '{pitch} life back in a fight, or 12 out of one, for anybody made of oak.' } }
G.oil = { name = 'A flask of oil', kind = 'For the bag', price = 3, bag = 'oil', facts = { 'Reach 3' }, text = { 'Throw it, and five squares are slippery. Put a light to it, and five squares are on fire.' } }
G.salt = { name = 'A bag of salt', kind = 'For the bag', price = 2, bag = 'salt', facts = { 'Reach 3' }, text = { 'You are standing on forty miles of it. This is the clean kind.', 'The drowned will not cross it, and it puts out fire.' } }
D.kit = { you = { arm = 'bell', worn = 'coat1', cord = 'button' }, tam = { arm = 'harpoon', worn = 'coat2' }, tallow = { arm = 'staff', worn = 'coat3' }, copy = { arm = 'lead' } }
D.bag = { bandage = 2, pitch = 1, oil = 1, salt = 0 }
D.bagged = { bandage = { 'one bandage', '% bandages' }, pitch = { 'nails and pitch, enough for once', 'nails and pitch, enough for %' }, oil = { 'one flask of oil', '% flasks of oil' }, salt = { 'one bag of salt', '% bags of salt' } }
D.shops = { nance = { title = 'Mrs Nance’s stall', goods = { 'bandage', 'pitch', 'oil', 'salt', 'rope', 'sword', 'knife', 'gaff', 'axe', 'stays' },
  says = 'Prices are in drams, and you can always put it back.', buys = '\u{201C}I will take it off your hands,\u{201D} says Mrs Nance. She gives half.', nothing = 'You have nothing loose to sell. What people have on is theirs until they take it off.' } }

------------------------------------------------------------------ things that are said aloud
D.says = { hole = { { 'duchess,dutchess', 'DR10' }, { '*', 'DR11' } } }
D.names = { duchess = 'Duchess. She lives in the hole. Mr Toller did not tell you that.' }
D.names_none = 'Some things here answer to a name and to nothing else. When you hear one, it is kept on this page.'
D.names_not = 'On the Flood nobody writes them down for you. You will have to remember, like everybody else.'

------------------------------------------------------------------ fights on the way
D.fights = {
  butts = { id = 'butts', title = 'Set upon', won = 'BU20', talked = 'BU21', lost = 'BU22',
    units = { { 'you', 0, 2 }, { 'tam', 1, 1 }, { 'tallow', 0, 4 }, { 'copy', 1, 3 }, { 'linkman', 5, 0 }, { 'wrecker', 4, 1 }, { 'wrecker', 4, 3 }, { 'barrel', 3, 0 }, { 'barrel', 2, 4 }, { 'rock', 5, 4 } },
    ground = { oil = { 3, 2 } } },
  hole = { id = 'hole', title = 'Forty feet down', won = 'DR20', talked = 'DR21', lost = 'DR22',
    units = { { 'you', 0, 2 }, { 'tam', 0, 1 }, { 'tallow', 0, 3 }, { 'copy', 1, 2 }, { 'lanternmouth', 4, 2, life = 84 }, { 'rock', 2, 0 }, { 'rock', 5, 4 }, { 'rock', 2, 4 }, { 'barrel', 4, 0 } },
    ground = { brine = { 3, 3, 3, 4, 4, 4 } } },
  rent = { id = 'rent', title = 'The rent', won = 'NI20', talked = 'NI21', lost = 'NI22',
    units = { { 'you', 0, 3 }, { 'tam', 1, 2 }, { 'tallow', 0, 1 }, { 'copy', 2, 3 }, { 'bailiff', 4, 2 }, { 'caller', 5, 1 }, { 'caller', 5, 3 }, { 'rock', 0, 0 }, { 'rock', 3, 0 }, { 'barrel', 3, 4 } },
    ground = { brine = { 4, 0, 5, 0, 5, 1, 5, 2, 5, 3 } } },
}

------------------------------------------------------------------ how it is done
local L = {}
D.lessons = L
D.lesson_order = { 'water', 'place', 'walking', 'odds', 'penny', 'asking', 'shop', 'party', 'tide', 'camp', 'names', 'fights' }
L.water = { title = 'Water', words = 'water,dram,drams,money,drink,thirst', text = 'Water is what you walk on, and what you pay with. Every hour of walking costs each of you a dram, and so does a night’s sleep.', more = 'The pump gives one fill. After that look for rain, sell something at the stall, or win some. If it runs out on the way you still arrive, but everybody loses a life for each dram that you were short.' }
L.place = { title = 'Reading a place', words = 'place,picture,number,numbers,look', text = 'The numbers on a picture are the numbers in the list. Tap either.', more = 'Party, Camp and Chart are always at the foot. The heading of any page opens the rest.' }
L.walking = { title = 'Walking', words = 'walk,walking,chart,map,distance,hour,hours', text = 'Tap a place to see how far it is and what it costs. Nothing is spent until you walk.' }
L.odds = { title = 'Odds, and the die', words = 'odds,die,dice,roll,throw,check,number,chance', text = 'What you are good at is added to the die, and so is anybody or anything that helps. The black squares are the numbers that will do.', more = 'A 20 always does, and brings a penny with it. A 1 never does, and costs you 2 Life. No failure is the end of anything. It takes longer, or it costs something, or another door opens.' }
L.penny = { title = 'Pennies', words = 'penny,pennies,again,luck', text = 'A penny buys one more throw of the die, after a bad one. You can carry three.' }
L.asking = { title = 'Asking about a word', words = 'ask,asking,word,words,type,question', text = 'Anybody can be asked about anything. Type one word, or a name. Small slips are forgiven, but not on the Flood.', more = 'What one person will not say, another one might.' }
L.shop = { title = 'Buying and selling', words = 'shop,buy,sell,stall,price,gear', text = 'Tap a thing to see what it does. Things go in the bag. Hand them out from the Party page.' }
L.party = { title = 'Who has what', words = 'party,gear,weapon,armor,wear,hand,bag,life,guard', text = 'Tap somebody to see what they are good at, and to change what they carry. What is in the hand decides the first blow in a fight.' }
L.tide = { title = 'The tide', words = 'tide,sluice,flood,sea,under,five', text = 'In the afternoon the sluice is opened, and the wreck and the butts go under until morning. The chart shows it.', more = 'On Slack Water it is never opened. On the Flood it is early.' }
L.camp = { title = 'Making camp', words = 'camp,sleep,night,rest,mend,wound,wounds,bandage,heal', text = 'You can stop anywhere that is dry. Talk to people, mend them, and sleep once it is getting dark. If it is not, you can wait.', more = 'Sleep gives 12 life back to each of you, and Breath, and closes wounds. Without a dram each it gives 4.' }
L.names = { title = 'Saying a name', words = 'name,names,say,call,calling', text = 'Some things answer to a name, and to nothing else. You will hear it said once. When you may say something, type it.' }
L.fights = { title = 'Fighting', words = 'fight,fighting,swell,action,actions,brine,oil,fire,foe', text = 'Life and Breath are carried from one fight to the next, and so is an empty bag. Whoever goes under comes out of it with a wound.', more = 'The yard, on the first page of the Lab, teaches the rest in five minutes.' }
D.depths = { 'Water goes twice as far, foes are gentler, and the sluice is never opened. One throw in every scene may be thrown again.', 'The day as meant. Everybody drinks, the sluice is opened at five, and whoever goes under is hurt by it.', 'Less water, a tide that comes early, harder foes, and no names written down for you.' }

------------------------------------------------------------------ coming back to it
local WHO = { { 'sig_nance', 'Mrs Nance' }, { 'sig_pell', 'Mr Pell' }, { 'sig_rudge', 'Rudge' }, { 'sig_toller', 'Mr Toller' }, { 'sig_bailiff', 'the Bailiff' } }
local function list(l) if #l == 1 then return l[1] end return table.concat(l, ', ', 1, #l - 1) .. ' and ' .. l[#l] end
function D.signed() local o = {}; for _i, w in ipairs(WHO) do if B.value(w[1]) ~= 0 then o[#o + 1] = w[2] end end return o end
function D.ticket(S)
  local o = D.signed()
  if B.value('passed') + B.value('let_off') + B.value('caught') > 0 then return 'Miss Crake has seen the ticket.' end
  if #o == 0 then return 'Nobody has signed the ticket yet. It wants three names by six ' .. (S.day == 1 and 'tomorrow morning.' or 'this morning.') end
  if #o < 3 then return list(o) .. (#o == 1 and ' has' or ' have') .. ' signed. It wants three names by six ' .. (S.day == 1 and 'tomorrow morning.' or 'this morning.') end
  return list(o) .. ' have signed, which is enough. The far gate opens at six' .. (S.day == 1 and ' tomorrow.' or '.')
end
function D.journal(S) return 'Kept by Fair Copy, in a fair hand. ' .. D.ticket(S) end
local AT = { gate = 'at the gate', village = 'in the village', drop = 'at the hole', butts = 'at the butts', wreck = 'at the wreck' }
local function noted(id) for _i, l in ipairs(T.S.log) do if l.id == id then return true end end return false end
function D.recap(S)
  local o = {}
  local p = B.page()
  local s = 'It is ' .. T.clock() .. ', ' .. (S.day == 1 and 'and you are ' or 'the second day, and you are ') .. (p.kind == 'camp' and 'camped ' or '') .. AT[S.at] .. ', with ' .. T.number(S.water) .. (S.water == 1 and ' dram' or ' drams') .. ' of water.'
  if p.who then s = s .. ' You were talking to ' .. p.who .. '.' end
  o[1] = T.cap(s)
  o[2] = T.cap(D.ticket(S))
  local t = T.tide()
  if S.day == 1 and T.late() then o[3] = 'It is getting dark. You can sleep, once you have camped.'
  elseif S.day == 1 and t and not T.flooded() and noted('sluice') then o[3] = 'The sluice is opened at ' .. T.WORD[t - 12] .. ', and the wreck and the butts go under.'
  elseif T.flooded() then o[3] = 'The wreck and the butts are under water until morning.' end
  return o
end
-- said on the chart when there is not enough left for two hours: somebody thinks of the nearest that has not been found
function D.thirst(S)
  if S.day > 1 or S.water > 8 or S.depth == 3 then return nil end
  local n = T.number(S.water)
  local left = T.cap(S.water == 0 and 'nothing' or n) .. ' left,'
  if B.value('pumped') == 0 then return '\u{201C}' .. left .. '\u{201D} says Tam, and shakes it to be sure. \u{201C}We never used the pump at the gate.\u{201D}' end
  if B.value('barrel_done') == 0 and not T.flooded() then return '\u{201C}' .. left .. '\u{201D} says Mrs Tallow, and holds it up to the light. \u{201C}It rained last week. There will be some lying in that wreck.\u{201D}' end
  if #S.own > 0 then return '\u{201C}' .. left .. '\u{201D} says Tam, and shakes it to be sure. \u{201C}Mrs Nance gives water for things. Half of what they are worth, but water.\u{201D}' end
end
T.D = D
return D
