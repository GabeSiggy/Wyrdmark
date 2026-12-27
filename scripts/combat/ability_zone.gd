class_name AbilityZone
extends RefCounted
## The piece of ground an ability covers, as plain data (combat look spec CL1, CL2). ClassCombat.zone_of()
## makes it and ZoneMark draws it. No scene nodes here, so it is unit tested.

## WALL is a line across the way you face, held in its middle (Hawthorn Hedge).
enum Shape { CIRCLE, CONE, LINE, WALL }
## Where it is held: on you, on the ground under the reticle, or on your target.
enum Anchor { SELF, POINT, TARGET }

var shape: Shape = Shape.CIRCLE
var anchor: Anchor = Anchor.SELF
## Circle: radius. Cone and line: how far it reaches. Wall: half its length.
var reach: float = 5.0
var angle_degrees: float = 90.0
## Line and wall: from edge to edge.
var width: float = 2.0


static func circle(radius: float, at: Anchor) -> AbilityZone:
	var z := AbilityZone.new()
	z.reach = radius
	z.anchor = at
	return z


static func cone(length: float, angle: float) -> AbilityZone:
	var z := AbilityZone.new()
	z.shape = Shape.CONE
	z.reach = length
	z.angle_degrees = angle
	return z


## `half_width` metres either side, like ClassCombat.enemies_on_line().
static func line(length: float, half_width: float) -> AbilityZone:
	var z := AbilityZone.new()
	z.shape = Shape.LINE
	z.reach = length
	z.width = half_width * 2.0
	return z


static func wall(length: float, thickness: float) -> AbilityZone:
	var z := AbilityZone.new()
	z.shape = Shape.WALL
	z.anchor = Anchor.POINT
	z.reach = length * 0.5
	z.width = thickness
	return z


## The zone an ability's own data describes, or null when it covers no ground.
static func from_data(a: AbilityData) -> AbilityZone:
	match a.targeting:
		AbilityData.Targeting.AIMED_CONE:
			return cone(a.max_range, a.cone_angle_degrees)
		AbilityData.Targeting.AIMED_LINE:
			return line(a.max_range, a.radius) if a.radius > 0.0 else null
	if a.radius <= 0.0:
		return null
	match a.targeting:
		AbilityData.Targeting.GROUND:
			return circle(a.radius, Anchor.POINT)
		AbilityData.Targeting.SELF:
			return circle(a.radius, Anchor.SELF)
	return circle(a.radius, Anchor.TARGET)


## Is a point inside? `local` is seen from the zone: -Z is the way you face. Height doesn't count.
func contains(local: Vector3) -> bool:
	var flat := Vector2(local.x, local.z)
	match shape:
		Shape.CONE:
			return flat.length() <= reach and (flat.length() < 0.01 or absf(rad_to_deg(Vector2(0, -1).angle_to(flat))) <= angle_degrees * 0.5)
		Shape.LINE:
			return flat.y <= 0.0 and flat.y >= -reach and absf(flat.x) <= width * 0.5
		Shape.WALL:
			return absf(flat.x) <= reach and absf(flat.y) <= width * 0.5
	return flat.length() <= reach


## Does holding the key show this ability before it goes off (CL4, CL5)? Anything you press without
## thinking stays instant: interrupts, dashes, guards, and what you cast all the time.
static func can_aim(a: AbilityData) -> bool:
	if a.targeting == AbilityData.Targeting.GROUND:
		return true
	if a.slot_kind in ["interrupt", "movement", "guard"]:
		return false
	return a.cooldown > 0.0 or a.is_spender()
