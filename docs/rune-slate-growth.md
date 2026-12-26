# Future idea: a bigger Rune Slate

**Status: idea, not being built.** Gabriel asked on 2026-12-25 to keep track of this. It fits together with `specs/spenders/spec.md`.

## The idea, in Gabriel's words

> "We have a 3-rune system right now as builders, but maybe some set pieces or some runes or some enchants allow you to add more builder slots, and obviously it just scales higher with damage or debuff or whatever effect that spell benefits from."

> "I can see a path we go down in the future where we allow builds to build more and more builder slots to then utilize the spender."

So gear could raise the Slate from 3 runes to 4 or 5. Then the **mix** matters, not only the size.

## Gabriel's examples (Stormcaller, Call the Thunderhead)

| Runes | What happens |
| --- | --- |
| 2 Spark, 1 Tide (today) | Water on the ground that shocks. |
| 3 Tide, 2 Spark | The same water on the ground, on a 5-rune Slate. |
| 1 Tide, 4 Spark | A **smaller puddle** with **much stronger lightning**. |
| 4 Tide, 1 Spark | A **pull-in** with a little zap. It does almost no damage, but the jolt **interrupts** or briefly stuns. |

## A rule that fits those examples [Guess]

Count the runes you spent. You need at least 3 for a pattern.

| Pattern | Rule | 3 runes | 4 runes | 5 runes |
| --- | --- | --- | --- | --- |
| **Triad** | All the same | 3 | 4 | 5 |
| **Lean** (new) | All but one the same | not possible | 3 and 1 | 4 and 1 |
| **Weave** | A real mix. The Knight and Seer also need all three types | 2 and 1, or 1-1-1 | 2 and 2, or 2-1-1 | 3 and 2, 3-1-1, or 2-2-1 |

In one sentence: *all one is a Triad, all but one is a Lean, a real mix is a Weave.*

Nothing changes at 3 runes. Extra slots unlock new recipes instead of only bigger numbers.

## How each spender could use a Lean [Guess]

The main rune picks the effect. The odd rune adds a twist.

| Spender | Main rune and one odd rune | Lean effect |
| --- | --- | --- |
| Call the Thunderhead | Spark + 1 Tide | Small puddle, much stronger lightning (Gabriel) |
| Call the Thunderhead | Tide + 1 Spark | Pull in, small zap, interrupt (Gabriel) |
| Hammerfall | Spark + 1 Tide | Part of the damage becomes shield |
| Skyspear | Tide + 1 Spark | The wave carries enemies, then stuns them at the end |
| Grave Volley | Blood + 1 Grave | Drags the group in and taunts it |
| Bonewhirl | Bone + 1 Blood | Shield left at the end becomes healing |
| Menhir Shot | Birch + 1 Rowan | Extra healing past full health becomes a shield |

## Where the slots could come from

- A set bonus from matching enchants (a big reward for a full set).
- A rare rune fusion.
- One very rare enchant.

## Things to be careful about

- **Power grows by itself.** If each rune keeps its strength, 5 slots gives a 67% bigger burst and very roughly 10% more damage over a fight. Don't add an extra bonus on top.
- **Extra slots can become required.** Give the same gear slot strong rivals. Stop at 5.
- **Control and defence need limits.** Stuns, roots and interrupts shouldn't last longer with more slots. Shields already stop at 20% (SP6).
- **Too many recipes to learn.** Start with one spender for each class.
- **Slower first use.** Spending 3 runes early must still give a normal pattern.

## What is ready for it, and what isn't

Ready: the 10 new spenders count runes instead of assuming 3 (SP4).

Still to change: `RuneSlate.SIZE` and `pattern()`, the three boxes in `scripts/ui/hud.gd`, the "all three Rowan" check on Ogham Stones, the Crown, and the test bots.

## Questions for Gabriel

- [ ] Is 5 the most, or should some builds go higher?
- [ ] Should "all but one" be its own pattern, as above?
- [ ] Should the interrupt from 4 Tide and 1 Spark work on bosses, or only on trash?
