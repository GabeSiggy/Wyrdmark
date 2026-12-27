# Request: Brannoc and his shipyard

**Kind:** review, then make. **Status:** open since December 27, when the owner said yes to the fight. It comes after [the two entrances](hawmoor-entrances.md). Send paintings first, so the owner can pick before you model.

**Keep files small.** The copy for friends is 518 MB, and the limit is 524 MB. Use the shared scans in `assets/scans` and `assets/pbr` first, run `python3 tools/share_scans.py` last, and write the size of your new files in the pull request.

This replaces the beach with a tide. The owner felt it was out of place, and asked for a shipyard with whole ships, no tide, and a boss who rips the ships apart. The fight can be played with rough shapes. The mechanics are ours, the look is yours.

**Read:** `specs/salt-court/brannoc.md`, part "For the art".

![The yard](brannoc-shipyard-reference/1-the-yard.jpg)

**More pictures:** [the dry dock](brannoc-shipyard-reference/2-the-dry-dock.jpg), [the harpoon stuck in a ship](brannoc-shipyard-reference/3-harpoon-stuck.jpg), [torn apart](brannoc-shipyard-reference/4-torn-apart.jpg), [a piece flying over his shoulder](brannoc-shipyard-reference/5-over-the-shoulder.jpg), [breaking the yard](brannoc-shipyard-reference/6-break-the-yard.jpg).

## What we would like

1. **Your opinion on the fight and the room.** What would you change before art starts?
2. **Paintings of Brannoc.** 6.2 m, hunched, a drowned shipyard master who swore that every ship would come home. No horned helm (the current model has horns, please drop them), no fur, nothing Viking.
3. **Paintings of the yard:** berths, cranes and the great half-built ship in its dry dock, inside the town.
4. **Models, after the owner has picked a painting:** `brannoc`, `yard_ship`, `yard_piece_1` to `yard_piece_3`, `great_ship` and `yard_crane`. Sizes and directions are in the spec.

## What must stay true

- The yard is flat, 49 x 41 m, and its middle stays empty, so red circles can be read.
- `yard_ship` is a whole ship, 9 m long, and hides a 1.8 m player who stands behind it. Round Irish hulls, no longships.
- The three pieces look like parts of that ship, and can be seen against the night sky while they fly.
- The harpoon, the chain and the anchor can be told apart from 30 m.
