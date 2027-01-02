# Glassmere: the rules for a forest that feels alive

> 2027-01-02. The owner asked for the "new rules for detailing and texturing and dungeon designs", then for as much of Glassmere as possible built on them: mob behaviour, density, object clusters, a forest that feels alive, and animals.
>
> **There was no single page with those rules.** They were spread over a dozen files. This page collects the ones that fit, says where each comes from, and adds the missing ones. Lines marked **[Guess]** are ours, every number included, until the owner says yes.

Everything here is tried in the rough version (`prototypes/glassmere/`). Numbers: `data/dungeons/glassmere/forest_life.tres` and `data/enemies/` (`briar_hound`, `stilled`, `kite_crow`, `cinder_folk`, `picker`, `reflection`).

## Detail and textures

| ID | Rule | From |
| --- | --- | --- |
| LF1 | Nothing floats and nothing is clean. Where a thing meets the ground there is dark, damp soil, moss or leaves. | environment-art E21, captain-materials, visual audit |
| LF2 | Ground tells you where people and water went: trodden soil in the middle of a path, leaves at its sides, moss in the damp, bare rock where it is steep. | captain-materials (wear where touched, damp where sheltered) |
| LF3 | One main light and one contrasting light per area. No red or orange floor in a boss room. | environment-art E4, E22 |
| LF4 | Big things have real sizes, and each area has one landmark you know by its shape, not its colour. | environment-art E13, E20; street-watch refuges |

## Object clusters

| ID | Rule | From |
| --- | --- | --- |
| LF5 | GIVEN a cluster, THEN it has one big thing, two to four middle ones and many small ones, and the small ones lie close to the big one. Never an even sprinkle. | common set-dressing practice [1] |
| LF6 | GIVEN two clusters side by side, THEN they aren't the same kind, and the gaps between clusters differ. Some ground stays bare. | visual audit (less even spacing); [1] |
| LF7 | GIVEN any path, THEN nothing solid stands closer than 1.5 m to its middle line. Doors and forks stay open. | city street life |
| LF8 | Clusters tell which quarter you are in: antlers and bones in the west, feathers and perches in the north, charcoal, barrels and apples in the east, washing and household things in the south, reeds and round stones in creeks. | walkthrough **[Guess]** |
| LF9 | A forest needs dead wood: fallen logs, stumps, torn-up roots and bare standing trunks. | [1] |

## Mobs: how many, and where

| ID | Rule | From |
| --- | --- | --- |
| LF10 | GIVEN one player, THEN a pack is 1 to 4 enemies, and each extra player adds one. Each quarter has one patrol of two. | dungeon spec D37, walkthrough |
| LF11 | GIVEN two packs that don't patrol, THEN they stand at least 24 m apart, so one fight never calls the next by accident (D58 joins at 10 m). | D58 **[Guess: 24 m]** |
| LF12 | GIVEN the Arch, Three Stones, the Understone and the lake shore, THEN no pack stands there. Every hard stretch ends at a quiet place. | street-watch refuges **[Guess]** |
| LF13 | GIVEN a patrol, THEN you get a sign before you see it: birds fly up ahead of it. | street-watch atmosphere (hear a patrol first) **[Guess: 16 m]** |

## Mobs: how they act

Nobody stands in a line and waits. Each pack is doing something when you find it, and each kind asks for a different answer.

| ID | Enemy | Rule |
| --- | --- | --- |
| LF14 | **Turns** | GIVEN a pack fights one player, THEN only some of it attacks at the same time: one hound, one crow, two of the others. The rest circle, wait or climb. One more per extra player. (`docs/tool-reuse.md`: count attacks at the same time) |
| LF15 | **Briar hounds** | Sleep in a heap. GIVEN they are asleep, THEN you may pass at 5 m. In a fight, those without a turn circle you and keep moving. |
| LF16 | **The Stilled** | GIVEN any living player looks at one with nothing between, THEN it doesn't move, turn or attack, and hits on it do half. WHEN nobody looks, THEN it comes, fast and in jerks. In the Blind Gallery you only see them from 7 m. At most two come at once for one player. (GM12) |
| LF17 | **Kite-crows** | Circle out of reach. One dives along a line on the ground. After a dive it hangs low and tired for 2.5 s: that is melee's opening. A stun drops it. |
| LF18 | **Cinder folk** | Slow. WHEN one dies, THEN it lights the leaves, and the fire runs to more leaves, never into creeks or caves. It burns you, and it burns them. |
| LF19 | **Pickers** | Hook from up to 9 m and pull you in. GIVEN you stand between the stilts, THEN they can't hit you, until they step back. |
| LF20 | **Reflections** | GIVEN the party stays 25 s in one clearing under open sky without a fight, THEN a shadow grows on the ground and one drops. If it lands on nobody, it breaks. If it lands on someone, it gets up and fights. |

## Animals

"Pretty with something wrong": the animals are real animals, and time is what is wrong with them.

| ID | Rule |
| --- | --- |
| LF21 | Animals are never enemies, never drop anything and can't be hit. They live where there is no pack within 18 m, so animals mean "safe here" and silence means "careful". **[Guess]** |
| LF22 | GIVEN a herd, THEN one leads and the others follow a moment later. Heads go up one after the other, never all at once. [2] |
| LF23 | GIVEN you come close, THEN animals first look, then leave, each in its own way: deer up the bank, hares in zigzags, birds in a burst, fish under the bank. They come back when you are gone. A fight nearby sends everything away. [2] |
| LF24 | The fox isn't afraid. It keeps its distance, follows you along the bank, and sits down when you stop. **[Guess]** |
| LF25 | Owls turn their heads after you, further than an owl should. **[Guess]** |
| LF26 | **Caught ones.** Some animals hang in the middle of a movement: a flock in the air, a hare in its leap, a fish above the water. WHEN you come within 7 m, THEN they go on as if nothing had happened. One deer in each herd never does. **[Guess]** |

## The lake opens: she looks at you

- **LF27 Any three.** GIVEN any three of the five are dead, the Widow included, THEN the lake opens. **[Owner]** (Read as: the Widow counts as one of the three. She isn't required.)
- **LF28 The look.** WHEN the lake opens, THEN everything stops in place: leaves, animals, wind, enemies. Only the players can move. The queen in the sky comes closer, turns her head and looks at you. **[Owner]** After that time goes on, she drifts back, and her face keeps following you for the rest of the run. **[Guess]**
- **LF29 The way.** WHEN the look ends, THEN the thorns in front of all four jetties sink into the ground.

## The flip: a trial of the Final Stand

- **LF30** GIVEN the queen's last phase begins, WHEN she turns the world over, THEN you fall up into the other forest and land on its lake. The forest you walked through now hangs above you. The owner would like to see if it works. It is a trial, not a decision.
- **It works** as a trial: in the test the picture doesn't jump in the frame in which the world turns, and you land standing. Whether it feels good is for the owner to say.
- The rough fight after it: her foot can be hit, splinters of the old forest fall on red circles, and every third time a Stillness holds fourteen of them in the air. Walk out from under them before time goes on. **[Guess]**
- How the trick works: you don't turn over, the whole forest does, in one frame, while you fall. So walking, aiming and jumping stay as they are.

## Checked by

`glassmere.tscn -- --autotest=glassmere --life`: a hidden player walks up to everything and checks LF11, LF12, LF14 to LF20, LF23 and LF27 to LF30. Short film scenes: `--clip=stare` and the names in `prototypes/glassmere/life_film.gd`. LF1 to LF9 were judged by eye.

**Not there yet:** online co-op (fire, falling Reflections, the look and the flip only happen on one machine), sounds, and the boss fights themselves.

## What performance asks for

Parts of a cluster that repeat are drawn together in blocks of 24 m and stop being drawn at 46 m. Animals further than 70 m from every player stand still and cost nothing. Nobody has measured any of this on a real graphics card yet.

[1] [Art tips for building forests](https://www.gamedeveloper.com/art/art-tips-for-building-forests), Game Developer. [2] [Designing believable simulated animal AI in theHunter: Call of the Wild](https://www.gamedeveloper.com/design/thehunter-call-of-the-wild-designing-believable-simulated-animal-ai), Game Developer.
