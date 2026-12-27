# Senan · encounter review

Tested in Godot 4.8 on the Salt Court trial branch. This pass changes only Senan, three hall fixtures and three visual effects. The room dimensions, collision, damage, phase thresholds and party rules are unchanged.

## Read the attack from the player camera

[At 5.3 m](reach-59.jpg) · [At 11.7 m](reach-124.jpg) · [At 12.4 m](reach-149.jpg) · [Entry](entry.jpg)

The nearer shot loses the head and end of the key. The grip, wrist cuff and forward step remain visible. Keep the 9 m height. Test the first dodge with a Knight before relying on the animation alone. The player was positioned for these captures. The key cast ran in the trial. The health meter includes earlier damage.

[Full figure](senan.jpg) · [Key wind-up](senan-key_windup.jpg) · [Plug wind-up](senan-plug_windup.jpg) · [Detail](portrait.jpg)

One skeleton, nine clips and 160,602 triangles. The materials combine vertex color with the project’s CC0 linen, hide, leather, bronze and steel scans. The fittings echo the three spirals on the wheel hub. The lighting follows the model and fixtures. Check frame time in a full party before copying these lights to other bosses.

The measured top of the idle silhouette is 8.997 m. Sampling the posed key mesh at 25 points per clip gave 11.96 m maximum horizontal reach for Sluice Key, against a 12 m rule. The minimum sampled clearance was 0.11 m. These samples check geometry, not the exact timing of every collision. The weapon does not fill the entire damage cone at once.

## Hall and abilities

[Left wet](wide.jpg) · [Right wet](swap.jpg) · [Both wet](both.jpg) · [Wheel](wheel0.jpg) · [Dry plate and chain](plate1.jpg)

The two wheels have warm pin lights. The grilles carry the same spiral in cold light. Leave the worn plate unlit. The wheel interaction point is about 15.9 m from its plate. The 44 × 36 m hall and 4 m grate work for this scale. The wide and detail shots use a review camera with no extra fill. Wet states and animation positions were staged in the trial for inspection.

[Key release](key_sweep.jpg) · [Grate](grate.jpg) · [Drain](plug_pull.jpg) · [Ignition](air_burns.jpg)

The pull streaks contract toward the channel over the width of the affected half. The scene uses its room-local X position to choose direction after ArtSlot places it. No boss or damage code is used by the effect. The visual expects the room origin to remain at the middle of the grate.

## Party checks

Each row comes from the boss-room test with the corresponding party setting. Damage is the configured key hit before player mitigation. These are simulated settings, not network sessions with five people.

| Players | Health | Key hit | Safe air | Plate hold | Dwellers | Gate sides |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 170,000 | 3,600 | 30 s | 8 s | 0 | 1 |
| 2 | 297,500 | 3,960 | 20 s | 0.4 s | 0 | 2 |
| 3 | 425,000 | 4,320 | 20 s | 0.4 s | 2 | 2 |
| 4 | 552,500 | 4,680 | 20 s | 0.4 s | 3 | 2 |
| 5 | 680,000 | 5,040 | 20 s | 0.4 s | 4 | 2 |

All five rules runs reported zero failed checks. These cover the wheel interlock, water swap, pull, refill, catching Senan, foul air, ignition, 35% phase, reset and death. The rules test ends with forced damage. Separate solo bot fights below are the playability check.

## Follow-up for Claude

- **Knight first.** The bot lost three attempts with 10%, 44% and 33% boss health left. Pull the Plug accounted for 21,067 logged damage across those attempts. Check time to leave the wet half at melee range, especially with the slow. Compare a human run before changing damage.
- **Pacing.** Stormcaller won in 163 s after one death. Seer won in 491 s without dying. The target is about 180 s. Test Seer uptime and target selection around wheel runs. One session per class cannot establish balance.
- **Post-fight assertion.** Both winning bot logs report a failed opening water check after the win. In tests/boss_room_test.gd, _fight calls quit and returns to open_room. The Senan test continues into its starting-state assertion after _die drains both sides. Return from the normal checks in fight mode. The five independent starting-state checks passed.
- **Plug release.** scripts/bosses/salt_court/senan.gd sends cancel from _drain. Send the plug release tell on a successful cast so plug_hit plays. Keep cancellation for an interrupted drain. The chain is still rigid and does not attach to a particular grate bar.
- **Atmosphere.** The hard edge of the foul-air box and the bright grate dominate the floor. Feather the haze near the boundary and reduce the peak grate emission while keeping it visible through water. The materials are created in sluice_half.gd and senan_room.gd.
- **Timing.** Check impact against the instant the key damage resolves. The game triggers the hit animation and damage on the same callback. The weapon follows through after that instant. The melee capture did not show a dedicated cast bar without a target.
