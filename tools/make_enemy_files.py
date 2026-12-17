"""Writes the starting enemy .tres files for Saltgrave Barrow. After the first run, tune the .tres
files directly. Health and damage are for 1 player on Normal [Guess].
NOTE 2026-12-17: numbers were scaled x10 (10,000 health at BiS) in the .tres files. Do not re-run this; it would undo that."""
import os

E = [
    # id, name, family, role, hp, speed, range, dmg, interval, color, height, radius, special, special_name, s_interval, s_cast, s_dmg, s_radius, s_angle, s_int, lifetime
    ("ebbwalker_raider", "Ebbwalker Raider", "Ebbwalkers", "melee", 1200, 4.2, 2.5, 25, 2.0, (0.35, 0.5, 0.45), 2.0, 0.5, "cleave", "Boarding Axe", 9, 1.3, 140, 5.5, 100, False, 0),
    ("ebbwalker_harpooner", "Ebbwalker Harpooner", "Ebbwalkers", "ranged", 1000, 3.8, 16, 22, 2.5, (0.3, 0.45, 0.5), 1.9, 0.45, "harpoon", "Harpoon", 11, 1.3, 80, 22, 0, False, 0),
    ("ebbwalker_tidecaller", "Ebbwalker Tidecaller", "Ebbwalkers", "caster", 900, 3.5, 18, 18, 2.5, (0.25, 0.4, 0.6), 1.9, 0.45, "brine_bolt", "Brine Bolt", 7, 2.0, 110, 30, 0, True, 0),
    ("barrow_wight", "Barrow Wight", "Barrow dead", "melee", 1400, 4.5, 2.5, 28, 2.0, (0.6, 0.65, 0.7), 2.1, 0.5, "grave_chill", "Grave Chill", 99, 0, 0, 0, 0, False, 0),
    ("wight_keener", "Wight Keener", "Barrow dead", "caster", 900, 3.5, 16, 20, 2.5, (0.7, 0.7, 0.85), 1.9, 0.45, "keen", "Keen", 12, 2.5, 0, 10, 0, True, 0),
    ("runeward_sentinel", "Runeward Sentinel", "Rune constructs", "elite", 3000, 3.0, 3.0, 45, 2.5, (0.45, 0.42, 0.55), 2.8, 0.8, "ward_glyph", "Ward Glyph", 4, 0, 0, 0, 0, False, 0),
    ("skerry_crab", "Skerry Crab", "Tide beasts", "swarm", 600, 4.0, 2.0, 14, 1.5, (0.75, 0.35, 0.25), 0.9, 0.55, "shell_up", "Shell Up", 9, 0, 0, 0, 0, False, 0),
    ("kelp_strangler", "Kelp Strangler", "Tide beasts", "control", 800, 2.0, 14, 14, 2.5, (0.25, 0.5, 0.25), 2.2, 0.4, "strangle", "Strangle", 10, 1.5, 60, 16, 0, False, 0),
    ("saltwyrm_hatchling", "Saltwyrm Hatchling", "Tide beasts", "elite", 2500, 3.5, 3.0, 40, 2.0, (0.3, 0.6, 0.55), 1.6, 0.8, "spray", "Spray", 10, 1.5, 120, 10, 60, False, 0),
    ("drowned_huscarl", "Drowned Huscarl", "Barrow dead", "elite", 3500, 3.8, 2.8, 45, 2.2, (0.3, 0.4, 0.45), 2.5, 0.65, "cleave", "Huscarl Chop", 10, 1.4, 160, 5.0, 90, False, 0),
    ("barrow_skeleton", "Barrow Skeleton", "Barrow dead", "melee", 1200, 4.5, 2.5, 25, 2.0, (0.85, 0.85, 0.78), 2.0, 0.45, "none", "", 99, 0, 0, 0, 0, False, 0),
    ("hunt_ghost", "Wild Hunt Ghost", "The Wild Hunt", "melee", 150, 7.0, 2.0, 10, 2.0, (0.55, 0.9, 0.7), 1.2, 0.4, "none", "", 99, 0, 0, 0, 0, False, 10),
]

out = os.path.join(os.path.dirname(__file__), "..", "data", "enemies")
os.makedirs(out, exist_ok=True)
for e in E:
    (eid, name, fam, role, hp, spd, rng, dmg, itv, col, h, r, sp, spn, si, sc, sd, sr, sa, sint, life) = e
    lines = ['[gd_resource type="Resource" script_class="EnemyData" load_steps=2 format=3]', "",
             '[ext_resource type="Script" path="res://scripts/enemies/enemy_data.gd" id="1_enemy"]', "",
             "[resource]", 'script = ExtResource("1_enemy")',
             f'id = &"{eid}"', f'display_name = "{name}"', f'family = "{fam}"', f'role = &"{role}"',
             f"max_health = {float(hp)}", f"move_speed = {float(spd)}", f"attack_range = {float(rng)}",
             f"attack_damage = {float(dmg)}", f"attack_interval = {float(itv)}", "aggro_radius = 14.0",
             f"body_color = Color({col[0]}, {col[1]}, {col[2]}, 1)", f"body_height = {float(h)}", f"body_radius = {float(r)}",
             f'special = &"{sp}"', f'special_name = "{spn}"', f"special_interval = {float(si)}",
             f"special_cast_time = {float(sc)}", f"special_damage = {float(sd)}", f"special_radius = {float(sr)}",
             f"special_angle = {float(sa)}", f"special_interruptible = {'true' if sint else 'false'}",
             f"lifetime = {float(life)}"]
    with open(os.path.join(out, eid + ".tres"), "w") as f:
        f.write("\n".join(lines) + "\n")
print("wrote", len(E))
