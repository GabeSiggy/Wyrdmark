# Ability icons

**Kind:** make. **Status:** answered. The owner approved the mixed treatments in #75. The three class branches include 95 production PNGs and Godot captures under art/icons-<class>/. The owner decides when to merge.

**What and why:** the owner wants your pictures on the ability bar. Three are on GitHub (Lightning Bolt, Raise Ogham Stone, Tidal Surge). There are about 32 abilities per class, and the bar shows them side by side, so the set only works when it is whole. If you have more on your computer, push those first.

**Must keep**

- One picture per ability, 512 x 512, PNG, named after the ability's id, in `assets/ui/abilities/`, such as `assets/ui/abilities/lightning_bolt.png`. The ids are the file names in `data/abilities/`. The game code for this comes with pull request 59. It shows your picture as soon as the file is there.
- The subject in the middle 75%, because the game cuts the picture to the shape of the ability's job. Readable at 48 pixels.
- No rune letters and no six-pointed stars.

**Claude's review of the second pass: Ready**

- **What works:** all three have weight and real light now. The lightning lights up its own cloud, the stone stands in peat and throws a shadow, and the wave breaks with foam on the crest. This is the look for the whole set.
- **Make the subject bigger.** These three fill a bit over half of the picture, so they look small on the bar. Let the next ones fill about three quarters.
- **On the ability bar the icons sit next to bright shapes.** So keep the background dark, but not black. The stone is the darkest of the three: more light on its front face would help.
- **Keep the main shape different from its neighbours.** Many of the Stormcaller's abilities are lightning. At 48 pixels a player must tell them apart by outline: a bolt, a ring, a fork, a cloud, a hand.

**Order:** the Stormcaller's set, then the Barrow Knight's, then the Ogham Seer's. One pull request per class. Show the first eight side by side at 48 pixels before you paint the rest of a class.
