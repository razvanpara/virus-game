class_name Mats
## Shared material and mesh caches. Everything visual asks here, so identical
## surfaces share one resource and can be batched by the renderer.

const FACADE := preload("res://shaders/facade.gdshader")
const GROUND := preload("res://shaders/ground.gdshader")

static var _solid := {}
static var _glow := {}
static var _facade := {}
static var _ground := {}
static var _boxes := {}


static func solid(c: Color, rough := 0.85) -> StandardMaterial3D:
	var key := "%s_%.2f" % [c.to_html(), rough]
	if not _solid.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		_solid[key] = m
	return _solid[key]


static func glow(c: Color, energy := 2.0) -> StandardMaterial3D:
	var key := "%s_%.2f" % [c.to_html(), energy]
	if not _glow.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = energy
		_glow[key] = m
	return _glow[key]


static func facade(c: Color, windows := true, lit := 0.3) -> ShaderMaterial:
	var key := "%s_%s_%.2f" % [c.to_html(), windows, lit]
	if not _facade.has(key):
		var m := ShaderMaterial.new()
		m.shader = FACADE
		m.set_shader_parameter("base", c)
		m.set_shader_parameter("windows", 1.0 if windows else 0.0)
		m.set_shader_parameter("lit_ratio", lit)
		_facade[key] = m
	return _facade[key]


static func ground(c: Color, snow_amount: float) -> ShaderMaterial:
	var key := "%s_%.2f" % [c.to_html(), snow_amount]
	if not _ground.has(key):
		var m := ShaderMaterial.new()
		m.shader = GROUND
		m.set_shader_parameter("base", c)
		m.set_shader_parameter("snow_amount", snow_amount)
		_ground[key] = m
	return _ground[key]


static func box(size: Vector3) -> BoxMesh:
	if not _boxes.has(size):
		var b := BoxMesh.new()
		b.size = size
		_boxes[size] = b
	return _boxes[size]


## A flat unshaded, see-through material for ground markers (not cached: tinted per user).
static func marker(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = box(size)
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
