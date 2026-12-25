extends WorldEnvironment
# Air of the place: dark damp rooms below, blue November dusk above. Follows quality settings.

var _dust := GPUParticles3D.new()
var _depth: float = 0.0


func _ready() -> void:
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.05, 0.075, 0.125)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.5, 0.6, 0.7)
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.tonemap_white = 6.0
	air.ssao_radius = 0.7
	air.ssao_intensity = 2.4
	air.ssao_power = 1.6
	air.glow_intensity = 0.55
	air.glow_bloom = 0.03
	air.glow_hdr_threshold = 1.1
	air.volumetric_fog_albedo = Color(0.72, 0.76, 0.8)
	air.volumetric_fog_length = 26.0
	air.volumetric_fog_ambient_inject = 0.0
	air.volumetric_fog_anisotropy = 0.35
	air.fog_light_color = Color(0.075, 0.1, 0.15)
	air.fog_sky_affect = 0.0
	air.adjustment_enabled = true
	air.adjustment_contrast = 1.06
	air.adjustment_saturation = 0.94
	environment = air
	_build_dust()
	Settings.changed.connect(_apply)
	_apply()


func _build_dust() -> void:
	# Motes that only show inside a beam of light.
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(3.2, 1.4, 3.2)
	way.gravity = Vector3(0, -0.012, 0)
	way.initial_velocity_min = 0.01
	way.initial_velocity_max = 0.05
	way.direction = Vector3(1, 0.2, 0.4)
	way.spread = 180
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.12
	way.turbulence_noise_scale = 2.0
	way.scale_min = 0.4
	way.scale_max = 1.3
	_dust.process_material = way
	var mote := QuadMesh.new()
	mote.size = Vector2(0.0035, 0.0035)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(0.9, 0.88, 0.82, 0.5)
	mat.roughness = 1.0
	mote.material = mat
	_dust.draw_pass_1 = mote
	_dust.lifetime = 14
	_dust.preprocess = 10
	_dust.local_coords = false
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)


func _apply() -> void:
	var level: int = Settings.quality
	environment.ssao_enabled = level > 0
	# Contact shading is the dearest effect on a laptop: a coarser one looks the same in the dark.
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if level > 1 else RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.5, 2, 50, 300)
	environment.ssr_enabled = level > 1
	environment.ssr_max_steps = 32
	environment.volumetric_fog_enabled = level > 0
	environment.glow_enabled = true
	environment.adjustment_brightness = Settings.brightness
	environment.tonemap_exposure = 1.35 * lerpf(0.85, 1.25, clampf(Settings.brightness - 0.5, 0, 1))
	_dust.amount = [60, 160, 260][level]


static func above(at: Vector3) -> float:
	# 0 underground, 1 in the yard; only the shaft of the emergency exit joins them.
	return smoothstep(2.0, 4.5, at.y) * smoothstep(42.1, 42.6, at.z)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	_dust.global_position = camera.global_position
	_depth = lerpf(_depth, above(camera.global_position), 1.0 - exp(-3.0 * delta))
	environment.ambient_light_energy = lerpf(0.075, 0.75, _depth)
	environment.volumetric_fog_density = lerpf(0.026, 0.012, _depth)
	environment.fog_enabled = _depth > 0.02
	environment.fog_density = 0.011 * _depth
	_dust.emitting = _depth < 0.6
