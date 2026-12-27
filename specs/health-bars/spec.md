# Spec: health bars

Gabriel, 2026-12-27: "enemies need health bars above their head and my health needs to be centralized in the UI. It's too far too left and hard to track." Lines marked **[Guess]** were decided without Gabriel. Numbers live in `data/tuning/feel_tuning.tres`. Class identity rules touched: none.

## Requirements

- **HB1 Every enemy has a health bar (Gabriel).** GIVEN a living enemy, boss or training dummy, THEN a health bar floats above its head, just under its name, and always faces you. WHEN it loses or gains health, THEN the bar follows at once. WHEN it dies, THEN the bar is gone.
- **HB2 Readable at a distance.** GIVEN an enemy within `enemy_bar_range`, THEN its bar shows, also at full health. Beyond `enemy_bar_full_size_until` metres it stops looking smaller. Walls hide it. Bigger enemies have wider bars. **[Guess: 40 m, 12 m]**
- **HB3 No bar where it would lie.** GIVEN calm townsfolk, THEN they have no bar, because they aren't enemies. GIVEN an enemy that wears a friend's face, THEN it has no bar until a hit makes the glamour flicker. **[Guess]**
- **HB4 Your health is in the middle (Gabriel).** THEN your health sits right above your ability buttons, in the middle of the screen, as wide as the bar of buttons, with your class resource under it. The cast bar and the Tally sit above them. The panel at the top left keeps your class name, your buffs and your party.
- **HB5 Low health is red.** WHEN your health falls below `low_health_share`, THEN your bar turns from green to red. **[Guess: 35%]**
- **HB6 The same for friends.** GIVEN online play, THEN friends see the same bars as the host.

## Design

- `scripts/ui/enemy_health_bar.gd` (`EnemyHealthBar`): one flat shape per enemy, drawn by a small shader. `EnemyBase.shows_health()` says if it shows; townsfolk and bog enemies answer for themselves.
- `scripts/ui/hud.gd` `_build_vitals()`: your own bars.

## Tasks

1. **HBT1** Enemy bars (HB1 to HB3, HB6). Done.
2. **HBT2** Your bars in the middle (HB4, HB5). Done.
3. **HBT3** ChatGPT's art for the frames, if Gabriel wants one.
