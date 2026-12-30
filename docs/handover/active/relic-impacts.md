# Briar Flick, Black Thread and directional hits

Branch chatgpt/relic-impacts builds on 5f5d7d3 (#172). Weapon Lab options
8 and 9 show the new armory effects. The local Feel listener also applies
the model lean to other positive hits on living non-boss enemies with
models, excluding BarrowPropModel. It uses the caster's position, so
indirect damage may lean away from the caster rather than the effect source.
The root tilt is cosmetic. Boss hit stop remains as before.

The armory ribbons still use the confirmed hit location and existing mesh.
Leaves use the initial impact orientation. The returning thread follows the
moving grip. Neither creates another damage event or persistent hazard.

Repeat the storm_cast procedure in staff-release.md with ogham_seer or
grief_binder. Use --relic-close for the angled dummy and --relic-wight
for a stationary Barrow Wight with an animated melee swing. The test
disables its AI movement and starts a real attack clip. It checks progress,
planted position, repeated hits, reversal before recovery and return to
the initial basis. Filmed runs check trail visibility and cleanup too.
Review mobile enemies, indirect damage and remote clients separately.
