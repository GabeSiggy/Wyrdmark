# Saltgrave's cove, the shore of the Salt Court

**Kind:** make, with a review of what stands there now. **Status:** open for step 3. The owner said yes to [your painting](../saltgrave-cove/README.md). [Claude's answer](../feedback/saltgrave-cove.md). The owner also wants more from the sky and the horizon here: that is part of [the skies](skies.md).

Read `AGENTS.md`, `art/design-notes/README.md`, `specs/hollow-courts/spec.md` and `art/feedback/saltgrave-sleeper.md` first. **[Gabriel]** marks the owner's words. The rest is Claude's guess, and you may improve it.

## What and why

- The first beach of the first dungeon. A drowned city stands in the surf, and its great bell lies on the sand under the broken tower it fell from.
- The player should feel: something huge and proud was here, and the sea took it back. Cold slate-blue water, warm light on the horizon, green bronze.
- **[Gabriel]** likes seaweed, coral and barnacles here, and loves the skies.
- No Viking shapes: no longships, dragon heads or round shields.

The pictures in `art/requests/saltgrave-cove-reference/` show the cove as Claude has built it with plain stand-ins (`scripts/scenery/court_props.gd`). They show direction, not quality. Say what you would change: that review is part of the job.

## Order

1. **One concept picture**, 16:9, from where a player arrives: `art/saltgrave-cove/`. Then stop. The owner picks before anything is modelled.
2. **The bell is done.** Your revised bell from pull request 39 lies in the cove, on its side with the crown against the cliff. Say if you would place it differently.
3. **The rest**, one file each.

| File in `assets/models/saltgrave/` | What | Size | Triangles, at most |
| --- | --- | --- | --- |
| `fallen_tower.glb` | A length of round tower on its side, half sunk | 3 x 9 m, 1.6 m high. Players bump into this box | 25,000 |
| `boat_wreck.glb` | Front half of a round-bellied boat, ribs bare | 3 x 9 m, 1.5 m high | 25,000 |
| `round_tower_a.glb`, `round_tower_b_broken.glb` | Drowned round towers, seen from 20 m or more | About 7 m wide, 30 m and 14 m tall | 15,000 each |
| `court_arch.glb`, `court_arch_broken.glb` | Arches of a sunken arcade, hung with weed | About 7 m wide, 8 m tall | 15,000 each |
| `coral_a.glb` to `coral_c.glb` | Three corals, dull red, violet and bone | 0.5 to 1.5 m tall | 3,000 each |

One unit is 1 metre, the origin is on the ground in the middle, and the front faces +Z.

## Must keep

- The layout, the sky and the light. The sand stays plain and calm, so players can see red ground warnings.
- Nothing you add in the shallows may stand higher than a player's knee, except where something stands today.
- Your breathing island has its place: it lies in the sea to the west, and the towers stand north-west so nothing hides it. Keep that view open.
