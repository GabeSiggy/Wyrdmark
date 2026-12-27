# Feature spec: the results screen

Dec 26, 2026 · Gabriel Sigman

## Overview

After a dungeon, the group gets a screen worth talking about: how the run went, which feats worked, and a few funny awards. Gabriel picked "two tabs" on the picking board and wrote: "I want to work in the feats as well and maybe highest damage hit, least damage taken, most jumps, just funny informational stuff for the party to chat about."

\[Guess\] marks a call made without Gabriel. The frame's material waits for the menu style Gabriel picks (`art/requests/screens.md`, part 1). Until then it uses the plain dark window.

**Three tabs instead of two** \[Guess\]: Results (time, deaths, Mark, feats), Party (numbers and awards) and Loot. Feats and awards together would not fit on one page for five players.

Class identity rules touched: none. Awards never change loot, power or luck.

## Requirements

- **RS1 Opens by itself.** GIVEN the last boss dies, WHEN the run counts as cleared, THEN the results screen opens on every player's machine, on the Results tab, with the mouse free to click.
- **RS2 Results tab.** THEN it shows the dungeon, the difficulty, the time, the deaths, how many feats were done and the luck they gave. In a Mark run it also shows the Mark clock against par, the affixes and the Mark gain (mark ladder L17). Every feat is listed with how to do it and whether it was done, failed or is for groups only.
- **RS3 Party tab.** GIVEN a party of 2 to 5, THEN every member has a column with their name in their class colour, their awards, and these numbers: biggest hit and which ability it was, damage, healing, damage taken, deaths, interrupts, jumps, metres travelled, time in water and time sitting. The best number in a row is gold.
- **RS4 Awards.** GIVEN the party's numbers, THEN each award in `data/dungeons/awards.tres` goes to whoever has the most (or least) of its number. Ties share it. WHEN everybody ties, or the best is below the award's minimum, THEN nobody gets it. A column shows at most three, in the order of the file.
- **RS5 Nobody leaves empty-handed.** GIVEN a member who won no award, THEN they get "So Close" for the number in which they came nearest to the winner. Distance travelled doesn't count here, because everyone walks about the same way. WHEN they came near in nothing, THEN it says they were definitely there.
- **RS6 Solo.** GIVEN a party of one, THEN the second tab is called "You" and shows your numbers without awards, because there is nobody to beat.
- **RS7 What counts.** GIVEN a run, THEN each player's own game counts that player's numbers, from the start until the last boss dies, through deaths and wipes. Damage soaked by a shield is not damage taken. A blow bigger than your full health counts as your full health. Healing past full health doesn't count.
- **RS8 Shared.** GIVEN a party online, WHEN the run ends, THEN every game sends its own numbers to the others once, and every screen fills in as they arrive. WHILE someone's numbers are missing, THEN their column says so and awards wait. WHEN they leave the party first, THEN their column goes and the awards are given.
- **RS9 Loot tab.** THEN it lists the items you won this run and anything new in your wardrobe. The tab shows how many. Loot is personal, so each player sees their own.
- **RS10 Look again.** WHEN you press the results key (L), THEN the last results open again, also back in town, until the next clear or until you close the game.
- **RS11 Fits.** GIVEN any interface scale from 75% to 130%, THEN the window stays on the screen and long pages scroll.
- **RS12 Switching tabs.** Click a tab, or press left and right on the keyboard arrows or the shoulder buttons of a controller. Esc (or B) closes.

## Design

| Part | File |
| --- | --- |
| Counts one player's numbers, no scene nodes | `scripts/dungeon/run_stats.gd` (`RunStats`) |
| Listens to your player and fills a `RunStats` | `scripts/dungeon/run_recorder.gd` (`RunRecorder`) |
| Gives out awards, no scene nodes | `scripts/dungeon/party_awards.gd` (`PartyAwards`), `data/dungeons/awards.tres` |
| One finished run, kept for the results key | `scripts/dungeon/run_results.gd` (`RunResults`) |
| The window | `scripts/ui/results_screen.gd` (`ResultsScreen`) |
| Icons: a PNG in `assets/ui/icons/`, or a drawing until there is one | `scripts/ui/ui_icon.gd` (`UiIcon`), `data/ui/icons.tres` |

Numbers travel in one reliable message per player (`Net.send_run_stats`). A finished run is matched by the level's seed, so a late message can't land in the wrong run. Received numbers are cleaned: only known names, no negative or endless values.

A new award is one line in `awards.tres` if its number is already counted.

## Tasks

1. **RST1** Counting, awards and unit tests (RS4 to RS7). Done.
2. **RST2** The window with its three tabs (RS1 to RS3, RS6, RS9 to RS12). Done.
3. **RST3** Sharing the numbers online (RS8). Done.
4. **RST4** ChatGPT's frame and award pictures, after the menu pick. Open.

## Ideas for later

Personal records per dungeon, and awards that belong to one boss.
