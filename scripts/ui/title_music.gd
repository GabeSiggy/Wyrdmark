class_name TitleMusic
extends AudioStreamPlayer
## The title theme (title-screen spec T9). It hangs on the window, so it plays on without a break from
## the title to the creation screen, and fades out when you enter the world.

const DIR := "res://assets/sounds/music/%s.ogg"
const QUIET_DB := -60.0
const PLAY_DB := -7.0

static var _now: TitleMusic


static func begin(tree: SceneTree) -> void:
	if not Sfx.tuning().sound_enabled or is_instance_valid(_now):
		return
	_now = TitleMusic.new()
	var theme := load(DIR % "title_theme") as AudioStreamOggVorbis
	theme.loop = true
	_now.stream = theme
	_now.volume_db = PLAY_DB - 24.0
	_now.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_now)
	_now.ready.connect(_now._rise)


func _rise() -> void:
	play()
	create_tween().tween_property(self, "volume_db", PLAY_DB, 3.0)


static func end(seconds: float = 2.5) -> void:
	if not is_instance_valid(_now):
		return
	var going := _now
	_now = null
	if not going.is_inside_tree():
		going.queue_free()
		return
	var tw := going.create_tween()
	tw.tween_property(going, "volume_db", QUIET_DB, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(going.queue_free)


## One of the short sounds: "title_flight", "title_choose" or "title_enter".
static func cue(tree: SceneTree, id: String, volume_db: float = -8.0) -> void:
	if not Sfx.tuning().sound_enabled:
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(DIR % id)
	p.volume_db = volume_db
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.autoplay = true
	p.finished.connect(p.queue_free)
	tree.root.add_child.call_deferred(p)
