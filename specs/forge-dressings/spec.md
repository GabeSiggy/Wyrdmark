# Forge | ground clutter and wall hangings

Gabe wants props that suggest how people lived here. A builder should be able to make a deserted quay, a scribe's corner or a flooded burial niche with a few clicks. Existing map starters stay as they are.

- FD1. Given the Forge library, when a builder filters by ground or wall category and searches, then each new object is individually placeable. Include barrels, skeletal remains, stone, bags, books, hanging tools and everyday objects. [Guess] Offer groups as single pieces alongside individual items.
- FD2. Given a modular Wall or Low wall, when a builder points at either broad face with a wall item, then make its front face out and seat the back against the wall even on a rotated or scaled wall. [Guess] Do this in ordinary placement mode, leave free placement on the ground, and support manual adjustment with the existing Move tools. A placed piece remains independent of the wall.
- FD3. Given a draft, when moving, undoing or reloading, then use the same key and transform format, selection and protected areas. Keep old keys intact. No automatic decoration, collision or effects. [Guess] Reuse one mesh per recipe through the existing prototype cache. Cap each at 3,000 triangles and five surfaces. No custom shaders, new lights or third-party assets.

One task covers FD1 to FD3. Test catalog, mesh reuse, geometry limits, placement, picking, protection and draft history in a disposable Forge profile.

- FD4. [Guess] An opt-in Prop Gallery opens through the existing Forge map menu. Its independent local draft offers every new piece once, with a Starter backup for resetting the display. All pieces remain editable. Keep the original maps and indexes unchanged.
