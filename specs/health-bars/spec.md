# Spec: health bars

2027-01-01 • The owner superseded the original every-enemy rule to keep crowds readable.

## Requirements

- **HB1 Threat visibility.** Ordinary enemies have no floating health or target health. Their cast warnings remain. Authored elite enemies keep a single overhead plate. An engaged boss gets one wide top strip, independent of the reticle, until defeat or reset. Training dummies retain their practice readouts.
- **HB2 Readable at a distance.** GIVEN a heavy within `enemy_bar_range`, THEN its bar shows, also at full health. Beyond `enemy_bar_full_size_until` metres it stops looking smaller. Walls hide it. Bigger enemies have wider bars. **[Guess: 40 m, 12 m]**
- **HB3 No bar where it would lie.** GIVEN calm townsfolk, THEN they have no bar, including after turning hostile. GIVEN an enemy that wears a friend's face, THEN it has no bar until a hit makes the glamour flicker. **[Guess]**
- **HB4 Your health is in the middle (Gabriel).** THEN your health sits right above your ability buttons, in the middle of the screen, as wide as the bar of buttons, with your class resource under it. The cast bar and the Tally sit above them. The panel at the top left keeps your class name, your buffs and your party.
- **HB5 Low health is red.** WHEN your health falls below `low_health_share`, THEN your bar turns from green to red. **[Guess: 35%]**
- **HB6 The same for friends.** GIVEN online play, THEN friends see the same bars as the host.

- **HB7 Status marks.** Drenched (Soaked) fills blue. Brambles and Thorn Sling grow black thorns. Bleed, Marrow Rend and Thorn Sling pool blood along the lower rim. Uneven drops swell, stretch and separate as the remaining blood recoils. Hexes, including per-player Grief Binder curses, scroll one horizontal row of runes above the bar. Hawthorn Hex shows both thorns and the rune row. Heavy damage numbers rise beside the plate and avoid neighboring rows. Boss thorns are twice as large. Leave space above the boss bar for runes and below for drops before casting text. Active effects combine and expire independently. Preserve health fraction throughout.

## Design

- The HUD uses `scripts/ui/ailment_bars.gd` to draw elite bars in screen coordinates with world occlusion checks and to decorate the active boss strip. Training dummies and scenes without the HUD retain the original 3D renderer.

- `scripts/ui/enemy_health_bar.gd` (`EnemyHealthBar`): one flat shape per enemy, drawn by a small shader. `EnemyBase.shows_health()` says if it shows; townsfolk and bog enemies answer for themselves.
- `scripts/ui/hud.gd` `_build_vitals()`: your own bars.

## Tasks

1. **HBT1** Enemy bars (HB1 to HB3, HB6). Done.
2. **HBT2** Your bars in the middle (HB4, HB5). Done.
3. **HBT3** ChatGPT's art for the frames, if Gabriel wants one.
