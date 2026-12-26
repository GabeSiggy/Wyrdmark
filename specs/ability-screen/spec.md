# Ability screen spec: pick a key, then pick what goes on it

Dec 25, 2026 · written for Gabriel Sigman

## Overview

Gabriel asked for "a middle ground between New World and Fellowship": click the key you want to change, see all your abilities, click one, and it goes in. Any ability can go on any key. The feel is a spellbook, but quicker than World of Warcraft's.

Who enjoys it: anyone who likes trying builds. What it replaces: the plain two-column list behind **P**, and the old rule that each key only takes one kind of ability.

IDs start with **U** (requirements) and **UT** (tasks). This spec replaces the parts of C16 to C18 (classes spec) and B1, B3 and B9 (build discovery spec) that gave each key a fixed kind.

**Out of scope:** changing key bindings on this screen (Esc > Controls does that), more than 3 rune slots, new abilities (the spender work adds those), and naming saved builds.

## What other games do

| Game | How it works | What we take |
| --- | --- | --- |
| [New World](https://steamcommunity.com/app/1063730/discussions/0/3163209341695277049/) | On the weapon mastery screen you click one of 3 ability slots, then choose which skill goes in it. | Slot first, then ability, on one full screen. |
| [Fellowship](https://steamcommunity.com/app/2352620/discussions/0/603023217322367829/) | Right-click a button on your real action bar and a menu lists your abilities. Shift and drag also moves them. Players on Steam said nobody tells you about the drag. | Right-click the real bar to jump straight to that key. Dragging works too, and the screen says so. |
| [Guild Wars 2](https://wiki.guildwars2.com/wiki/Skill_bar) | A small arrow on the slot, or a right-click, opens the choices, out of combat only. | The same out-of-combat rule, which we already had. |
| World of Warcraft | A spellbook with sections and a search box. | Sections by kind and a search box. The screen shows every ability, not only the ones that fit. |

These facts come from player posts, guides and wikis, not from playing the games, so the look here is our own.

A longer research report with 15 more sources is in the project files (`research/ability-ui-design.md`). The icon set and the "build check" come from it.

## Requirements

### Slot rules

- **U1 Any key.** GIVEN any ability that isn't a passive, WHEN the player puts it on any of the 12 keys, THEN it is accepted. Passives only fit the 2 passive slots, because they have no button to press.
- **U2 What a build must have.** GIVEN a build, WHEN it has no builder (an ability that carves runes) or no spender (an ability that uses them), THEN it doesn't go on the bar, and the screen says what is missing. One without the other does nothing.
- **U3 One Ultimate.** GIVEN a build with an Ultimate, WHEN a second one is placed, THEN it replaces the first **[Guess]** (A214).
- **U4 Several spenders.** GIVEN a class with several spenders, THEN a build can hold as many as it likes.
- **U5 Swap, don't lose.** GIVEN an ability already on the bar, WHEN it is placed on another key, THEN the two keys trade abilities. The same happens when U3 replaces an Ultimate: whatever was on the chosen key moves to the old Ultimate's key.
- **U6 Warnings.** GIVEN a build with no interrupt, movement or guard ability, or an empty key, THEN the screen shows a warning, and the build still works.
- **U7 Old builds and codes.** GIVEN a loadout or build code from before this change, THEN it still loads the same build.

### The screen

- **U8 Pick a key.** GIVEN the screen is open (**P**), WHEN the player clicks a key on the bar drawn on the left, or presses that key, THEN it is selected and the right side says which key they are choosing for. The bar has the same shape as the real one.
- **U9 Pick an ability.** GIVEN a selected key, WHEN the player clicks an ability card, THEN it goes on that key at once and is saved.
- **U10 See everything.** GIVEN a selected key, THEN every ability is shown as an icon card in sections by what it does (Builders, Spenders, Skills, Ultimates and so on), all in view at once. Cards already on the bar show their key. Selecting a passive slot shows only passives.
- **U11 Find it.** GIVEN the search box or the melee and ranged filters, THEN only matching cards show. Search looks at names and descriptions, so "pull" or "stun" works.
- **U12 Read it.** GIVEN the mouse is over a card or key, THEN a panel shows its kind, range, cost, cooldown, cast time, rune carved, full description and "Pairs with" list. In a spender's description each rune name has its rune's colour. With the mouse elsewhere, it shows what is on the selected key.
- **U13 Drag.** WHEN the player drags a card onto a key, or one key onto another, THEN it works like U9 or U5. Pressing a key while pointing at a card also puts the card on that key.
- **U14 Empty a key.** WHEN the player right-clicks a key on the screen, THEN it is emptied and selected (U2 still applies).
- **U15 From the real bar.** GIVEN the player right-clicks a button on the action bar during play, THEN the screen opens with that key selected. The empty-slot tooltip says so.
- **U16 Build check.** THEN a short list shows Builder, Spender, Ultimate, Interrupt, Movement and Guard, each marked as there, missing but fine, or missing and needed.
- **U17 In combat.** GIVEN the player is in combat, THEN they can look, but nothing can be changed (C19), and a line says why.
- **U18 No accidental casts.** GIVEN the screen is open, WHEN an ability key is pressed, THEN it selects that key and casts nothing.
- **U19 Icons.** GIVEN any ability, THEN it has its own icon. The outline shows what it does (circle for builders, hexagon for spenders, shield for guards), the colour shows its school (yellow lightning, blue water), and the picture shows which one it is. An ability with no picture yet gets a rune made from its name. The real action bar shows the same icons, without the names; names are in the tooltips **[Guess]** (A216).
- **U23 Painted pictures.** GIVEN an ability with a painted picture, THEN its icon shows that picture cut to the outline from U19, with the edge still in its school's colour, on the action bar and the screen. GIVEN one without, THEN the drawing from U19 shows. A new picture needs only its file, no code. Every ability in the three class pools has one.
- **U24 One switch.** GIVEN pictures are switched off in the data, THEN every ability shows its drawing, so a half-finished set never has to be on show.
- **U20 Saved builds and codes.** The 3 saved loadouts and build codes work as before (B4, B7, B8).
- **U21 Controller.** GIVEN a controller, WHEN the player opens the screen (Esc menu > Abilities), THEN the D-pad or left stick moves, A picks a key and then an ability, X empties a key, and B goes back and then closes. The character stands still meanwhile.
- **U22 It feels good.** WHEN an ability lands on a key, THEN its icon drops in, a ring in its colour spreads out, and a short stone and rune sound plays. Icons grow a little under the mouse. **[Guess]** (A219)

## Design

- `Loadout` (`scripts/combat/loadout.gd`) owns the slot rules: `job_of` (what an ability does), `kind_fits` (U1), `place` (U3, U5), `missing_kinds` (U2), `why_invalid` (one plain sentence) and `warnings` (U6). It is pure logic.
- `AbilityIcon` (`scripts/ui/ability_icon.gd`) draws the icon from `data/ui/ability_art.tres`. A new ability needs one line there for its colour and drawing.
- To add a painted picture, save it as `assets/ui/abilities/<ability id>.png`, such as `lightning_bolt.png`. A `.jpg` works too, but a `.png` wins, so final art can replace a stand-in by adding its file. Make it square and at least 256 pixels wide (512 is good), with the subject inside the middle three quarters, because the outline cuts the corners. `picture_fit` in `data/ui/ability_art.tres` shows more of the picture for outlines that cut more **[Guess]** (A330).
- `show_pictures` in the same file is the switch from U24. It is on: Gabriel chose ChatGPT's 3 pictures plus 92 stand-ins by Claude on 2026-12-26. Each new ChatGPT `.png` replaces a stand-in `.jpg`; delete that `.jpg` in the same change.
- `LoadoutScreen` (`scripts/ui/loadout_screen.gd`) is the window. It uses `Hud.slot_rect` for the bar's shape, so the two can't drift apart.
- Code that used to rely on a key's kind now asks for the ability's kind: the tutorial and the Stormborn passive.
- Build codes don't change: a code stores which ability is in which slot, and every old build passes the new rules. A code made with the new freedom is refused by older copies of the game.
- Build codes have room for 35 abilities per class. A class pool that grows past that needs a longer code format.
- Co-op: a loadout only changes your own bar. Nothing new is sent to friends.
- Class identity (I1 to I13): no new class, spec or buff. Each class still only picks from its own pool.

## Tasks

- [x] **UT1** Slot rules in `Loadout`, with unit tests. (U1 to U7)
- [x] **UT2** Tutorial and Stormborn look abilities up by kind. (U1)
- [x] **UT3** `AbilityIcon`, used on the action bar and the screen. (U19)
- [x] **UT4** The new screen. (U8 to U14, U16 to U18, U20)
- [x] **UT5** Right-click the real bar. (U15)
- [x] **UT6** `--autotest=builds` covers the screen, and `--autotest=ability_screen_video` records a walkthrough.
- [x] **UT7** Review rounds: controller support, sound and motion, richer icons and window. (U21, U22)
- [x] **UT8** Show painted pictures where they exist, with one switch. (U23, U24)

## Questions for Gabriel

1. "Any ability can go into any slot" was read as your wish for Wyrdmark. Right?
2. Is one Ultimate per build right, or should two be allowed at a cost?
3. Is it fine to leave out your interrupt, movement or guard with only a warning?
4. The movement key (Shift) stays a small icon, as you asked. Any ability can sit there now. Should it become full size if it holds something else?
5. Answered 2026-12-26: painted icons (U23), ChatGPT's first and Claude's as stand-ins.
