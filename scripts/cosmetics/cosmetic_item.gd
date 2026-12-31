class_name CosmeticItem
extends Resource
## One cosmetic: a look for a slot, a dye or a title (cosmetics spec).
## Cosmetics never carry stats (K15): there is deliberately no field here that combat could read.

enum Kind { LOOK, DYE, TITLE }
enum Source { STARTER, LOOT, FEAT, CLEARS, HARD_CLEARS, BOSS_KILL }

@export var id: StringName = &""
@export var kind: Kind = Kind.LOOK
## For looks: &"head", &"outfit" or &"weapon".
@export var slot: StringName = &""
## Classes that can wear it. Empty means every class (K9).
@export var classes: Array[StringName] = []
@export var display_name: String = ""
## For dyes: the colour. Looks and titles ignore it.
@export var color: Color = Color.WHITE
## How the model draws it (looks only), e.g. &"class", &"bare", &"jarl_helm".
@export var model_key: StringName = &""
@export var source: Source = Source.STARTER
## Feat id, boss id or loot item name, depending on source.
@export var source_id: String = ""
## Clear count for CLEARS and HARD_CLEARS.
@export var source_count: int = 0


func fits_class(c: StringName) -> bool:
	return classes.is_empty() or c in classes


## How to earn it, in plain words (K17).
func source_text() -> String:
	match source:
		Source.STARTER:
			return "Starter"
		Source.LOOT:
			return "Loot: %s" % ShownNames.of(source_id)
		Source.FEAT:
			var feat: Array = SaltgraveFeats.FEATS.get(StringName(source_id), [source_id.capitalize()])
			return "Feat: %s" % feat[0]
		Source.CLEARS:
			return "Clear Saltgrave Barrow %d time%s" % [source_count, "" if source_count == 1 else "s"]
		Source.HARD_CLEARS:
			return "Clear Saltgrave Barrow at any Mark %d time%s" % [source_count, "" if source_count == 1 else "s"]
		Source.BOSS_KILL:
			if source_id=="lanthorn":
				return "Defeat Old Lanthorn in Wispmire Hollow"
			return "Defeat %s" % ShownNames.of(source_id.capitalize())
	return "?"
