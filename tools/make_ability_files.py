"""Writes the Stormcaller ability .tres files. Run once; after that, edit the .tres files directly
(in Godot's Inspector or a text editor). Kept so the starting values are easy to see in one place.
NOTE 2026-12-17: numbers were scaled x10 (10,000 health at BiS) in the .tres files. Do not re-run this; it would undo that."""
import os

T = {"TARGETED": 0, "AIMED_CONE": 1, "SELF": 2, "SLATE_SPENDER": 3}

ABILITIES = [
    dict(id="drench", display_name="Drench", key_label="1", color=(0.3, 0.65, 1.0),
         tooltip="Instant. Douse the target: water damage and Soaked for 15s. Carves Tide. Restores a little mana.",
         resource_cost=0, resource_gain=6, school="water", damage=40, applies_soaked=True, carves_rune="tide"),
    dict(id="lightning_bolt", display_name="Lightning Bolt", key_label="2", color=(1.0, 0.95, 0.5),
         tooltip="2s cast. Lightning on the target. Can arc to up to 2 Soaked enemies near the target. Carves Spark.",
         resource_cost=12, cast_time=2.0, school="lightning", damage=150, chain_targets=2, carves_rune="spark"),
    dict(id="static_arc", display_name="Static Arc", key_label="3", color=(0.95, 0.9, 0.4),
         tooltip="Instant, can be cast while moving. Quick lightning that chains once through Soaked enemies. Carves Spark.",
         resource_cost=10, cooldown=6, castable_while_moving=True, school="lightning", damage=90, chain_targets=1, carves_rune="spark"),
    dict(id="tidal_surge", display_name="Tidal Surge", key_label="4", color=(0.25, 0.55, 0.95),
         tooltip="Aimed cone in front of you (15m). Water damage and Soaked on every enemy hit. Breaks Ward Glyphs. Carves Tide.",
         resource_cost=10, cooldown=12, targeting="AIMED_CONE", max_range=15, cone_angle_degrees=90, school="water", damage=60,
         applies_soaked=True, carves_rune="tide"),
    dict(id="call_the_thunderhead", display_name="Call the Thunderhead", key_label="5", color=(0.8, 0.85, 1.0),
         tooltip="Spender. Reads your Rune Slate in order. Spark: a sky strike that chains through Soaked enemies. Tide: spreads Soaked within 8m. Triad of Spark = Thunderstorm, Triad of Tide = Whirlpool, mixed = Electrified Water.",
         resource_cost=15, targeting="SLATE_SPENDER", school="lightning", is_builder_or_filler=False),
    dict(id="maelstrom", display_name="Maelstrom", key_label="6", color=(0.6, 0.8, 1.0),
         tooltip="Major cooldown, off the global cooldown. For 12s every lightning hit chains to ALL Soaked enemies.",
         resource_cost=0, cooldown=120, on_gcd=False, targeting="SELF", buff_duration=12, is_builder_or_filler=False),
    dict(id="thunderclap", display_name="Thunderclap", key_label="R", color=(1.0, 0.8, 0.3),
         tooltip="Interrupt. Off the global cooldown. Stops the target's cast and knocks it back.",
         resource_cost=5, cooldown=15, on_gcd=False, max_range=30, school="lightning", damage=30, interrupts=True),
    dict(id="riptide", display_name="Riptide", key_label="Shift", color=(0.4, 0.8, 0.9),
         tooltip="Dash about 10m the way you are moving, leaving a water trail that Soaks enemies it touches.",
         resource_cost=5, cooldown=15, on_gcd=False, castable_while_moving=True, targeting="SELF", dash_distance=10),
    dict(id="tide_barrier", display_name="Tide Barrier", key_label="T", color=(0.4, 0.75, 1.0),
         tooltip="Water shield absorbing 15% of max health for 20s (+50% solo from Lone Path). Each Drench while it holds adds 2%.",
         resource_cost=15, cooldown=30, targeting="SELF", absorb_fraction=0.15, buff_duration=20),
    dict(id="rain_ward", display_name="Rain Ward", key_label="F", color=(0.5, 0.7, 0.95),
         tooltip="Defensive, off the global cooldown. 30% less damage taken for 8s; heals 1% max health per second while standing still.",
         resource_cost=0, cooldown=90, on_gcd=False, targeting="SELF", damage_reduction=0.3, heal_per_second_fraction=0.01, buff_duration=8),
]

DEFAULTS = dict(resource_cost=0, resource_gain=0, cooldown=0, cast_time=0, on_gcd=True, castable_while_moving=False,
                targeting="TARGETED", max_range=40, cone_angle_degrees=90, school="none", damage=0,
                applies_soaked=False, chain_targets=0, carves_rune="", interrupts=False, absorb_fraction=0,
                damage_reduction=0, heal_per_second_fraction=0, buff_duration=0, dash_distance=0,
                is_builder_or_filler=True)


def fmt(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(float(v)) if isinstance(v, float) else str(v)
    return '"%s"' % v.replace('"', '\\"')


out = os.path.join(os.path.dirname(__file__), "..", "data", "abilities", "stormcaller")
for a in ABILITIES:
    d = dict(DEFAULTS)
    d.update(a)
    lines = ['[gd_resource type="Resource" script_class="AbilityData" load_steps=2 format=3]', "",
             '[ext_resource type="Script" path="res://scripts/combat/ability_data.gd" id="1_ability"]', "",
             "[resource]", 'script = ExtResource("1_ability")',
             'id = &"%s"' % d["id"], "display_name = %s" % fmt(d["display_name"]),
             "tooltip = %s" % fmt(d["tooltip"]), "key_label = %s" % fmt(d["key_label"]),
             "color = Color(%s, %s, %s, 1)" % d["color"]]
    for k in ["resource_cost", "resource_gain", "cooldown", "cast_time"]:
        lines.append("%s = %s" % (k, float(d[k])))
    lines.append("on_gcd = %s" % fmt(d["on_gcd"]))
    lines.append("castable_while_moving = %s" % fmt(d["castable_while_moving"]))
    lines.append("targeting = %d" % T[d["targeting"]])
    lines.append("max_range = %s" % float(d["max_range"]))
    lines.append("cone_angle_degrees = %s" % float(d["cone_angle_degrees"]))
    lines.append('school = &"%s"' % d["school"])
    lines.append("damage = %s" % float(d["damage"]))
    lines.append("applies_soaked = %s" % fmt(d["applies_soaked"]))
    lines.append("chain_targets = %d" % d["chain_targets"])
    lines.append('carves_rune = &"%s"' % d["carves_rune"])
    lines.append("interrupts = %s" % fmt(d["interrupts"]))
    for k in ["absorb_fraction", "damage_reduction", "heal_per_second_fraction", "buff_duration", "dash_distance"]:
        lines.append("%s = %s" % (k, float(d[k])))
    lines.append("is_builder_or_filler = %s" % fmt(d["is_builder_or_filler"]))
    with open(os.path.join(out, d["id"] + ".tres"), "w") as f:
        f.write("\n".join(lines) + "\n")
print("wrote", len(ABILITIES))
