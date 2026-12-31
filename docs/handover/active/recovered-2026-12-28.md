# Recovered checkpoint: 2026-12-28

**State:** AVAILABLE for recovery/read-only review; existing feature branches require coordination before edits. This is a dated, GitHub-only reconstruction of the previous published work, not a claim that all local work was recovered.

**Baseline:** `main` at `5c8e951d0c3aa268dec3b1e25f6734b70e472b2b` (PR #97, class direction and ability ideas merged). The Salt Court/sunken city is the approved baseline. The private conversations, PC worktrees, unpushed commits, in-progress renders and local Forge drafts of other helpers are **UNKNOWN** and were not accessed. Do not change or discard them.

## Published development work

These were the open PR heads and most recent GitHub Actions results when this recovery was made. A check result is for the listed head only. Refresh the [live PR list](https://github.com/GabeSiggy/Wyrdmark/pulls) before taking action.

| PR | Branch (base) | Head | Verified CI | Status / next step |
| --- | --- | --- | --- | --- |
| [#101 World trees](https://github.com/GabeSiggy/Wyrdmark/pull/101) | `chatgpt/world-trees` (main) | `f461db7e52f8a833f136449cfc25f54c962200dc` | [PASS](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52240411258) | REVIEW: shared EZ Tree mesh variants; Oathtree shrine preserved. Review visuals and integration with Hawmoor work. |
| [#100 Wispmire quay](https://github.com/GabeSiggy/Wyrdmark/pull/100) | `chatgpt/wispmire-quay` (chatgpt/ez-tree-hawmoor) | `1d0812f1afec8ff510b98ceb907649bf5171b317` | [FAIL](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52238815449) | BLOCKED: draft, relocates ferry and offshore marsh. Reduce scenery cost after resolving base dependencies. |
| [#99 Hawmoor EZ trees](https://github.com/GabeSiggy/Wyrdmark/pull/99) | `chatgpt/ez-tree-hawmoor` (chatgpt/hawmoor-entrances) | `803e4f0de10d94025fa239ba1c07f6543e8163c9` | [FAIL](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52238807934) | BLOCKED: draft, overlaps world tree work; reconcile with #101 before integrating. |
| [#98 Action combat](https://github.com/GabeSiggy/Wyrdmark/pull/98) | `chatgpt/action-combat` (main) | `2ebd3946df4a6f92e50436d6ab12390003559464` | [PASS](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52199876085) | REVIEW: aim/hold left mouse, repeating three-hit basic attack, V releases cursor. Playtest, no automatic merge. |
| [#96 Forge editor](https://github.com/GabeSiggy/Wyrdmark/pull/96) | `chatgpt/creative-workshop` (main) | `63b9dc29c702f97afc855aa212600586e1d34b46` | [PASS](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52240484129) | REVIEW: Glassmere, Hawmoor, Autumn Trail, blank map; includes #101 branch commits. Confirm editor launch; keep private drafts and overrides local. |
| [#94 Hawmoor entrances](https://github.com/GabeSiggy/Wyrdmark/pull/94) | `chatgpt/hawmoor-entrances` (main) | `41e438f571a82f0598efb8ae8d053751be816aea` | [FAIL](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52236507071) | BLOCKED: draft, Drowned Bell and Last Ferry. Optimize scenery before owner review. |

The three failed PRs report the same `scenery-runewick` E2 failure: the tested limit is 2,500,000 scenery triangles and 240 scenery meshes. #94 reported 2,796,930 triangles / 419 meshes; #99 reported 4,708,544 / 433; #100 reported 5,723,583 / 494. These are CI-reported scenery counts, not measured frame rates. Do not raise the budget merely to make CI pass. Inspect the overlapping tree implementations and preserve approved visuals, approach paths and collision. #94 → #99 → #100 is a stacked dependency chain; #101 and #96 overlap some tree work. Reconcile consciously, do not merge these blindly.

## Other pending briefs

- **Stormcaller and Ogham Seer resource redesigns:** the existing classes, not new playable classes. [PR #97](https://github.com/GabeSiggy/Wyrdmark/pull/97) is merged design work; [class mechanics spec](../../../specs/class-mechanics/spec.md) and [ability ideas](../../../specs/class-mechanics/ability-ideas.md) are the starting point. Keep the existing class implementations until a trial is approved. The separate action combat PR does not implement those new resource systems.
- **Two additional playable classes:** the owner reported that two new classes had been assigned to a previous helper. No identifiable matching published PR, class resource or spec was found in the recovered GitHub state. Main has only Barrow Knight, Ogham Seer and Stormcaller in `data/classes/`. The names, kits, art and local progress are unknown. Do not substitute the two redesigns for these new classes. Recover a published checkpoint or authorized local work, or ask the owner for the original class concepts. Follow class identity rules I1 and I13 before building.
- **World scale research:** the owner wants to investigate how distant vistas, layered sky art and monumental traversal spaces can make Wyrdmark feel much larger, taking inspiration from large-scale raid environments. This is a research/design request, not approval to change the level layout or art. Begin from [the skies art request](../../../art/requests/skies.md) and [environment-art spec](../../../specs/environment-art/spec.md).

## Recommended next technical step (not an owner-approved merge)

1. Confirm which branch/task the owner wants to resume and check for local-only work on the original PC. Take over only that topic.
2. For Hawmoor, compare #101's tested shared implementation with the #94/#99/#100 stack, then propose a non-destructive integration/optimization pass.
3. Run the focused scenery and hub checks at the updated head, followed by the full `bash tests/check.sh` suite before marking ready. Record in a per-topic checkpoint.
4. Continue to honor the [project's priorities](../README.md) and owner approvals. No code, art, existing branches or gameplay values were changed as part of this recovery.
