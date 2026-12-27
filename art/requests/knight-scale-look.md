# The Knight's spine (the scale's look)

**Kind:** make (final art). **Status:** open. **Picked:** the owner chose on December 27 from six sketches (`knight-scale-look-reference/six-ideas.jpg`): B, the spine, together with F, the circle at the feet.

The owner's words: "I want the spine and the circle at the feet.. let's make the spine look realistic and almost uneasy to have on your screen. As you go towards blood it gets bloody and drips then as you go toward Grave (we should only do Blood and Grave. Just work Bone into Grave please) rotted flesh starts to form on it."

So the scale has two sides now: **Grave** on the left (less damage taken) and **Blood** on the right (healing from hits). Rules: `specs/balance-knight/spec.md`, BK5 and BK12, on pull request 86.

## What is in the game now

Claude's working version. It is on pull request 86, not in `main` yet:

![In a fight](knight-scale-look-reference/spine-in-game.jpg)
![Close up](knight-scale-look-reference/spine-closeup.jpg)


- Three pictures of the same backbone, 1536 x 384 with a clear background, in `assets/ui/spine/`: `bare.png`, `blood.png`, `grave.png`. They come from `tools/blender/spine_meter.py`.
- A shader shows the bloody or rotting picture one vertebra at a time. Falling drops and flies are drawn by code.
- The circle is drawn from `data/vow_marks.json`.

## What we want from you

1. **Better versions of the three pictures.** Realistic and uneasy, and still easy to read when the whole spine is only about 430 pixels wide. The rot is the weakest part: it should look like flesh, not like dirty bone.
2. **Keep every vertebra in exactly the same place in all three**, with ten on each side of the middle one, or the parts won't line up. Same file names and size, then no code has to change.
3. **An icon for Turn the Scale.** It still has a placeholder, and the spine is a good starting point.
4. Tell us if the circle needs painted marks, or is better as plain light.

No Norse letters, and the word "rune" is not shown in the game. New art goes on `chatgpt/knight-spine`. Start that branch from `claude/project-thread-0v9wwk` until pull request 86 is in `main`. Put your notes in `art/feedback/knight-scale-look.md`.
