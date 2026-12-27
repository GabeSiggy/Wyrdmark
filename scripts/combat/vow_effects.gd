class_name VowEffects
extends RefCounted
## What the Phoenix bargain does in a fight (gearing spec R14, R21): Burning, the Blessed ember and
## Rebirth. Runs on the wearer's own machine only. Water puts all of it out, because the auras are
## in CombatTuning.fire_auras (dungeon spec D25).

const BURNING := &"burning"
const EMBER := &"phoenix_ember"
const WINDOW := &"phoenix_window"
const REBORN := &"phoenix_reborn"

## Game.time when Rebirth can happen again. Static, so changing level doesn't reset it.
static var rebirth_ready_at: float = 0.0

var player: Player
var rng := RandomNumberGenerator.new()


func _init(p: Player) -> void:
	player = p
	rng.randomize()


## R21.1: Burning costs health every second and fades, faster while moving.
func tick(delta: float) -> void:
	if not player.auras.has(BURNING):
		return
	var t := player.gear.tuning
	var stacks := player.auras.value(BURNING)
	var left := stacks - (t.burning_fade_moving if player.is_moving else t.burning_fade_still) * delta
	if left <= 0.0:
		player.auras.remove(BURNING)
	else:
		player.auras.set_value(BURNING, left)
	player.take_damage(player.max_health * t.burning_health_per_stack * stacks * delta, &"fire", "Burning", false)


func on_cast(a: AbilityData) -> void:
	if not a.on_gcd:
		return
	var g := player.gear
	var chance := g.tuning.rebirth_chance * g.twist(&"rebirth")
	if chance > 0.0 and Game.time >= rebirth_ready_at and not player.auras.has(WINDOW) and rng.randf() < chance:
		player.auras.apply(WINDOW, g.tuning.rebirth_window_seconds)
		Game.announce("The Phoenix stirs. Burn, and you will rise again.", Color(1.0, 0.6, 0.2))
	if g.twist(BURNING) > 0 or player.auras.has(WINDOW):
		_burn()


func _burn() -> void:
	# Fire can't take hold on someone Soaked (D25).
	if player.is_soaked():
		return
	var stacks := minf(player.auras.value(BURNING) + 1.0, player.gear.tuning.burning_max_stacks)
	player.auras.apply(BURNING, INF, stacks)


func on_hit(hit: HitInfo) -> void:
	var g := player.gear
	if not hit.is_crit or g.twist(&"ember") == 0 or player.is_soaked():
		return
	var ember := minf(player.auras.value(EMBER) + g.tuning.ember_per_crit * g.twist(&"ember"), g.tuning.ember_max * g.twist(&"ember"))
	player.auras.apply(EMBER, g.tuning.ember_seconds, ember)


## R14, R21.3: dying while Burning with the window open brings you back instead.
func prevent_death() -> bool:
	if not player.auras.has(WINDOW) or not player.auras.has(BURNING):
		return false
	var t := player.gear.tuning
	rebirth_ready_at = Game.time + t.rebirth_cooldown_seconds
	player.auras.remove(WINDOW)
	player.auras.remove(BURNING)
	player.auras.apply(REBORN, t.rebirth_crit_seconds, t.rebirth_crit_damage)
	player.health = player.max_health
	player.combat.fill_resource()
	Fx.burst(player.get_parent(), player.center(), Color(1.0, 0.55, 0.15), 3.5, 1.0)
	Game.announce("Rebirth! You rise from the ashes.", Color(1.0, 0.6, 0.2))
	return true
