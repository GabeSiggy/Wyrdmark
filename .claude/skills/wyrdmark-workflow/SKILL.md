---
name: wyrdmark-workflow
description: Plan, implement, review and checkpoint Wyrdmark changes across tools and accounts.
---

# Wyrdmark workflow

Use the current assignment, [project guidance](../../../AGENTS.md), [decisions](../../../docs/decisions.md) and [handoff protocol](../../../docs/handover/protocol.md). Treat earlier playtests and planning examples as historical when they conflict.

1. Check the worktree, current base and related PRs. Identify dependencies and file ownership. For vague goals identify the player, the intended outcome and a useful first test. Decide reversible details and record **[Guess]**. Ask when the choice would materially change the owner's intent.
2. Follow [the reuse process](../../../.agents/skills/wyrdmark-reuse/SKILL.md) for relevant work. Use multiple available tools when useful. pstack principles and gstack review prompts are optional aids. Discover available skills in the current session. A missing plugin need not stop work.
3. Capture the baseline. Match planning depth to risk. For new systems include data shape, compatibility, host and guest behaviour, solo and party scaling, rollback and acceptance checks. For small changes extend existing specs. Use the applicable [principles](principles.md).
4. Build, verify, inspect the actual result and iterate. Continue through related tasks. Keep one writer per topic. Use separate reviewable branches for independent work. Respect the owner's preferences and runtime permissions for delegation and installations.
5. At meaningful milestones publish the branch checkpoint and draft PR. Name the actual base, scope, unresolved failures, evidence, assumptions and follow-up. Use [verification](../verify-wyrdmark/SKILL.md). Preserve comparison builds. Require a full green candidate before merge. Never ship or merge on your own.
6. For a recurring mistake prefer a targeted check. Update the relevant spec or guidance where it caused the problem.
