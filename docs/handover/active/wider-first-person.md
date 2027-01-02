# First-person field of view | January 2

Review requested. Branch chatgpt/wider-first-person from chatgpt/sandbox a5171534bd86006c4f6e190599d14aa301d2386e. [Draft lookup](https://github.com/GabeSiggy/Wyrdmark/pulls?q=head%3Achatgpt%2Fwider-first-person). Fresh worktree. Tested code f1a3683b339404138184c0671006fb45e51101a3. No merge authorization.

Owner requested more peripheral vision by default. FP1.2 uses 80 degrees vertical instead of 70. Compared 70, 80 and 85 with the grey Sunshard review model from #197 in Senan's hall at 1600x900. Chose 80 to reveal more floor without shrinking Senan as much as 85. The weapon framing formula still references the original 70 degree pose. First-person overrides remain session-only. No changes to third person, saves, aim or combat.

Godot 4.8 headless Training Yard, fixed 60 FPS, --autotest=eye_view --class=barrow_knight with and without --first-person. Both returned zero failures, including actual camera default and manual override. No ultrawide or multiplayer run. Full CI on PR. No private files required. Next check comfort with the director before merge.
