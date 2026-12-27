# Wyrdmark • 95 abilities, 285 original painting options

[Printable radio-button selection book](Wyrdmark-285.pdf) • Open index.html in a local checkout for the gallery. The gallery exports per-ability choices in JSON. The A/B/C buttons at the top show whole-column captures. Individual picks are saved separately.

All subjects were developed from the ability names and painted with OpenAI image generation. No previous icon artwork was used as image input. The 19 numbered plates follow names.txt, five rows of three per plate. These are review paintings, about 320 px each, for approval before individual 512 px game exports. The source sheet for Grove Circle is [14](plates/14.jpg), printed page 15.

## Actual Godot 4.8 captures

Training yard, main 35dc23a. The temporary preview script loaded each column into the AbilityArt texture cache with mipmaps. The game drew its regular frames and selection screens. No runtime or player files changed. For reproduction, copy capture.gd.txt to tests/autotest_ability_gallery.gd in a disposable checkout and run Godot with `--resolution 1920x1080 res://scenes/training_yard.tscn -- --autotest=ability_gallery --class=stormcaller`. Substitute the other class IDs for their views.

| Class | Hotbar | Abilities |
| --- | --- | --- |
| stormcaller | [A](ingame/stormcaller-bar-A.jpg) · [B](ingame/stormcaller-bar-B.jpg) · [C](ingame/stormcaller-bar-C.jpg) | [A](ingame/stormcaller-abilities-A.jpg) · [B](ingame/stormcaller-abilities-B.jpg) · [C](ingame/stormcaller-abilities-C.jpg) |
| barrow_knight | [A](ingame/barrow_knight-bar-A.jpg) · [B](ingame/barrow_knight-bar-B.jpg) · [C](ingame/barrow_knight-bar-C.jpg) | [A](ingame/barrow_knight-abilities-A.jpg) · [B](ingame/barrow_knight-abilities-B.jpg) · [C](ingame/barrow_knight-abilities-C.jpg) |
| ogham_seer | [A](ingame/ogham_seer-bar-A.jpg) · [B](ingame/ogham_seer-bar-B.jpg) · [C](ingame/ogham_seer-bar-C.jpg) | [A](ingame/ogham_seer-abilities-A.jpg) · [B](ingame/ogham_seer-abilities-B.jpg) · [C](ingame/ogham_seer-abilities-C.jpg) |
