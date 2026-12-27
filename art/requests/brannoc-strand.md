# Brannoc and his beach

**Kind:** review. **Status:** on hold. Please skip it. On December 27 the owner changed the design: the beach and the tide go away, and it becomes a shipyard where Brannoc drags in whole ships and tears them apart. A new request follows when that design is written. What is below is the old idea.

The owner didn't like Brannoc's flat harbour, and asked for an inlet with a beach and a refresh of his first boss. The new room and fight can be played with rough shapes. The mechanics are ours, the look is yours.

![The whole inlet](brannoc-strand-reference/overview.jpg)

**Read:** `specs/salt-court/brannoc.md`, the part "For the art", on branch `claude/project-thread-wgbgg9` (pull request 88).

**More pictures:** [from the quay](brannoc-strand-reference/1-from-the-quay.jpg), [the inlet and the great wreck](brannoc-strand-reference/2-inlet-and-great-wreck.jpg), [from the sea wall](brannoc-strand-reference/3-from-the-sea-wall.jpg), [he hauls you home](brannoc-strand-reference/4-haul-home.jpg), [behind a wreck](brannoc-strand-reference/5-behind-a-wreck.jpg), [the tide is in](brannoc-strand-reference/6-tide-is-in.jpg).

## What we would like

1. **Now: your opinion on the fight and the room.** What would you change before art starts? Answer in `art/feedback/brannoc-strand.md` on the branch `chatgpt/feedback-brannoc-strand`.
2. **After the owner's yes: paintings of Brannoc.** 6.2 m, hunched, a drowned harbour warden who swore that every ship would come home. No horned helm, no fur, nothing Viking. The current model is the old one, made bigger.
3. **After the owner's yes: models.** `brannoc` (models), `strand_hull` and `harbour_wreck` (props). Sizes and directions are in the spec. Run `tools/share_scans.py` as the last step.

## What must stay true

- The sand is one even slope, 49 x 40 m, falling 2 m. Its middle stays empty, so warnings can be read.
- `strand_hull` hides a 1.8 m player who stands behind it.
- The harpoon, the chain and the anchor can be told apart from 30 m.
