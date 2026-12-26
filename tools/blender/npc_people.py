"""Makes the human bodies of the Runewick townsfolk with MPFB2, and saves them next to the class bodies.

    python tools/blender/npc_people.py mpfb2/src/mpfb

The add-on is a tool and not part of this repo (see anatomy.py). What it makes is CC0.
"""
import sys

import anatomy

E = "expression/units/caucasian/"


def both(name, much, other=None):
    """The same slider left and right. `other` is for a face that isn't quite even."""
    l, r = (name, name.replace("/l-", "/r-")) if "/l-" in name else (name, name.replace("left", "right"))
    return {l: much, r: much if other is None else other}


PEOPLE = {
    # Muirne, who trades in metal and rune dust: a strong, broad woman in her fifties. Weathered, amused, tired.
    "npc_muirne": ({"gender": 0, "age": .80, "muscle": .62, "weight": .70, "height": .62, "proportions": .5, "cupsize": .55, "firmness": .35},
        {"nose/nose-hump-incr": .45, "nose/nose-point-width-incr": .3, "nose/nose-scale-vert-incr": .2, "chin/chin-width-incr": .25, "head/head-age-incr": .55, "head/head-square": .25, "neck/neck-double-incr": .35,
         "mouth/mouth-laugh-lines-out": .55, "mouth/mouth-upperlip-volume-decr": .35, "mouth/mouth-scale-horiz-incr": .15, "asym/asym-nose-1-l": .5, "asym/asym-jaw-1-r": .5, "asym/asym-brown-1-l": .6, "asym/asym-eye-1-r": .35, "asym/asym-mouth-1-l": .5,
         E + "mouth-corner-puller": .34, E + "mouth-compression": .12,
         "eyebrows/eyebrows-trans-forward": .45, "eyebrows/eyebrows-trans-down": .35, "nose/nose-width1-decr": .3, "chin/chin-bones-incr": .45, "chin/chin-prominent-incr": .25}
        | both("cheek/l-cheek-volume-incr", .15, .3) | both("cheek/l-cheek-bones-incr", .8, .7) | both("cheek/l-cheek-inner-decr", .3, .45) | both("eyes/l-eye-scale-decr", .35) | both("eyes/l-eye-bag-incr", .55, .7) | both("eyes/l-eye-eyefold-down", .5, .65)
        | both(E + "eye-left-slit", .34, .42) | both(E + "eyebrows-left-up", .12, .28) | both(E + "eyebrows-left-down", .1, .25)),
    # Cathal, who sells recipes: a thin old scholar, a little amused by you.
    "npc_cathal": ({"gender": 1, "age": .95, "muscle": .38, "weight": .28, "height": .60, "proportions": .5},
        {"nose/nose-scale-vert-incr": .5, "nose/nose-hump-incr": .55, "nose/nose-volume-incr": .3, "nose/nose-point-down": .3, "head/head-age-incr": .8, "head/head-fat-decr": .3, "asym/asym-nose-2-r": .6, "asym/asym-brown-2-l": .6, "asym/asym-eye-3-l": .35, "asym/asym-jaw-2-l": .5,
         E + "mouth-corner-puller": .2,
         "eyebrows/eyebrows-trans-forward": .7, "eyebrows/eyebrows-trans-down": .3, "nose/nose-width1-decr": .4, "chin/chin-bones-incr": .4, "forehead/forehead-temple-decr": .5}
        | both("cheek/l-cheek-bones-incr", .9, .8) | both("cheek/l-cheek-inner-decr", .8, 1.0) | both("eyes/l-eye-bag-incr", .9, .75) | both("ears/l-ear-scale-vert-incr", .5, .65) | both("eyes/l-eye-scale-decr", .3) | both("eyes/l-eye-eyefold-down", .8, .6)
        | both(E + "eye-left-slit", .40, .30) | both(E + "eyebrows-left-up", .35, .1)),
    # Goban, who runs the workshop: a barrel of a man with a nose that was broken twice.
    "npc_goban": ({"gender": 1, "age": .72, "muscle": .95, "weight": .78, "height": .58, "proportions": .5},
        {"nose/nose-volume-incr": .6, "nose/nose-scale-horiz-incr": .45, "nose/nose-hump-incr": .4, "chin/chin-width-incr": .4, "neck/neck-scale-horiz-incr": .5, "head/head-fat-incr": .3, "head/head-age-incr": .5, "head/head-square": .3, "stomach/stomach-tone-decr": .3,
         "torso/torso-scale-depth-incr": .25, "forehead/forehead-trans-forward": .2, "asym/asym-nose-1-r": .9, "asym/asym-nose-3-r": .7, "asym/asym-brown-1-r": .6, "asym/asym-jaw-1-l": .5, "asym/asym-eye-2-r": .35,
         "eyebrows/eyebrows-trans-forward": .8, "eyebrows/eyebrows-trans-down": .30, "chin/chin-bones-incr": .5}
        | both("cheek/l-cheek-bones-incr", .8, .9) | both("cheek/l-cheek-inner-decr", .35, .2) | both("eyes/l-eye-scale-decr", .4) | both("eyes/l-eye-bag-incr", .6, .5) | both("eyes/l-eye-eyefold-down", .7, .8) | both(E + "eye-left-slit", .30, .38) | both(E + "eyebrows-left-down", .35, .2)),
}

if __name__ == "__main__":
    anatomy.BODIES = PEOPLE
    anatomy.make(sys.argv[1])
