extends Node

func _ready() -> void:
	run.call_deferred()

func dressed(p: Player, captain: bool) -> bool:
	if p == null or p.model == null:
		return false
	var expected := &"wreck_captain" if captain else &"grief_binder"
	if p.class_id != expected:
		return false
	for part in (["SaltTricorn","ReefGuard","OfficerRapier","OfficerPistol"] if captain else ["OracleMask","CardHalo","MourningMantle"]):
		var piece := p.model.find_child(part,true,false) as MeshInstance3D
		if not piece or not piece.is_visible_in_tree() or not piece.get_parent() is BoneAttachment3D:
			return false
		if (piece.get_parent() as BoneAttachment3D).bone_idx < 0:
			return false
	return true

func run() -> void:
	await get_tree().create_timer(0.4).timeout
	var host := Net.is_host()
	var entered := false
	for i in 160:
		await get_tree().create_timer(0.2).timeout
		if Net.roster.size() != 2:
			continue
		if host and not entered:
			entered = true
			await get_tree().create_timer(1).timeout
			Game.go_to_dungeon(0)
			continue
		if Net.current_scene_path() != Game.SALTGRAVE:
			continue
		for id: int in Net.roster:
			if (id == 1) == host:
				continue
			var friend := Net.remote_player(id)
			if friend == null or not friend._has_state:
				continue
			var ok := dressed(Net.local_player(),host) and dressed(friend,not host)
			print("ok  " if ok else "FAIL ", "host=",host," local ",Net.local_player().class_id," remote ",friend.class_id," new gear on both rigs")
			await get_tree().create_timer(2.0 if host else 1.0).timeout
			await Net.leave_party(false)
			get_tree().quit(0 if ok else 1)
			return
	print("FAIL timed out joining the two classes")
	get_tree().quit(1)
