# Admin panel

One window with every testing action, so nobody has to remember keys. Gabriel, 2026-12-27: "an admin panel as well that lets me take admin actions like free fly, insta kill, gear switch, reset a boss etc all from 1 UI window instead of keybindings".

It touches no class identity rule. It is for testing: any use of it turns the Mark timer and the timed goals off for that run, as the old keys did.

## Requirements

- **AP1 One window.** WHEN you press F1, or pick "Admin panel" in the Esc menu, THEN the panel opens over the game. F1, Esc or its button closes it. The old testing keys (F4, F5, F7 to F11) do nothing any more. What is switched on shows in green.
- **AP2 Free fly.** GIVEN free fly is on, THEN you move toward where the camera looks, through walls, at one of three speeds; jump goes up and rest goes down. Enemies and bosses that aren't fighting yet don't notice you. WHEN you switch it off, THEN you fall to the ground. Loading a level switches it off.
- **AP3 You.** God mode, no cooldowns (the short global cooldown stays), heal (also gets you up), damage normal / x5 / every hit kills, a test gear level, a kit of vow stones, the next week, and your class. A new class loads the place again, at the same start.
- **AP4 Kill now.** Your target, or everything within `admin_reach` metres, dies at once, whatever shields it has. "Everything near me" leaves out bosses who aren't fighting. A killed enemy counts as beaten: loot, goals and gates work as after a real win.
- **AP5 Bosses.** GIVEN a dungeon, THEN each boss has a line with its health and three buttons. *Go to* puts the party at its door, which is also the new checkpoint. *Reset* gives it full health and starts it over; a beaten boss comes back. *Kill* beats it.
- **AP6 The Salt Court's sea.** WHEN you go to Dahan, THEN the sea comes in at once. WHEN you go to or bring back one of the three street bosses, THEN the sea goes out again.
- **AP7 Go to.** Hawmoor, the Training Yard, Cairnmoor, Saltgrave Barrow, the Salt Court with a picked start and party size (SC14), or this place again.
- **AP8 With friends.** GIVEN a party, THEN only the leader can kill at once, move the party or touch bosses. Your own switches stay yours. Class changes only work alone. A beaten boss or pack that comes back does so on every screen, and the sea follows the leader (AP6).

## Where it lives

`scripts/ui/admin_panel.gd` (the window), `Player.flying`, `EnemyBase.kill()` and `rise_again()`, `DungeonRun.go_to_boss()`, `reset_boss()` and `kill_boss()`. Numbers: "Admin panel" in `data/tuning/combat_tuning.tres`. Test: `--autotest=admin`, in three parts.

**[Guess]**: the key F1, the speeds, the 40 metre reach, and that the panel is in every build. Before the game goes to strangers it needs a switch.
