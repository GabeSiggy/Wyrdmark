---
name: wyrdmark-reuse
description: Evaluate existing Wyrdmark systems, built-in Godot capabilities and external tools before implementing or replacing gameplay, navigation, effects, terrain and Forge systems.
---

# Reuse an existing solution

1. From the repository root run `python3 tools/review/reuse.py --base <fetched-base-sha>` for the change or omit the base for a broad review. Include untracked work. Read [tool comparisons](../../../docs/tool-reuse.md). Check the real code behind each suggested path. A filename match is a lead.
2. Identify one player problem, its current implementation, a reproduction and a success measure. Use available review, research, art and validation capabilities where useful. Verify external claims against upstream docs for the pinned version.
3. Test the smallest existing solution first. Try a replacement in isolation when it might materially improve the result. Compare the same input and record the environment and limitations. Preserve the control and undo path.
4. Report the evidence, retain/adapt/trial/replace decision, trade-offs and next trigger in the topic checkpoint. Follow the owner’s scope and shared ownership rules. Keep useful independent work moving. Repeat on the next finding, major change or failed comparison. Stop that line when the question is answered or blocked. Never auto-install dependencies or modify live drafts as an audit side effect.
