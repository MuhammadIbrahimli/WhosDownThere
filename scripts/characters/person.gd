extends Node3D
# A skinned human body: outfit choice, clip blending and fine motion. Faces +Z.

const BodyPose = preload("res://scripts/characters/body_pose.gd")
const ONCE: Array[String] = ["rise", "sit_up", "pickup"]
var clips: AnimationPlayer
var pose := BodyPose.new()
var skeleton: Skeleton3D
var parts: Dictionary[String, MeshInstance3D] = {}
var speeds: Dictionary = {}


func build(model: PackedScene, pace: Dictionary) -> void:
	speeds = pace
	var body: Node3D = model.instantiate()
	add_child(body)
	skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	skeleton.add_child(pose)
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		parts[String(part.name)] = part
		part.extra_cull_margin = 0.6
	clips = body.find_children("*", "AnimationPlayer", true, false)[0]
	for id: String in clips.get_animation_list():
		clips.get_animation(id).loop_mode = Animation.LOOP_NONE if id in ONCE else Animation.LOOP_LINEAR
	clips.playback_default_blend_time = 0.25


func dress(shown: Array, tints: Dictionary) -> void:
	for id: String in parts:
		var part := parts[id]
		part.visible = id in shown
		if tints.has(id):
			var mat: StandardMaterial3D = part.get_active_material(0).duplicate()
			mat.albedo_color = tints[id]
			if id == "Puffer":
				mat.roughness = 1.0
				mat.metallic_specular = 0.25
				mat.normal_scale = 0.6
			part.material_override = mat


func play(id: String, speed: float = 0.0, blend: float = -1) -> void:
	if clips.current_animation != id:
		clips.play(id, blend)
	clips.speed_scale = clampf(speed / float(speeds[id]), 0.35, 2.2) if speeds.has(id) and speed > 0 else 1.0


func gaze(target: Vector3, delta: float, weight: float = 1.0) -> void:
	var at := skeleton.to_local(target) - skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin
	var turn := clampf(atan2(at.x, at.z), -1.15, 1.15) if at.z > -0.6 else 0.0
	pose.yaw = lerp_angle(pose.yaw, turn * weight, 1.0 - exp(-4.0 * delta))
	pose.pitch = lerpf(pose.pitch, clampf(-atan2(at.y, Vector2(at.x, at.z).length()), -0.7, 0.7) * weight, 1.0 - exp(-4.0 * delta))
