# Forge court • REVIEW

Gabe requested snapping, joint transforms, adjustable guides, sampling, arena tests and foliage controls. Draft [#171](https://github.com/GabeSiggy/Wyrdmark/pull/171), chatgpt/forge-court, targets chatgpt/sandbox. Stacked on #169 at 46b353769b9c8f03c32248da2416adf27103ce09. Review #169 before the incremental court changes. No release changes.

First checkpoint ee02748d936ef45d44c0c8e49ab300b203977ee8. [Controls and repro](../../../tools/creative/README.md). The 65-stage [recording job](https://github.com/GabeSiggy/Wyrdmark/actions/runs/52835044094) uses an isolated profile, Godot 4.8, Forward+ software rendering and selected frames. The last shot advances wave timers. No performance claim.

[Guess] Use centred kit sockets after manual rotation. Relative plant weights apply to new strokes only. Zero excludes a species from painting and removal. No automatic reseeding or replacement of personal drafts. Arena flags are ordinary catalogue entries. Use the existing Drowned Brute and Thrall AI for local F7/F8 practice. Timing is fixed at entry, +3 and +10 seconds. Revisit spawn safety and rail visibility after owner feedback. F9 tears down temporary actors. No additional RPC or campaign boss change.

Follow-up fixes grid repeat, group shortcut validation and cancelling brush strokes. Linux Godot 4.8 passed the following on the follow-up source, including a 188-piece starter check, a disposable blank court, reload and reversal, and both practice classes.

    LOGS=/tmp/court-clean JOBS=2 bash tests/check.sh unit forge-combat forge-dressings forge-arena-edit forge-court

One earlier targeted run shared logs with a full check and lost two test profiles. Use distinct LOGS paths for parallel invocations. The full local run's failure sentinel is unreliable. Check GitHub CI separately. Windows mouse feel, Steam and personal layouts untested. Next review the supplied Reedcourt copy in Glassmere, especially joining near multiple decks and paint density. No personal draft belongs in git.
