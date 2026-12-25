extends "res://scripts/characters/person.gd"
# One of the four classmates: his clothes, gait and the torch in his hand.

const MODEL = preload("res://assets/characters/digger.glb")
const PACE := {"walk": 1.218, "run": 2.653, "crouch_walk": 0.885}
const ALWAYS := ["Hands", "Shoes"]
const LOOKS := [
	[["Hoodie", "HoodieRib", "Hood", "Joggers", "JoggersRib", "HairFringe", "Pack"], {"Hoodie": Color(0.1, 0.1, 0.11), "HoodieRib": Color(0.1, 0.1, 0.11), "Hood": Color(0.1, 0.1, 0.11), "Pack": Color(0.16, 0.2, 0.3)}],
	[["Puffer", "PufferRib", "Sweats", "SweatsRib", "Beanie", "Pack"], {"Puffer": Color(0.17, 0.21, 0.15), "Sweats": Color(0.16, 0.16, 0.18), "SweatsRib": Color(0.16, 0.16, 0.18), "Beanie": Color(0.13, 0.13, 0.14), "Pack": Color(0.3, 0.1, 0.09)}],
	[["Track", "TrackRib", "Joggers", "JoggersRib", "HairShort", "Pack"], {"Pack": Color(0.09, 0.1, 0.12)}],
	[["Hoodie", "HoodieRib", "Hood", "Sweats", "SweatsRib", "HairMessy", "Pack"], {"Hoodie": Color(0.62, 0.62, 0.64), "HoodieRib": Color(0.62, 0.62, 0.64), "Hood": Color(0.62, 0.62, 0.64), "Sweats": Color(0.12, 0.12, 0.14), "SweatsRib": Color(0.12, 0.12, 0.14), "Pack": Color(0.12, 0.12, 0.12)}],
]
const FACE: Array[String] = ["HairFringe", "HairShort", "HairMessy", "Beanie", "Hood", "Pack", "TrackRib", "PufferRib", "HoodieRib"]
var first_person := false
# Breath shows at eight degrees. One of them has none.
var warm := true
# Seconds left to speak: the jaw follows.
var speech := 0.0
# Where both hands hold a load, in world space; INF when they are free.
var grips: Array[Vector3] = []
# Alone with a load: bent low, seen by the others.
var dragging := false
var _mist: CPUParticles3D
var _exhale := 0.0
# How far the owner has squatted, 0..1. A squatting body leans ahead of its feet, so his own figure is moved back and down.
const SQUAT := Vector2(0.38, 0.24)
var squat: float = 0.0
var _torch := Node3D.new()
var _lens := StandardMaterial3D.new()
var _speed: float = 0.0
var _last := Vector3.INF
var _bow: float = 0.0
static var _puff: QuadMesh


func setup(slot: int, own: bool) -> void:
	first_person = own
	build(MODEL, PACE)
	var who := slot % LOOKS.size()
	var look: Array = LOOKS[who]
	var face: Array = ["Head%d" % who, "Eyes%d" % who, "Brows%d" % who]
	dress(ALWAYS + face + look[0], look[1])
	if own:
		# The owner looks out of this body: keep sleeves, legs and shoes, drop the head.
		for id: String in FACE + face:
			parts[id].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# His own beam starts past his fist, so it must not burn the hand.
	for id: String in parts:
		parts[id].layers = 1 << (slot + 1)
	pose.breath = 0.8
	_build_torch()
	_build_mist()
	play("idle")


func _build_torch() -> void:
	skeleton.add_child(_torch)
	_torch.hide()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.06, 0.06, 0.065)
	metal.metallic = 0.75
	metal.roughness = 0.42
	_lens.albedo_color = Color(0.9, 0.95, 1)
	_lens.emission_enabled = true
	_lens.emission = Color(0.85, 0.93, 1)
	_lens.emission_energy_multiplier = 5
	for piece: Array in [[0.0125, 0.0125, 0.095, -0.01, metal], [0.0135, 0.0185, 0.02, 0.047, metal], [0.0185, 0.0185, 0.018, 0.066, metal], [0.0155, 0.0155, 0.001, 0.0755, _lens]]:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = piece[0]
		mesh.top_radius = piece[1]
		mesh.height = piece[2]
		mesh.radial_segments = 20
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = piece[4]
		part.rotation.x = PI / 2
		part.position.z = piece[3]
		_torch.add_child(part)


func _build_mist() -> void:
	_mist = CPUParticles3D.new()
	_mist.emitting = false
	_mist.one_shot = true
	_mist.amount = 9
	_mist.lifetime = 1.7
	_mist.explosiveness = 0.55
	_mist.local_coords = false
	_mist.direction = Vector3(0, -0.1, 1)
	_mist.spread = 9
	_mist.gravity = Vector3(0, 0.05, 0)
	_mist.initial_velocity_min = 0.22
	_mist.initial_velocity_max = 0.42
	_mist.damping_min = 0.2
	_mist.damping_max = 0.35
	_mist.scale_amount_min = 0.7
	_mist.scale_amount_max = 1.3
	var swell := Curve.new()
	swell.add_point(Vector2(0, 0.25))
	swell.add_point(Vector2(1, 1))
	_mist.scale_amount_curve = swell
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0, 0.2, 1])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5 if first_person else 1.0), Color(1, 1, 1, 0)])
	_mist.color_ramp = fade
	if not _puff:
		_puff = QuadMesh.new()
		_puff.size = Vector2(0.2, 0.2)
		var soft := GradientTexture2D.new()
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.5, 0.0)
		soft.width = 64
		soft.height = 64
		soft.gradient = Gradient.new()
		soft.gradient.offsets = PackedFloat32Array([0, 1])
		soft.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color(0.75, 0.8, 0.85, 0.075)
		mat.albedo_texture = soft
		mat.roughness = 1.0
		mat.proximity_fade_enabled = true
		mat.proximity_fade_distance = 0.1
		_puff.material = mat
	_mist.mesh = _puff
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mist)
	_exhale = randf_range(0.5, 3.0)


func _breathe(delta: float, view_pitch: float) -> void:
	_exhale -= delta * (1.7 if _speed > 3.0 else 1.0)
	if _exhale > 0 or not warm:
		return
	_exhale = randf_range(3.0, 3.8)
	var mouth := skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin
	# The bent back moves the mouth: the pose knows where it ended up.
	if not first_person and pose.mouth != Vector3.ZERO:
		mouth = pose.mouth
	_mist.position = skeleton.position + mouth + Vector3(0, 0.0, 0.3 if first_person else 0.13)
	_mist.rotation.x = -view_pitch * 0.7
	_mist.restart()


func animate(delta: float, crouched: bool, view_pitch: float, light: bool) -> void:
	var at := global_position
	if _last == Vector3.INF:
		_last = at
	var step := at - _last
	_last = at
	var pace := Vector2(step.x, step.z).length() / maxf(delta, 0.0001)
	_speed = lerpf(_speed, pace if pace < 8.0 else 0.0, 1.0 - exp(-12.0 * delta))
	var back := step.dot(global_basis.z) < -0.0005
	if crouched or (dragging and not first_person and not grips.is_empty()):
		play("crouch_walk" if _speed > 0.12 else "crouch", _speed, 0.22)
	elif _speed > 3.0:
		play("run", _speed, 0.2)
	elif _speed > 0.15:
		play("walk", _speed, 0.2)
	else:
		play("idle", 0, 0.35)
	if back:
		clips.speed_scale *= -1.0
	speech -= delta
	pose.talking = move_toward(pose.talking, 1.0 if speech > 0.15 else 0.0, delta * 7)
	_breathe(delta, view_pitch)
	pose.hold = move_toward(pose.hold, 0.0 if grips.is_empty() else 1.0, delta * 4)
	if not grips.is_empty():
		pose.grip_l = skeleton.to_local(grips[0])
		pose.grip_r = skeleton.to_local(grips[1])
	_bow = lerpf(_bow, view_pitch, 1.0 - exp(-14.0 * delta))
	pose.pitch = 0.0 if first_person else -_bow * 0.85
	pose.aim = move_toward(pose.aim, 1.0 if light else 0.0, delta * 4.0)
	_torch.visible = pose.aim > 0.35
	var eye := Vector3(0, 0.98 if crouched else 1.6, 0.16 if first_person else 0.08) + Vector3(0, SQUAT.y, SQUAT.x) * squat
	var look := Basis(Vector3.RIGHT, -view_pitch)
	pose.forward = look * Vector3.BACK
	pose.hand_at = eye + look * Vector3(-0.23, -0.36 if first_person else -0.42, 0.4)
	_torch.transform = Transform3D(Basis(Vector3.RIGHT, -view_pitch), pose.palm.origin)
