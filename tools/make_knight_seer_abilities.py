"""Writes the Barrow Knight and Ogham Seer ability .tres files (first guesses, 2026-12-17, after three balance passes: in groups tank ~30%, healer ~20% of DPS damage).
Run once; after that, edit the .tres files directly (in Godot's Inspector or a text editor).
Kept so the starting values are easy to see in one place. Re-running it overwrites any tuning."""
import os

T = {"TARGETED": 0, "AIMED_CONE": 1, "SELF": 2, "SLATE_SPENDER": 3, "AIMED_LINE": 4, "GROUND": 5}

KNIGHT = [
    dict(id="barrow_cleave", display_name="Barrow Cleave", key_label="1", color=(0.45, 0.9, 0.6),
         tooltip="Builder. Swing at up to 3 enemies in front of you (5m). +10 Grit. Carves Grave. Breaks Ward Glyphs.",
         targeting="AIMED_CONE", snaps_action_camera=False, max_range=5, cone_angle_degrees=120, max_targets=3,
         school="physical", damage=520, resource_gain=10, carves_rune="grave"),
    dict(id="marrow_rend", display_name="Marrow Rend", key_label="2", color=(0.85, 0.82, 0.7),
         tooltip="Builder. Rend the target and make it bleed for 12s. While it bleeds it takes 5% more damage from everyone. Carves Bone.",
         max_range=5, cooldown=6, school="physical", damage=270, tick_damage=70, tick_seconds=1, buff_duration=12,
         carves_rune="bone"),
    dict(id="leeching_strike", display_name="Leeching Strike", key_label="3", color=(0.85, 0.2, 0.25),
         tooltip="Builder. Strike and heal yourself for 50% of the damage dealt. Carves Blood.",
         max_range=5, cooldown=8, school="shadow", damage=660, carves_rune="blood"),
    dict(id="rot_field", display_name="Rot Field", key_label="4", color=(0.4, 0.75, 0.3),
         tooltip="Curse the ground at the reticle (6m) for 10s. Enemies inside take damage each second; each enemy hit gives 2 Grit.",
         targeting="GROUND", max_range=30, radius=6, cooldown=15, school="shadow", tick_damage=150, tick_seconds=1,
         buff_duration=10),
    dict(id="barrow_verdict", display_name="Barrow Verdict", key_label="5", color=(0.6, 1.0, 0.75),
         tooltip="Spender. Reads your Rune Slate. Grave: heavy hit. Bone: shield of 5% max health. Blood: heal 6% max health. 3 Grave hits everything in front, 3 Bone adds 20% damage reduction, 3 Blood heals again over 6s, one of each refunds 20 Grit.",
         targeting="SLATE_SPENDER", max_range=6, school="shadow", damage=750, is_builder_or_filler=False),
    dict(id="deaths_toll", display_name="Death's Toll", key_label="6", color=(0.95, 0.35, 0.35),
         tooltip="Costs 40 Grit. Heal for 25% of the damage you took in the last 5s (at least 8% of max health). Use it right after a big hit.",
         targeting="SELF", resource_cost=40, is_builder_or_filler=False),
    dict(id="hollow_bash", display_name="Hollow Bash", key_label="R", color=(0.8, 0.8, 0.75),
         tooltip="Interrupt. Off the global cooldown. Bash the target (6m) and stop its cast.",
         max_range=6, cooldown=15, on_gcd=False, school="physical", damage=200, interrupts=True),
    dict(id="barrow_chains", display_name="Barrow Chains", key_label="Shift", color=(0.65, 0.65, 0.6),
         tooltip="Movement. Off the global cooldown. Chain an enemy up to 25m away and drag it to you. Bosses are too heavy: you are dragged to them instead.",
         max_range=25, cooldown=20, on_gcd=False, castable_while_moving=True, usable_while_silenced=True),
    dict(id="grave_call", display_name="Grave Call", key_label="T", color=(0.5, 0.95, 0.65),
         tooltip="Taunt. Off the global cooldown. Forces the target to attack you for 3s. In a group this keeps enemies on you; solo it pulls an enemy from range.",
         max_range=30, cooldown=8, on_gcd=False),
    dict(id="bone_wall", display_name="Bone Wall", key_label="F", color=(0.9, 0.88, 0.75),
         tooltip="Defensive. Off the global cooldown. Take 30% less damage for 8s.",
         targeting="SELF", cooldown=90, on_gcd=False, damage_reduction=0.3, buff_duration=8),
]

SEER = [
    dict(id="pebble_shot", display_name="Pebble Shot", key_label="1", color=(0.85, 0.85, 0.75),
         tooltip="Aimed. 1 Pebble. A fast sling stone straight ahead (30m). The first ally it meets is healed (carves Birch); the first enemy is hurt and you are healed a little (carves Hawthorn). Breaks Ward Glyphs.",
         targeting="AIMED_LINE", max_range=30, ammo="pebble", ammo_cost=1, school="physical", damage=480, heal=3000),
    dict(id="dust_scatter", display_name="Dust Scatter", key_label="2", color=(0.95, 0.85, 0.55),
         tooltip="Aimed cone (15m). 1 Dust. Heals every ally and hurts every enemy in front of you. Carves Rowan.",
         targeting="AIMED_CONE", max_range=15, cone_angle_degrees=90, ammo="dust", ammo_cost=1, school="nature",
         damage=330, heal=2400, carves_rune="rowan"),
    dict(id="grind", display_name="Grind", key_label="3", color=(0.7, 0.65, 0.55),
         tooltip="Off the global cooldown. Grind 2 Pebbles into 1 Dust (up to 3 Dust).",
         targeting="SELF", cooldown=1, on_gcd=False),
    dict(id="grove_circle", display_name="Grove Circle", key_label="4", color=(0.45, 1.0, 0.55),
         tooltip="Major cooldown. Raise a ring of stones around you (8m) that heals everyone inside 6% of max health each second for 8s.",
         targeting="SELF", cooldown=120, radius=8, buff_duration=8, heal_per_second_fraction=0.06, is_builder_or_filler=False),
    dict(id="raise_ogham_stone", display_name="Raise Ogham Stone", key_label="5", color=(0.65, 0.95, 0.55),
         tooltip="Spender. 20 Sap. Plant a stone at the reticle for 12s that pulses every 2s (8m). Per Birch: heals. Per Rowan: 5% less damage taken inside. Per Hawthorn: hurts enemies. 3 Birch cleanses, 3 Rowan stops knockbacks, 3 Hawthorn roots, one of each lasts 18s. Up to 2 stones.",
         targeting="GROUND", spends_slate=True, max_range=30, radius=8, resource_cost=20, buff_duration=12,
         school="nature", is_builder_or_filler=False),
    dict(id="return_from_the_mound", display_name="Return from the Mound", key_label="6", color=(0.6, 1.0, 0.7),
         tooltip="Combat resurrect, once per encounter. Bring a fallen ally within 30m back at 50% health.",
         targeting="SELF", is_builder_or_filler=False),
    dict(id="stones_silence", display_name="Stone's Silence", key_label="R", color=(0.8, 0.8, 0.85),
         tooltip="Interrupt. Off the global cooldown. Aimed: a stone that stops the cast of the first enemy it hits (30m).",
         targeting="AIMED_LINE", max_range=30, cooldown=15, on_gcd=False, school="physical", damage=130, interrupts=True),
    dict(id="willow_step", display_name="Willow Step", key_label="Shift", color=(0.55, 0.9, 0.5),
         tooltip="Off the global cooldown. A short dash the way you are moving; your next Pebble Shot costs no Pebble.",
         targeting="SELF", cooldown=15, on_gcd=False, castable_while_moving=True, usable_while_silenced=True, dash_distance=8),
    dict(id="rowan_ward", display_name="Rowan Ward", key_label="T", color=(0.95, 0.5, 0.25),
         tooltip="15 Sap. Shield the first ally straight ahead (or yourself) for 12% of their max health for 12s. Carves Rowan.",
         targeting="SELF", snaps_action_camera=False, max_range=30, resource_cost=15, cooldown=10, absorb_fraction=0.12,
         buff_duration=12, carves_rune="rowan"),
    dict(id="barkskin_ward", display_name="Barkskin Ward", key_label="F", color=(0.6, 0.45, 0.3),
         tooltip="Defensive. Off the global cooldown, usable while casting. Take 40% less damage for 8s.",
         targeting="SELF", cooldown=90, on_gcd=False, damage_reduction=0.4, buff_duration=8),
]

DEFAULTS = dict(resource_cost=0, resource_gain=0, ammo="", ammo_cost=0, cooldown=0, cast_time=0, on_gcd=True,
                castable_while_moving=False, usable_while_silenced=False, targeting="TARGETED", max_range=40,
                cone_angle_degrees=90, spends_slate=False, snaps_action_camera=True, max_targets=0, radius=0,
                school="none", damage=0, heal=0, applies_soaked=False, chain_targets=0, carves_rune="",
                interrupts=False, absorb_fraction=0, damage_reduction=0, heal_per_second_fraction=0, buff_duration=0,
                tick_damage=0, tick_seconds=1, dash_distance=0, is_builder_or_filler=True)

ORDER = ["resource_cost", "resource_gain", "ammo", "ammo_cost", "cooldown", "cast_time", "on_gcd",
         "castable_while_moving", "usable_while_silenced", "targeting", "max_range", "cone_angle_degrees",
         "spends_slate", "snaps_action_camera", "max_targets", "radius", "school", "damage", "heal", "applies_soaked",
         "chain_targets", "carves_rune", "interrupts", "absorb_fraction", "damage_reduction",
         "heal_per_second_fraction", "buff_duration", "tick_damage", "tick_seconds", "dash_distance",
         "is_builder_or_filler"]
STRING_NAMES = {"ammo", "school", "carves_rune"}
INTS = {"ammo_cost", "max_targets", "chain_targets"}


def fmt(k, v):
    if k == "targeting":
        return str(T[v])
    if k in STRING_NAMES:
        return '&"%s"' % v
    if isinstance(v, bool):
        return "true" if v else "false"
    if k in INTS:
        return str(int(v))
    if isinstance(v, (int, float)):
        return repr(float(v))
    return '"%s"' % v.replace('"', '\\"')


root = os.path.join(os.path.dirname(__file__), "..", "data", "abilities")
for folder, kit in (("barrow_knight", KNIGHT), ("ogham_seer", SEER)):
    os.makedirs(os.path.join(root, folder), exist_ok=True)
    for a in kit:
        d = dict(DEFAULTS)
        d.update(a)
        lines = ['[gd_resource type="Resource" script_class="AbilityData" load_steps=2 format=3]', "",
                 '[ext_resource type="Script" path="res://scripts/combat/ability_data.gd" id="1_ability"]', "",
                 "[resource]", 'script = ExtResource("1_ability")',
                 'id = &"%s"' % d["id"], "display_name = %s" % fmt("", d["display_name"]),
                 "tooltip = %s" % fmt("", d["tooltip"]), "key_label = %s" % fmt("", d["key_label"]),
                 "color = Color(%s, %s, %s, 1)" % d["color"]]
        for k in ORDER:
            lines.append("%s = %s" % (k, fmt(k, d[k])))
        with open(os.path.join(root, folder, d["id"] + ".tres"), "w") as f:
            f.write("\n".join(lines) + "\n")
    print("wrote", len(kit), folder)
