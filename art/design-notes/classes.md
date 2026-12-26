# Design notes: the three classes

Written by the Claude thread that made them, so that whoever finishes them knows what they were meant to be.

How to read this:

- **Owner** marks something the owner said. Words in quotation marks are the owner's own.
- Everything else is Claude's intent or guess. You may change it for a good reason.
- **Keep** is what should survive a redesign.
- The scripts are in `tools/blender/`. Change the script, not the `.glb`.

## What the classes and Saltgrave's enemies share

- **One idea.** Power was given for a vow, and the vow took something from the body. You should see what each one gave up before you read a word about them. For the classes: the Knight gave their death, the Seer their face, the Stormcaller their legs (guess).
- **Mood.** Sad and dangerous before it is gory. Pretty things have something wrong with them.
- **The player's view.** The camera is about 8 metres away. Each figure gets one big outline idea and one signature prop. Small detail is a reward for coming close.
- **Quiet bodies, few lights.** Cloth, leather and steel stay muted. A glow always means magic or an enemy: eyes, vow marks, a caster's stone. If everything glows, nothing warns you.
- **Colours that sort them.** Knight: black steel and grave green. Seer: brown fur, moss and leaf green. Stormcaller: grey cloth and electric blue. The drowned: blue-purple skin, green bronze, red coral. The Wight: black and bone, no sea colours.
- **Materials are scanned photographs**, put on by name (`WEARS` in `scripts/models/real_surfaces.gd`). Edges are worn bright, creases are dirty. This is what took them away from clay. Owner on an early version: make them "a little less 'Playdoughy'".
- **Real human bodies under the clothes** (`anatomy.py`). Owner on the earlier proportions: like something "from the classic game Toon Town".
- **Movement.** Weight rests on one leg. The hips lead, then chest, head and hands follow, never all at once. The owner asked for "more organic standing/idle animations" because the old ones "feel so rigid".
- **Hair** is flat ribbons, each showing many fine hairs, in layers. The owner disliked the "wireiness" of the first version.

**Tried and dropped**

- Low, simple shapes with flat colour. It read as a toy.
- One human body for every class. Owner: "They should look different from each other. Not the same models".
- One thin ribbon per hair (looks like wire), and one solid lump under the hair (looks like plastic).
- Clothes that hug the body. On the Stormcaller it gave him a tight chest, a pinched waist and a bell skirt. Clothes should hang.
- The first drowned: Viking helmets, round shields, axes and ship planks. Testers said the game felt a lot like Valheim, and the theme is now The Hollow Courts.
- Dark steel on dark cloth. From 8 metres it became one black shape, so steel is now brighter and the cape lighter.

**Unfinished for all**

- Frame rate was never measured on a real graphics card. Files are 33 to 45 MB for a class and 16 to 28 MB for an enemy, above the 10 MB aim. `LIGHT` and `COAT` near the top of `heroes.py` and `folk.py` set how much is thinned out.
- Faces are the weakest part up close: glowing eyes hide it, but skin and lids are simple.
- Fingers don't move one by one, and faces don't move at all.

## Barrow Knight

![Barrow Knight: front, back and close](pictures/barrow_knight.jpg)

`heroes.py barrow_knight`, `knight_body.py`

- **Idea:** a lancer who swore away their own death and climbed back out of the grave. Half death knight, half dragon rider.
- **Feel:** cold, heavy, certain. The friend you want between you and the boss, and are a little afraid of.
- **Shape:** a dragon-shaped helm with horns swept back, wing blades on the shoulders, a cape cut like folded wings, a long glaive. It is a wide V on narrow legs. No face, only cold fire in a dark helm.
- **Colours and materials:** blackened plate with bright worn edges, scale mail, old bone skulls, a dark wolf-fur mantle, a grey-green cape that parts from the steel. The glow is grave green.
- **How it moves:** stands side on with the blade low. Rolls the shoulders, turns the glaive, looks back over a shoulder. Slams start with a leap. The weight comes down with the blow.
- **Keep:** owner: "more like a death knight from WoW, mixed with a Dragoon from Final Fantasy Online". Use that as a mood and don't copy either design. Keep the winged outline and the hidden face.
- **Unfinished:** the fur mantle is older than the new theme, which rules out fur collars. A mantle of grave cloth or hawthorn could replace it. The horns must keep reading as a dragon, never as a Viking helmet.

## Ogham Seer

![Ogham Seer: front, back and close](pictures/ogham_seer.jpg)

`heroes.py ogham_seer`, `seer_body.py`

- **Idea:** a healer who gave their human face to the forest and wears a stag's instead. A druid who carries their own standing stone.
- **Feel:** calm, old, slightly unsettling. Safe to stand beside, but you would not lie to it.
- **Shape:** broad and bent forward, wide antlers, long muzzle, hooves, a living staff, and a tall leaning stone on the back with a hole through its head. The hole shows sky from the front and the side.
- **Colours and materials:** short brown fur with a rough mane, a thick mantle of small leaves, moss, bark shoulder plates with toadstools, a laced robe, bottles and herbs on a strap. Soft green light in the eyes, the staff and the Ogham cuts on the stone.
- **How it moves:** leans on the planted staff. Goes still and alert like a deer, holds out a hand as if to a bird, paws the ground. Slow until something matters.
- **Keep:** the owner asked for healers and mages that "do not have to be humans". Keep the antlers, the hooves and the stone with the hole. Keep it an animal with dignity, never cute.
- **Unfinished:** the hands are still human hands with fur. The antlers could carry more: charms, ribbons, a hawthorn sprig. The leaf mantle is dense and costs a lot of triangles.

## Stormcaller

![Stormcaller: front, back and close](pictures/stormcaller.jpg)

`heroes.py stormcaller`, `storm_body.py`, `scripts/models/overload_ball.gd`

- **Idea:** the floating spirit of an old wizard whose own lightning is eating him, from the hands and feet inward. His legs were the price.
- **Feel:** wild, brilliant, close to losing control. He enjoys it more than he should.
- **Shape:** a tall crooked hat, a long pale beard, wide torn sleeves, an open coat over a long robe, no feet on the ground. A tall, thin outline that drifts.
- **Colours and materials:** washed-out grey cloth, dark leather shoulders, silver, feathers on the hat, a horned staff that cages a storm. Hands and feet are deep blue lightning with brighter veins, and cracks of light climb his face.
- **How it moves:** hangs at ease with the staff low behind him, and his legs trail after each move. Plays with a spark, strokes his beard, looks up at the sky. At full charge his arms and legs dissolve into a ball of lightning, with the head and torso still in the middle.
- **Keep:** the ball is the owner's idea, almost word for word: "his torso and head are still in the middle controlling the ball of chaotic energy". Verdicts: "Lightning ball looks great!" and "Wizard looks so much better thank you". The owner asked for a mix of a WoW shaman and a lightning wizard, and likes the robe as it is now.
- **Dislike:** the tight, hourglass body before this robe.
- **Unfinished:** the fur collar is older than the new theme, so a storm-grey feather or wool collar may fit better. The hat's tip could sway.
