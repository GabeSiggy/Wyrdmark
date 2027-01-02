# Queen Aerona, the last fight, rough but playable

> 2027-01-02. The last boss. **[Owner]** asked for a faceless queen who stops time for everyone (2026-12-27), and said of the turning world: "the flip feels perfect" (2027-01-02). The idea is from [bosses.md](bosses.md), number 16. This fight was built after the Widow as Claude's own pick **[Guess]**. Every other rule and number here is a **[Guess]** until the owner has played it.

## What the player gets

A queen 20 m tall rises out of the dry lake. She raises her hand and everything stops, you too. While you can only watch, she hangs her blows in the air. Then time goes on and they land, in the order she hung them. At 30% the world turns over, you fall into the sky, and she stands there as a giant of 60 m.

## Try it

- **On Windows:** run `Fight Queen Aerona.cmd` and pick a class. You start at the edge of the lake, as if you had beaten the Hart, Nessa and the Orchardist.
- **In the forest:** beat any three of the five bosses, wait until she has looked at you, and walk down a jetty.
- **Without the script:** `godot --path . res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere --at=queen --four-spells --first-person --class=ogham_seer`.

If you die, you stand up after 3 seconds. Before the flip you start over at the edge of the lake. After the flip you start the last stand again (QA15).

## Rules

- **QA1 The start.** GIVEN the lake is open, it is empty. WHEN you walk onto it, THEN she rises. You hold one Hour for every boss you beat.
- **QA2 Always.** Every few seconds her bare foot comes down in front of her, 400. WHEN you stand behind her up close, THEN she turns and her robe drags over you, 1,500.
- **QA3 Stillness (every 35 to 42 seconds).** She raises her hand for 3 seconds. Then time stops for 3 seconds. You can look, but not move. She hangs three blows in the air, one after the other, and one of them is always over you.
- **QA4 Time goes on.** The blows land one by one, in the order she hung them, 0.7 seconds apart, 3,500 each. What you hit her with while time stood still lands now, with half as much again. What you hit in the last second before it counts half again too.
- **QA5 The Hours.** While she raises her hand, the use key spends an Hour. Then you keep moving while time stands still. One hit breaks a hanging blow, and she takes double damage. Each Hour works once for each try.
- **QA6 Her face.** From further away, aim at her face: 25% more.
- **QA7 Open hand (to 65%).** She sinks into her robe, bends down and strikes the ground where you stand, 4,000. Her hand then lies there for 4 seconds and takes 25% more damage. This is the best moment for a class that fights up close.
- **QA8 Leaf fall (to 30%).** Leaves with edges rain on your half of the lake. Cross to the other half.
- **QA9 Turn back (from 65%).** A pale copy shows where you stood six seconds ago. After 2.5 seconds you are back there, and a hand is already falling on that spot. Step aside again.
- **QA10 The other hand (from 65%).** A hand as big as a house comes down from the forest above, 7 m, 3,400.
- **QA11 What you left alive (from 65%).** Each boss you didn't beat lends her one attack: the Hart's charge, Nessa's gale, the Orchardist's cuts, the Kiln's vents or the Widow's stitch.
- **QA12 The flip (at 30%).** She turns the world over and you fall up (LF30). No hit takes her past this point early. On the other lake you can reach her foot, and far classes can still aim at her.
- **QA13 Winter comes (from 30%).** It snows. Whole trees fall out of the sky, crown first, and stay. WHEN a leaf storm covers the whole lake, THEN you are only safe behind a fallen tree, inside the green ring. WHEN she stops time here, THEN trees hang over you instead of hands, and all fall at once. Everything she does gets 10% faster every 30 seconds.
- **QA14 The last minute (at 8%).** Everything stops. A bell rings for each boss you beat, and the first one frees you. She doesn't defend herself any more. Walk up to her and end it. She kneels, and time goes on.
- **QA15 After a death in the last stand** you stand on the other lake, she has 30% health again and you have your Hours back.
- **Feats:** *Every Second Counts*, you never used an Hour. *Full Day*, you used all five. They only say so for now.

Numbers: `data/dungeons/glassmere/bosses/queen.tres`.

## What is different from bosses.md

| There | Here, and why |
| --- | --- |
| After a death, the whole fight again | The last stand is a place you keep. Falling into the sky each time would wear out the best moment of the fight |
| Fallen trees are cover against leaf fall on half the lake | A storm over the whole lake, so that you need the trees |
| Blows break only with an Hour | The same. Once time goes on nobody can break them |
| You get faster too in the last phase | Only she does. Your cooldowns aren't touched yet |
| The robe pulls you along | It pushes you away, which is easier to read |
| Her face comes back at the end, and the sky opens | Not built. She kneels and it snows |

## First measurements

A test player with the twelve keys and the best gear. It steps out of every red circle, and it spends its Hours. "Tries" counts from the last stand on once she has turned the world.

| Class | Tries | Time of the winning run | Lowest health |
| --- | --- | --- | --- |
| Stormcaller | 1 | 2:27 | 70% |
| Ogham Seer | 1 | 5:22 | 24% |
| Barrow Knight | 2 | 3:20 to the flip and past it, then 1:05 for the last stand again | died once |

She is the hardest of the six for the Knight, who has to stand at her foot. In four earlier runs with harder numbers the Knight died one or two times. Not checked: starting gear, the Wreck Captain and the Grief Binder (the test player can't play them), and how the Stillness feels when you are the one who can't move.

## Still rough

- One player only. Nothing of this is sent to friends' machines yet.
- She is made by script. ChatGPT can replace her: `scripts/models/queen_model.gd` lists every move she needs, and `tools/glassmere_queen.gd` shows how the body is cut into robe, upper body, arm and head.
- The same hand is used for her own arm, the hanging blows and the hand from the sky.
- No music and no loot.

## Checked by

`res://tests/boss_room.tscn -- --autotest=queen` tries every rule on a bare floor. Add `--fight` for a whole fight. The forest's own check (`--autotest=glassmere --life`) walks onto the lake, dies there, goes through the flip, dies there too, and ends the fight.
