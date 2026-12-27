# Feature spec: online co-op (1 to 5 players)

Dec 20, 2026 · Gabriel Sigman

## Overview

Play Wyrdmark with up to 4 friends over the internet. One friend **hosts** (their game runs the world), and up to 4 friends **join** by typing the host's address. This uses Godot's built-in networking (ENet, a fast game protocol over UDP). Friends can also find each other through Steam (N31 to N36), with no address, VPN or open port. Steam only replaces the "how you find each other" part.

\[Guess\] marks a call made without Gabriel. Assumptions are logged as A100 to A109 in `docs/ASSUMPTIONS.md`.

**Goals**

- Two or three people can clear Saltgrave Barrow together, each playing their own class.
- Your own character feels exactly as responsive online as solo: no waiting on the host to move, cast or dodge.
- Every system built later (hub, open zone, group roles, new dungeons) can plug in by following a short list of conventions (see "Conventions for other features").
- Solo play is unchanged and needs no network.

**Out of scope for now:** a dedicated server, joining a dungeon already in progress, voice or text chat, anti-cheat, more than 5 players.

## Words used here

- **Host**: the player whose game runs enemies, bosses, the dungeon run, loot triggers and feats. Also the **party leader**.
- **Client**: a friend who joined. Their game draws copies of enemies and sends their own actions to the host.
- **Authority**: the one machine that decides the truth for something. The host is the authority for the world; each player is the authority for their own character.
- **Peer id**: a number the network gives each player. The host is always 1.
- **Copy** (also "puppet"): a stand-in on your screen for something another machine controls, such as a friend's character or, on a client, an enemy.

## Requirements

### Connecting

- **N1 Host.** GIVEN a player in the Training Yard (or the hub) WHEN they open the Party panel (O) and press Host THEN their game listens on port 24680 \[Guess\], shows "Hosting" and their address, and they become party leader. While in a party, Host and Join are switched off, and Space never presses a button in this panel (it jumps).
- **N2 Join.** GIVEN a host is listening WHEN a friend types the host's address in the Party panel and presses Join THEN within 5s both see each other in the party list with name and class, and the friend's game loads the scene the host is in.
- **N3 Party size.** GIVEN 1 to 5 players are connected THEN `Game.party_size` on every machine equals that number, so enemy health, damage, pack sizes and boss variants scale exactly as the dungeon spec says.
- **N4 Five max** (3 until 2026-12-25)**.** GIVEN 5 players are connected WHEN a 6th tries to join THEN they are refused with "The party is full (5 players)".
- **N5 No joining mid-dungeon.** GIVEN the host is inside a dungeon WHEN someone tries to join THEN they are refused with "Your friend is in a dungeon. Join when they are back in town." \[Guess\]
- **N6 Version check.** GIVEN a friend runs a different game version WHEN they join THEN they are refused with a message naming both versions.
- **N7 Leaving.** GIVEN a party WHEN a client leaves or drops THEN everyone else sees "<name> left the party", their character disappears and `party_size` drops (enemies already spawned keep their health) \[Guess\]. WHEN the host leaves, closes the game or drops, also in a dungeon, THEN clients see "The host closed the party" and go back to Hawmoor solo.

### Through Steam

Steam carries the messages between the players. One player still hosts, and everything after connecting works the same as with a typed address.

- **N31 Steam is optional.** GIVEN Steam isn't running, or the copy has no Steam add-on WHEN the game starts THEN everything else works, and the Party panel says why Steam can't be used. Opening the panel again tries once more.
- **N32 Host with Steam.** GIVEN a player signed in to Steam WHEN they press Host with Steam THEN a lobby (Steam's list of who is in a party) opens that only their Steam friends can see, for up to 5 players. If Steam answers after they left or chose something else, that lobby is left again.
- **N33 Friends list.** GIVEN the Party panel is open THEN it lists the Steam friends who are online, those in a Wyrdmark party first. Each of those has a Join button. While you host, the others have an Invite button, which sends a Steam chat message.
- **N34 Join from Steam.** GIVEN a friend presses Join in Steam while the game runs THEN they join at once, or as soon as they have picked a character. If the game was closed, Steam starts it and they join the same way. *(Starting it needs our own app id: with 480, Steam starts Spacewar.)*
- **N35 Same rules.** GIVEN a friend joins through Steam THEN N3 to N8 and N29 hold: party size, five max, no joining mid-dungeon, the version check and leaving.
- **N36 Test app id.** GIVEN the game has no app id of its own THEN it uses 480, Valve's sample game Spacewar, so Steam shows "Spacewar" to friends. Lobbies carry our own mark, so another developer's test is never joined. The number is in `data/net/steam.tres`.

### Moving together

- **N37 Nobody is left behind.** GIVEN the leader skips ahead or goes to a boss from the admin panel THEN the whole party stands there, also a friend who was still loading. GIVEN a boss fight starts while a friend is far away THEN that friend is brought to the room's door, inside. The Party window shows the game version, so two players can compare it.
- **N38 A dungeon started again is a new dungeon.** GIVEN the party is in a dungeon WHEN the leader loads it again or picks another start THEN every friend gets the real bosses and enemies, with their bodies, attacks and warnings. Every message about a level says which loading of the level it belongs to, and late messages about the last one are ignored. (Before this, the friend's game deleted its new enemies and stood plain capsules in for the bosses.)
- **N39 The sea comes in for everyone at once.** GIVEN a change of the whole level, such as the Salt Court's flood, WHEN it happens at the host THEN friends are told right away in a message that can't get lost, before anyone is moved. The state sent every second only repairs what is missed.

- **N8 Leader moves the party.** GIVEN the host enters a dungeon portal (or any scene change) THEN every client loads the same scene and difficulty and appears at their own spawn point. A client walking into a dungeon portal sees "Only the party leader can open the dungeon".
- **N9 See friends.** GIVEN friends in the same scene THEN each friend's character shows in their class colours with their name above, moves smoothly (about 100 ms behind, interpolated), turns, jumps, and shows when they cast and when they are dead.
- **N10 Party frames.** GIVEN a party THEN a small panel at the left of the screen lists every member with name, class and a health bar, and marks the dead.

### Fighting together

- **N11 One world.** GIVEN a fight THEN enemies and bosses move, cast, and die the same on every screen (the host decides; clients show copies updated 20 times a second).
- **N12 Your hits count.** GIVEN a client hits an enemy copy THEN they see their own damage number at once, and the host applies the hit (crit, gear and class bonuses already worked out by the client) to the real enemy.
- **N13 Your control effects count.** GIVEN a client interrupts, knocks back, pulls, Soaks, roots, taunts or debuffs an enemy copy THEN the host applies the same effect to the real enemy.
- **N14 Enemies hit everyone.** GIVEN an enemy attack or a red ground warning resolves on the host THEN every party member inside it takes the hit, on their own machine, with their own shields, defensives and cheat-death applied there.
- **N15 Enemies pick a target from the party.** GIVEN a party THEN trash, bosses and training dummies choose their target from every living member, not only the host. (Placeholder: nearest living member. The group roles spec replaces this with threat.)
- **N16 Healing friends.** GIVEN a healer heals a friend THEN the heal lands on the friend's machine and the friend sees the green number.
- **N17 See each other's spells.** GIVEN anyone casts a spell with a visual effect (lightning, bursts, cones, streaks, discs) or an enemy shows a red ground warning THEN every machine draws it. A friend's character also makes the motion of the ability (a swing, a throw, a guard). Damage numbers stay private: you only see your own.
- **N18 Boss arena locks for all.** GIVEN a boss engages THEN its arena wall rises on every screen and holds every player inside.
- **N27 Shared dungeon objects.** GIVEN the host makes or changes a dungeon object (runes on the floor, Hungry Glyphs, wreckage, graves, the runestone, Ogham stones, the water level) THEN every screen shows it within a moment, and any living member can pick it up or use it.
- **N28 Boss calls.** GIVEN a boss calls out a move, strikes a pose or changes its status line THEN every screen shows it, and "press the key" hints use each player's own key.
- **N29 Slow loading screens.** GIVEN a friend's PC takes seconds longer to load a level WHEN they arrive THEN hits, heals, effects and red warnings reach them within a second, as if they had loaded quickly. Nobody sends the 20-a-second updates to a game that hasn't said it has loaded the level.
- **N30 Nobody is dropped for loading.** GIVEN anyone's game, the host's too, is silent for up to 90 seconds because a level is loading WHEN they arrive THEN the party is still together. If a game crashes, the others see it leave after 90 to 120 seconds \[Guess\]. Closing the game normally is still noticed at once.

### Deaths and wipes

- **N19 Dead until the fight ends.** GIVEN a party member dies while others still fight THEN they stay dead and watch \[Guess: no battle res yet\]. WHEN no enemy is in combat for 3s THEN they stand up at the last checkpoint.
- **N20 Wipe.** GIVEN every party member is dead THEN after 3s the fight resets exactly as solo (bosses and engaged packs reset) and everyone stands up at the checkpoint. Solo is the same rule with a party of 1.
- **N21 Cheat death.** GIVEN a death is reversed by a life-saving proc THEN it is not a death for N19 or N20 (solo safety rule).

### Loot and progress

- **N22 Personal loot.** GIVEN a boss dies THEN every party member rolls their own personal loot on their own machine, into their own bag, using their own clears and won recipes. Drop counts use the party size (already in `loot.tres`).
- **N23 Shared run.** GIVEN a run THEN the timer, deaths, feats and checkpoint are the host's, and every client's tracker and end-of-run screen show the same values. A clear counts for everyone.
- **N24 Group recipe rolls.** GIVEN a rare best-in-slot recipe drops THEN the party rolls for it and the highest roll wins. *(Later task; until then each player rolls their own recipe chance.)*

### Testing

- **N25 Local test.** GIVEN one PC WHEN you start the game with `-- --host` in one window and `-- --join=127.0.0.1` in one or two more THEN they form a party without typing anything.
- **N26 Automated test.** `--autotest=coop` runs a host and a client on one machine with no window and checks N2, N3, N8, N11, N12, N14 and N16, then exits 0.

## Design

### Model: owner-authoritative players, host-authoritative world

Each player's own game runs their character in full: movement, abilities, cooldowns, the Rune Slate, damage maths, shields. That keeps your own character as responsive as solo. The host's game runs everything else: enemy and boss AI, packs, the dungeon run, feats, loot triggers. Clients turn their enemy AI off and draw copies of the host's enemies.

```
             host (peer 1)                               client (peer 2..3)
  Player (local, full)  ──state 20/s──►      RemotePlayer copy of host
  RemotePlayer copy  ◄──state 20/s──         Player (local, full)
  Enemies (real, AI on) ──snapshot 20/s──►   Enemies (copies, AI off)
           ▲                                          │
           └────── hits, interrupts, CC, heals ◄──────┘
  enemy hits on a RemotePlayer ──────────────►  take_damage on the real Player
```

This is the standard "client authority for your own character, server authority for the world" model many co-op games use. It trusts friends (no anti-cheat), which is fine for a game among friends; a dedicated server can take the host role later without changing the rest.

### Pieces (scripts/net/)

| Script | Job |
| --- | --- |
| `net.gd` (autoload `Net`) | Hosting and joining (ENetMultiplayerPeer), the roster, scene changes, every remote call (RPC), the enemy registry and the snapshots. |
| `net_registry.gd` (`NetRegistry`) | Pure logic: gives each enemy an id in creation order and finds it again. Unit tested. |
| `net_codec.gd` (`NetCodec`) | Pure logic: packs and unpacks player and enemy state into small arrays. Unit tested. |
| `party.gd` (`Party`) | Pure helpers over the "party" group: members, living members, nearest living member, everyone inside a Telegraph, all dead. |
| `remote_player.gd` (`RemotePlayer extends Player`) | A friend's character: same body as Player, no camera, no input, no combat node. Calls that would change it are sent to its owner. |
| `net_aura_set.gd` (`NetAuraSet extends AuraSet`) | An aura list that forwards `apply` and `remove` to the machine that owns it (used on RemotePlayer and on client enemy copies). |
| `party_panel.gd` (`PartyPanel`) | The Party panel (O): name, Host, address field, Join, Leave. The party frames (N10) are in the HUD. Lives under the Net autoload so it survives scene changes. |

### Identity of enemies

Every `EnemyBase` calls `Net.register_enemy(self)` in `_ready`. Ids are handed out in creation order. Enemies created while a level is still loading (its `_ready` has not finished) are "static": every machine builds the same level in the same order, so ids match without sending anything. Enemies created later on the host (boss adds, skeletons, event waves) are "dynamic": the host sends a spawn message with the enemy's data file, and clients create a copy with the same id. When a dynamic enemy is freed on the host, clients free their copy.

This is why levels must build the same enemies on every machine (party size is set before the level loads, so pack sizes match).

### What is sent, and how often

| Message | From → to | How |
| --- | --- | --- |
| Player state: position, facing, health, max health, dead, class, casting name and progress, carried rune, aura ids | owner → everyone | unreliable, 20/s |
| Enemy snapshot: id, position, facing, health, max health, dead, in combat, engaged, cast name/total/left/interruptible, auras | host → clients | unreliable, 20/s |
| Hit on an enemy (amount after the client's own bonuses, school, crit, aimed, small, ability) | client → host | reliable |
| Effect on an enemy (interrupt, knockback, pull, Soak, aura apply or remove) | client → host | reliable |
| Effect on a player (damage, heal, knockback, pull, stun, root, Soak, aura) | host or healer → owner | reliable |
| Fx and Telegraph shapes | anyone → everyone else | reliable |
| Roster, scene change, boss defeated, respawn | host → clients | reliable |
| Run state, Cairnmoor's events and weather | host → clients | unreliable |
| "I have loaded this level" (N29) | everyone → everyone | reliable |
| Shared dungeon objects (`NetThings`): only the ones that changed | host → clients | reliable, checked 10/s |
| Using an object with the interact key | client → host | reliable |
| Boss call-outs and poses, rune given or taken, revive in place | host → clients or owner | reliable |

"Unreliable" messages can be lost; the next one 50 ms later replaces them. "Reliable" ones always arrive, in order.

A game that is loading reads no messages. If the 20-a-second updates keep coming, the computer's small waiting room for messages overflows and some reliable ones are lost too. A lost one is only sent again after a wait based on how slowly the friend answered before, and a loading game answers very slowly. Every later message waits in line behind it, up to 20 seconds in our tests. So unreliable messages only go to friends who have said they loaded the same level (N29). A game says so two frames after the level is built, not while it is still being built, because the message leaves at once.

### Scene changes

`Game.change_level(path)` is the only way to change scene. Offline it just changes scene. On the host it also tells every client to load the same path with the same difficulty and party size. On a client it only works for reloading the scene you are already in (the class stones in Runewick do this). Each level calls `Net.setup_level(level, player, spawn_points)` after making its local player, which moves the player to their spawn point and creates a RemotePlayer for each friend.

### Deaths, wipes and loot

`DungeonRun` on the host watches every party member. Group rules N19 and N20 replace the solo-only death handler; with one player they behave exactly as before. Respawns are sent to each owner with the checkpoint. When a boss dies, the host sends "boss defeated" with the run state; each machine then rolls its own loot (N22) through the same code as solo.

### Conventions for other features

1. `Net.is_authority()` is true offline and on the host. World logic runs only there.
2. Group "player" is the local player only. Group "party" holds every member. Pick enemy targets and count participants from "party". Key per-player data by `member.peer_id`.
3. A friend's character is a `RemotePlayer`, which is a `Player`; damage, heals and control effects on it are forwarded.
4. Levels call `Net.setup_level(self, player, spawn_points)`.
5. All scene changes go through `Game.change_level(path)`.
6. Net sets `Game.party_size` while online.
7. Levels build the same enemies on every machine. Later host spawns should use `Enemy.from_data`.
8. `Fx.*` and `Telegraph.*` are mirrored; other world visuals need their own sync.
9. Interactables act for the local player by default; ones that change shared world state set `host_only = true`. The host then watches every party member and `use(player)` acts for whoever pressed the key.
10. A dungeon object the host owns calls `Net.things.register(self, kind)` in `_ready` and has `net_info()` (what to send) and `apply_net_info(info)` (show it). See `scripts/net/net_things.gd` and `grave.gd`. Copy this for every new boss.

### Known gaps (next tasks)

- Ground zones a player places (Electrified Puddle, Seer stones) are not drawn on friends' screens yet. Task N-T9.
- Group recipe rolls (N24). Task N-T10.
- Steam (N31 to N36) has unit tests with a stand-in for Steam. Two people on two PCs connected through it on 2026-12-27.
- Steam doesn't drop a silent game the way N30 describes. It keeps its own connection alive while a level loads.

## Tasks

| Task | Covers | Status |
| --- | --- | --- |
| N-T1 Net autoload: host, join, roster, version check, party size, leave and drop | N1 to N7, N25 | This PR |
| N-T2 Scene sync through `Game.change_level`, `Net.setup_level`, spawn points | N8 | This PR |
| N-T3 RemotePlayer, player state sync, party frames | N9, N10 | This PR |
| N-T4 Enemy registry and snapshots, client copies with AI off, boss walls | N11, N18 | This PR |
| N-T5 Hits, control effects and heals forwarded; enemies hit everyone in the warning | N12 to N16 | This PR |
| N-T6 Fx and Telegraph mirroring | N17 | This PR |
| N-T7 Group deaths, wipes, shared run state, personal loot per machine | N19 to N23 | This PR |
| N-T8 Boss mechanics and dungeon interactables for every party member | N14, N15 for bosses, N27, N28 | Done |
| N-T13 Hold back the frequent updates while a friend loads; `coop-duo` plays with a slow friend | N29 | Done |
| N-T9 Mirror player-made ground zones and stones | N17 | Next |
| N-T10 Group recipe rolls | N24 | Later |
| N-T11 Steam lobbies, friends list and invites | N31 to N36 | Done, connected on two real PCs 2026-12-27 |
| N-T12 `--autotest=coop` two-process test | N26 | This PR |
