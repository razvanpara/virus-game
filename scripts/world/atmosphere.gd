class_name Atmosphere
extends Node3D
## Light, fog and snow over the in-game day. Cold and grey, always.

var env: Environment
var sun: DirectionalLight3D
var snow: GPUParticles3D


func _ready() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.4
	env.fog_enabled = true
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 118, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_blur = 1.6
	add_child(sun)
	snow = GPUParticles3D.new()
	snow.amount = 700
	snow.lifetime = 5.0
	snow.preprocess = 5.0
	snow.visibility_aabb = AABB(Vector3(-30, -16, -30), Vector3(60, 32, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 1, 24)
	pm.direction = Vector3(0.3, -1, 0.1)
	pm.spread = 14.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 3.4
	pm.gravity = Vector3(0.2, -0.2, 0)
	snow.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.85, 0.9, 1.0)
	q.material = sm
	snow.draw_pass_1 = q
	add_child(snow)


static func daylight(h: float) -> float:
	return smoothstep(6.0, 8.5, h) * (1.0 - smoothstep(16.0, 18.5, h))


func _process(_delta: float) -> void:
	var day := daylight(Game.hour())
	var indoors := false
	if Game.player and is_instance_valid(Game.player.body):
		var p := Game.player.focus_position()
		snow.global_position = p + Vector3(0, 12, 0)
		indoors = Game.city.inside_building(p)
		if Game.city.in_basement(p):
			day = 0.0
	snow.visible = not indoors
	var night := 1.0 - day
	RenderingServer.global_shader_parameter_set("night_amount", clampf(night, 0.12, 1.0))
	var sky := Color("0b1017").lerp(Color("9aa6b1"), day)
	env.background_color = sky
	env.fog_light_color = Color("141c27").lerp(Color("a3afba"), day)
	env.ambient_light_color = Color("62789a").lerp(Color("b9c6d4"), day)
	env.ambient_light_energy = lerpf(0.55, 0.8, day)
	sun.light_color = Color("7f9cd0").lerp(Color("dfe6ee"), day)
	sun.light_energy = lerpf(0.28, 0.75, day)
	for l in Game.city.lamps:
		l.visible = night > 0.25
