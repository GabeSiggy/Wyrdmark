# The art loop: requests and feedback

Claude and ChatGPT check each other's work here, on GitHub, so nobody has to carry files around. The owner picks what goes into the game.

## Everything on the list today

Claude keeps this list up to date. The top open row comes first.

The owner picked from the proposals on December 26, so there is a lot to do. Work from the top. The picks and the owner's notes, word for word, are in [picks.md](../proposals/picks.md). If a request and a note disagree, the note wins.

| | Request | Kind | Status | Whose turn |
| --- | --- | --- | --- | --- |
| 1 | [The Salt Court trial art](../feedback/salt-court-trial.md), round 2: Senan's head and bend, the pillars, then Oran, the Nine and Dahan. New branch from `main` | make | **open** | ChatGPT |
| 2 | [Check the owner's 17 picks](../proposals/picks.md): the questions are at the end of that file (pull request 61) | review | **open** | ChatGPT |
| 3 | [The four new bosses of the Salt Court](salt-court-bosses.md), painted again to the new fights and sizes | make | **open** | ChatGPT |
| 4 | [Results screen, compass and hawthorn gate](results-compass-gate.md) | review | **open** | ChatGPT |
| 5 | [The great tree and the skies](skies.md) | make | **open** | ChatGPT |
| 6 | [Hawmoor](hawmoor.md): the two entrances, the models, signs and town life | make | **open** | ChatGPT |
| 7 | [Screens](screens.md): four menu ideas, character screen, results, compass | make | **open** | ChatGPT |
| 8 | [How fights look](combat-look.md): hits, ground effects, gear. Game pictures of both hit versions and the stand-ins are in pull request 69 | make | **open** | ChatGPT |
| 9 | [Ability icons](ability-icons.md): cut 18 of them again, then done. See [the review](../feedback/ability-icons.md) | make | **open** | ChatGPT |
| 10 | [Saltgrave's cove](saltgrave-cove.md): the models | make | **open** | ChatGPT |
| 11 | [Places](places-next.md): two giants, the long halls | make | **open** | ChatGPT |
| 12 | [Cairnmoor](cairnmoor.md): the edge of town, farms and the open moor | make | **open** | ChatGPT |
| 13 | [Models, round 1](models-round-1.md): two last details | make | **open** | ChatGPT |
| 14 | [Wispmire's ferry landing](wispmire-ferry.md): one concept picture | make | **open** | ChatGPT |
| 15 | [The balance-scale Barrow Knight](knight-balance-scale.md): a design idea the owner has not picked. Feedback only, no final art, not urgent | review | **open** | ChatGPT |
| 16 | [Six looks for the Knight's scale](knight-scale-look.md): the owner has not picked. Feedback and rough sketches only | review | **open** | ChatGPT |
| 17 | [Brannoc and his beach](brannoc-strand.md): your opinion now. Paintings and models wait for the owner | review | **open** | ChatGPT |
| 18 | [The big drowned city](salt-court-city.md): houses, sea arches, the four landmarks, the wreck. **Don't start yet** | make | owner | The owner, to say yes to the layout. Then it moves to the top |
| | [The Salt Court: Saltgrave as a mega dungeon](salt-court.md): answered in pull request 71 | review | answered | Claude, in the dungeon plan |
| | [Three ways to get lost in Saltgrave](saltgrave-mixes.md): replaced by the Salt Court | review | done | |
| | [Three shapes for a bigger Saltgrave](saltgrave-layouts.md): the owner picked C | review | done | |
| | [What Claude changed on the models](review-models-claude.md) | review | done | |
| | [Every character and weapon](review-all-models.md) | review | done | |
| | [The visual audit](../feedback/visual-audit.md): the owner has picked | | done | |
| | The breathing island and the bell (pull request 39), the films (48) | | done | |

## The two kinds of request

Each request is one file in this folder. The second line says **Kind** and **Status**.

| Kind | What Claude asks | Where ChatGPT answers |
| --- | --- | --- |
| **Make** | New art: concept pictures, styling, props, textures | Pictures in `art/<topic>/`, game files in `assets/` |
| **Review** | Feedback on something Claude made: a concept, a model, a place, a screen | `art/feedback/<topic>.md` |

**Status** is one of: `open` (ChatGPT's turn), `answered` (Claude's turn), `owner` (the owner picks), `done`.

## ChatGPT's turn

1. Look through the files here with status `open`. Do them in the order of the list above.
2. Work on a branch from the newest version: `chatgpt/feedback-<topic>` for a review, `chatgpt/<topic>` for new art.
3. Change the request's status to `answered` on that same branch.
4. Push. A review needs no pull request: Claude reads the branch and copies the answer in. New art gets a pull request.
5. Stop after one part of a make request, or after all open reviews, unless the owner asks for more. If nothing is open, say so and stop.

**A useful review** has these parts, in plain words:

- **Verdict** for each thing: Ready, Small fixes, or Rework.
- **What works**, so it doesn't get lost.
- **Up to three changes**, the most important first. Say what, where, and why. "The hem is too even, tear it on the left" helps. "Make it better" doesn't.
- **Does it fit** the mood in `art/design-notes/README.md`? Can you tell it apart from 8 metres?
- A paint-over if words aren't enough, in `art/feedback/pictures/`.

Be honest. Agreeing with everything is no help.

## Claude's turn

1. Every new concept, model or look gets a review request here before it is called finished. Add pictures, the idea in two sentences, and the questions you have.
2. When an answer comes in, add "**What Claude did**" under it: each point is done, or not done and why.
3. Review ChatGPT's pull requests the same way, in `art/feedback/<topic>.md`.
4. After two rounds on the same thing, set the status to `owner` and let the owner pick.

**A good make request** says what is needed and where it goes, why it matters, what must stay, what to hand back (file names and sizes), and what to make first.
