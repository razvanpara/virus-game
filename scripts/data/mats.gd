class_name Mats
## Shared material and mesh caches. Everything visual asks here, so identical
## surfaces share one resource and can be batched by the renderer.

const FACADE := preload("res://shaders/facade.gdshader")
const GROUND := preload("res://shaders/ground.gdshader")

const DETAIL := preload("res://shaders/detail.gdshader")
const PAINT := preload("res://shaders/paint.gdshader")

static var _paint := {}
static var _detail: ShaderMaterial
static var _living: ShaderMaterial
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


## For the imported models: colours come from the mesh and from slot1 to slot5 on
## each instance, so every person shares one material and every car another.
static func paint(gloss := 0.0) -> ShaderMaterial:
	if not _paint.has(gloss):
		var m := ShaderMaterial.new()
		m.shader = PAINT
		m.set_shader_parameter("gloss", gloss)
		_paint[gloss] = m
	return _paint[gloss]


## paint(), but people and animals can still be made out in the dark.
static func living() -> ShaderMaterial:
	if _living == null:
		_living = paint().duplicate()
		_living.set_shader_parameter("lift", 1.0)
	return _living


static func detail() -> ShaderMaterial:
	if _detail == null:
		_detail = ShaderMaterial.new()
		_detail.shader = DETAIL
	return _detail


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


## Boxes get softened edges unless they are thin.
static func box(size: Vector3) -> Mesh:
	if not _boxes.has(size):
		if minf(size.x, minf(size.y, size.z)) >= 0.25:
			_boxes[size] = Kit.soft_box(size)
		else:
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
