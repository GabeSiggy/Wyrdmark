# A sleeping island for Saltgrave

One art task under HC-T5 and HC9–10. No class or dungeon rules change.

- SL1. Given the standalone study, when the camera looks west, then the bell, whale and rising spray are visible. A comparison mode keeps the same camera with the original cove.
- SL2. Given the landmark assets, when instantiated, then they contain visible geometry and no collision, navigation or game logic.
- SL3. Given a normal dungeon run, when entering the cove, then its routes, saves and warning colours stay unchanged.
- SL4. Given a normal dungeon run, when a player stands on the beach and looks west, then the island shows across open water. The bell lies by the east cliff and players can't walk through it.

Build the island, bronze and spray from original geometry and existing textures. Keep the sky study and camera in the preview alone. [Guess] The island sits offshore to the west. The bell is the near landmark, by the east cliff. The whale is the far one, in the west. `scripts/scenery/saltgrave_scenery.gd` places both.

Verify with the headless asset check, matched camera captures and the repository suite. Review from standing height and from above.
