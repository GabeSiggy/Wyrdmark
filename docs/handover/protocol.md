# Shared development handoff protocol

This is for everyone working on Wyrdmark, on any account or computer. The owner approved shared GitHub checkpoints on 2026-12-28. The goal is to be able to resume a task even if its previous helper stops unexpectedly. It applies to art, code, research, specs, tests, and tooling.

**GitHub is our shared memory.** It does not sync private chats, account data, local files, unpushed commits, or live processes. The latest published checkpoint is the recovery point, not a promise that nothing newer exists locally. This protocol is not a background automation, approval to merge, or a substitute for the existing spec-driven workflow.

## 1. Start or resume (before changing files)

1. Read the latest remote `main` versions of [AGENTS.md](../../AGENTS.md), [CLAUDE.md](../../CLAUDE.md), [README.md](README.md), and [decisions.md](../decisions.md). Check the relevant spec and design notes.
2. Open the [live pull requests](https://github.com/GabeSiggy/Wyrdmark/pulls) and recently closed PRs. Look for the requested topic, including draft PRs and branches that have not yet opened a PR. Read the current PR base and head, recent commits, comments, linked checkpoint, and CI for the exact head. Do not rely on titles alone. The recovery snapshot is a dated fallback, not a live queue.
3. If using a local checkout, inspect state before switching or synchronizing:

   ```sh
   git status --short
   git branch --show-current
   git worktree list
   git fetch origin --prune
   git log -1 --oneline
   ```

   Review any tracked, staged, untracked and unpushed work for the relevant topic. Do not print secrets. If this is a GitHub-only session, explicitly record that local state is not accessible.
4. Resume the existing branch for that topic, after the owner confirms the previous worker is paused or the checkpoint is marked available and no newer writer/conflict is evident. Check whether the head moved since the checkpoint. If it did, inspect the newer commits and checkpoint. For a genuinely new topic, use the newest remote `main` and a new `chatgpt/<topic>` branch.
5. Keep separate tasks in separate branches and, when local, separate worktrees/checkouts. A topic has one writer at a time. If a live PR/checkpoint says another worker is active or state is unclear, ask the owner before taking over that branch. The owner can still request an independent read-only review. An old timestamp alone is not proof that work stopped.
6. Report the recovered task, branch, last published commit, tests and blockers. If a requested design or task is not published, ask the owner for the missing details or inspect authorized local work. Never reconstruct an absent brief from guesswork.

## 2. Keep a discoverable checkpoint

Copy [the template](active/TEMPLATE.md) into `docs/handover/active/<topic>.md` on the **feature branch**. A topic slug can be the branch suffix; keep the filename stable. Do not put all active work in one often-edited file. This limits merge conflicts between parallel workers.

- Record the owner request and verified decisions in plain project language, the spec and requirement IDs, the base/branch, PR (if any), work state, exact completed steps, files/commands relevant to resuming, results at a known commit, blockers, local dependencies and next concrete action.
- At the first meaningful published checkpoint, open a draft PR (if there is not one) and link its branch-specific checkpoint in the PR description. For a review that does not need a PR under AGENTS.md, publish the checkpoint on the review branch, and give the owner its link. For stacked PRs state the actual base and dependency/merge order; do not silently retarget them.
- Put the topic and status at the top of the checkpoint. Use **ACTIVE**, **AVAILABLE**, **BLOCKED**, **REVIEW**, or **DONE**. ACTIVE means a worker is editing. AVAILABLE means the branch can be picked up. BLOCKED means a named prerequisite is missing. REVIEW means code/art is ready for owner review or playtest. DONE means the owner-approved work is merged/closed; check GitHub rather than assuming.
- Keep the PR description or a clearly labeled latest checkpoint comment updated with the path, status and next step, so a fresh agent discovers it without a private chat. The branch file is the detailed record; a PR pointer is the index. Do not erase review comments. Use generic workstation labels, never account names/emails or private paths.
- A checkpoint's "last verified code commit" names the commit whose work/tests it describes (or records that it is unverified). Its own containing commit is discoverable from Git history; do not try to embed a commit's own SHA inside itself. Include the exact tested SHA when available; after any newer change, mark older results as not yet verified for the current head.

## 3. Publish incrementally, even if nobody asks for a handoff

Do this at the first meaningful milestone, at completion of each spec task or material decision, before starting a long render/import/test, and before pausing, ending a session or changing accounts. In long work, checkpoint at least every 30 minutes where practicable; never wait for a usage warning. For a test in progress, record the command, tested commit, environment and run/log link if durable, and mark it RUNNING. Update after completion.

1. Inspect the diff and changed file list. Stage only intended project files (including the checkpoint). Review new assets for license, file-size and rebuild rules. Do not commit throwaway iterations of big models, generated caches or local-only saves.
2. Publish a normal incremental commit and push the named feature branch. An unfinished checkpoint may be committed on a draft branch with its incomplete state clearly marked; it is not merge-ready. Keep specs, code and their tests aligned as the existing project rules require.
3. Re-read the remote head and checkpoint after push. Link the checkpoint from the PR. If push is rejected or the remote head changed, stop and inspect both sets of work; do not force-push, reset, or overwrite the other worker.
4. For each meaningful decision, update the relevant spec and `docs/decisions.md` on the topic branch. Mark assumptions as [Guess] per existing rules. If evidence is unavailable, say so.
5. Do not claim a test passed unless observed at the documented revision. Running a check after synchronizing is not the same as reproducing an old local test. Follow the existing Godot verification rules and report when the current environment cannot run them. Full tests must pass before merge.

A quick handoff is allowed to end with a failing build or a partially implemented feature, provided the draft PR/checkpoint makes that unmistakable. Do not publish unreviewed private material merely to save progress.

## 4. If a helper stops without a handoff

- Recover the last pushed branch and PR from GitHub. Read its commit history, code diff, comments, checkpoints and CI. Record what is verified, what is incomplete and what is unknown.
- If the same PC is accessible, inspect the repository's worktrees and status and local-only commits/diffs, without changing their state first. Confirm which work belongs to the topic before staging/committing it. Keep the old worktree untouched until its changes are accounted for. A stash is local, not a cross-account backup.
- If the prior machine is not accessible, tag local state **UNKNOWN**. The owner may approve continuing from a published checkpoint; coordinate any later recovery rather than overwriting it. Never silently assume that the latest GitHub commit contains all prior work.
- For required ignored/local files, list their project-relative location or kind, how to regenerate or securely transfer them, and whether they block progress. Do not force-add ignored files. Do not preserve passwords, tokens, API keys, private chats, real saves, personal info, licensed binaries or private Forge drafts in the public repository.
- If a task was only discussed in a private conversation and is not represented remotely, record it as a missing brief, ask for the minimum missing details, and do not treat an unrelated proposal as its implementation.

## 5. Review and closure

The owner decides what merges. The handoff does not grant permission to merge or push to `main`. When work is ready, set REVIEW, list any playtest or design choice needed, and link the PR. Once the owner merges, update the topic status/backlog during the next appropriate documentation change; keep the merged note as history. The open PR list plus current spec/decision files are authoritative for pending work.

Keep the summary to the owner short: what changed, the PR, checkpoint, tests, blockers and next decision. An agent can pick up by saying "Resume Wyrdmark from the latest published checkpoint for [topic]." A repository-aware session must discover and apply this protocol even without that exact phrase.
