# Design notes: the townsfolk of Hawmoor

Written by the Claude thread that made Muirne, Cathal and Goban.

**How to read this.** Words in quotes marked **(Gabriel)** are the owner's own. Gabriel approved how the three look ("approve them and push") before the lighter versions and the movements were made, so the movements are not reviewed yet. Everything else, including names, ages, characters and moods, is my **[Guess]**, and you may argue with it.

## What all townsfolk share

- **Idea**: ordinary working people who live beside something dangerous. The fairy courts grant power for a price, and everybody in Hawmoor has made one small bargain and lives with it. They are not heroes and not comic relief.
- **Feel**: the warm, safe place between two dungeons. Tired, capable, a little wary, glad to see you come back. The strange part stays quiet: you notice the mark on a hand only at the second look.
- **Shape**: one big simple shape per person, readable from 8 metres. Muirne is a wide bell, Cathal a tall column, Goban a barrel. A new person needs a shape that none of these has.
- **Colours**: undyed wool, moss green, madder (a dull plant red) and brown leather. Hawthorn-berry red is a small accent only. Metal is dull silver, bronze or iron. The bright colours belong to magic and to the goods on the counter, so the people stay muted.
- **Materials**: heavy wool, linen, scarred leather. Clothes hang and fold, they never hug the body. Each piece shows the person's work: soot, stains, a muddy hem.
- **The two tokens**: a hawthorn sprig with red berries (the town's token, from its great hawthorn, the Oathtree) and one small, dull vow mark that does not glow. A glowing mark would make them look like player classes.
- **Faces**: uneven left and right, with pores, wrinkles and a strong brow and jaw. Eyes sit in real shadow.
- **Movement**: slow weight shifts, a small job of their own every 9 to 18 seconds, and a head that follows a player within 6.5 metres. Feet stay put.
- **Never**: fur, paired brooches, plaited beards, round shields or Norse letters. Testers said the game "feels ALOT like Valheim" (Gabriel), and Gabriel wants to avoid that.

## Muirne, who sells metal and vow dust

![Muirne: front, back and close](pictures/muirne.jpg)

- **Idea**: a strong woman who has weighed metal all her life. She knows what a thing is worth, and probably what you are worth too.
- **Feel**: solid and direct. A player should feel they get a fair price and no nonsense.
- **Shape, colours and materials**: broad shoulders under a checked shawl, wide sleeves, a full skirt. The shawl is the light patch that finds her from 8 metres, and the red hair sits on top of it. A madder wool dress and a scarred leather apron say trade, not nobility. One open silver ring pin with thorns holds the shawl. A purse and keys hang from the belt.
- **How she moves**: one hand by the counter, the other at her hip. She weighs dust in her palm, or leans in to see who is coming. She greets you with an open hand.
- **Keep**: the checked shawl, the red braid, the apron, the strong build, and the Earth vow mark on the back of her hand. Do not make her slim or glamorous.
- **Unfinished**: her hair lies flat and smooth against the skull, and the braid is thin for a woman her size. I would give the hair more volume first, then the braid.

## Cathal, who sells recipes

![Cathal: front, back and close](pictures/cathal.jpg)

- **Idea**: a thin old scholar who has read about every bargain and made one himself. He sells recipes, but would rather keep reading.
- **Feel**: gentle, absent-minded, a little sad. A player should want to ask him a question, and suspect that he knows more than he says.
- **Shape, colours and materials**: a tall, narrow robe that falls straight to the ground, with a moss green shoulder cape on top. The bald head and white beard are the bright point, and the dark red book is the second. Worn brown wool, a rope belt and scroll cases say that he owns little except paper.
- **How he moves**: bent over his book, looking at the world over the top of it. He turns a page or strokes his beard.
- **Keep**: the open book, the bald crown with long white hair, the green cape. Gabriel asked for work on the "wireiness of the beards and hairs" (Gabriel), so a stringy beard is a step back.
- **Unfinished**: the Haste vow mark on his wrist is almost invisible under the wide sleeve. Move it to the back of a hand. The recipe sign on his counter also hides part of him from some angles.

## Goban, the smith of the workshop

![Goban: front, back and close](pictures/goban.jpg)

- **Idea**: a barrel of a man who carves vows into gear. He is named after Goibniu, the smith of Irish myth, who also appears as the Gobán Saor, the master builder.
- **Feel**: heavy, calm, trustworthy. A player hands over their best sword without worry. He is the warmth of the fire in a dark room.
- **Shape, colours and materials**: the widest and tallest of the three, planted on two feet. A pale linen tunic makes his chest readable in the dark workshop. A long burnt apron, wrist leathers and heavy boots carry the soot. Three carving tools in the belt say that he carves, not only hammers.
- **How he moves**: the hammer hangs from one hand. He checks its head, or wipes his brow with the other arm. He greets you with an open hand.
- **Keep**: the pale tunic against the dark apron, the hammer, the full black beard, and the Fire vow burnt into the leather.
- **Unfinished**: his dark face and beard get lost in the shadow of the workshop. I would first try a soft light from the forge side, before changing the model. His tunic shows as a plain pale strip beside the apron, which could use a side seam or more folds.

## What was tried and dropped

- **Smooth, even faces.** Gabriel: "looks very fake and Doll ish", and "all 3 npcs give doll like vibes". What helped: uneven faces, carved brows and cheekbones, pores, softer hair and dirt.
- **Dark paint in the eye sockets.** It looked like eye shadow. Real shape and real shadow do the job.
- **Long, straight beard strands.** Thin ones looked like wire, wide ones like a plank. Shorter, wavy, tapered strands in many layers work. White hair needs a mid grey base.
- **A check pattern painted on the shawl's mesh.** It looked like camouflage. It is now drawn by a shader (a small program that colours the surface).
- **The first, Nordic set.** Muirne was Ragna and Goban was Brokk. Names and clothes changed with the move to the Hollow Courts.
- **Clothes shaped straight onto the body.** They hugged it. They are now sewn as wide tubes and dropped with Blender's cloth simulation.

## For whoever makes the next one

1. Start with the job, then one big shape, then one prop in the hands.
2. Add the sprig and one vow mark in a place that the clothes do not cover.
3. Give them two small jobs to do and one greeting.
4. Look at them in the town, in the town's light and from the stall, not only in Blender.
5. Stay under 300,000 triangles. Nobody has measured the frame rate on a real graphics card yet.
