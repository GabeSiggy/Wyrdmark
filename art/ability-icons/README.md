# Living Element ability icons

Original 512 × 512 PNGs from the Wyrdmark art pack. Each uses one bright shape on a dark ground. Compare at the 48 px HUD size below.

| Lightning Bolt | Raise Ogham Stone | Tidal Surge |
| --- | --- | --- |
| <img src="lightning-bolt.png" width="48" alt="Violet lightning bolt"> | <img src="raise-ogham-stone.png" width="48" alt="Upright stone with green cuts"> | <img src="tidal-surge.png" width="48" alt="Blue wave crest"> |
| `lightning_bolt` | `raise_ogham_stone` | `tidal_surge` |

This is the artwork handoff. The game currently draws these abilities from glyphs in `data/ui/ability_art.tres`. When integrating the paintings, retain the role outlines, cooldown indicators and fallback drawings in `scripts/ui/ability_icon.gd`.
