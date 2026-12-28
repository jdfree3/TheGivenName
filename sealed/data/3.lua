-- What is said in the yard. The lesson itself is engine/teach.lua
local WALK = 'You get two actions a turn. A walk of up to three squares is one. Tap the big ring by the barrel.'
local Y = { title = 'The yard',
  ['1'] = { n = 1, p = { 'Half of Tolcarrow learned to fight on that barrel. It has a better record than most of them. “Show me how you walk,” says Hedra.' },
    l = WALK, rings = { { 1, 3 }, { 0, 2 }, { 1, 2 }, { 2, 3 }, { 1, 4 }, { 0, 4 } }, big = { 2, 2 }, b = { { 'I know all this', 'home' }, { 'Walk there', '2' } } },
  ['2'] = { n = 2, p = { 'The barrel lets you come.' }, l = 'Tap a foe, and then a blow. You always see the odds before you commit to it. How hard it lands is thrown as well.', aim = true, b = { { 'Strike the barrel', '3', '16 in 20, 4 to 6 harm' } } },
  ['3'] = { n = 3, die = 12, p = { '12 and 5 is 17, and it needed 10. That was your two actions. The barrel spends its own turn being a barrel. “Now move it,” says Hedra.' },
    l = 'Some things are better pushed than hit. A push takes one action and no roll.', aim = true, b = { { 'Push the barrel', '4', 'One square, no roll' } } },
  ['4'] = { n = 4, p = { 'It goes over, and comes open. It turns out to have been full of lamp oil since before you were born.' },
    l = 'Look at the ground. This hatching is oil. It is slippery, and it burns. Water and salt have tricks of their own.', b = { { 'Hedra looks at the wall', '5' } } },
  ['5'] = { n = 5, p = { 'A Curate has come over the wall. It is a gull, the height of a man. They come for whoever is doing worst, which at present is the barrel.' }, labels = true,
    l = 'White underfoot is yours, black is theirs, gray is nobody’s. The word by a foe is what it means to do next. It is never a lie. The bar is its life.', b = { { 'End your turn', '6', 'And see what it does' } } },
  ['6'] = { n = 5, nums = { 'The Curate steps nearer and folds its hands, or what it has.', 'The barrel leaks.', 'Hedra finishes her biscuit.' }, l = 'That was their whole turn. Read it by the numbers. Tap One by one to have it a piece at a time.',
    l1 = 'Their turn comes a piece at a time. The ring shows who it is about. Tap All at once to have it in one picture.', b = { { 'Your turn', '7' } } },
  ['7'] = { n = 6, p = { '“You could hit it,” says Hedra. “Think of something else first.”' }, l = 'There is always another way past a foe. Fighting is only the loud one.', labels = true,
    o = { { 'Hit it. (12 in 20)', '8a' }, { 'Say that the barrel feels much better.', '8b' }, { 'Light the oil.', '8c' } } },
  ['8a'] = { n = 6, die = 14, p = { 'You hit it. It is deeply offended, and also hit. It leaves by the gate, like a person.', '“You will do,” says Hedra, which is not true yet, and is kind.' } },
  ['8b'] = { n = 6, p = { 'The Curate looks at the barrel. Then it unfolds its hands and goes, like somebody got out of bed for nothing.', '“Well,” says Hedra. She has another biscuit, and she looks at you for the whole of it.' } },
  ['8c'] = { n = 6, p = { 'The yard is very bright for two rounds. Behind the window somebody puts both hands on the glass. Hedra looks at you.', 'The Curate has gone. So have your eyebrows, under there.' } },
}
for _i, k in ipairs({ '8a', '8b', '8c' }) do Y[k].l = 'That is all of it. The rest comes up as you go, and is kept under the heading of every fight.'; Y[k].b = { { 'Put it down', 'done' } } end
return Y
