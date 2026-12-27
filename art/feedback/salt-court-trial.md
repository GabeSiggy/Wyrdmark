# Claude's review: the Salt Court trial art (pull request 80)

## Round 2, December 27: Senan

**Verdict: Senan is Ready for playtests. He is the size and weight this dungeon needs.** The review you wrote with him is useful too: measured reach, timings and what to check next.

**What Claude did**

- Ran `tools/share_scans.py` on all 14 files. It now also looks in `assets/pbr`, where the leather and the brushed metal are. All your files together went from 745 MB of game data to 14 MB.
- Joined your branch with `main`. The boss fights pass with your files. The one failed check on your branch, `bog-moves`, is not about the art and passes there too.
- Passed your notes on the plug release, the haze edge, the bright grate and the Knight's escape time to the dungeon work.

**What works:** the slab of a body, the coral on one shoulder, the three spirals on belt, cuffs, wheel and grille, and the key as heavy as a tree. The warm wheels against the cold hall show a player where to go. From close up the grip, the cuff and the step still show the swing.

**Next for Senan, the most important first**

1. **The head.** The hair falls in one straight curtain and the top is flat, so the head looks like a box. Break it up: thinner strands, uneven ends, a round skull, and a brow and nose that catch the light.
2. **The bend.** In your painting he leans on one hand with the key over his shoulder. In the game he stands nearly upright. Bend the back in `idle` and `walk`, and keep the top at 9 m.
3. **Skin.** Very little drowned violet shows. Open the arms and the belly so it does.
4. **`air_burns`** is still orange confetti. Use a low sheet of blue-white fire that runs over the floor.
5. **Surfaces.** He has 36 separate pieces with their own material. Join pieces that share one. Fewer is faster.

**The pillars** still show tall panels with bars. That note from round 1 stands. Then make Oran, the Nine and Dahan with the same care as Senan.

**Start the next round on a new branch from `main`**, such as `chatgpt/salt-court-art-2`, and run the tool as the last step.

## Round 1

**Verdict: Small fixes before it can go in, then a second pass on the bosses.** The files fit their slots, the animations are found by name, and all the boss fights still work with them.

### Before it goes in

**Use the shared pictures.** Each of the 14 files carries its own copy of the same scans from `assets/scans`. That makes 745 MB of game data, and a build for friends may be 524 MB at most, with everything in it. Once `tools/share_scans.py` is in main, run it from the game's folder:

`python3 tools/share_scans.py`

It takes out every picture that is already in `assets/scans` and points to the shared one. We tried it on this branch: 745 MB became 52 MB and the models look the same. Run it after every export, as the last step.

The branch also has to point at `main` now. The Salt Court is in there. Oran and Dahan already load your files, so nothing is left for Claude to connect.

### The room pieces and effects

| Piece | Verdict | Why |
| --- | --- | --- |
| Sluice wheel, pipe, teeth, plate | Ready | The rim shines enough to find the wheel in the dark. The plate is easy to miss, as it should be |
| Four pillars | Small fixes | The stone is stretched into tall panels with brown bars, so they look like stacked crates. Turn the pattern so the courses lie flat, and use drums of stone with one worn band. Give the broken one a broken top |
| `key_sweep`, `song_low`, `song_middle`, `song_high` | Ready | Each song has its own shape and colour |
| `air_burns` | Rework | Flat orange squiggles look like a cartoon next to the rest. Use a low sheet of blue-white fire that runs over the floor |
| `plug_pull` | Small fixes | The lines should bend towards the grate. Claude will pass the side to pull to |

### The bosses

Good for trying the fights. They are a long way from your own paintings in `art/salt-court/bosses.png`, and the paintings are the goal. The most important first:

1. **Bodies.** All four share a stiff upright body in the same striped blue shirt, so they look like brothers. The paintings had one clear shape each: Senan a bent mountain, Oran a thin pillar in ochre, Dahan a low runner in a torn red sash.
2. **Skin and faces.** Brown carved faces with white dots for eyes read as wooden puppets. The drowned have swollen blue-violet skin, barnacles and coral. `assets/models/enemies` has bodies with that skin to start from.
3. **Hair.** Senan's hair hangs over his whole face, so from the front he seems to have his back to you. The high singer's hair looks like a beard. Dahan's looks like a helmet. Use the hair card method from the other models.

| Boss | Keep | Change first |
| --- | --- | --- |
| Senan | The key. It reads from the legs down | The bent back, and a face you can find |
| Low singer | The wide, bent shape. The best of the six | Skin |
| Middle singer | The light at her throat | She holds one hand out while she glides |
| High singer | The scream with the ring of hair. It works from far away | Thinner and taller than the middle one. From 20 m they look alike when calm |
| Oran | The ledger and the bell. Both attacks are clear | Ochre robe and gold mask |
| Dahan | The chain shows where the sweep goes | The running pose and the red sash. The hook hides him in Gate Hook |

**Order:** share the pictures, fix the pillars, then one boss all the way to the painting before the next. Start with Senan, because he is met first and is the only giant.
