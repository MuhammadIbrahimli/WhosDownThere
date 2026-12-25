extends Node3D
# The mongrel: fur shells, eyelids and clip blending. Faces +Z.

const MODEL = preload("res://assets/characters/dog.glb")
const FUR = preload("res://assets/characters/fur.gdshader")
const LAYERS: int = 9
const SPEEDS := {"walk": 0.736, "run": 2.044}
static var _coat: ShaderMaterial
var clips: AnimationPlayer
var _lids: Node3D


static func coat() -> ShaderMaterial:
	if not _coat:
		_coat = shells(520.0, 0.12)
	return _coat


static func shells(density: float, wet: float) -> ShaderMaterial:
	var skin: ShaderMaterial
	for i: int in range(LAYERS, -1, -1):
		var mat := ShaderMaterial.new()
		mat.shader = FUR
		mat.set_shader_parameter("layer", float(i) / LAYERS)
		mat.set_shader_parameter("density", density)
		mat.set_shader_parameter("wet", wet)
		mat.next_pass = skin
		skin = mat
	return skin


func _ready() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.name in ["Coat", "Jaw"]:
			part.material_override = coat()
		if part.name == "Lids":
			_lids = part
	clips = model.find_children("*", "AnimationPlayer", true, false)[0]
	for id: String in clips.get_animation_list():
		clips.get_animation(id).loop_mode = Animation.LOOP_NONE if id == "bark" else Animation.LOOP_LINEAR
	clips.playback_default_blend_time = 0.45
	play("idle")


func play(id: String, speed: float = 0.0) -> void:
	_lids.visible = id == "lay"
	var pace := 1.0
	if SPEEDS.has(id) and speed > 0:
		pace = speed / SPEEDS[id]
	if clips.current_animation != id:
		clips.play(id)
	clips.speed_scale = pace
