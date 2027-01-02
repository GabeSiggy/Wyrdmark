# The Hollow Kiln, a rough fight you can play

> 2027-01-02. Built after the Last Orchardist. The owner was offered the Kiln or the Widow; while that was open, Claude started with the Kiln **[Guess]**. The idea is from [bosses.md](bosses.md), number 13. Every rule and number here is a **[Guess]** until the owner has played it.

## What the player gets

A split oak, 8 m tall, that walks on its roots with a fire burning inside. Thick bark protects it. Deep drifts of leaves lie all around, and fire is the only thing that takes the bark off. So you lead it into the leaves and let them burn under it. But every drift burns only once, and every leaf that is still there at the end burns under you.

## Try it

- **On Windows:** run `Fight the Hollow Kiln.cmd` and pick a class. You start outside Ember Court, with the four-spell bar.
- **Without the script:** `godot --path . res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere --at=kiln --four-spells --first-person --class=ogham_seer`. Leave out `--four-spells` for the twelve keys.

If you die, you stand up outside after 3 seconds and the court is as it was.

## Rules

- **HK1 The start.** It stands in the middle of six drifts of leaves. WHEN you come near, THEN burning logs close the ways in and the fight begins. Its roots stamp in front of it, every 2.6 seconds.
- **HK2 Leaves.** Fire runs through a whole drift and stops at the bare ground. A spot burns for 7 seconds and hurts you once a second. Burnt ground is safe and never burns again.
- **HK3 Bark.** Four plates halve all damage. WHEN it stands in fire for 2.5 seconds, THEN one plate burns off, and each one gives back a quarter of what you lost. Wet bark takes twice as long. Hitting it with fire lights the leaves it stands in.
- **HK4 Spark breath.** Every 11 to 15 seconds the fire inside glows for 1.8 seconds. Then it blows a cone 12 m long at where you stood. It hurts, and lights the leaves in it. Stand so that a drift is between you.
- **HK5 Falling bough (until 30%).** A burning branch falls where you stand, 4 m round. It burns for 10 seconds, then stays as a black log.
- **HK6 The draught (from 65%).** It takes root in the middle. Every 22 to 27 seconds two vents glow on its sides for 10 seconds. Then it blows fire over the whole court, 4,800. Each vent you break (2,000 health) takes away half.
- **HK7 Inhale.** Right after that it breathes in for 4 seconds and pulls you to it. Touching it burns. Run, or stand in the green ring of a black log: it holds you. The log is used up after that.
- **HK8 Cinder folk.** Then two cinder folk crawl from the edge to the fire. They don't fight. It eats each one that arrives and heals 2%. Where one dies, the leaves catch fire.
- **HK9 Run wild (from 30%).** The trunk splits open. It walks faster and runs straight across the court, two times in a row, then rests. Every leaf it crosses burns, and it leaves small fires on bare ground. It leaves none on burnt ground.
- **HK10 The last log (at 10%).** 12 seconds. WHEN the heartwood takes 4,000 damage in that time, THEN it cracks and stands still for 4 seconds. If not, you die. Bark that is left still protects it.
- **HK11 After a death** the leaves and the bark are back.
- **HK12 In the forest.** It stands in Ember Court. Four ways close during the fight. When it falls it leaves an hourglass, which counts as one of the three bosses that open the lake (LF27).
- **Feat, Swept Floor:** no leaves left when the trunk splits. It only says so for now.

Numbers: `data/dungeons/glassmere/bosses/kiln.tres`.

## What is different from bosses.md

| There | Here, and why |
| --- | --- |
| Half the court is leaves | Six drifts with bare ground between them, so you can see what will burn and what won't |
| A vent has 5,000 health | 2,000 when you are alone. Nobody alone can do 10,000 damage in that time |
| Cinder folk crawl out of it | They come from the edge, so you have time to stop them |
| The logs block the pull from one side | You stand in a ring around a log. That is easier to see |

## First measurements

A test player with the twelve keys and the best gear. It steps out of every red shape, which a person won't always do.

| Class | Won after | Deaths | Lowest health |
| --- | --- | --- | --- |
| Stormcaller | 2:24 | 0 | 50% |
| Ogham Seer | 4:05 | 0 | 48% |
| Barrow Knight, three tries | 3:31 to 4:27 | 0 | 25% to 32% |

With a little more health and damage (130,000) the Knight lost about half the tries just before the end, so both came down. The Wreck Captain and the Grief Binder are not measured: the test player can't play them. Not checked: starting gear, and how well you can see in first person when a whole drift burns.

## Still rough

- One player only. Friends' machines don't see the fire yet.
- The body, leaves and logs are made by script. ChatGPT can replace them: `scripts/models/kiln_model.gd` lists every move they need.
- No music and no loot.

## Where it is

The fight: `scripts/bosses/hollow_kiln.gd`. Leaves, logs, cinder folk and vents: `scripts/dungeon/glassmere/` (`leaf_floor.gd`, `burnt_bough.gd`, `cinder_crawler.gd`, `orchard_target.gd`). The body: `scripts/models/kiln_model.gd`. Its place in the forest: `prototypes/glassmere/fights.gd`. Sounds, all our own: `tools/audio/kiln_sounds.py`. Tests: `hollow-kiln` and `glassmere-life` in `tests/check.sh`.
