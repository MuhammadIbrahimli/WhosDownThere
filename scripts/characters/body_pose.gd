extends SkeletonModifier3D
# Fine motion on top of clips: gaze, eyelids, jaw, breath and an arm that aims a torch.

var pitch: float = 0.0
var yaw: float = 0.0
var lids: float = 0.0
var talking: float = 0.0
var breath: float = 0.0
var aim: float = 0.0
var hand_at := Vector3.ZERO
var forward := Vector3.BACK
var palm := Transform3D.IDENTITY
# Sleeper folds his hands on the stomach.
var fold: float = 0.0
# Both hands on the handles of a load, in skeleton space.
var hold: float = 0.0
var grip_l := Vector3.ZERO
var grip_r := Vector3.ZERO
# Where the head ended up after everything above.
var mouth := Vector3.ZERO
var _bones: Dictionary[String, int] = {}
var _time: float = 0.0
var _blink: float = 2.0


func _bone(id: String) -> int:
	if not _bones.has(id):
		var skeleton := get_skeleton()
		_bones[id] = maxi(skeleton.find_bone(id), skeleton.find_bone(id.replace(".", "_")))
	return _bones[id]


func _turn(id: String, axis: Vector3, angle: float) -> void:
	# Rotation about an axis given in skeleton space.
	var skeleton := get_skeleton()
	var bone := _bone(id)
	if bone < 0 or absf(angle) < 0.0005:
		return
	var parent := skeleton.get_bone_parent(bone)
	var up := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	var local := (up.inverse() * axis).normalized()
	skeleton.set_bone_pose_rotation(bone, Quaternion(local, angle) * skeleton.get_bone_pose_rotation(bone))


func _swing(id: String, tip: Vector3, target: Vector3, weight: float) -> void:
	var at := get_skeleton().get_bone_global_pose(_bone(id)).origin
	var from := (tip - at).normalized()
	var to := (target - at).normalized()
	var axis := from.cross(to)
	if axis.length() > 0.0001:
		_turn(id, axis.normalized(), from.angle_to(to) * weight)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	_time += delta
	_blink -= delta
	if _blink < -0.16:
		_blink = randf_range(1.8, 5.5)
	var side := skeleton.get_bone_global_pose(_bone("chest")).basis.get_rotation_quaternion() * Vector3.RIGHT
	for part: Array in [["spine1", 0.12], ["chest", 0.13], ["neck", 0.25], ["head", 0.5]]:
		_turn(part[0], side, pitch * part[1])
		_turn(part[0], Vector3.UP, yaw * part[1])
	if breath > 0:
		var air := sin(_time * 1.55) * breath
		_turn("chest", side, -0.022 * air)
		for s: String in ["L", "R"]:
			_turn("clavicle." + s, Vector3.BACK, (0.02 if s == "L" else -0.02) * air)
	var shut := maxf(lids, 1.0 - absf(_blink + 0.08) / 0.08)
	var face := skeleton.get_bone_global_pose(_bone("head")).basis.get_rotation_quaternion() * Vector3.RIGHT
	for s: String in ["L", "R"]:
		_turn("lid." + s, face, 0.62 * clampf(shut, 0, 1))
	if talking > 0:
		var syllable := absf(sin(_time * 9.1)) * (0.55 + 0.45 * sin(_time * 3.3 + 1.0))
		_turn("jaw", face, 0.16 * talking * maxf(syllable, 0))
	if aim > 0.001:
		_reach(skeleton)
	if fold > 0.001:
		_fold(skeleton)
	if hold > 0.001:
		_stoop(skeleton)
		_limb(skeleton, "L", grip_l, Vector3(0.6, -0.3, -0.8), hold)
		_limb(skeleton, "R", grip_r, Vector3(-0.6, -0.3, -0.8), hold)
	mouth = skeleton.get_bone_global_pose(_bone("head")).origin


func _stoop(skeleton: Skeleton3D) -> void:
	# Bend the back only as far as the arms fall short, the head stays up.
	var left := _spot("arm.L")
	var right := _spot("arm.R")
	var arm := left.distance_to(_spot("forearm.L")) + _spot("forearm.L").distance_to(_spot("hand.L")) - 0.02
	var target := (grip_l + grip_r) / 2
	var hips := _spot("thigh.L").lerp(_spot("thigh.R"), 0.5)
	var axis := (left - right).normalized()
	var chest := left.lerp(right, 0.5) - hips
	var angle := 0.0
	while angle < 1.05 and (hips + chest.rotated(axis, angle)).distance_to(target) > arm:
		angle += 0.05
	angle *= hold
	for part: Array in [["spine1", 0.55], ["chest", 0.45], ["neck", -0.3], ["head", -0.35]]:
		_turn(part[0], axis, angle * part[1])


func _limb(skeleton: Skeleton3D, s: String, target: Vector3, pole: Vector3, weight: float) -> void:
	# Two-bone reach of one arm.
	var shoulder := skeleton.get_bone_global_pose(_bone("arm." + s)).origin
	var elbow := skeleton.get_bone_global_pose(_bone("forearm." + s)).origin
	var wrist := skeleton.get_bone_global_pose(_bone("hand." + s)).origin
	var a := shoulder.distance_to(elbow)
	var b := elbow.distance_to(wrist)
	var line := target - shoulder
	var reach := clampf(line.length(), absf(a - b) + 0.02, a + b - 0.01)
	line = line.normalized()
	var along := (a * a + reach * reach - b * b) / (2.0 * a * reach)
	pole = (pole - line * pole.dot(line)).normalized()
	var bend := shoulder + line * a * along + pole * a * sqrt(maxf(0, 1.0 - along * along))
	_swing("arm." + s, elbow, bend, weight)
	wrist = skeleton.get_bone_global_pose(_bone("hand." + s)).origin
	_swing("forearm." + s, wrist, shoulder + line * reach, weight)


func _fold(skeleton: Skeleton3D) -> void:
	var hips := skeleton.get_bone_global_pose(_bone("thigh.L")).origin.lerp(skeleton.get_bone_global_pose(_bone("thigh.R")).origin, 0.5)
	var left := skeleton.get_bone_global_pose(_bone("arm.L")).origin
	var right := skeleton.get_bone_global_pose(_bone("arm.R")).origin
	var along := left.lerp(right, 0.5) - hips
	var across := (left - right).normalized()
	var front := across.cross(along).normalized()
	for s: String in ["L", "R"]:
		var way := 1.0 if s == "L" else -1.0
		var target := hips + along * (0.42 if s == "L" else 0.55) + front * (0.2 if s == "L" else 0.235) + across * way * 0.09
		_limb(skeleton, s, target, across * way - along.normalized() * 0.4 - front * 0.6, fold)
		var at := skeleton.get_bone_global_pose(_bone("hand." + s)).origin
		var knuckle := skeleton.get_bone_global_pose(_bone("finger31." + s)).origin
		_swing("hand." + s, knuckle, at - across * way - front * 0.12, fold)


func _reach(skeleton: Skeleton3D) -> void:
	_limb(skeleton, "R", hand_at, Vector3(-0.55, -1, -0.35), aim)
	# A fist around the torch: knuckles run along the beam, thumb towards the lens.
	for finger: int in range(1, 6):
		for joint: int in range(1, 4):
			var bone := _bone("finger%d%d.R" % [finger, joint])
			var flat := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(flat, aim))
	var wrist := _spot("hand.R")
	var fingers := (_spot("finger31.R") - wrist).normalized()
	var across := (_spot("finger51.R") - _spot("finger21.R"))
	across = (across - fingers * across.dot(fingers)).normalized()
	var reach := (forward * 0.55 + Vector3(0.45, -0.6, 0)).normalized()
	var along := (reach * reach.dot(forward) - forward).normalized()
	var now := Basis(fingers, across, fingers.cross(across))
	var want := Basis(reach, along, reach.cross(along))
	var turn := (want * now.transposed()).orthonormalized().get_rotation_quaternion()
	if turn.get_angle() > 0.001:
		_turn("hand.R", turn.get_axis(), wrapf(turn.get_angle(), -PI, PI) * aim)
	across = (_spot("finger51.R") - _spot("finger21.R")).normalized()
	fingers = (_spot("finger31.R") - _spot("hand.R")).normalized()
	var inner := fingers.cross(across).normalized()
	# Curl about the torch itself rather than about the knuckles, so all four wrap it.
	var curl := fingers.cross(inner)
	curl = (curl + forward * signf(curl.dot(forward)) * 1.2).normalized()
	for finger: int in range(2, 6):
		# The index finger sits by the wide head of the torch and has to open further.
		var bends := [0.1, 1.15, 0.9] if finger == 2 else [0.85, 1.25, 0.9]
		for joint: int in 3:
			_turn("finger%d%d.R" % [finger, joint + 1], curl, bends[joint] * aim)
	for joint: int in range(1, 4):
		var from := _spot("finger1%d.R" % joint)
		var way := (_spot("finger13.R") - _spot("finger12.R")).normalized()
		var axis := way.cross(inner * 0.8 + fingers * 0.5)
		if axis.length() > 0.01 and from != Vector3.ZERO:
			_turn("finger1%d.R" % joint, axis.normalized(), 0.3 * aim)
	palm = Transform3D(Basis.IDENTITY, _spot("hand.R").lerp(_spot("finger31.R"), 0.82) + inner * 0.027)


func _spot(id: String) -> Vector3:
	return get_skeleton().get_bone_global_pose(_bone(id)).origin
