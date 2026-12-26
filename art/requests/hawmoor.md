# Hawmoor, the hub town

**Kind:** make, with a review of what stands there now. **Status:** open for step 2 and step 3. Step 1 is in [art/hawmoor](../hawmoor/README.md), and Claude's answer in [art/feedback](../feedback/hawmoor.md). The red light for the two entrances came in pull request 72, reviewed in [hawmoor-difficulty.md](../feedback/hawmoor-difficulty.md).

Read `AGENTS.md`, the theme notes (`art/design-notes/README.md`) and `specs/hollow-courts/spec.md` first. This request is about the town only. **[Gabriel]** marks the owner's decisions. The rest is Claude's guess, and you may improve it.

## What the place is

- **[Gabriel]** Hawmoor is the hub town, the new name of Runewick. The Norse look goes. The skies, the light and the layout stay, because the owner loves them.
- It is the truce town. No fairy court may break a vow inside its walls, so enemies trade here politely. It grew around the **Oathtree**, a huge old hawthorn ("haw" is its red berry).
- **Mood:** safe, and slightly wrong. A warm evening after a long road. The town is kind to you because it promised to be.
- **Colours:** lime-washed walls, undyed wool, grey thatch, moss, dull bronze. One accent: hawthorn-berry red. Cold blue dusk outside, small warm lights inside.
- **Shapes:** round, woven, leaning, grown. Roots hold the houses up. Nothing is quite straight, but everything looks cared for.
- **Not:** longships, longhouses with crossed gables, dragon heads, round shields, striped sails, rune stones, horned anything on a person. Not a cosy hobbit village either. Not a graveyard.

The pictures in `art/requests/hawmoor-reference/` whose names start with `town-now` show the town as Claude has built it, with plain stand-ins (`scripts/scenery/court_props.gd`, pull request 40). Paint over those. The other two are older rough ideas. All of them show direction, not quality. Beat them, and say what you would change in the layout or the look: that review is part of the job.

## Step 1: three concept pictures (do this first)

Paint over a screenshot or make a new picture, 16:9, from a player's eye level. Put them in `art/hawmoor/` with a short note on your choices.

1. **Arrival:** from the quay, looking up the street to the Oathtree in the middle of the green. This is the first thing a player sees.
2. **The green at close range:** the trunk, the hanging ribbons and tokens, a vow mark or two, the notice board, people for scale.
3. **Market Row and the Enchanter's Workshop:** two stalls with woven awnings, and an open workshop with a forge.

Then stop. The owner picks before anything is modelled.

## Step 2: props, after the owner has picked

One `.glb` each in `assets/models/hawmoor/`, with its build script in `tools/blender/`. One unit is 1 metre. The origin is on the ground in the middle, and the front faces +Z. Claude puts them in the game in place of simple stand-ins, so please keep these sizes.

| File | What | Size | Triangles, at most |
| --- | --- | --- | --- |
| `oathtree.glb` | The great hawthorn, twisted trunk of several stems grown together, ribbons and small tokens on the low branches | Trunk about 4 m wide up to 3 m high, with a hollow facing +Z. About 17 m tall. Lowest leaves 8 m up, so the camera stays clear | 200,000 |
| `house_a.glb`, `house_b.glb`, `house_c.glb` | Round lime-washed houses, held by living roots, with tall crooked thatch | Fits in 9 x 5 m, walls about 3 m, door on the long side | 40,000 each |
| `stall.glb` | Market stall with a woven awning. Leave the counter empty | 4 m wide, 2.5 m deep | 20,000 |
| `workshop.glb` | Open-fronted shed with a forge corner | 8 x 4 m, open to the front | 50,000 |
| `boat.glb` | Round-bellied hide or plank boat with a plain brown sail | About 9 m long | 25,000 |
| `oath_post.glb` | Leaning post hung with ribbons and tokens, used along the streets | 3.5 m tall | 6,000 |
| `lantern_post.glb` | Crooked branch with one wicker lantern | 3.2 m tall, light at about 2.6 m | 5,000 |
| `portal_stone.glb` | Tall leaning stone with a moss cap and a carved vow mark, for the Portal Circle | 1.2 m wide, 4 m tall | 8,000 |

Cloth and leaves: make them separate parts named `sway_...`, so the game can move them in the wind.

## Step 3: what the owner picked on December 26

**The two entrances.** The owner chose them from [your crossings sheet](../hawmoor/crossings.png). **[Gabriel]** The entrance must show when the group has chosen a harder run. We call those Marks, 1 to 10. Claude suggests four looks **[Guess]**: normal, Mark 1 to 3, Mark 4 to 6, Mark 7 to 10. Change shape and movement too, not only colour, so colour-blind players see it. The harder parts add up, so each step is one file on top of the one before.

| File | What | Size | Triangles, at most |
| --- | --- | --- | --- |
| `gate_saltgrave.glb` | **[Gabriel]** The drowned bell. Wet steps lead down under a cracked bronze bell | 8.5 m wide, 9 m high to the top of the broken arch. The stairwell is 3 x 6 m and goes down 3 m | 60,000 |
| `gate_saltgrave_mark1.glb` to `gate_saltgrave_mark3.glb` | **[Gabriel]** The entrance changes colour or shape a little. Idea: the crack glows, then more chains, then drowned hands on the rim | Same origin as the gate | 10,000 each |
| `gate_wispmire.glb` | **[Gabriel]** The last ferry. A boardwalk over black water to an empty boat with a leaning lantern. There is no portal | The pond is 10 x 13.5 m, with a 6.6 m boardwalk. The 10 m boat lies across its end | 50,000 |
| `gate_wispmire_mark1.glb` to `gate_wispmire_mark3.glb` | **[Gabriel]** Bones and menacing things on the raft, so you know you are in for a challenge | Same origin | 10,000 each |

Claude has built both with plain stand-ins, in all four looks. Paint over these and keep the sizes: [the bell](hawmoor-entrances-reference/bell-four-looks.jpg), [the ferry](hawmoor-entrances-reference/ferry-four-looks.jpg), [both in town](hawmoor-entrances-reference/the-crossings.jpg). They show direction, not quality.

**The bell and the boat must be separate parts** inside their files, named `move_bell` and `move_boat`, with their origin where they hang or float. They swing and rock harder with each look.

**Signs in town: ideas first.** **[Gabriel]** wants real signs and direction signs besides the compass, and asks what a town like this would use: paint on animal hides, or drawings on walls and rocks. Paint three or four ways to sign the workshop, the market and the way to Saltgrave. Use the same small pictures as [the compass](screens.md). Claude's favourite **[Guess]**: painted hides stretched in bent hazel frames, and simple wall drawings at the crossings. Send them as a proposal.

**A town that is lived in.** **[Gabriel]** wants plants, grass and leaves around the houses, and signs of use, like the home towns in New World. Paint one corner of Market Row with both. Then make a small kit in `assets/models/hawmoor/`: three clumps of plants for wall feet, a wood pile, a wash line, baskets, a handcart, a trough. At most 4,000 triangles each.

**The tree.** `oathtree.glb` from the table above is the one in town. The huge one far away belongs to [the skies](skies.md).

## Leave to Claude

Where things stand, what you can bump into, vendors and windows, portals, lights, sky, fog, and every file in `scripts/` and `scenes/`. If the art needs a change there, ask in the pull request.

## Checks

1. Cover the colours. Would it fit in a Viking game? Then change it.
2. From the quay, can you see the Oathtree at once?
3. Is there one warm light that draws you in, and not ten?
