# The 24 pstack principles, as they apply to Wyrdmark

Condensed from [pstack](https://github.com/cursor/plugins/tree/main/pstack) by Lauren Tan (MIT licence). The wording and examples here are ours.

## Before writing code

- **Foundational thinking.** Decide the data first: which `Resource` holds it, who owns it, what a friend's copy of the game needs.
- **Model the domain.** The same `match class_id` in two files means a missing field. Put it in `data/classes/*.tres` and read it through `ClassData`.
- **Redesign from first principles.** Fit a new need in as if it had always been there. Don't bolt on a special case.
- **Subtract before you add.** Keep a working control during comparisons. Retire superseded paths only after review and a compatibility check.
- **Laziness.** The smallest change that meets the requirement. No layers for later.
- **Experience first.** When easy to build and fun to play disagree, fun wins.
- **Exhaust the design space.** Compare alternatives when the result is uncertain. Respect a direction the owner has chosen.
- **Outcome-oriented.** In a planned rewrite, build towards the end state. Don't polish steps you will throw away.

## While writing code

- **Boundary discipline.** Check data where it enters: save files, the network, build codes. Trust it after that.
- **Type system discipline.** Typed GDScript, small enums and `StringName` ids. Make wrong states impossible to write.
- **Minimize reader load.** Fewer jumps between question and answer. Remove functions that only call one other function.
- **Migrate callers, then delete.** Change every caller and delete the old function in the same pull request. First check that open pull requests don't use it.
- **Make operations idempotent.** Doing it twice ends the same as once: saving, resetting a boss, joining a party.
- **Separate before serializing.** Two things writing the same file or value? Give each its own. Tests each get their own save folder for this reason.
- **Build the lever.** For repeated edits or checks, write a small script and keep it if it will be used again.

## Proving it

- **Prove it works.** Run the real game path, not only a unit test. See `verify-wyrdmark`.
- **Test behaviour, not implementation.** Check what a player would notice. A test that can't fail is worse than none.
- **Fix root causes.** Find the first place it went wrong. For a test that fails at random, find out why instead of running it again.
- **Attack the premise.** Two fixes failed for the same reason? Test the belief behind both.
- **Explain the number.** Before trusting a measured number, say what limits it and compare it with the actual recorded baseline SHA.
- **Sequence verifiable units.** Small commits that each pass the checks.

## Working together

- **Never block on the human.** If it can be undone, decide, mark it **[Guess]** and go on.
- **Encode lessons in structure.** A check beats a paragraph. See the rule table in `docs/engineering.md`.
- **Guard the context window.** Search first and read only the part you need. Send long test output to a file.
