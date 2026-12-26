# Living Element ability icons

## Second pass for selection

A side view of the breaking wave now shows a dark barrel under a bright foam lip. A diagonal flash lights the cloud from within. The stone casts a shadow onto broken peat. Original art generated with OpenAI image generation and exported with a 64 px safety margin on each side.

| Ability | First pass | Revised at 48 px | Revised at 160 px |
| --- | --- | --- | --- |
| lightning-bolt | <img src="first-pass/lightning-bolt-original.png" width="48"> | <img src="lightning-bolt.png" width="48"> | <img src="lightning-bolt.png" width="160"> |
| raise-ogham-stone | <img src="first-pass/raise-ogham-stone-original.png" width="48"> | <img src="raise-ogham-stone.png" width="48"> | <img src="raise-ogham-stone.png" width="160"> |
| tidal-surge | <img src="first-pass/tidal-surge-original.png" width="48"> | <img src="tidal-surge.png" width="48"> | <img src="tidal-surge.png" width="160"> |

## File mapping

Original 512 × 512 PNGs from the Wyrdmark art pack. Each uses one bright shape on a dark ground. Compare at the 48 px HUD size below.

| Lightning Bolt | Raise Ogham Stone | Tidal Surge |
| --- | --- | --- |
| <img src="lightning-bolt.png" width="48" alt="Violet lightning bolt"> | <img src="raise-ogham-stone.png" width="48" alt="Upright stone with green cuts"> | <img src="tidal-surge.png" width="48" alt="Blue wave crest"> |
| `lightning_bolt` | `raise_ogham_stone` | `tidal_surge` |

This is the artwork handoff. The game currently draws these abilities from glyphs in `data/ui/ability_art.tres`. When integrating the paintings, retain the role outlines, cooldown indicators and fallback drawings in `scripts/ui/ability_icon.gd`.
