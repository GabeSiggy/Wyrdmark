# Dungeon sandbox

Use **Launch Glassmere Forge.cmd** from a separate extraction with Godot 4.8 stable. The launcher creates the standard WyrdmarkWorkshop profile setting if missing. This shares the existing local Forge drafts. Close older Forge windows first so only one editor writes them.

In Glassmere, Autumn Pass or Blank Meadow, finish placement and move the camera above an open floor facing into the room. Press **F7 for Wreck Captain** or **F8 for Grief Binder**. Without spawn flags a temporary dummy and injured partner appear ahead. Press **F9** to return to the same build view. F5 still walks and F6 still previews the Glassmere overlook. Trials use the actual player, combat scripts and HUD. Practice actors never become draft items.

Try 2 in melee to recruit, 1 twice to load Shot, then 4 and Q aimed at the ground for a reinforced volley. For Binder, face the partner and press 2, face the dummy and press 3, then 1 and 5. Practice collision covers terrain and structural kit meshes. Decorative props can be passable. This local rehearsal has no loot or multiplayer. Town stays in editing mode.

## Build an arena

Make a named copy first. A copy loaded from Saved Copies replaces the working layout. Previous versions may reject keys such as Tall grass and Boss spawn.

1. Pick a **Floor / Stone**. Enable **Grid** for local guides and pick a spacing from 10 cm to 4 m. G toggles snapping. Grid changes affect placement, drags and arrow movements. F/V still adjust height continuously.
2. Enable **Join**. Bring one kit edge within 96 cm horizontally and 2.6 m vertically of another. A gold circle shows the joined point. Floors and bridges use the deck height. Walls use their ends. Steps connect at the top or bottom. R orients the piece first. Join takes priority over the grid. Disable Join to fine-tune a gap. Stack is for resting on a top face.
3. Ctrl-click a column and brazier. J moves them, Shift+J copies them. Drag the centre pad, arrows or gold ring. R or X/Y/Z turn the whole selection. Enter applies one undo step. Esc restores the originals. I or middle click samples a placed piece with its rotation and scale. Alt + wheel cycles crowded picks before sampling.
4. Choose **Foliage mix** in the bottom Place menu. Raise the sliders for plants you want. They set relative odds. Radius sets area and Strength controls attempts per dab. To remove only bushes, choose Zero all, raise Hedge and Gorse, turn on Erase enabled types and brush. Only nearby matching plants within 1.6 m of brush height are erased, including matching hand-placed plants. Release to save. Ctrl+Z reverses the stroke. Done returns to placement.
5. Choose **Arena** from the library filter. Place an orange Boss spawn for a Drowned Brute, teal Wave one flags for Thralls at 3 seconds and purple Wave two flags for Thralls at 10 seconds. Every flag creates one actor. Place Arena edge rails to create physical barriers 4 m wide and 3 m tall at normal scale. Edges are separate segments. They do not automatically close a perimeter.
6. Esc, position your camera over the deck and face the boss before F7 or F8. The encounter uses floor height at each marker. Timers start on entry. F9 exits the rehearsal. The Brute is a prototype opponent. Campaign encounters stay untouched.

# Wyrdmark Forge • Glassmere preview

Start **Launch Glassmere Forge.cmd** in the dedicated checkout. Use one editor window at a time. The top-right map menu switches between Glassmere (a 20 m square open court), Autumn Pass (a trail), Blank Meadow and Hawmoor. Each map has its own local draft, copies, bookmarks and lighting slots. Close held pieces with Esc before changing maps. Starter appears in Saved Copies for the two seeded maps.

### Glassmere • The Widow Under the Loom

Open **3 - Forge Sandbox** and select **Glassmere**. Close the library, release held items and return to build mode. **F12** saves a dirty layout using Forge's normal save path, then opens a separate solo encounter. **F12** in the trial takes you back to the Glassmere draft. It does not save the fight or transfer loot to your campaign.

Walk toward the three cottages. Look for one copper leaf that does not move and listen for three knocks. Use your interact key (default E) near the loom. Use it again to descend. The stairs remain available until you cut the hanging thread. A wipe preserves the cottage and restarts you at the cellar entrance. Starting a new trial rolls the cottage again.

Use the normal class ability bar. Click a target and hold left mouse within 12 m for a trial-only basic attack. Release to turn the camera. The current Forge profile starts as Stormcaller by default.

- Trip Lines. Dodge across the gold lines or hit the knot to stun the Widow.
- Borrowed Seconds. Leaves stop. Move outside the moving silk before it snaps.
- Last Stitch. At 55% health she moves to the rafters on her next hunt. Cut both anchors. Any class can use basic attacks. Fire damage severs an anchor immediately and produces smoke.
- Claim the copper leaf clasp near the center. Wear it until leaving the trial. Use the stairs to return to the grove.

This is a standalone greybox with original procedural art. The stairs use an interaction transition. There is no co-op scaling, separate victory tunnel, permanent cosmetic unlock or campaign integration yet.

### Hawmoor entrance studies

In Hawmoor build mode, put down held props, close the catalog and release mouse look. These are silent, fourteen-second camera previews. Press Esc to stop at any time. They do not trigger on approach or change draft items.

- **F9** plays Wispmire's False Trinity from the ferry.
- **F10** plays the Drowned Bell and the echo of Senan. The towers are temporary silhouettes. Senan's scale here is a vision, independent of the dungeon encounter.
- **F11** plays the lightning strike and burning effigy at Cairnmoor. Contains brief flashes.

Open [Glassmere routes](overlook-media/glassmere-routes.html) locally to compare four forest plans and proposed bosses.

### First arrival at Glassmere

In **Hawmoor**, press **F1** in build mode and follow the leaves toward the back-right arch. Walk with F5 or fly close to the ground. Enter the last six metres in front of the arch below five metres high. On the first approach each Forge session the camera cuts to a 14-second view of the rings rising. **Esc** skips it. Either ending restores your position and walk or build mode. A held piece or open catalog blocks the trigger while you edit.

Press **F6** in build mode in Hawmoor or Glassmere to revisit the overlook. In Portal view (4), **G** switches between rise and hover, steady spin and still. **R** restarts the rise in the first mode. Space pauses camera travel. Escape leaves the overlook. The reveal is a sandbox preview and does not open a dungeon or change your save.

### Three entrance views

Open **3 - Forge Sandbox**. Release held pieces with Esc, close the library, and use the map menu at the top right. These shortcuts move the camera or change the preview. They leave your saved placements alone.

| Map | Key | View |
|---|---|---|
| Hawmoor | F2 | West pass with the whale, snapped mast and torn hull. Turn right toward the Bell. |
| Hawmoor | F3 | South jetty. Watch the treeline for 20 seconds to see both False Lights disappear in turn. |
| Glassmere | F6 | Step through the arch toward the paired rings. Esc returns to your draft. |
| Glassmere | F4 | Cycle between automatic pauses, frozen, continuous wind and off. The draft and overlook have independent settings. |

In Glassmere the wind stops for 2.2 seconds every 10 seconds. The camera stays free while the leaves hang in midair. Press Space in the overlook to hold the camera and watch the leaves. F5 walks the Hawmoor approach paths. Terrain painting and saved placements remain within the original building area.

### First ten minutes

1. Press F5 to walk the room. Move with WASD and turn with the mouse. F5 or Esc returns to building. This is a camera at eye level that follows ground, module floors, steps and bridges. Walls are passable. It does not run the character, fights or dungeon logic.
2. Tab opens the large library. Glassmere initially filters to its 25 kit pieces. Choose All scenery for everything. Middle-click a draft object to sample it. Shift+1 through Shift+9 assign the held piece to the hotbar. Number keys recall it. Ctrl+F toggles a held favorite.
3. Start with 4 m floors on the half-metre grid. Stack walls, step pieces and pillars. Ctrl+click several modules, then choose Stone, Timber or Bronze to swap the full pieces. Textures use the existing [CC0 scan library](../../assets/scans/SOURCES.md) with color, normals and surface maps. Special sculptures have fixed materials.
4. Ctrl+click pieces to select or deselect. Choose Move (J) or Copy (Shift+J). Drag or rotate about the selection centre, then press Enter. Delete removes the selection. Save group stores an assembly shared by all maps. Optionally enter its name in the Save copy field and click Save group without pressing Enter. Choose it from the dropdown and click Place saved group.
5. Draw curved path takes three ground clicks for start, bend and finish. The biome menu mixes plants from one of three palettes. Switch back to Single species to paint just the selected plant. Mist pool is an 8 m visual sheet. The climate menu previews sky, haze and rain. Climate resets when switching maps. Winter fog affects the sky and mist only.
6. Confirmed edits autosave. Use Save copy before experiments. Switch to Blank Meadow to try new designs. Nothing is submitted or merged automatically.

Developer verification uses the Workshop command below with --forge=glassmere --verify-forge added after --autotest=workshop. It writes to a fresh checks folder.

## Hawmoor Workshop

A local, offline set-dressing tool for Godot 4.8. This checkout has its own view of town. Your prop placements and ground edits are stored under the Workshop profile. They do not change a game scene, a character save, collision, or anyone else's draft.

## First five minutes

1. Double-click **Launch Hawmoor Workshop.cmd** at the top of the dedicated checkout. Keep just one window open.
2. Hold the right mouse button over the world and move the mouse to look. Fly with WASD. Use Space or E to rise and Q to descend. Shift speeds you up. Hold Alt for precise movement. Home returns to the square.
3. Search for **barrel**. Click its thumbnail, then move the mouse over open ground. A ghost follows your pointer. Left-click to place one. Click again for another, or press Esc to finish.
4. Hover a placed prop for a gold box and name. Alt + wheel cycles overlapping bounds. Click for the in-place controls, drag the XZ centre pad or an axis arrow and spin the gold ring. Enter or Apply confirms, Esc cancels. M switches to the old cursor-following move.
5. Type a short label such as **Market Row** below **Save copy**, press Enter, then **Open folder**. Keep the timestamped copy whose name appears at the top of the screen. Tell the art team its filename and where to look. A screenshot from the intended play angle helps.

![Workshop with a test barrel](start.jpg)

## Shape a landscape

1. Make a named copy first. Existing layouts still open. After the first edit the new format includes ground and props, so keep using this build to open it.
2. Click **Landscape view** on the bottom toolbar to fly to the east field. Open the **Place** dropdown. Pick **Raise** and drag over open grass. Try a radius of 4 m and strength 2. Release the mouse to save one stroke. Ctrl+Z undoes it, Ctrl+Y redoes it. Esc cancels a stroke in progress.
3. **Lower** digs, **Smooth** softens slopes, **Path** blends in dirt and **Restore** brushes back the original ground. Streets, reserved areas and the perimeter are protected. Carve before building. Permanent town scenery and buildings stay at their original elevation. Check foundations from the side. Grass and painted plants follow the ground.
4. Choose **Paint scenery** first, then select a tree, plant, stone or scanned boulder from the library. Drag to plant. Try Copper birch at strength 1 and Wild daisies at 6. The wheel changes size. The brush varies size and heading automatically. For another pass, release and drag again. Avoid drawing through buildings.
5. Esc returns to **Place**. Use **Stack** for placing pieces on draft furniture. This uses the top of its bounding box, so adjust irregular shapes by hand. For a precise edit choose **Move XYZ**, click a draft piece and drag a coloured arrow. G switches the current grid snap off or on. Rotate with X, Y or Z buttons, holding Shift for 1° increments. Click **Apply** to keep the change or Esc to cancel.
6. Press **L** and choose **After rain**. Ground wetness changes the material on the ground and cobbles. Screen reflections adjust the ray step budget. A reflected object can disappear when it leaves the camera view. B compares the original lighting. Save lighting separately from layout copies.

## Find a piece

Choose a category under Hawmoor, then narrow it with search. Clear search to see the whole category. All scenery restores every category. Scans contains the original collection. Buildings includes complete houses, towers, tents and fence sections. Trees and Plants include seasonal variants. Try Copper birch, Heather, a Brazier from Light & fire and a few Fireflies from Effects. Effects use symbols in the picker and animate in the world.

For small objects, slow down with Alt and toggle G for finer positioning. Try a single piece before scattering trees. Large structures can overlap existing scenery, so check from eye level and above. The fences test the assembly bounds or the effect emitter area. Light and drifting mist may extend past an emitter. All pieces are visual only.

## Controls

| Action | Input |
| --- | --- |
| Fly, look, speed up | WASD, hold right mouse, Shift |
| Fly vertically | Space or E up, Q down |
| Return to square or view the gates | Home / T |
| Leave the search box | Enter or Esc |
| Select or place | Left-click |
| Confirm handles or switch to cursor placement | Enter or Apply, M to switch |
| Nudge or hold along world X and Z | Left/right and up/down arrows while selected |
| Cancel a held piece or leave preview | Esc |
| Turn around X, Y or Z | Hold X, Y or Z. R also turns Y. Shift reverses. Alt gives fine control |
| Scale a held piece | Mouse wheel over the world |
| Raise or lower | F / V. Tap for 10 cm, hold to accelerate, Alt for 1 cm taps |
| Toggle current horizontal grid snap | G |
| Copy an existing piece | Pick it up, press C, click to place |
| Remove your own piece | Pick it up, press Delete |
| Undo or redo | Ctrl+Z / Ctrl+Y, or the buttons |
| Keep a timestamped copy of confirmed placements | Ctrl+S or Save copy |
| Hide or show the interface and fences | H |

Save copy cancels unconfirmed moves. Preview disables editing. You can fly while previewing. Picking uses bounding boxes, so approach from another angle if two objects overlap.

## Design tools

Press **P** to open Design Tools, **L** for Light & Air. Hover over a slider for a tip. All changes here stay local. Camera settings are independent of lighting and layout snapshots.

![Camera, scale ruler and fern scatter in a test draft](design.jpg)

- **Frame a shot.** Try 70° at eye level, 45° for a landmark, or 30° to isolate a detail. Eye level puts you 1.7 m above the flat reference plane. It does not walk or follow terrain. Reset view restores the opening camera, flight speed and lens.
- **Save a camera angle.** Use Save A or Save B (Ctrl+1 or Ctrl+2). Return with View A or View B (Alt+1 or Alt+2). Saving again replaces that camera slot. To compare two lighting setups from the same angle, recall A and toggle the original lighting with B on the keyboard.
- **Check proportions.** Thirds draws a framing grid. The 1.8 m reference has six 30 cm sections. While holding a piece, the guide stands beside it and the readout shows its axis-aligned width, height and depth in metres. Without a piece the guide stands five metres ahead.
- **Plant a patch.** Select Fern, turn on Scatter and try 5 pieces, 2 m radius and 20% variation. Point at the ground. Press N to shuffle the preview. Click once to commit. Ctrl+Z removes the patch in one step. Afterwards each prop is individually editable. Disable Scatter before placing a single prop again.
- **Check spacing.** A radius controls how far the outer pieces spread from the centre. They can overlap each other or ordinary scenery. If any footprint touches a protected area the whole patch is refused.
- **Take a photo.** Shift+F8 saves confirmed scenery as a PNG at the current viewport resolution. The UI, fences, guide and unplaced pieces are omitted. Click Open folder to find the file. No photo changes a draft.

## Light and air

Press **L** or click **Light & Air** at the upper right. Choose Amber hour, Marsh fog or Clear dusk. Drag a slider to change the scene immediately. **B** toggles between your edit and Hawmoor's original lighting, while editing. Press H to hide the UI and H again to return to editing. Reset restores the original values without deleting a slot.

- Try sun strength, sky fill and exposure first. Warmth mixes cooler or warmer light into the sun. Shadow softness changes the sun's angular size.
- Contact shade darkens nearby corners. Distance mist affects far scenery. Light shafts use volumetric fog and depend on the viewing angle and sunlight. Those effects can cost GPU time.
- Contrast, saturation and glow affect the finished picture. Values are relative to the original look. Warmth is neutral at zero.
- Choose one of three slots and click **Save**. This replaces that slot, separate from your prop snapshots. Choose a slot and **Load** it after reopening. The workshop starts with Original. While comparing, Save stores your edited settings.
- These preview changes stay on this PC. They do not change the game's lighting. For a handoff use **Open folder** and provide the corresponding light_1.cfg, light_2.cfg or light_3.cfg with your layout copy. Keep an extra copy before replacing a favorite.
- All adjustments run inside Godot, without an AI request.

![Amber hour](amber.jpg)
![Marsh fog with exposure adjusted to 108 percent](mist.jpg)

## Sharing the work

![Reserved areas](zones.jpg)

- Amber marks the three current crossings. Blue marks the arrival area. The camera can cross. A prop's transformed bounding box cannot touch a reservation, even if its centre is outside. The zones extend vertically. Press T to see the gates.
- These are fixed reservations recorded in **layout.gd**. Coral fences labeled **ACTIVE** are extra work areas. The workshop reads updates every second and before confirming a placement. They indicate a reserved task, not whether another person is online. Existing objects stay in your draft if the area changes. The art team updates them when a work area moves. Only geometry already in this checkout appears. Unmerged work from another branch will not show up automatically.
- Start small, for example a basket and barrel beside a stall. Leave streets, house doors, NPCs and sightlines clear. Placement follows the ground at the centre of the object. Check from the side for floating, buried or intersecting pieces. F and V adjust the height. Collision, gameplay triggers and the live map are unchanged.
- All confirmed changes autosave to **%APPDATA%/WyrdmarkWorkshop/creative/current.cfg**. The last good copy uses the .bak suffix. The most recent 100 changes can be undone during the session. A fresh version of the app reloads the last draft, not the undo history.
- The **Saved copies** menu lists timestamped snapshots. Select one and press **Restore** to replace the current draft. Undo can reverse a restore. Keep a separate copy before major edits. For an off-PC backup, copy the snapshot outside this folder.
- If the current file changes in another window before you save, this window saves separately to **copy_conflict_...cfg**. Take a snapshot and compare both before restoring. This is a file-change check, not a network lock. Avoid simultaneous windows. Never edit a draft text file while it is open.
- To hand off a design, send the exact snapshot name, area and reference screenshot. Keep working on your own draft. The art team reviews the snapshot and integrates approved placements on a separate branch. The game does not load your drafts. Do not edit project files, merge branches or use the Godot scene editor to save over shared scenes.

![Example only, the north lane is reserved temporarily for this test](active.jpg)

## Adding a temporary reservation

The art team can maintain **work-areas.json** in the directory shown by **Open folder** on the owner's PC. The file is optional. Only the reservations are shared, never the user's current.cfg. Each entry is a label and a rectangle in world metres in the order minimum X, minimum Z, width, depth. Here is an example.

```json
{"North lane":[-5,-19,10,4]}
```

Use a unique label per job, keep other entries and remove your entry when finished. An empty object clears the extra reservations. Invalid data pauses placement. Refreshing the list never moves props or updates gameplay. There is no remote sync. Drafts restored from earlier snapshots can overlap subsequently reserved space, so recheck them before handoff.

## Setup for another developer

Use a dedicated checkout, separate from the playable game. Copy **workshop-profile.example** from this folder to **override.cfg** at the project root in that checkout only. Keep that local profile out of version control. This changes the user directory of that entire checkout. Import once with Godot 4.8 using `godot --headless --path . --import`. The Windows launcher uses the owner's Godot download path. Elsewhere run the following from the checkout root.

```
godot --path . --windowed --resolution 1440x810 res://tools/creative/workshop.tscn -- --autotest=workshop
```

Append `--verify-builder` after `--autotest=workshop` for a rendered smoke test. It uses separate check files, writes review images and a test photo and prints PASS on success. The developer hook suppresses character creation and normal saves. Never put override.cfg into a game release.

The catalog reads the existing scan folders with matching scenery materials. New assets need the same structure and a Godot import. Keep mesh names and ordering stable across versions because the initial draft format uses the catalog label and part number.

## Twin Courts and combat studies

In Glassmere, save a named copy of your current design first. In Saved Copies load **Twin Courts**. The original 20 m court now has two open side galleries. Move the individual columns, floors, votives and low walls freely. Your existing draft stays active until you choose another layout. Edits stay in the workshop profile under user://creative/ (use Open folder).

Press Shift+F7 in build mode outside text fields to open the offline combat study, or open trials/index.html directly. Switch class to reset. Select A or B to change the portrait and effects. Inspect art for both outfits. Watch demo runs a scripted sequence. Reset for manual play. WASD moves, 1–6 casts, Space pauses and R resets. All attacks automatically target the warden. The companion is the keeper. This separate browser study does not load an edited room or save progression.

## Glassmere overlook • F6

In Glassmere build mode, put down any held prop, close the library and press **F6**. A camera tour starts with both rings lined up like a portal above the valley. Set the weather before entering. Amber hour and Marsh fog are the two reference looks.

| Key | Action |
|---|---|
| 0 / 1 / 2 | Gallery only / 80 m at 200 m / 160 m at 400 m |
| Left / Right | Move the ring 20 m nearer or farther, from 160 to 600 m |
| 4 | Portal view. The 130 m near ring frames the 160 m far ring on the same sightline. Press Down five times for the original 80 m near ring. |
| 3 | Side-by-side rings. The arrows adjust the near one. The 160 m ring stays fixed at 400 m. |
| Q / E | Turn the near ring in 5° steps in either two-ring view. Press 3 or 4 to reset that view. |
| Down / Up | Change its nominal diameter by 10 m, from 40 to 200 m |
| M | Toggle the low cloud around the roofs |
| WASD / left drag | Pause and move on the gallery / look around |
| Space / R | Pause or resume / replay from the arch |
| H | Toggle hints |
| F6 / Esc | Return to the previous editor camera |

Changes last only for this visit. The gallery is a camera study, with no gameplay collision or editable layout pieces. The controls do not affect F5 or the separate F7 trials.

[Side-by-side film](overlook-media/comparison.mp4) · [Measurements](../../docs/handover/active/glassmere-overlook.md)

## Prop Gallery

Run **Launch Glassmere Forge.cmd**, then use the map menu at the top right to choose **Prop Gallery**. New galleries include a quay, a study, a burial niche, a locked room, two markets, a ferry, a shelter and an ossuary. Existing layouts stay as saved. Search for Seated ferryman, Kneeling mourner, Stripped ribs, Chained wrist, Ossuary box, Stag skull, Bone chimes, Iron skull cage, Crossed bones or Burial wreath to use the new pieces in any draft. Walk with F5 or middle-click a piece to sample it. Every piece can be moved separately. The gallery gets a separate draft and a Starter copy on first use. Restoring that copy replaces the current gallery layout, so save a copy first if you want to keep your changes.

On any map, choose **Ground clutter** or **Wall hangings** in the library. Search for barrel, skeleton, book, keys or another name. With normal placement and scatter off, point at the broad face of a Wall or Low wall. The hanging turns to face you and stays under the top cap. Use the wheel to shrink a large item to fit. Click to hang. For other surfaces use the ordinary placement and adjustment tools. Move the wall and hanging together with group selection if you want both to travel. Decorations are passable. The candles do not add lights.

Use this branch or a newer compatible editor for drafts containing these new keys. Older editors do not know the keys.

## Dressed streets

On any map search **Wall hangings** for Herb balcony, Rope balcony, Fish awning, Wine awning, Drying rail, Alley clothesline and Running gutter. Aim at a wall with Stack off. The rail runs along the wall and the alley line projects out from it. The animated water falls a fixed distance inside the gutter mesh. Place the splash at ground level with F/V. A tilted gutter tilts the water too.

The four-metre fronts are Quay ashlar, Chapel gable, Tide bricks, Guild timbers and Harbour arch. The Ground clutter menu includes Offset paving, Basket paving, Runner paving, Patch paving and Diamond paving. At scale 1 space paving centres four metres apart with the same orientation for continuous curbs. All are decorative. Use a structural platform for playable collision. Existing gallery layouts keep their original pieces.
