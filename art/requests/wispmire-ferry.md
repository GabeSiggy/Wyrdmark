# Wispmire's ferry landing

**Kind:** make, with a review of what stands there now. **Status:** open for step 1. The owner picked a ferry as Wispmire's entrance in town too, so this is where that boat arrives: make them look like the same ferry line. The models come after Hawmoor and Saltgrave's cove.

Read `AGENTS.md`, `specs/hollow-courts/spec.md` and `specs/wispmire-hollow/spec.md` first. Everything here is Claude's guess, and you may improve it. The owner has decided the dark Celtic direction, and that no Viking shapes stay.

## What and why

- It replaces a sunken Viking longship at the start of the second dungeon, a foggy bog.
- The Hollow Court once traded light for names. Its ferry took whoever left a name. The ferryman drowned, and his ferry sank at its landing. The names still hang on the rope.
- The player should feel: many people left from here, and nobody came back. Quiet and sad, not gory.
- Colours: wet black wood, willow, moss, dull bronze. The one bright thing is the pale green light of the lanterns.

`art/requests/wispmire-ferry-reference/1-landing.jpg` shows Claude's plain stand-ins (`ferry` and `ferry_landing` in `scripts/scenery/court_props.gd`). It shows direction, not quality.

## Order

1. **One concept picture**, 16:9, from the stone path: `art/wispmire-ferry/`. Then stop. The owner picks before anything is modelled.
2. **The models**, in `assets/models/wispmire/`:

| File | What | Size | Triangles, at most |
| --- | --- | --- | --- |
| `ferry.glb` | A flat ferry with a wicker shelter, half sunk | 2.6 x 10 m, 2.4 m high. Players bump into this box | 30,000 |
| `ferry_landing.glb` | A plank jetty with a bell post and a rope of name tags | 2.4 x 5 m, post 3.7 m high | 20,000 |

One unit is 1 metre, the origin is on the ground in the middle, and the front faces +Z.

## Must keep

- The place, the size and the sightline over the pool. Enemies fight here.
- No long ship with a raised prow, no striped sail, no round shields.
- The name tags carry Ogham strokes at most, never Norse letters.
