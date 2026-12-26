class_name Sway
extends RefCounted
## Cloth, hair and beards that swing by themselves on a Blender skeleton, using Godot's spring bones.
## The animation still leads. The springs only make it lag, settle and slide off the body.


## `chains`: [first bone, last bone, stiffness, drag, weight, thickness, hits the body].
## `solid`: what they can't pass through, [bone, radius, length].
static func add(skeleton: Skeleton3D, chains: Array[Array], solid: Array[Array]) -> SpringBoneSimulator3D:
	var sim := SpringBoneSimulator3D.new()
	skeleton.add_child(sim)
	sim.setting_count = chains.size()
	for i in chains.size():
		var s: Array = chains[i]
		sim.set_root_bone_name(i, s[0])
		sim.set_end_bone_name(i, s[1])
		sim.set_extend_end_bone(i, true)
		# Along the bone itself. The default goes on from the parent, which points a beard away from the chin.
		sim.set_end_bone_direction(i, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
		sim.set_end_bone_length(i, 0.28)
		sim.set_stiffness(i, s[2])
		sim.set_drag(i, s[3])
		sim.set_gravity(i, s[4])
		sim.set_radius(i, s[5])
		sim.set_enable_all_child_collisions(i, s[6])
	for s in solid:
		var c := SpringBoneCollisionCapsule3D.new()
		sim.add_child(c)
		c.bone_name = s[0]
		c.radius = s[1]
		c.height = s[2]
		c.position_offset = Vector3(0, s[2] * 0.45, 0)
	return sim
