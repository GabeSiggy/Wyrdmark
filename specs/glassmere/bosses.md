# Glassmere: the bosses

Five bosses and a secret one. The first four can be fought in any order. Everything here is **[Guess]** unless it says **[Owner]**. The ideas for the Hart, Nessa, the Kiln, the Orchardist and the Widow began in ChatGPT's practice fights, and this page builds them out.

**How to comment:** every ability has a number, so "16.3 is too long" is enough. Numbers go on from `docs/handover/boss-rundown.md`.

**How to read the numbers:** for one player on Normal. A player has 7,500 to 10,000 health. Party scaling is the game's usual one. All numbers will live in data files and need playtesting.

**Rules for every fight**

- First person: every wind-up must be readable from the boss's body at melee range, and there is a sound for what happens behind you.
- A red shape only shows when an attack lands away from the boss.
- Gaps between attacks are random inside a range, so nobody can fight by the clock.
- Each new phase changes the **room**, not only the boss.
- Each of the four teaches one thing the queen will ask of you.

| # | Boss | The one idea | Teaches you to | Hour | Health |
| --- | --- | --- | --- | --- | --- |
| 11 | The Briar Hart | Its charges build the maze you fight in | Use the boss's own moves | Dawn | 190,000 |
| 12 | Nessa of the Gale | The wind decides where you can stand | Move before the danger shows | Noon | 170,000 |
| 13 | The Hollow Kiln | Fire is a tool for both sides | Spend safe ground carefully | Dusk | 240,000 |
| 14 | The Last Orchardist | Frozen blows that land later | Remember what is about to fall | Midnight | 200,000 |
| 15 | The Widow Under the Loom | She is above you | Look up | None | 150,000 |
| 16 | Queen Aerona | Time itself | All of it at once | | 420,000 |

---

## 11. The Briar Hart

A white stag, 2.8 m at the shoulder, with a young tree growing from its broken antler. It was the queen's own, and its roar used to begin each autumn.

**Status:** a rough, playable version for one player exists. What it does and where it differs from this page: [briar-hart.md](briar-hart.md).

**Room:** the Rut, 44 m across, bare ground inside a ring of thorns.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **11.1 Antler sweep** | Every 2.2s | 420 in front | Tank it, or stay at its flank |
| **11.2 Charge** | Every 9 to 14s, 1.6s head dip | Runs 30 m in a straight line for 2,800. Thorns grow along its track and stay | Step aside late. Where you stand decides where the wall grows |
| **11.3 Kick** | If someone stays behind it for 3s | 1,800 and throws you back, into thorns if you are careless | Don't live behind it |

**Phase 1, the hunt (100 to 65%).** Every charge builds a wall. After five or six the clearing is a maze. Fire, or 4,000 damage, opens a gap.

**Phase 2, lost in the briars (65 to 30%).** It leaps into the maze and you lose sight of it.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **11.4 Stalk** | All phase | It walks unseen behind the walls. You hear its hooves and see leaves shake | Listen. Gaps you burned earlier are your windows |
| **11.5 Ambush** | Every 12 to 16s | Bursts through a wall at whoever is furthest from the others, 3,200 | Stand with a wall it must break on your side: breaking it stuns the Hart for 4s, +30% damage |
| **11.6 Closing ring** | Once, at 45% | The outer thorns creep in by 5 m | Keep a gap open to the middle |

**Phase 3, the roar (30 to 0%).** All thorns bloom and dry out.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **11.7 The Stags' Roar** | Every 18 to 24s, 3s cast | 4,500 to everyone it can see, and shatters those walls | Stand behind a wall. You have only as many as you left standing |
| **11.8 Double charge** | Replaces 11.2 | Turns at the end and comes back along the same line | Don't step back into the track |

- **The hard part:** walls are your enemy in phase 2 and your only cover in phase 3. Burn too many and the roar kills you.
- **Party:** with three or more, Ambush picks two people, one after the other.
- **Suits:** fire, quick feet. **Struggles:** ranged players who need long lines of sight.
- **Feat, Good Hedges:** kill it with five walls still standing.

---

## 12. Nessa of the Gale

The queen's falconer, 2.3 m tall, sewn into a cloak of leaves. She let her birds go on the last evening, and they never came back down.

**Status:** a rough, playable version for one player exists. What it does and where it differs from this page: [nessa.md](nessa.md).

**Room:** the Vane, a bare hilltop 42 m across. In the middle an iron feather, 5 m long, shows the wind. Three stone shelters stand around it. The edge is a real drop: falling costs 30% of your health and puts you back on top.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **12.1 Talon darts** | Every 2s | 350 from range | Close in, or sidestep: they are slow |
| **12.2 The Wind** | Always, turns every 15 to 20s | Pushes everyone one way, harder each phase. Shots bend with it | The iron feather swings 2s before the wind does. Hit it to turn it a quarter, once every 20s |
| **12.3 Razor gale** | Every 14 to 20s, 2s cast | A sheet of leaves the width of the hill rolls with the wind, 3,000 | Stand behind a shelter, on the side away from the wind |

**Phase 1, the falconer (100 to 70%).** One wind, one bird.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **12.4 Falcon** | Every 16 to 22s | Marks a player, circles for 3s, then dives for 2,500 | Lead it behind a shelter: it hits the stone and lies stunned |

**Phase 2, the cloak opens (70 to 35%).** She rises 6 m and rides the wind.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **12.5 Riding** | All phase | She circles in the air, out of melee reach | Turn the feather **against** her: she drops and lies open for 6s, +30% damage |
| **12.6 Downdraft** | Every 15 to 20s | Slams where she hovers, 5 m, 2,600 | Her shadow shows the spot. She stays down for 3s, so melee gets its turn |

**Phase 3, the eye (35 to 0%).** The hill becomes the middle of a storm.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **12.7 The eye** | All phase | Only a circle 12 m wide is calm, and it drifts. Outside it you lose 4% health a second | Walk with it. It follows the feather, so you steer |
| **12.8 Two birds** | Every 14 to 18s | Two falcons dive at two people, or twice at one | The shelters are outside the eye. Go out, or take a defensive |

- **The hard part:** the feather answers everything, but only once every 20 seconds. Use it for damage and you don't have it for safety.
- **Party:** each bird marks a different player. The eye is 2 m wider for each player beyond two.
- **Suits:** movement and heavy hits at the right moment. **Struggles:** aimed shots that fly slowly.
- **Art note:** the feather is one long blade on a pole. Never a wheel with four arms. ChatGPT already fixed that once.
- **Feat, Weathercock:** knock her out of the air three times.

---

## 13. The Hollow Kiln

A split oak 8 m tall that walks on its roots, with a charcoal fire burning inside. The burners lit it the evening time stopped. It has been burning ever since, and it can't burn out.

**Status:** a rough, playable version for one player exists. What it does and where it differs from this page: [kiln.md](kiln.md).

**Room:** Ember Court, 42 m across. Half is bare stone, half is deep leaves. Fire spreads on leaves and dies on stone. Burnt ground stays bare.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **13.1 Root stamp** | Every 2.6s | 480 to whoever it is fighting | Tank it |
| **13.2 Spark breath** | Every 12 to 17s, 1.8s glow in the trunk | A cone 12 m long, 2,400, and sets leaves alight | Get beside it. Choose which leaves it burns |
| **13.3 Falling bough** | Every 15 to 20s | A burning branch falls on a random player, 4 m, 2,200 | Step out. It burns for 10s |

**Phase 1, banked (100 to 65%).** Its bark halves all damage. Fire in the leaves under it burns the bark off a plate at a time: four plates, and each one gone gives back a quarter of your damage.

**Phase 2, the draught (65 to 30%).** It roots itself and opens its vents.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **13.4 Vents** | Every 20 to 26s | Two vents glow for 9s, then blow fire across the whole court, 4,800 | Break both, 5,000 health each. One left open still does half |
| **13.5 Inhale** | Right after 13.4 | Pulls everyone towards the trunk for 4s. Touching it burns | Run against it, or stand behind a fallen bough |
| **13.6 Cinder folk** | After each 13.4 | 2 crawl out, more in a party. It eats one that reaches it and heals 2% | Kill them on stone |

**Phase 3, burnt out (30 to 0%).** The trunk splits. It is fast now, and leaves trails of fire.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **13.7 Run wild** | All phase | It charges about. Every patch of leaves it crosses burns | Burnt ground is safe. So burn it early, on purpose |
| **13.8 Last log** | At 10% | 12s cast. If it finishes, everyone dies | Hit the bare heartwood. Every plate burnt off in phase 1 makes this easier |

- **The hard part:** leaves are fuel. Every patch left unburned in phase 1 kills you in phase 3. Burn it all at once and you die in phase 1.
- **Party:** three or more players get three vents.
- **Suits:** damage on the move, and fire to burn the floor when you choose. **Struggles:** water builds, which put out the fire they need.
- **Feat, Swept Floor:** no leaves left when phase 3 starts.

---

## 14. The Last Orchardist

A quiet keeper, 3.5 m tall, with a face of pale bark and long shears. Every blow they ever struck is still hanging in the orchard, waiting.

**Status:** a rough, playable version for one player exists. What it does and where it differs from this page: [orchardist.md](orchardist.md).

**Room:** the Last Orchard, 46 m across, walled. Eight apple trees in two rows, with every apple half fallen.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **14.1 Shears** | Every 2.4s | 400 in front | Tank it |
| **14.2 Hanging cut** | Every 8 to 12s | They cut the air and nothing happens. A pale line stays where the blades passed | **Don't forget where it is.** It lands at the next Chime |
| **14.3 The Chime** | Every 22 to 30s, 3s of ringing | Every hanging cut lands at once, 2,600 each | Be where no line is |

**Phase 1, pruning (100 to 70%).** Up to three cuts hang at a time. In this phase the lines stay visible.

**Phase 2, the harvest (70 to 35%).** The lines fade 3 seconds after each cut. Now you have to remember.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **14.4 Windfall** | With every Chime | Apples fall everywhere, 1,500 a hit | Cut a marked branch first (3,000 health). It hangs as a roof over a 3.6 m circle |
| **14.5 Grafting** | Every 25 to 32s | Ties a player to a tree: what the tree takes, they take, for 8s | Cut the vine, or keep the fight away from that tree |
| **14.6 Pickers** | At 60% and 45% | 2 stilt-walkers climb over the wall | Kill them between Chimes |

**Phase 3, midnight (35 to 0%).** The Chime rings when it likes.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **14.7 The Mark** | Every 24 to 30s | Everything stops for 4s, except the Orchardist and marked players. Alone, you always have the mark | While others are frozen, cut a branch to shelter them |
| **14.8 Twelve strokes** | At 15% | Twelve cuts in 10s, all landing in the order they were made, one each half second | Walk the same path they cut, one step behind |

- **The hard part:** it is a memory game while someone is hitting you.
- **Party:** one player is marked with two or three players, two with four or five.
- **Suits:** calm players and ranged damage. **Struggles:** anyone who must stand in one place.
- **Feat, Green Fingers:** nobody is hit by a hanging cut.

---

## 15. The Widow Under the Loom (secret)

A pale, bark-armoured spider with legs 6 m across. She was the village weaver. She still works on the daughter's winter cloak.

**[Owner]** asked for a secret boss hidden in the basement of an abandoned stone house. Which of the nine houses changes every run. The clues are in [layout.md](layout.md).

**Status:** a rough, playable version for one player exists. What it does and where it differs from this page: [widow.md](widow.md).

**Room:** the cellar, 26 m across, 8 m high, dark. Two looms, six pillars.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **15.1 Bite** | Every 2s | 450, and a poison that stacks | Face her |
| **15.2 Trip lines** | Every 10 to 15s | Dust shakes off a taut thread, then she races along it for 2,800 | Step aside, or hit the thread and she stumbles |

**Phase 1, the weaver (100 to 65%).** Each race leaves a thread behind. Threads slow you and tell her where you are.

**Phase 2, the rafters (65 to 30%).** She climbs, and you have to look up.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **15.3 Last Stitch** | Once in this phase, again at 40% | She hangs out of reach and stitches one player to the floor every 6s | Break both silk knots, 4,000 health each, and she falls: 6s open |
| **15.4 Spiderlings** | While she hangs | They come down the threads | Burn or cut the threads |

**Phase 3, borrowed seconds (30 to 0%).** The loom weaves time.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **15.5 Borrowed Seconds** | Every 15 to 20s | Dust stops in the air, and only threads move, towards where she will strike. Then four lanes snap shut, 3,400 | Read the threads. You can still move |
| **15.6 Unravel** | At 10% | She starts pulling the cloak apart. Each second the room gets darker | Finish her before the last candle |

- **Fire** clears webs quickly, but its smoke hides the threads.
- **You can leave** by the stairs until the final thread is cut.
- **Reward:** the copper leaf clasp. Lay the finished cloak over the daughter's chair in Hush, and the last scene changes a little.
- **Feat, Not a Thread:** never be slowed by silk.

---

## 16. Queen Aerona, the Still Queen

**[Owner]** The faceless giant on the poster. She can stop time for everything and everyone.

**Status:** a rough, playable version for one player exists. What it does and where it differs from this page: [queen.md](queen.md).

20 m tall, in a torn red robe and bark armour, with a crown of thorns and a smooth white face. She walks barefoot, slowly, and never hurries: she has all the time there is. Melee fights her foot, and her hand when she puts it down. Ranged players can hit her anywhere, and her face takes 25% more.

**Room:** the Mere, the dry lake floor, 68 m of flat, cracked mud. The other forest hangs straight above.

![The queen, rough stand-in](layout/rough-7-queen.jpg)

### Her power: the Stillness

She raises her open hand, like on the poster. For 3 seconds sound drains away and leaves slow down. Then **everything stops for 4 seconds**: you, your friends, your shots, the fires. Only she moves.

- **You can look around, but not move.** She walks through the frozen fight and hangs blows in the air, 3 to 6 of them, in plain view. One always hangs over you.
- **When time starts again, they land one by one, in the order she hung them,** 0.7 seconds apart. So you watch, remember, and then walk.
- **Your own hits wait too.** Every shot in the air, and every hit in the last second, lands together with 50% extra. So the best moment to throw your biggest attack is just before she closes her hand.

**The Hours** are your answer. The party holds one from each boss it killed. During her 3-second cast, any player can use one. **That player keeps moving while time stands still.** They can break hanging blows with one hit each, carry a friend out of the way, or run up to the queen: nobody has ever hit her in there, so she takes double damage. Each Hour works once per try. Alone you hold them all.

### Always

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **16.1 Step** | Every 3 to 5s | Her foot comes down, 500 within 4 m, and the ground shakes | Tank it, or watch the heel |
| **16.2 Trailing robe** | When she turns | The hem drags over the floor, 1,500 and pulls you along | Move with her turn, not against it |
| **16.3 Stillness** | Every 35 to 45s, 3s cast | See above. Each blow 3,500 | Remember the order, or spend an Hour |

### Phase 1, the hour stops (100 to 65%)

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **16.4 Open hand** | Every 14 to 20s, 2s | Her palm comes down, 6 m, 4,000. The hand then lies still for 4s | Get out, then hit the hand. This is melee's best moment |
| **16.5 Leaf fall** | Every 20 to 26s | Leaves with edges rain over half the lake, 800 a second | Cross to the other half |

### Phase 2, yesterday (65 to 30%)

The lake remembers. Her **reflection** wakes in the forest above and reaches down.

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **16.6 Turn back** | Every 28 to 36s, 2.5s cast | Everyone goes back to where they stood 6 seconds ago. Pale copies show you where. Health and cooldowns don't change | Look at your copy. If something burns there, move before the cast. Used well, it saves you |
| **16.7 The other hand** | Every 16 to 22s | The reflection's hand drops from the sky, 7 m, 4,500 | Look up, or watch for the shadow |
| **16.8 What was left alive** | Every 30 to 40s, only if a boss still lives | She borrows one attack: 11.2 Charge, 12.3 Razor gale, 13.4 Vents or 14.3 Chime | The way you would have learned it |

**The overlap to fear:** Turn back right after a Stillness. The blow you stepped away from may be where you stood 6 seconds ago.

### Phase 3, winter comes (30 to 0%)

Her vow gives way, and all the time she stole runs out at once. Snow falls. **The upper forest lets go.**

| Ability | When | What it does | How you beat it |
| --- | --- | --- | --- |
| **16.9 Falling forest** | Every 10 to 14s | Whole trees drop out of the sky, crown first, 5 m, 4,000. They stay as cover | Shadows show where. Stand behind fallen trunks against 16.5 |
| **16.10 Broken Stillness** | Replaces 16.3, every 18 to 25s | Only 2s long, but falling trees stop too, and hang over you until it ends | Use the pause to see where they will land |
| **16.11 Running out** | All phase | Everything gets faster, she and you. Casts and cooldowns run 10% quicker, and 10% more every 30s | Finish it. After about two minutes she is too fast to dodge |
| **16.12 The last minute** | At 8% health | She stops everyone. No Hour works. Then a bell rings for each boss you killed, and each one frees a player. Alone, the first bell frees you | Walk up to her and end it. She doesn't defend herself |

**The end.** She kneels, and her face comes back. Snow settles on the lake. The reflection above turns to water and falls as rain, and for the first time you see the sky.

**Phase 3 happens in the other forest (decided, see LF30 in `living-forest.md`).** The owner, after seeing the rough version: "the flip feels perfect". Before that: The owner, 2027-01-02: "i would love to see if its possible! maybe a Phase 3 Final Stand kinda thing." The trial needs no white screen: the forest turns over in one frame while you fall, so nobody notices the change. The first idea was: At 30% she turns the world over. Everyone falls upward, and you fight the last part on the floor of the other forest, in the snow, with the autumn forest hanging above you. It can be built as a second lake floor the party is moved to while the screen is white, so nobody's controls ever turn upside down. It would be the moment people talk about. It also costs a second arena.

### Party size

| Party | Hanging blows | Hours |
| --- | --- | --- |
| 1 | 3, and the stop lasts 3s | You hold all of them |
| 2 | 4 | Shared by the party: first come, first served |
| 3 | 5 | Same |
| 4 or 5 | 6. Two can land at once | Same. 16.7 falls twice, on two places |

- **Suits:** big single hits timed for the stop, and calm players. **Struggles:** damage over time, because it stops too.
- **Online:** the host decides when time stops and where each blow hangs. Everyone sees the same order. A late message must never cost a player the chance to move: each blow waits until that player can walk again.
- **Feats:** *Every Second Counts*, win without using an Hour. *Full Day*, win with all four bosses dead and every Hour used.

---

## Checks before building any of them

- Can every class beat it alone with the starting gear? Bots first, then a person.
- Is each wind-up clear in first person with a friend standing in the way?
- Does each phase change make people say something out loud? If not, it isn't a phase.
