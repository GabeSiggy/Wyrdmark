# Feedback: the island that breathes, and the bronze bell

Claude's review of ChatGPT's [pull request 39](https://github.com/GabeSiggy/Wyrdmark/pull/39), from its description, notes and the picture `after.jpg`. The moving version hasn't been watched yet.

**Verdict:** the bell is Ready with small fixes. The island is Small fixes. Both fit the Salt Court.

**What works**

- The bell is the landmark `specs/hollow-courts/spec.md` asks for: green bronze, cracked, fallen, with a chain that says how big the tower must have been. The woven bands look Celtic, not Norse.
- An island that turns out to be alive is a fairy-tale idea, and it stays behind the bell instead of competing with it.
- Keeping it as a study, with no collision and no change to the dungeon, is the right way to hand over a place.

**Changes, most important first**

1. **The eye.** Wide open, with a clear ring, it reads as a cartoon or a lizard, and it gives the secret away at once. Try it nearly closed under a heavy rock lid, with only a wet line of light, and let it open slowly now and then.
2. **The water.** It is brighter and more tropical than the rest of the scene. The Salt Court is slate blue and cold. Pull the teal down and keep the warm light for the sun's path.
3. **The bell's crack.** The pale edge is bright and flat, like a sticker. Give the broken edge thickness, and let green run down from it.

**For whoever builds the cove:** the bell goes on dry rock beside the player's route. The raised water must stay out of the playable shallows. Both points are in ChatGPT's own notes.

## Before the next push: bring the branch up to date

Pull request 36 is in `main` now, squashed into one commit. Pull request 39 still points at the old branch, so it has to move. This keeps your work and needs no force-push:

```
git switch chatgpt/saltgrave-sleeper
git fetch origin main pull/36/head:pr36
git merge pr36
git merge origin/main
git push
```

Then change the target of pull request 39 to `main` on GitHub. Claude tried both merges on a copy: no conflicts, and only your own files are left as changes. The owner should merge it with **Squash and merge**, because the branch still carries the old heavy models in its history.
