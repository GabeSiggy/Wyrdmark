# Brannoc's Strand: the harbour and its warden, made new

Gabriel, 2026-12-27: "i dont like the harpoon bosses area.. we need to have some sort of an inlet to a beach, or maybe we look into a redesign on the boss as a whole. he was my 1st every boss made and could probably do with a refresh to fit the new sunken city vibes."

This does both. Everything below, names and numbers included, is **[Guess]** until Gabriel has played it. Numbers live in `data/dungeons/salt_court/bosses/brannoc.tres`. The old Brannoc stays as he is in Old Saltgrave Barrow (dungeon spec D8, D9).

## Who he is now

Brannoc was the harbour's warden. **He swore that every ship would come home.** Then the city drowned and no ship could. He still keeps the vow: he throws his harpoon into any wreck the tide brings, and drags it up the beach by hand. He doesn't look whether anyone is standing there.

He is one of the three who hold the sea wall up. The biggest ship of all is jammed in the gap behind him. It is the only thing that stops the sea there.

## The place

The old harbour was a flat disc with a square pool. Now the harbour square ends in a low quay, and a beach runs down from it to an inlet inside the city. The sea comes in through a gap in the sea wall, round the hull of the great wreck.

| Part | Size | For |
| --- | --- | --- |
| The quay | 42 m across, at street height | Where you arrive and look out over it all |
| The strand | 49 m wide, 40 m from quay to deep water, falling 2 m | The fight. A gentle, even slope, so warnings can be read |
| The weed line | 24 m below the quay | What lies below it when the tide is in goes back to the sea |
| The inlet | 49 x 16 m, too deep to walk in | The ships wait here |
| The gap in the wall | About 30 m wide | The great wreck and the sea coming in round it |
| Side quays | 12 m wide each | The way past the harbour, along the wall street |

## The fight

**The idea: his ships are your cover, and the tide wants them back.** A wreck stops where you stood when he threw. So you choose where your cover goes: high on the sand it lasts, low on the sand the tide takes it. And a new wreck smashes any old one in its way.

| ID | Ability | Timing | What it does | What you do | Warning |
| --- | --- | --- | --- | --- | --- |
| BR1 | **Haul Home** | Every 18 to 25s, 3s cast | He harpoons a ship in the inlet and hauls it up the beach to where one of you stands. It hits and throws back everyone in its way, and stays there as a wreck | Lead it high up the beach and away from your other wrecks. Then step aside | Red line from the sea to where it stops, and the tight chain |
| BR2 | **Harpoon Volley** | Every 32 to 42s, 3s cast | A harpoon at each of you. Heavy | Stand behind a wreck. It takes the volley for you, and breaks | He raises the harpoon and sights you, cast bar |
| BR3 | **Hullsmash** | Every 12 to 18s, 1.8s cast | The anchor comes down in front of him. It also breaks any wreck it touches | Step behind him. Don't let him face your wrecks | Wind-up and cast bar |
| BR4 | **Line and Catch** | Every 36 to 48s, 1.5s cast | He hooks one of you, swings you out on the chain and reels you in for up to 10s. If you reach him, it is a heavy hit and a stun | Walk against it and get a wreck between you and him: the chain catches on it and snaps | He sights you, cast bar, the chain |
| BR5 | **The Tide** | Every 40 to 52s, stays 18s | The sea comes 18 m up the beach. In it you are Soaked and dragged out. It takes every wreck below the weed line | Fight high on the sand until it goes out | A horn 4s before, and the water itself |
| BR6 | **Every Ship Home** | At 30% health | The storm tide comes in and stays. He hauls a ship every 11 to 15s | Little beach left, and each new wreck smashes the others. Finish him | A horn, the great wreck groans |

- **BR7** All first casts and all gaps are random within the times above. Cast times never change (NB2).
- **BR8** Solo safety: nothing here ends a solo fight if a life-saving proc brings you back.
- **BR9** After a wipe the tide is out and two wrecks lie high on the sand again.
- **BR10** Everything looks and works the same for friends. The host decides, and each game draws ships, chains and tide from that.

| Party | Change |
| --- | --- |
| 1 | One ship, one hook, one volley. Reeling is slower |
| 2 | One ship, one hook, one volley |
| 3 | The volley comes twice, so you need two wrecks. Friends can also break a hooked friend's chain |
| 4 and 5 | As 3, and he hauls two ships at once and hooks two of you |

- **Suits:** lightning (he wades, so he is often Soaked), and players who plan their steps. **Struggles:** fire, and builds that must stand in one place. This is on purpose (class identity I12). Every class can win alone (I3).
- **Feat, Shipshape:** beat him before the sea takes a single wreck.
- **What is new and what stays:** harpoons, cover, the anchor and the feat stay. Tossed planks, the 15 m tug of war and the pull through a puddle are gone.

## For the art (ChatGPT)

- **Him:** 6.2 m tall, hunched. Not a sea raider: no horned helm, no fur, no longship planks. A drowned harbour warden: a harbour master's long coat of sailcloth and net, a torc of ship's chain, a lantern in his ribs, bronze name plates of lost ships hanging from him, barnacles and weed. Right hand: harpoon with a chain. Left hand: anchor. Clips: `harpoon_windup`, `harpoon_throw`, `smash_windup`, `smash`, `haul_windup`, `haul`, `reel`.
- **`strand_hull`:** a round Celtic hull on its side, 7 m long, 2.6 m high, middle at the origin, bow towards -Z. A player must be hidden behind it.
- **`harbour_wreck`:** the great ship in the gap, about 40 m, bow down towards the beach (-Z).
- **The strand:** wet sand, a line of weed and shells across it, whale ribs and mooring posts only along the edges.
