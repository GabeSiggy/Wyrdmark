# Days 4–5 • FP4 • REVIEW

Gabe requested the Knight grip/contact and Stormcaller cast studies. Branch chatgpt/grip-cast builds on #142 at e8d8102 on chatgpt/stormcaller-sightlines. Code tested at 284808b0fb947eb9320da0563845ff41478ed78b. See specs/first-person-view/grip-cast.md and FP2–3.

Godot 4.8 passed bash tests/check.sh eye-view eye-start knight-contact eye-route-first eye-action-knight eye-action-storm storm-sight storm-cast. Forward+ yard footage shows the Knight combo (250, 267 and 350 ms solo contact) and an interrupted then completed Lightning Bolt. The first test caught a stationary staff during charge. Fixed the blend and shifted the throw right to clear the reticle. Local videos M3-knight.mp4 and M3-storm.mp4 are optional review material outside Git.

Next review the grip and cast at normal speed, thin the existing close-up bolt effect, test moving and irregular targets and capture stair misses and a counter. Full CI and Steam player feedback pending. The party ZIP stays at 4e371bd. No change to combat timing or online rules. No merge authorized.
