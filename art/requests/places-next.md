# Places: the two giants and the long halls

**Kind:** make. **Status:** open. One pull request per part.

**[Gabriel]** marks the owner's wishes. The rest is Claude's guess.

## 1. Two wicker giants

**[Gabriel]** wants the hollow giant in town (C on [the board](../visual-audit/concepts/places.jpg)), and a second, huge and creepy one leaning in the far distance. It looks as if people are preparing a great effigy to burn, but it isn't finished yet.

- **One picture first,** in `art/giants/`: the yard with the near giant, and the far one on the horizon with its scaffolding. Then the models.
- `assets/models/hawmoor/wicker_giant.glb`: hollow, about 9 m tall, daylight between the ribs, at most 40,000 triangles. Ribs no thinner than 6 cm, because thinner lines flicker.
- `assets/models/hawmoor/far_effigy.glb`: seen from very far, at most 15,000 triangles. Half built: one arm missing, ropes, ladders, tiny fires at its feet.
- **Claude's idea [Guess]:** every time the game grows, the far one is a little more finished.

## 2. The long halls

**[Gabriel]** wants stains and damp (A), and roots through the roof (B), mixed, with twists and turns where possible. The turns come with Saltgrave's new shape, so for now only Wispmire's halls.

**One picture** in `art/halls/` of a Wispmire hall with both, then these parts: `roots_ceiling_a.glb`, `roots_ceiling_b.glb`, `roots_corner.glb` in `assets/models/wispmire/`, at most 12,000 triangles each. Nothing hangs lower than 5 m, so the camera stays clear.
