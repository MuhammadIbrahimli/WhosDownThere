extends RefCounted
# Places Poly Haven props and shares aged PBR surfaces between rooms.

const SURFACE = preload("res://scripts/rooms/aged_surface.gdshader")
const PAINTED := ["rusty_painted_metal", "green_metal_rust", "weathered_planks"]
static var _surfaces: Dictionary[String, Material] = {}
static var level := 0.0


static func put(parent: Node3D, id: String, at: Vector3, yaw: float = 0.0, size: float = 1.0, piece: String = "", shadow: bool = true) -> Node3D:
	# piece keeps only the meshes whose names begin with it, standing on the origin.
	var model: Node3D = load("res://assets/models/%s/%s_1k.gltf" % [id, id]).instantiate()
	var holder := Node3D.new()
	holder.name = id
	parent.add_child(holder)
	holder.position = at
	holder.rotation.y = yaw
	holder.scale = Vector3.ONE * size
	holder.add_child(model)
	var box := AABB()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not piece.is_empty() and not String(part.name).begins_with(piece):
			part.queue_free()
			continue
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = 26.0
		var bounds := part.transform * part.get_aabb()
		box = bounds if box.size == Vector3.ZERO else box.merge(bounds)
	if not piece.is_empty():
		model.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return holder


static func surface(id: String, options: Dictionary = {}) -> ShaderMaterial:
	# One textured wall, floor or metal finish; repeated requests share the material.
	if level != 0.0 and not options.has("floor_y"):
		options = options.duplicate()
		options["floor_y"] = level
	var key := id + str(options)
	if _surfaces.has(key):
		return _surfaces[key]
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	var base := "res://assets/textures/%s/%s_" % [id, id]
	mat.set_shader_parameter("albedo_map", load(base + "diff_2k.jpg"))
	mat.set_shader_parameter("normal_map", load(base + "nor_gl_2k.jpg"))
	mat.set_shader_parameter("rough_map", load(base + "rough_2k.jpg"))
	mat.set_shader_parameter("ao_map", load(base + "ao_2k.jpg"))
	if id in PAINTED:
		mat.set_shader_parameter("bleach", 1.0)
		options = options.duplicate()
		options["tint"] = (options.get("tint", Color.WHITE) as Color).darkened(0.32)
	for option: String in options:
		mat.set_shader_parameter(option, options[option])
	_surfaces[key] = mat
	return mat


static func plain(tint: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var key := "plain%s%.2f%.2f" % [tint, rough, metal]
	if not _surfaces.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = rough
		mat.metallic = metal
		_surfaces[key] = mat
	return _surfaces[key]
