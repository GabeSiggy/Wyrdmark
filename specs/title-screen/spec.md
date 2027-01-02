# Feature spec: the title screen and the way in

Jan 2, 2027. Gabriel: "I think next we should work on making the character selection screen and login screen feel truly INSANELY EPIC." The game has no accounts, so we read "login screen" as the title you see when the game starts **[Guess]**. **[Guess]** marks a call made without Gabriel.

## Overview

The title and the character screen are one place, and the camera never cuts between them. You start far out on a night lake in front of the Great Hawthorn. A key takes you over the stones to the gate, where your characters wait. Choosing one and pressing Enter walks them through the gate into the light.

**Out of scope:** accounts and passwords, news or a shop on the title, and new character models.

## Words used here

- **Great Hawthorn:** the giant tree on the far island, with a door of light between its roots **[Guess]**.
- **Mood:** the colours, air, vow mark, line of text and moves that belong to one class. One file per class in `data/stage/`.

## Requirements

- **T1 One world.** WHEN the game starts, THEN the title shows the lake, moon, moving clouds, northern lights, the Great Hawthorn mirrored in the water, and the character played last, small at the gate.
- **T2 The name.** THEN the name of the game burns into view in our own letters over a hawthorn branch, with the line "Every vow has a price" **[Guess]**.
- **T3 Any key.** WHEN the title is ready, THEN "Press any key to cross the water" shows. Any key, left click or controller button starts the flight. Esc opens Settings. Settings and Quit game can be clicked.
- **T4 The flight.** THEN the camera crosses the water and the standing stones light up as it passes. A second key ends the flight at once and presses nothing else. With no characters, the creation screen follows. The **Title** button (or B on a controller) flies back out.
- **T5 Your company.** THEN up to four other characters stand behind the picked one. WHEN you pick one, in the list or by clicking the figure, THEN it comes forward and the previous one goes back. Nobody is ever in two places. A deleted character leaves the stage.
- **T6 Each class has its mood.** WHEN a character comes forward, THEN sky, water, marks, menus and the air around them take that class's colours, the class makes its own move, and a line says what its vow cost. The prices come from the Hollow Courts pitch. Those of the Captain and the Binder are new **[Guess]**.
- **T7 Into the world.** WHEN you press Enter Hawmoor (or Begin), THEN the character makes the class's move, the Great Hawthorn wakes in their colour, the camera goes through the gate into the light, and the light clears in Hawmoor. Pressing twice does nothing extra.
- **T8 One style.** THEN title, select and creation use the same letters, colours and buttons. Long or small text stays in the plain letters. Mouse, keyboard and controller all work.
- **T9 Music.** THEN a theme made for this screen loops under all of it, with its own sounds for the flight, the choice and the way in. It fades when the world loads. Music and sound volume apply.
- **T10 Weaker computers.** GIVEN Graphics on Low, THEN the lake shows the sky and the moon but does not mirror the tree and the stones.
- **T11 Guests in the mountains.** GIVEN the title is showing and nobody touches anything for a while, THEN now and then a boss passes by far off behind the mountains, as a giant dark shape with lit eyes. Some walk from one hill to the next, some rise, look over the lake and sink again. (Gabriel, 2027-01-02: "an afk ish timer where some of the bosses make little 'guest appearances' off in the distant mountains".) There is no sound and no text **[Guess]**. Everybody comes once before anybody comes again. A key, click or mouse move starts the wait again, but a guest who is there finishes its walk. Setting off over the water sends it away. Who comes, how long the wait is and where they stand are in `data/stage/guests.tres` and `data/stage/guests/` **[Guess]**. No guests come with extra scenery turned off.

Gabriel chose to keep the title simple: no loose leaves on the wind.

## Design

- `MountainGuests` (`scripts/scenery/mountain_guests.gd`) is T11. A new boss needs one file in `data/stage/guests/` and a line in the list. It works with any boss whose model is a `.glb` with an idle and a walk. The Glassmere bosses and Dorcha are built by scripts on other branches, so they need a small addition after they merge.

- `CharacterSelect` (`scripts/ui/character_select.gd`) runs title, flight and list. `TitleOverlay` is the name and the prompt.
- `CharacterStage` (`scripts/ui/character_stage.gd`) owns the camera path and the heroes. `HawthornGate` is the island, `VowLake` everything far away. Numbers for the far part: `data/scenery/vow_lake.tres`.
- `StageMood` (`scripts/scenery/stage_mood.gd`) is read through `ClassData`. A new class needs one file in `data/stage/` and a line in its class file. A unit test checks this.
- `CourtStyle`, `CourtButton`, `HeroCard` and `VowBadge` are the look of the menus. `Curtain` covers the change of scene.
- Made by scripts in this repo, with no outside art or sound: the tree (`tools/make_great_tree.py`), the letters (`tools/make_court_letters.py`), the name (`tools/make_title_logo.py`), and the music (`tools/audio/title_theme.py`).
- `--host`, `--join` and Steam invites still skip this screen.

## How it is tested

- `bash tests/check.sh title` plays T1, T3 to T7 and T11, and that the theme stops (T9). `characters` and `cosmetics` play the screens around it.
- Unit tests check the moods (T6), the letters (T8) and the music files (T9).
- T1, T2, T6 and T8 are checked in pictures from `tests/autotest_title_pictures.gd`. How the music sounds needs a person.
