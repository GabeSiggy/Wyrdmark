class_name WispmireRun
extends DungeonRun
## What is Wispmire Hollow's own in a run. Its feats aren't built yet (Wispmire spec WT9).


func _init() -> void:
	dungeon_id = &"wispmire"
	title = "Wispmire Hollow"
	level_path = Game.WISPMIRE
	loot_path = "res://data/dungeons/wispmire/loot.tres"
	final_boss = &"siofra"


func on_wake_finished(won: bool, _perfect: bool) -> void:
	if won:
		grant_blessing(&"lanternlight")


func _boss_reward(boss: BossBase) -> void:
	match boss.data.id:
		&"lanthorn":
			set_checkpoint(Vector3(0, 0.2, -108.5))
		&"fiachra":
			set_checkpoint(Vector3(0, 0.2, -246))
		&"siofra":
			end_time = now()
