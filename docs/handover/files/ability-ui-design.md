# Ability screen design (Wyrdmark)

Written 2026-12-25. This is a proposal: nothing in the game has changed yet. Items marked **[Guess]** are my choices, made without the owner.

Files beside this one:

- `ability-screen-mockup.png`: a picture of the screen at 1600x900, drawn to the sizes below. It is a drawing, not a game screenshot.
- `ability-icons-sheet.png`: a first icon for each of the 85 abilities in the repo today, at 64 and 28 pixels.
- `ability-icon-glyphs.json`: the same icons as plain shape data, ready to copy into Godot.

## 1. The idea in one minute

Press **P**. A big picture of your action bar sits at the top. Click a button on it, for example **3**. Below it you see every ability your class has, as icon tiles. Click one and it goes on button 3 straight away. The panel on the right explains whatever you point at.

- **From New World** (as the owner describes it): the slot comes first, then the ability.
- **From Fellowship** (as the owner describes it): you start from the real button, and all your abilities show at once.
- **Our addition:** a small "Build check" that tells you what your build is missing, instead of slots that refuse abilities.

## 2. What the research says

### The two games the owner named

| Game | What I could confirm | What I could not confirm |
| --- | --- | --- |
| **Fellowship** (Chief Rebel, 2025) | You change a button by starting from the action bar. One guide says right-clicking a bar slot lets you rebind its key **or swap the ability in it** ([NoobFeed](https://noobfeed.com/articles/fellowship-beginners-guide-gameplay-tips)). Another says right-click, then "Set Keybind", and that **keybinds are saved per slot**, not per ability. It also has an Edit UI screen with layout import and export ([Icy Veins](https://www.icy-veins.com/fellowship/news/fellowship-beginner-guide-everything-you-need-to-know/)). A French guide describes clicking the slot, removing the old key, then pressing the new one ([Gamewave](https://gamewave.fr/fellowship/fellowship-comment-modifier-les-raccourcis-clavier/)). | The look, size or order of the ability list that opens. I found no written description or picture. That part rests on the owner's memory. |
| **New World** | You open the Character menu with K, then click Weapon Mastery ([wiki](https://newworld.fandom.com/wiki/Weapon_Mastery)). Each weapon has two skill trees ([Fextralife](https://newworld.wiki.fextralife.com/Weapon+Skills)). | How its slot picker works, how it looks, and its slot rules. Five guide pages described the skill trees but not the slotting steps. That part also rests on the owner's memory. |

If the owner has a screenshot of either screen, it would settle the visual details.

### Other games

| Game | Confirmed fact | What we take from it |
| --- | --- | --- |
| WoW Retail | The War Within put talents and spellbook in one window, added a search that finds **spells not on your bar**, and an option to hide passives ([Blizzard](https://worldofwarcraft.blizzard.com/en-us/news/24117139)). In one forum thread, players said it was too big, sorted oddly, padded with passives, and made it **hard to tell what was already on the bar** ([forum](https://us.forums.blizzard.com/en/wow/t/new-spellbook-impressions/1870972)). One thread is opinion, not a survey. | Mark every slotted tile with its key. Keep passives out of the main grid. Sort left to right. |
| Guild Wars 2 | Build tabs can be renamed, copied and previewed on hover. Builds are shared as chat links; clicking one shows the full build and flags what you lack ([ArenaNet](https://guildwars2.com/en/news/learn-all-about-build-and-equipment-templates/)). | Named loadouts, and a preview before a code replaces your build. |
| ESO | Its interface code shows a marker on every slot when you pick up an ability, red where it can't go. Placing onto a full slot picks up the old ability. Right-click clears a slot ([code mirror](https://esodata.uesp.net/100027/src/ingame/skills/keyboard/keyboardassignableactionbar.lua)). | Show valid targets while dragging. Never lose the old ability silently. |
| FFXIV | Mouse: drag from the list to the bar. Controller: open the palette, then **press the button combination you want** ([Square Enix](https://na.finalfantasyxiv.com/uiguide/know/know-action/action_how_to.html)). | Pressing the real key to assign is quick on both devices. |
| Avowed | Players report hovering an ability and pressing 1 to 6 to bind it, with no direct way to empty a slot ([Steam thread](https://steamcommunity.com/app/2457220/discussions/0/523083237291002511)). | Copy the shortcut. Always offer a way to empty a slot. |
| Diablo 4 | S opens Skill Assignment; you drag skills to six slots ([SegmentNext](https://segmentnext.com/diablo-4-assign-skills)). | One screen just for the bar works. |
| Lost Ark | K opens skills; dragging onto the bar replaces what was there ([GamePressure](https://www.gamepressure.com/lost-ark/skills-how-to-change-the-hotkeys/z4f5d5)). | Players expect drag to work. |
| Neverwinter | Fixed slot types: 2 At-Will, 3 Encounter, 2 Daily, plus class features ([GamePressure](https://www.gamepressure.com/neverwinter/skills/zf4d3d)). | This is our current model. It is safe but rigid, and the owner wants to leave it. |

### Accessibility rules worth following

From Microsoft's Xbox Accessibility Guidelines:

- PC text should be at least 18 pixels tall at 1080p, and players should be able to make it bigger ([XAG 101](https://learn.microsoft.com/da-dk/gaming/accessibility/xbox-accessibility-guidelines/101)).
- Text needs 4.5 to 1 contrast with its background. Large text and disabled text need 3 to 1 ([XAG 102](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102)).
- Never use colour alone. Greying something out is not enough: add a lock or a label ([XAG 103](https://learn.microsoft.com/en-gb/gaming/accessibility/xbox-accessibility-guidelines/103)).

## 3. Layout

Godot measures the interface in units. The project shrinks everything to 80% (`ui_base_scale`), so a 1600x900 window really holds 2000x1125 units. At the biggest UI scale (130%) it holds only about 1538x865.

**So the window is 1500 x 850 units.** It fits at every UI scale setting. At the normal setting it covers about 1200x680 pixels of a 1600x900 window. The mockup shows it at one unit per pixel.

All positions below are measured from the window's top left corner.

| Part | Position (x, y) | Size | What it holds |
| --- | --- | --- | --- |
| Header | 20, 20 | 1460 x 44 | Title, 3 loadout tabs (160 wide), Name, Undo, Close |
| Bar panel | 20, 76 | 1460 x 232 | Your bar, 2 passives, Build check |
| Ability grid | 20, 320 | 900 x 458 | Filters and tiles |
| Detail panel | 932, 320 | 548 x 458 | Facts about one ability |
| Footer | 20, 790 | 1460 x 40 | Build code box, Load, Copy, status message |

**Bar panel** (positions inside the panel). It copies the HUD's shape, so your hands already know it.

- Slots are 88 x 88 with an 8 gap. Icons inside are about 60.
- Bottom row: keys 1 to 6, starting at 96, 116.
- Top row: Q R T F G, starting at 144, 16.
- Shift: 64 x 64 at 16, 140.
- Passives P1 and P2: 88 x 88 at 708, 116, with the word "Passives" above.
- Build check: 512 wide at 932, 16.
- The key label sits on the top left corner: black box, yellow text, size 16.

**Ability grid**

- Filter row: 34 high.
- Tiles: 102 x 118, 6 between columns, 8 between rows, 8 columns. Each has a 64 icon and a name on up to 2 lines.
- Three rows fit, so **24 abilities show without scrolling**. Today each class has about 20 that aren't passives. With 3 to 5 spenders each that becomes about 22 to 25. The 25th starts a fourth row, and the grid scrolls.
- Order: builders, spenders, skills, ultimates, interrupts, movement, guards, role. Within a group, use pool order **[Guess]**, so tiles never jump around.

## 4. How it works

1. **Click a slot.** It gets a thick gold border. The grid title says "Choose for slot 3".
2. **Point at a tile.** The detail panel shows it. Nothing changes yet.
3. **Click a tile.** It goes into the slot, saves, and plays a short sound. The slot stays selected so you can try another.
4. **Undo** (Z, or the button) takes back up to 20 changes made while the screen is open.

Slot-first is the main path. Three shortcuts cost little:

- **Press a key while pointing at a tile:** it goes on that key. Press a key while pointing at nothing: that slot is selected.
- **Right-click a slot, or press Delete:** it empties.
- **Click a button on the HUD bar** when the mouse is showing and you are out of combat: the screen opens with that slot chosen. This is the Fellowship feel.

### Slot states

| State | Look |
| --- | --- |
| Filled | Icon, grey-blue 2 border, key label |
| Empty | Dark, a "+" in the middle |
| Pointed at | Border turns white |
| Selected | Gold 4 border |
| Problem | Vermilion 4 border **and** a "!" badge |
| Drop allowed / not allowed | White dashed border / vermilion border with an X |
| Locked (in combat) | 50% dark, plus a padlock |

### Tile states

| State | Look |
| --- | --- |
| Free | Plain tile |
| Pointed at or focused | White 2 border |
| On the bar already | Gold label in the top right corner with its key, such as "4" or "Shift" |
| In the slot you chose | Gold 3 border, lighter background |
| Filtered out | Hidden, but a line says "9 hidden by filters. Show all" |

A small rune circle with a letter sits at the bottom left of each ability that carves a rune.

### Swap behaviour

| You put... | Result |
| --- | --- |
| A free ability in an empty slot | It goes in |
| A free ability in a full slot | It replaces the old one, which goes back to the grid |
| An ability already on the bar into another slot | **The two slots trade places** |
| A second ultimate | It goes in your chosen slot. The old ultimate comes off. Whatever was in your chosen slot moves to where the ultimate was |
| A passive on a key, or an active ability in a passive slot | Can't happen by clicking, because the grid only shows what fits. A drag snaps back with a message |

Trading places is a change. Today C17 empties the first slot, which leaves a hole the player didn't ask for.

### In combat

You can still open the screen and read. A strip across the bar panel says "Locked: you are in combat" with a padlock. Slot clicks only change the detail panel. The screen unlocks by itself when `swap_blocked_reason()` becomes empty. Check it about 4 times a second. If you just changed something and combat starts, the last saved bar stays.

While the screen is open, its keys must not also cast abilities. Handle them in `_input` and mark them handled.

## 5. Guard rails

Any active ability can go on any of the 12 buttons. The two passive slots only take passives, because a passive has nothing to press.

**Hard rules.** The new bar is not used until they are met:

| Rule | Why |
| --- | --- |
| At least 1 builder | Without a rune carver the Rune Slate never fills |
| At least 1 spender | Without one, carving runes does nothing |
| At most 1 ultimate | Two big cooldowns would beat most other choices and break the damage tuning |
| No ability twice | A second copy wastes a button |

"Builder" must mean **"carves a rune"**, not "fits the old Core slot". Pebble Shot is a Core ability, but its data file carves nothing. A bar with only Pebble Shot would pass a "Core" check and still never fill the Slate.

**The screen never blocks the click.** If you remove your only spender, the change shows as a draft. The status says "Not on your bar yet: add a spender", and Build check offers a "Show spenders" button. Your old bar keeps working. If you close the screen, it goes back to the last good bar and says so.

**Warnings only.** You may ignore these:

| Warning | Text |
| --- | --- |
| No interrupt | "No interrupt. Some boss casts must be stopped." |
| No movement ability | "No quick escape." |
| No defensive | "No defensive. Expect to die more, above all when solo." |
| No taunt (Knight) or resurrect (Seer), in a group | "Your group may expect a taunt." |
| Every builder has a cooldown | "You may run out of things to press." |
| 4 or more spenders **[Guess]** | "Many spenders share one Slate." |
| A slotted ability's combo partner is missing | Shown quietly in the detail panel only |

Why warn and not block: the class identity spec says the shared kit is a floor, not a template. A friend can bring the interrupt. A daring solo build is part of the fun. But removing an interrupt by accident is easy, so that warning also shows once when you close the screen.

**When the Slate grows** (the owner's idea of extra builder slots from gear), nothing here changes. One builder and one spender are still enough.

## 6. Filters, passives and details

**Filters.** All, Builder, Spender, Skill, Defence (guards), Other (ultimate, interrupt, movement, role). Then a range menu: Any, Melee, Ranged. An "any range" ability always stays visible. Filters reset to All when you open the screen. Skip a search box until a class passes about 40 abilities.

**Passives.** Click P1 or P2 and the same grid shows only passives. No separate tab to find.

**Detail panel**, top to bottom:

1. Icon at 88, name, then "Spender | Lightning | Ranged 40m".
2. Cost, cast time, cooldown. Always in this order, and say "No cooldown" rather than leave a gap.
3. One or two sentences on what it does.
4. **Spenders only: "Each rune"**, one row per rune the class can carve.
5. **Spenders only: "Patterns"**, one row per pattern, drawn as rune circles, then its name and effect.
6. "Pairs with", as small icons. A tick means it is on your bar. This list is always there, not only on hover.
7. "Take off the bar", and where it is now.

If text is long, only the middle part scrolls. Keep every line under 80 letters.

A bonus **[Guess]**: put a grey "can't make this yet" on a pattern whose runes none of your slotted builders carve. That teaches building better than any tooltip.

### Data for spenders

Today the rune effects are buried in one long tooltip, and `pattern_hint()` in each class script repeats some of them. Give each spender a list of small `SpenderRecipe` resources:

| Field | Example |
| --- | --- |
| `runes` | `{tide: 2, spark: 1}` |
| `is_pattern` | false for "each rune" rows, true for patterns |
| `slate_size` | 3 (later 5) |
| `title` | "Electrified Water" |
| `text` | "A shocking puddle for {seconds}s" |

Rules, tooltip, screen and the hint over the Slate can all read the same list. It also handles later recipes such as 4 Tide and 1 Spark. Numbers come from tuning data through the `{seconds}` marks, so text and rules can't disagree.

## 7. Loadouts and build codes

- **3 loadouts** stay, as tabs. **Name** lets you type up to 14 letters, shown as "1 Tempest". Names already have a place in the save file.
- Pointing at another tab previews it on the big bar at half strength. Clicking switches.
- **Every valid change saves by itself.** The status line says "Saved to 1 Tempest".
- **Copy code** copies the bar that is saved, never a broken draft.
- **Load code** first previews the build on the big bar, with "Use this build" and "Cancel". Undo works after.

**The code format has to grow.** Today one character covers one slot and can only count to 35. The Knight and Seer pools are at 29 now. Four more spenders makes 33, so there is room for only 2 more. Make a `WM2` format with two characters per slot. Keep reading old `WM1` codes. Every old build is still valid, because the new rules allow more than the old ones.

## 8. Icons without an artist

Each icon answers three questions in three different ways, so colour is never the only clue.

**1. Outline shape: what job does it do?**

| Job | Shape | Memory hook |
| --- | --- | --- |
| Builder | Circle | Round like the rune circles on the Slate |
| Spender | Hexagon, thick edge | All sides joined |
| Skill (all other actives) | Square | Plain |
| Ultimate | Gold sunburst | The big one |
| Interrupt | Octagon | A stop sign |
| Movement | Arrow-shaped tag | Points forward |
| Guard | Shield | Protects |
| Role | Hanging banner | Your job in the party |
| Passive | Diamond | Never on a key |

The job is worked out from data: passive first, then `is_spender()`, then ultimate, interrupt, movement, guard or role from `slot_kind`, then builder if `carves_rune` is set, else skill.

**2. Colour: what school is it?** A bright shape on a dark plate of the same colour. These start from Okabe-Ito, a well-known colour-blind safer set. I measured the contrast; each beats the 4.5 to 1 rule.

| School | Plate | Glyph | Contrast |
| --- | --- | --- | --- |
| Lightning | `#3A3208` | `#F0E442` | 9.7 |
| Water | `#0B2E4A` | `#6CC3F2` | 7.1 |
| Physical | `#33363C` | `#E3E6EA` | 9.7 |
| Shadow | `#3D1D34` | `#E79AC6` | 6.9 |
| Nature | `#0C3527` | `#4FD6A5` | 7.4 |
| None | `#3A2F20` | `#E8C99A` | 8.2 |

I have not tested them with a colour-blind simulator or colour-blind players.

**3. Picture: which ability is it?** A small library of 62 simple drawings: bolt, drop, skull, crown, roots and so on. Each is a few polygons, lines and circles on a 100 x 100 grid.

- I gave a first drawing to all 85 abilities. A script checked that **no two abilities in a class share the same picture, colour and shape**.
- Where a picture repeats inside a class, one is always a passive (diamond) and the other is not.
- New spenders can use any unused pairing. Every spender in one class needs a different picture.

**What to add to `AbilityData`:**

- `glyph: StringName`, such as `&"bolt"`.
- `icon_school: StringName`, optional. Riptide's school is "none" in the data, but its icon should be water blue.
- A test: every pool ability has a known glyph, and none repeat.

**How to draw it in Godot.** Make one `AbilityIcon` Control. In `_draw()`: draw the outline with `draw_colored_polygon`, its edge with `draw_polyline`, then each glyph step (`draw_colored_polygon`, `draw_polyline`, `draw_circle`, `draw_arc`). Multiply the 0 to 100 points by the size. Godot keeps the drawing until `queue_redraw()`, so call that only when the ability or state changes, never every frame. Cooldown shade stays a separate node on top. "Cut" steps in the JSON are drawn in the plate colour to fake a hole.

At 28 pixels the outline and colour still read, but fine pictures such as Ley Line get muddy. Don't go below 40 on the bar.

## 9. Colours and text

| Use | Value |
| --- | --- |
| Window / panel / slot | `#10151D` / `#171E2A` / `#0C1016` |
| Edges | `#46566E`, window edge `#8CA0C0` |
| Main text / quiet text | `#EAEFF7` / `#A9B6C9` |
| Selected and headings | `#FFD97A` |
| Good | `#7FE0A8` plus a tick |
| Problem | `#FF8A5C` plus a "!" |

Make the window solid or nearly solid. In today's screenshot the help panel shows through and fights with the text.

Use Godot's built-in font for all reading text. If a rune-style font comes later, keep it for the title only.

| Text | Size in units |
| --- | --- |
| Title | 26 |
| Ability name in details | 23 |
| Section headings | 18 |
| Body | 18 |
| Labels, keys and filters | 16 |
| Tile names | 15 |

At the normal setting a size 18 line is about 17 pixels at 1080p, just under Microsoft's 18. The owner recently said everything was too big, so I would keep this and let the body text follow the existing Tooltip size setting (add about 2 to each step). Large then passes comfortably.

## 10. Keyboard, controller and drag

**Keyboard only:** arrows move the focus, Tab jumps between bar, filters and grid, Enter picks, Delete empties, Z undoes, P or Esc closes. The shared `GameWindow.button` turns focus off, so this screen needs buttons with `FOCUS_ALL` and a clear white focus border.

**Controller** (Xbox names):

| Button | Does |
| --- | --- |
| Stick or D-pad | Move |
| A | On a slot: jump to the grid. On a tile: put it in and return to the slot |
| B | Grid to bar, then close |
| X | Empty the slot |
| Y | Undo |
| LB / RB | Change filter |
| LT / RT | Change loadout |

Two gaps to fix first: the default controller map lists no button for the Role slot, and none to open this screen. The pause menu can open it for now.

**Drag and drop: yes, but second.** Godot has it built in: `_get_drag_data`, `_can_drop_data` and `_drop_data`. I expect well under 100 lines, because it calls the same `place()` as a click. Allow tile to slot, slot to slot, and slot to outside (empties it). Never require it.

## 11. Making the HUD bar match

- Use the same `AbilityIcon`, filling most of the 64 slot. Drop the ability name from the slot. Today "Call the Thunderhead" spills over the edge. Names stay in the tooltip. Add a setting, "Show ability names", for learners **[Guess]**.
- Same key label: black box, yellow text, top left.
- Same rune pip on builders, so you can see what each one carves.
- Can't afford it: grey icon. Ready spender with a full Slate: white border.
- The Slate circles should use the same rune colours and letters as the detail panel.
- Shift stays small at 40, as the owner asked.

## 12. What to build, in order

1. **Spec change first.** The new rules replace C16, C17 and C18, and change B1, B3, B9 and B21. Add a new line to `docs/decisions.md`, because the 2026-12-17 row describes the Neverwinter-style slots.
2. **`Loadout` rules.** `place()` with trading, `problems()` for hard rules, `warnings()` for the rest. Unit tests.
3. **`AbilityIcon` and glyph data.** Use it on the HUD at once.
4. **`SpenderRecipe` data** for each spender.
5. **The new screen**, click only.
6. **WM2 codes** and named loadouts.
7. **Keyboard and controller, then drag.**

**Traps in the current code**

- `stormcaller_combat.gd`, in `_on_dealt_damage`: Stormborn takes `abilities[6]` as the ultimate. With free slots it would shorten the wrong cooldown. Look for `slot_kind == "ultimate"` instead.
- `Loadout.invalid_slots()` checks the slot's kind. So do parts of `tests/unit_tests.gd`, `tests/autotest_pool.gd` and `tests/autotest_builds.gd`.
- HUD text such as "Empty Core slot" and names like `SLOT_NAMES` stop making sense. Use the key name instead.
- `slot_kind` should stay. It now means the ability's job, not where it may go.
- `REQUIRED_KINDS` and `FIXED_KINDS` go away.

## 13. Questions for the owner, with my answer for now

| Question | My answer for now |
| --- | --- |
| May a build drop its interrupt? | Yes, with a warning |
| At most one ultimate? | Yes |
| Should Shift take any ability? | Yes, but its button stays small |
| Show ability names on the HUD bar? | Off, with a setting |
| Is 3 saved loadouts enough? | Yes for v1 |
| Do any icons look wrong? | Look at the icon sheet and name them |
