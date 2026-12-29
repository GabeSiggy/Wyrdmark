# Salt Court campaign threshold

REVIEW · Day 1 · SC2 · chatgpt/sluice-threshold against chatgpt/sandbox at 1c2083b

Godot 4.8 stable, code 2cfefbb3c685a6ad2820d2554a912c613fe137d3. The director requested safe entry after a fall at the drain exit. In tests/autotest_salt_city.gd the 200 rays across five lanes passed. The player's normal physics stayed grounded at 0.65 m/s through four stops including the old hole in both directions. The complete salt-city scenario finished with zero failures. Run bash tests/check.sh salt-city. Temporary local filming, route timing and network experiments are excluded. No external assets needed.

Branch `chatgpt/sluice-threshold` from sandbox 1c2083b. Gabe fell through leaving the long drain for Senan. The drain ended at x 164.5 and the rotated hall began at x 165.4. Added a paved collision deck across the opening. No trial or encounter changes.

A temporary Godot 4.8 probe missed 90 of 200 points before the change and zero after.

Passed salt-city, six salt-start cases ending with camp, salt-walk-1/2/3 and both salt-senan variants. All 25 routes completed in the combined debug scan too. Separate starts, encounters skipped, no multiplayer clear implied. Full repository suite outstanding.

Five local Godot processes entered from the ship and were placed at the campaign door. Four slow stops per player passed in all five lanes at 0, ±1.2 and ±2.4 m. The first attempt at ±3 m hit the drain walls on the return without falling. The walls measured ±3.1 m and the player radius is 0.4 m. This temporary party check included the separate N7 roster experiment fb6e920. It did not simulate the entire approach or WAN play.

Next check the two wall stair starts, harbour roof approach, west roofs, Dahan's first roof landing and island bridge edges by hand. Short downward rays intermittently missed support near those points, including offsets 0.8 m from the runner. Slopes, elevated test starts and narrow planks can cause misses. No additional fall reproduced. The current distributed ZIP is unchanged.
