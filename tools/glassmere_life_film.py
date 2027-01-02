"""Puts the short scenes of the living Glassmere together, with a line of text on each.

    pip install pillow
    python tools/glassmere_life_film.py FOLDER OUT.mp4

FOLDER holds one folder per scene, c_path, c_deer and so on, each made with
`glassmere.tscn -- --autotest=glassmere --clip=path --out=FOLDER/c_path`. Needs ffmpeg.
"""
import pathlib
import subprocess
import sys

from PIL import Image

from glassmere_film import FPS, H, W, faded, words

SCENES = [
    ("path", "Glassmere, alive", "54 enemies in 23 packs, 82 groups of animals, 211 clusters of things"),
    ("deer", "Deer", "They look up first. Then they leave"),
    ("crows", "Kite-crows", "They circle, mark a line, and dive along it"),
    ("hounds", "Briar hounds", "One attacks. The rest circle you"),
    ("fire", "Cinder folk", "Kill one, and it lights the leaves"),
    ("stilled", "The Stilled", "They only move while you look away"),
    ("stare", "Three bosses are dead", "Everything stops. She looks at you"),
    ("flip", "Trial: the Final Stand", "You fall up into the other forest"),
    ("stand", "Trial: the Final Stand", "The forest you walked through now hangs above you"),
]


def main():
    folder, target = pathlib.Path(sys.argv[1]), sys.argv[2]
    out = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
        "-i", "-", "-c:v", "libx264", "-preset", "slow", "-crf", "22", "-maxrate", "6M", "-bufsize", "12M", "-pix_fmt", "yuv420p", "-movflags", "+faststart", target], stdin=subprocess.PIPE)
    for name, title, line in SCENES:
        card = words(title, line)
        frames = sorted((folder / f"c_{name}").glob("*.jpg"))
        print(name, len(frames))
        for i, file in enumerate(frames):
            img = Image.open(file).convert("RGB")
            shown = min(1.0, i / 10, max(0.0, (84 - i) / 14))
            if shown > 0:
                text = faded(card, shown)
                img.paste(text, (0, H - 150), text)
            # A short dip to black at every cut. The flip runs straight into the stand.
            near = min(i if name != "stand" else 9, len(frames) - 1 - i if name != "flip" else 9)
            if near < 6:
                img = Image.blend(Image.new("RGB", img.size), img, near / 6)
            out.stdin.write(img.tobytes())
    out.stdin.close()
    sys.exit(out.wait())


if __name__ == "__main__":
    main()
