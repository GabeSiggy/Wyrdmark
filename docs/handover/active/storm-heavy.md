# Ring Street heavies

REVIEW • 2027-01-01 • [PR #192](https://github.com/GabeSiggy/Wyrdmark/pull/192) • chatgpt/storm-heavy on #191 at 83288c75616adc7ef95c498f2f17621337bc4bed. Clean starting checkout. Implementation fb8d49eb.
[Controls and replay commands](../../../specs/gearing/storm-heavy.md) • [health rules](../../../specs/health-bars/spec.md)

## Owner request and implementation

Add two heavy opponents to the existing pack. Show blue Soaked, black thorns, animated red drops and a scrolling row of runes when hexed. Keep recordings private.
Encounter 3 adds two Drowned Bell-Wardens at 22,050 HP each. Regular spawns and the prior two trial choices are unchanged. A HUD control draws heavy plates from their world anchors and checks line of sight. Boss decorations use the same drawing functions. Status art reads real aura and damage-over-time states. The standalone sampler demonstrates each effect and all four together.

## Evidence

Linux, Godot 4.8 stable. Seven targeted checks passed including 2,480 unit assertions, gear-keys, gear-crowd, gear-heavy, health-marks, health-bars and boss-strip. Brannoc at 68% confirmed a Soaked boss keeps the correct health fraction.

| Fixed 15 fps scripted run | Seconds after Drench | HP at clear |
| --- | ---: | ---: |
| Wand and spellbook | 12.73 | 6,134 / 8,750 |
| Lightning blades | 14.47 | 5,136 / 8,750 |
| Two-handed hammer | 17.67 | 52 / 8,855 |

Caster and hammer ran before the blade-only replay changes. Holding position with blades failed with five opponents left. The successful blade run retreats with Riptide, spends a full slate and uses charged Lightning Bolt. The second hammer swing hit ten. Drowning Hush appeared during a 5.4 s gap between hammer hits. No weapon rebalancing.

## Remaining review

Review manual play, close-up plate placement, and whether silence should block weapon swings. Confirm network attribution of damage-over-time effects, particularly Brambles and Thorn Sling, on remote clients. No multiplayer, Windows or full CI signoff. Software-rendered comparison clips are private. Keep draft stacked.

## Bleeding polish • 2027-01-01

The shared heavy and boss renderer now pools blood along the rim. Seven independently timed beads per span swell and stretch before release. The rim recoils and the detached drops accelerate and fade. No damage or duration changes. Godot 4.8 passed health-marks, health-bars and boss-strip. Rendered the status sampler and a private close-up with and without Drenched.

## Rune and damage layout • 2027-01-01

Hex glyphs now scroll horizontally. Boss thorns use double the heavy scale. Separate rows reserve room for the glyphs and for the drops above the cast text. Heavy hits rise beside the projected plate, switch sides near the right edge and avoid neighboring plates. Local and puppet hits share this path.

Godot 4.8 passed health-marks, health-bars and boss-strip, including exclusion checks and stacked boss spacing. Private first-person captures isolate a Bell-Warden and engage Brannoc. A temporary offline replay applied Soaked, Thorned, Rended and Malice to demonstrate the four marks together. The encounter, solo kit and damage rules are unchanged.
