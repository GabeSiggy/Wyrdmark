"""Writes data/cosmetics/catalog.tres and creation.tres (cosmetics spec, task KT2).
After the first run you can edit the .tres files in Godot directly; re-running this overwrites them.
Run: python3 tools/make_cosmetics_files.py"""
import os

LOOK, DYE, TITLE = 0, 1, 2
STARTER, LOOT, FEAT, CLEARS, HARD_CLEARS, BOSS_KILL = range(6)
CASTERS = ["ogham_seer", "stormcaller"]
KNIGHT = ["barrow_knight"]

# id, kind, slot, classes, name, color, model_key, source, source_id, count
ITEMS = [
    # Head
    ("head_class", LOOK, "head", [], "Class helm or hood", None, "class", STARTER, "", 0),
    ("head_bare", LOOK, "head", [], "Bare head", None, "bare", STARTER, "", 0),
    ("head_circlet", LOOK, "head", [], "Rune Circlet", None, "circlet", CLEARS, "", 1),
    ("head_jarl", LOOK, "head", [], "Drowned Jarl's Helm", None, "jarl_helm", LOOT, "Drowned Jarl's Helm", 0),
    ("head_crown", LOOK, "head", [], "Crown of the Unwritten", None, "unwritten_crown", LOOT, "Crown of the Unwritten", 0),
    # Outfit
    ("outfit_class", LOOK, "outfit", [], "Class armour", None, "class", STARTER, "", 0),
    ("outfit_traveller", LOOK, "outfit", [], "Traveller's Garb", None, "traveller", STARTER, "", 0),
    ("outfit_wreckwalker", LOOK, "outfit", [], "Wreckwalker Gear", None, "wreckwalker", LOOT, "Wreckwalker Boots", 0),
    ("outfit_mantle", LOOK, "outfit", [], "Rune-Gnawed Mantle", None, "rune_mantle", LOOT, "Rune-Gnawed Mantle", 0),
    ("outfit_hauberk", LOOK, "outfit", [], "Barrow King's Hauberk", None, "king_hauberk", LOOT, "Barrow King's Hauberk", 0),
    # Weapon
    ("weapon_class", LOOK, "weapon", [], "Class weapon", None, "class", STARTER, "", 0),
    ("weapon_witchbone", LOOK, "weapon", CASTERS, "Witchbone Staff", None, "witchbone_staff", LOOT, "Witchbone Staff", 0),
    ("weapon_unwritten", LOOK, "weapon", CASTERS, "Unwritten Staff", None, "unwritten_staff", LOOT, "Unwritten Staff", 0),
    ("weapon_cleaver", LOOK, "weapon", KNIGHT, "Wreck-Warden's Cleaver", None, "wreck_cleaver", BOSS_KILL, "brannoc", 0),
    ("weapon_tideforged", LOOK, "weapon", KNIGHT, "Tide-Forged Greatsword", None, "tide_greatsword", HARD_CLEARS, "", 1),
    # Dyes: starters use world-wide names; earned Saltgrave dyes carry its theme.
    ("dye_class", DYE, "", [], "Class colours", (1, 1, 1), "", STARTER, "", 0),
    ("dye_ash", DYE, "", [], "Ash Grey", (0.42, 0.42, 0.44), "", STARTER, "", 0),
    ("dye_peat", DYE, "", [], "Peat Brown", (0.33, 0.22, 0.14), "", STARTER, "", 0),
    ("dye_woad", DYE, "", [], "Woad Blue", (0.18, 0.28, 0.62), "", STARTER, "", 0),
    ("dye_heather", DYE, "", [], "Heather Purple", (0.45, 0.3, 0.52), "", STARTER, "", 0),
    ("dye_moss", DYE, "", [], "Moss Green", (0.3, 0.42, 0.2), "", STARTER, "", 0),
    ("dye_bone", DYE, "", [], "Bone White", (0.85, 0.82, 0.72), "", STARTER, "", 0),
    ("dye_drowned_teal", DYE, "", [], "Drowned Teal", (0.12, 0.45, 0.45), "", BOSS_KILL, "brannoc", 0),
    ("dye_rune_eater", DYE, "", [], "Rune-Eater Violet", (0.38, 0.12, 0.45), "", BOSS_KILL, "morrigh", 0),
    ("dye_barrow_gold", DYE, "", [], "Barrow King Gold", (0.85, 0.66, 0.2), "", BOSS_KILL, "hrafnkel", 0),
    ("dye_brine_silver", DYE, "", [], "Brine Silver", (0.7, 0.76, 0.78), "", CLEARS, "", 5),
    ("dye_saltgrave_black", DYE, "", [], "Saltgrave Black", (0.08, 0.09, 0.1), "", HARD_CLEARS, "", 1),
    # Titles: one per Saltgrave feat, then clears.
    ("title_shipshape", TITLE, "", [], "Wreck-Breaker", None, "", FEAT, "shipshape", 0),
    ("title_seers_path", TITLE, "", [], "Stone-Reader", None, "", FEAT, "seers_path", 0),
    ("title_starved", TITLE, "", [], "Rune-Starver", None, "", FEAT, "starved", 0),
    ("title_unbroken_hunt", TITLE, "", [], "Huntmaster", None, "", FEAT, "unbroken_hunt", 0),
    ("title_restless", TITLE, "", [], "Gravekeeper", None, "", FEAT, "restless_no_more", 0),
    ("title_grounded", TITLE, "", [], "Stormproof", None, "", FEAT, "grounded", 0),
    ("title_written", TITLE, "", [], "Namewright", None, "", FEAT, "written_in_time", 0),
    ("title_low_tide", TITLE, "", [], "Tide-Racer", None, "", FEAT, "low_tide", 0),
    ("title_clear_1", TITLE, "", [], "Barrow-Breaker", None, "", CLEARS, "", 1),
    ("title_clear_10", TITLE, "", [], "Barrow-Delver", None, "", CLEARS, "", 10),
    ("title_clear_50", TITLE, "", [], "Saltworn", None, "", CLEARS, "", 50),
    ("title_clear_100", TITLE, "", [], "Tidebound", None, "", CLEARS, "", 100),
    ("title_hard_1", TITLE, "", [], "Brine-Hardened", None, "", HARD_CLEARS, "", 1),
]

root = os.path.join(os.path.dirname(__file__), "..", "data", "cosmetics")
os.makedirs(root, exist_ok=True)

out = ['[gd_resource type="Resource" script_class="CosmeticCatalog" load_steps=%d format=3]' % (len(ITEMS) + 3), "",
       '[ext_resource type="Script" path="res://scripts/cosmetics/cosmetic_item.gd" id="1_item"]',
       '[ext_resource type="Script" path="res://scripts/cosmetics/cosmetic_catalog.gd" id="2_cat"]', ""]
for (cid, kind, slot, classes, name, color, key, src, sid, count) in ITEMS:
    out += ['[sub_resource type="Resource" id="%s"]' % cid, 'script = ExtResource("1_item")',
            'id = &"%s"' % cid, "kind = %d" % kind, 'slot = &"%s"' % slot,
            "classes = Array[StringName]([%s])" % ", ".join('&"%s"' % c for c in classes),
            'display_name = "%s"' % name]
    if color:
        out.append("color = Color(%s, %s, %s, 1)" % color)
    out += ['model_key = &"%s"' % key, "source = %d" % src, 'source_id = "%s"' % sid, "source_count = %d" % count, ""]
out += ["[resource]", 'script = ExtResource("2_cat")',
        'items = Array[ExtResource("1_item")]([%s])' % ", ".join('SubResource("%s")' % i[0] for i in ITEMS), ""]
open(os.path.join(root, "catalog.tres"), "w").write("\n".join(out))


def colors(cs):
    return "PackedColorArray(%s)" % ", ".join("%s, %s, %s, 1" % c for c in cs)


def strings(ss):
    return "PackedStringArray(%s)" % ", ".join('"%s"' % s for s in ss)


creation = [
    '[gd_resource type="Resource" script_class="CreationOptions" load_steps=2 format=3]', "",
    '[ext_resource type="Script" path="res://scripts/cosmetics/creation_options.gd" id="1_opt"]', "",
    "[resource]", 'script = ExtResource("1_opt")',
    "name_min_length = 3", "name_max_length = 16",
    "builds = " + strings(["Slim", "Standard", "Broad"]),
    "build_bulk = PackedFloat32Array(0.88, 1, 1.12)",
    "heights = " + strings(["Short", "Average", "Tall"]),
    "height_scale = PackedFloat32Array(0.93, 1, 1.07)",
    "skin_tones = " + colors([(0.96, 0.85, 0.76), (0.9, 0.75, 0.62), (0.78, 0.62, 0.5), (0.68, 0.5, 0.38),
                              (0.55, 0.38, 0.27), (0.42, 0.28, 0.2), (0.3, 0.2, 0.14), (0.62, 0.66, 0.66)]),
    "markings = " + strings(["None", "Woad stripes", "Brow band", "Cheek spirals", "Rune mark"]),
    "marking_color = Color(0.2, 0.35, 0.85, 1)",
    "hair_styles = " + strings(["Bald", "Cropped", "Long", "Braids", "Topknot", "Mohawk"]),
    "hair_colors = " + colors([(0.08, 0.07, 0.07), (0.25, 0.16, 0.1), (0.42, 0.24, 0.13), (0.55, 0.2, 0.1),
                               (0.78, 0.42, 0.18), (0.86, 0.74, 0.48), (0.55, 0.55, 0.55), (0.92, 0.92, 0.9)]),
    "beards = " + strings(["None", "Short", "Long", "Braided"]),
    "",
]
open(os.path.join(root, "creation.tres"), "w").write("\n".join(creation))
print("wrote", len(ITEMS), "cosmetics")
