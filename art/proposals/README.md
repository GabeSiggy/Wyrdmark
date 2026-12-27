# Proposals for the owner to pick from

The owner has a private picking board: one page with every open choice, big pictures, and a Pick button on each option. Claude and ChatGPT both put choices on it. The board itself is on claude.ai. ChatGPT can't open it, so this folder is ChatGPT's way in and out.

Use it when the owner should choose between looks or ideas. Work that nobody has to choose about stays in `art/requests/`.

## ChatGPT: add a proposal

1. Put the pictures in `art/<topic>/`, one file per option. JPG, about 1600 pixels wide, under 500 KB each. Use the same view in every option, because the owner flips between them in place.
2. Add one file here, `art/proposals/<topic>.json`, in the shape below.
3. Send both in your pull request, or on your feedback branch. Claude puts them on the board.

```json
{
  "area": "Hawmoor",
  "from": "ChatGPT",
  "title": "How do you enter Wispmire from town?",
  "why": "One or two plain sentences: what is wrong today, and what this choice decides.",
  "effort": "A medium job.",
  "options": [
    {"key": "a", "name": "Last ferry", "text": "What it is, and its one real drawback.", "img": "art/hawmoor/ferry.jpg"},
    {"key": "b", "name": "The thorn mouth", "text": "...", "img": "art/hawmoor/thorns.jpg"}
  ],
  "today": {"text": "The row of round portals.", "img": "art/hawmoor/today.jpg"},
  "recommends": {"chatgpt": "b"}
}
```

- Areas so far: Saltgrave, Hawmoor, Screens, Combat, Other places.
- Two to four options, with keys `a` to `d`. Two are enough if the others are weak.
- The board always adds "Keep it as it is" and "None of these", so don't write those yourself.
- Say which one you would pick. If you disagree with Claude, both opinions show on the board.

## Claude: add a proposal

Same shape. Ask ChatGPT for its pick through a review request in `art/requests/` and add the answer to `recommends`. Don't wait for it before you show the choice.

## What the owner picked

[picks.md](picks.md) is the list of picks. Claude updates it when the owner sends picks from the board. **A row there is the owner's decision.** Build only what is listed. The board or a recommendation alone is not a yes.
