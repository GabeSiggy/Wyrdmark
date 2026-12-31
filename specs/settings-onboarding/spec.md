# Spec: settings, controls, accessibility and the first-time tutorial

Draft, 2026-12-20. Part of the lead-designer top-10 list Gabriel asked the team to "swarm" on. This item covers the things a new player touches in their first five minutes: a settings menu, key rebinding, UI scale, controller support, readable tooltips, colour-blind-safe telegraphs and a short tutorial path through the Training Yard. \[Guess\] marks a call made without Gabriel; each one is also in `docs/ASSUMPTIONS.md` (A150 to A159).

## Words used here

- **Binding:** which key or controller button runs an action, such as Space for Jump.
- **Rebinding:** changing a binding from inside the game.
- **UI scale:** how big the on-screen interface is (health bars, action bar, text). It does not change the 3D world.
- **Telegraph:** the coloured shape on the ground that shows where an enemy attack will land.
- **Colour-blind safe:** colours picked so people who can't tell red from green (the most common kind) or blue from yellow can still tell them apart. Shapes and symbols back the colours up, so colour is never the only clue.
- **Deadzone:** how far you must push a controller stick before it counts, so a worn stick doesn't drift.

## Goals

- A new player can learn to move, target, use the rotation basics, dodge, interrupt and rest in about 5 minutes, without reading the README.
- Every key can be changed in the game, and changes are saved.
- The game can be played start to finish on a controller.
- Telegraphs are readable for colour-blind players.
- Text you need to read (tooltips, menus) is big enough on a laptop screen.
- Nothing here changes combat numbers or difficulty.

**Out of scope for now:** separate volumes per kind of sound, gamepad on-screen tooltips for every UI element, a full button-prompt icon set (we show text like "A" or "RB"), multiplayer pause rules beyond "solo pauses".

## How it works for the player

### Settings menu

- Press **Esc** when you have no target and no action camera to open the menu (Esc still clears your target first, like WoW). On a controller press **Start**. \[Guess\]
- Solo, the game pauses while the menu is open. In a group it won't pause (groups don't exist yet). \[Guess\]
- Buttons at the bottom: **Resume**, **Exit to hub** (back to Hawmoor) and **Quit game**.
- Tabs:
  - **General:** UI scale, mouse sensitivity, sound volume, invert mouse Y, fullscreen, V-Sync, show the controls panel (H) on start.
  - **Camera:** field of view, the drift back after a free look (on or off, and its speed), and the cinematic action camera.
  - **Controls:** every rebindable action with its keyboard key and its controller button. Click one, then press the new key or button. **Reset controls** puts the defaults back.
  - **Controller:** look speed, invert look Y, stick deadzone.
  - **Accessibility:** telegraph colours (Standard, Colour-blind safe, High contrast), telegraph symbols on or off, tooltip text size.
  - **Tutorial:** start the tutorial again, or skip it.
- Every change applies at once and is saved to `user://wyrdmark_settings.cfg` (separate from progress, so wiping progress keeps your keys).

### Key rebinding rules

- Each action has one keyboard key and one controller input. \[Guess\]
- If the key you press is already used by another action, the two **swap**, and the menu says so ("Space now jumps; Dash moved to Shift"). Nothing is ever left silently unbound. \[Guess\]
- **Esc** can't be rebound (it always clears target and opens the menu), so you can never lock yourself out.
- **S33 Typing is only typing.** GIVEN a text box has the cursor (a party code, the ability search), WHEN the player types, THEN the character neither walks nor jumps.
- The admin panel key (F1) and the other F-keys kept for testing are not in the list.
- The action bar, tooltips, the controls panel (H), the interact prompt and other key hints always show the key you bound, not the default. 3D signs in the world pick up a new key the next time the level loads.
- The controls panel is short sections (Controls, Windows, your class, Testing) with keys in gold, two per row (Gabriel, 2026-12-24: the old wall of text was hard to read).

### Controller layout (default) \[Guess\]

| Input | Action |
| --- | --- |
| Left stick | Move |
| Right stick | Look (the character turns with the camera, as with the mouse) |
| A | Jump |
| B | Dash (slot 9) |
| X / Y | Abilities 1 / 2 |
| RB / LB | Abilities 3 / 4 |
| RT / LT | Abilities 5 / 6 |
| D-pad up | Interrupt (slot 8) |
| D-pad right / left | Guards (slots 10 and 11) |
| D-pad down | Interact (E) |
| R3 (click right stick) | Next target (Tab) |
| L3 (click left stick) | Ultimate (slot 7) |
| Back / Select | Rest |
| Not set | Role (slot 12), bag, loadout and the other windows. Give one a button in Esc > Controls |
| Start | Menu |

Without a mouse, Targeted spells use your locked target (R3) and fall back to the enemy under the screen centre, which the right stick aims. Aimed spells go where you face, as now.

### Readable tooltips

- Hovering an action bar slot shows a panel (not floating text) above the slot with the ability name, its **current** key, what it does, and cost, cast time and cooldown on their own line.
- Tooltip text size is a setting (Small 13, Normal 16, Large 20) \[Guess\]. Default Normal, up from 14.

### Colour-blind-safe telegraphs

Every telegraph has a **kind**, and the kind decides colour and symbol:

| Kind | Meaning | Standard | Colour-blind safe | Symbol |
| --- | --- | --- | --- | --- |
| Danger | Get out | red | orange-vermilion | `!` |
| Spread | It follows you: move away from others | yellow | yellow | `< >` |
| Mark | Targets you: step on something or move | white | pink-purple | `v` |
| Hazard | The level, not an enemy (waves) | blue | blue | `~` |

- Colours are from the Okabe-Ito palette, made for colour-blind readers. \[Guess\]
- Every telegraph also gets a solid bright **edge**, so you can see its border against any floor, and the symbol sits in its middle. Symbols can be turned off.
- Shapes and timings don't change; only how they look.

### The tutorial (Training Yard, about 5 minutes)

- Starts the first time you enter the Training Yard. A panel at the top shows "Step 3 of 14" with one short instruction, and a glowing beacon marks where to go when a step needs a place.
- Instructions show your **bound** keys and your class's ability names, so they stay right after rebinding or switching class.
- You can skip it from the menu at any time, and restart it from the menu.
- Steps \[Guess\]:
  1. Walk to the beacon (move).
  2. Look around (hold right mouse, or the right stick).
  3. Jump.
  4. Target a training dummy (Tab or left click).
  5. Use ability 1.
  6. Use ability 2.
  7. Read a tooltip (hover a slot; skips itself after 10s for controller players).
  8. Fill the Tally and use your spender.
  9. Dodge: step out of a telegraph before it fills (practice ones do no damage).
  10. Interrupt a casting dummy.
  11. Dash.
  12. Rest out of combat.
  13. Open the menu (Esc).
  14. Walk to the Saltgrave Barrow portal. Done.

## Requirements

- **S1 Settings menu.** GIVEN the player has no target and no action camera, WHEN they press Esc (or Start), THEN the settings menu opens; WHEN they press Esc again or click Resume, THEN it closes. GIVEN party size 1, WHILE the menu is open, THEN the game is paused.
- **S2 Settings saved.** GIVEN the player changes a setting, WHEN they restart the game, THEN the setting is the same. Settings live in their own file, apart from progress.
- **S3 Settings are clamped.** GIVEN a settings file with a value outside its allowed range, WHEN it loads, THEN the value is clamped to the range in `data/ui/settings_tuning.tres`.
- **S4 Rebind.** GIVEN the Controls tab, WHEN the player clicks an action and presses a key (or controller button), THEN that action uses it from now on, and the action bar and tutorial show it.
- **S5 No silent conflicts.** GIVEN the pressed key already runs another action, WHEN it is bound, THEN the two actions swap, and the menu names both.
- **S6 Reserved keys.** GIVEN the player tries to bind Esc or an F-key kept for testing (F1, F4, F5, F7 to F12), THEN it is refused with a message.
- **S7 Reset controls.** WHEN the player clicks Reset controls, THEN every binding goes back to the defaults in `scripts/core/input_setup.gd`.
- **S8 UI scale.** GIVEN UI scale is set between 75% and 130%, THEN every HUD element and menu scales by it, stays inside the screen, and the 3D view is unchanged. 100% is drawn at a base size of 80% (`ui_base_scale` in `data/ui/settings_tuning.tres`), because the old 100% was too big (Gabriel, 2026-12-24).
- **S9 Controller play.** GIVEN a connected controller, THEN the player can move, look, jump, target, use every bar slot except Role, interact, rest and open the menu with the default layout above, and navigate the menu with the d-pad and A.
- **S10 Stick deadzone and look speed.** GIVEN stick input smaller than the deadzone, THEN it is ignored; look speed and invert-Y settings change right-stick camera turning.
- **S11 Mouse settings.** Mouse sensitivity and invert-Y change mouse look; field of view changes the camera.
- **S12 Readable tooltips.** GIVEN the player hovers a bar slot, THEN a panel with a solid background shows the ability name, its current key, description, and its cost, cast time and cooldown; text size follows the tooltip size setting.
- **S13 Telegraph kinds.** GIVEN any telegraph, THEN it has a kind (Danger, Spread, Mark, Hazard); its colour comes from the chosen palette in `data/ui/settings_tuning.tres`, and it has a solid edge.
- **S14 Colour-blind safe palette.** GIVEN the Colour-blind safe palette, THEN every pair of kinds stays clearly different under simulated red-green colour blindness (protanopia and deuteranopia), checked by a unit test.
- **S15 Telegraph symbols.** GIVEN telegraph symbols are on, THEN each telegraph shows its kind's symbol in its middle; turning them off hides them.
- **S16 Tutorial start and skip.** GIVEN the tutorial is not finished or skipped, WHEN the player enters the Training Yard, THEN the tutorial starts at step 1. WHEN they skip it in the menu, THEN it stops and won't start again by itself; WHEN they restart it, THEN it starts at step 1.
- **S17 Tutorial steps.** GIVEN a tutorial step, WHEN the player does what it asks, THEN the next step shows. Step text shows the bound key and the class's ability name.
- **S18 Tutorial is safe.** Practice telegraphs and casts in the tutorial never deal damage, and the tutorial never blocks normal play.
- **S19 Five minutes.** GIVEN a player who follows each step right away, THEN the tutorial takes about 5 minutes or less. The tutorial autotest finishes every step and prints the time.
- **S20 Numbers are data.** UI scale range, sensitivities, deadzone, tooltip sizes, palettes, tutorial step text, beacon spots and timings live in `data/ui/*.tres`.
- **S21 Mouse run.** GIVEN the right mouse button is held, WHEN the left button is held too (in either order), THEN the character runs forward at normal speed and moving the mouse steers; WHEN either button is let go, THEN the run stops. Step left and right combine with it, and Move back cancels it. Anything that stops walking (stun, root, death) stops it, and dashes follow it like the W key.
- **S22 Running keeps your target.** GIVEN the right mouse button is held, WHEN the left button is pressed, THEN your target doesn't change. A left click on its own still targets.
- **S23 No stuck running.** GIVEN both buttons are held, WHEN a menu or window opens, or the game loses focus, and the buttons are let go there, THEN the character isn't still running or turning afterwards.
- **S24 Exit to hub.** GIVEN the player is anywhere but Hawmoor, WHEN they open the menu and click **Exit to hub**, THEN the menu closes, the game unpauses and Hawmoor loads. The button is hidden in Hawmoor and on the character creation screen.
- **S25 Ask first.** GIVEN leaving costs something (a dungeon run or zone, or a party is affected), WHEN the player clicks Exit to hub, THEN the menu says what happens and a second click confirms. Alone in the Training Yard one click is enough.
- **Change character** sits next to Exit to hub. Its rules are in `specs/character-select` (CH6).
- **S26 Exit to hub in a party.** GIVEN the party leader exits to hub, THEN the whole party goes to Hawmoor. GIVEN a friend does it, THEN they leave the party and go to Hawmoor alone, and the others play on.
- **S28 Extra scenery.** GIVEN the General tab, WHEN the player turns Extra scenery off, THEN grass, smoke, mist and birds are hidden, to help slow laptops (environment-art E6).
- **S29 Frame rate.** GIVEN the General tab, WHEN the player turns Show frame rate on, THEN the bottom right corner shows frames per second, the slowest moment of the last 5 seconds, the milliseconds the graphics card and the processor need for a frame, the picture size, the graphics quality and the graphics card. It is off by default and the choice is saved.
- **S32 Graphics quality.** GIVEN the General tab, WHEN the player picks Low, Medium or High, THEN the picture changes at once and the choice is saved. High is the full look. Medium drops bounced light and floor mirrors and draws the 3D world a little smaller. Low also drops soft shade, thick air and far shadows. Text and menus stay sharp. What each level holds is in `data/graphics/*.tres`. A new player starts on High, or on Low when the graphics are part of the processor. \[Guess\]
- **S27 Sound volume.** GIVEN the General tab, WHEN the player moves Sound volume, THEN every sound gets quieter or louder at once, 0% is silent, and the choice is saved.
- **S28 Free look.** GIVEN the left mouse button is held and the right one isn't, WHEN the mouse moves, THEN the camera turns around the character, and the character keeps facing and walking the way it was. (In action camera the mouse already steers, so left only targets there.)
- **S29 A left click still targets.** GIVEN the player left-clicks an enemy, THEN it becomes the target at once, even if the mouse moves a little and the camera with it. After a longer drag the pointer comes back to where the button was pressed.
- **S30 Slow drift back.** GIVEN a free look has ended, THEN the camera stays where it is while the character stands still, and slowly drifts back behind the character while it walks. An aimed ability brings it back quickly. WHEN the right button is pressed, THEN the character turns to face where the camera looks. Turning with the right stick or switching on the action camera does the same.
- **S32 Aiming and hits.** GIVEN the General tab, THEN "Hold a key to aim" and "Spell hits" can be changed there, and both are saved (`specs/combat-look/spec.md` CL4, CL20).
- **S31 Drift is your choice.** GIVEN the Camera tab, THEN the player can turn the drift off, so the camera stays where they left it, and set its speed. Both are saved.
- **S32 The pointer stays put.** GIVEN the mouse pointer is hidden to turn the camera (right button, both buttons, a long left drag, the action camera or an aimed ability), WHEN it shows again for any reason, THEN it is where it was before, not in the middle of the screen.

## Design (Godot)

- `scripts/core/input_setup.gd` (InputSetup): default keyboard **and** controller bindings, the list of rebindable actions with plain names, reserved keys, key labels ("Shift", "RB"), and pure functions to bind with swap and to save or load bindings as plain data. Unit tested.
- `scripts/core/settings_data.gd` (SettingsData): the setting values, clamping and ConfigFile save and load. Pure, unit tested.
- `scripts/core/settings_tuning.gd` + `data/ui/settings_tuning.tres` (SettingsTuning): ranges, defaults, tooltip sizes, palettes and symbols.
- `scripts/core/settings.gd`: a second autoload, **Settings**, after Game. Loads the file, applies bindings, UI scale (`Window.content_scale_factor`), window mode and V-Sync, owns the menu and pauses solo play.
- `scripts/ui/settings_menu.gd` (SettingsMenu): the tabs, built in code like the HUD.
- `scripts/core/telegraph.gd`: adds `kind`, the edge mesh and the symbol. Old calls that pass a colour still work: the colour picks the kind (red Danger, yellow Spread, white Mark, blue Hazard).
- `scripts/player/player.gd`: small changes only: mouse and stick look read the settings, field of view, Esc opens the menu when there's nothing to clear.
- `scripts/ui/hud.gd`: bar key labels from the bindings, tooltip panel, `tooltip_shown` signal for the tutorial.
- `scripts/tutorial/tutorial_tracker.gd` (TutorialTracker): pure step logic (current step, advance, skip, restart, text with keys filled in). Unit tested.
- `scripts/tutorial/tutorial_data.gd` + `data/ui/tutorial.tres`: the steps.
- `scripts/levels/training_tutorial.gd` (TrainingTutorial): the in-yard part: panel, beacon, practice telegraphs, the casting dummy, and the checks for each step.

## Tasks

- **ST1** Spec (this file) and assumptions A150 to A159.
- **ST2** Settings data, autoload, menu, UI scale, mouse settings (S1 to S3, S8, S11, S20).
- **ST3** Rebinding with swap, reserved keys, reset; bar shows bound keys (S4 to S7).
- **ST4** Controller bindings, stick look, deadzone, menu focus (S9, S10).
- **ST5** Tooltip panel (S12).
- **ST6** Telegraph kinds, palettes, edges, symbols and the colour-blind test (S13 to S15).
- **ST7** Tutorial tracker, data, Training Yard path and autotest (S16 to S19).
- **ST8** Mouse run: hold both mouse buttons (S21 to S23).
- **ST9** Exit to hub in the menu (S24 to S26).
- **ST10** Sound volume slider (S27).
- **ST11** Free look with the left mouse button, and its settings (S28 to S31).
- **ST12** One owner for hiding and showing the pointer (S32).

## Open questions for Gabriel

1. Is Esc-to-open-menu right, or do you want the menu on its own key?
2. Should rebinding allow two keys per action (WoW allows a primary and a secondary)?
3. Are the controller defaults OK? Fellowship and most action games put abilities on the face buttons and bumpers like this.
4. Should the tutorial be in the Training Yard (as built) or a separate small "first steps" area?

## Action input revision (AX1–5)
Action steering starts on. V releases the cursor. Left drag and two-button travel apply only with the cursor free. Left clicks never lock targets. Escape opens the menu. These rules supersede earlier camera and binding defaults.
