class_name City
extends Node3D
## Builds Sarnov from code: the shared ground, rivers and bridges, the Hill, and
## (through quarter_*.gd) the other three quarters and the island. Geometry,
## colliders, the navigation mesh, doors, lamps and the named places every
## other system refers to. +X is east, +Z is south, one unit is one metre.

## Four quarters around a confluence. Rivers are 44 m wide. Road positions are
## relative to the quarter's centre; index 1 is always 0 so the bridges line up.
## `reach`: how loudly an incident here echoes through the whole city.
const QUARTERS := [
	{"id": "hill", "name": "The Hill", "c": Vector3(0, 0, 0), "xs": [-80.0, 0.0, 80.0], "zs": [-70.0, 0.0, 70.0], "rect": Rect2(-114, -102, 221, 204), "reach": 1.0},
	{"id": "blocks", "name": "The Blocks", "c": Vector3(258, 0, 0), "xs": [-80.0, 0.0, 72.0], "zs": [-64.0, 0.0, 56.0], "rect": Rect2(151, -102, 221, 204), "reach": 0.7},
	{"id": "zavod", "name": "Zavod", "c": Vector3(258, 0, 248), "xs": [-80.0, 0.0, 60.0], "zs": [-62.0, 0.0, 74.0], "rect": Rect2(151, 146, 221, 204), "reach": 0.8},
	{"id": "port", "name": "The Port", "c": Vector3(0, 0, 248), "xs": [-70.0, 0.0, 80.0], "zs": [-70.0, 0.0, 50.0], "rect": Rect2(-114, 146, 221, 204), "reach": 1.5},
]
const ISLAND := Rect2(112, 107, 34, 34)
const CAUSEWAY := Rect2(102, 137, 15, 14)
## rect, true when it runs east-west, true when cars may use it
const BRIDGES := [
	[Rect2(107, -7, 44, 14), true, true], [Rect2(-7, 102, 14, 44), false, true],
	[Rect2(251, 102, 14, 44), false, true], [Rect2(107, 241, 44, 14), true, true],
	[Rect2(107, -72.5, 44, 5), true, false], [Rect2(107, 315.5, 44, 5), true, false],
]
const BASE := Vector3(-300, 0, 0)     ## the basement lives far off the street map
const WALL_LOW := 1.35                ## height of the cutaway walls inside buildings

var places := {}
var buildings: Array[Dictionary] = []  ## {rect, height, meshes, inside}
var doors: Array[Door] = []
var grates: Array[Vector3] = []
var _grate_t := 0.0
var _route := NavigationPathQueryParameters3D.new()
var _found := NavigationPathQueryResult3D.new()
var lamps: Array[OmniLight3D] = []
var seals: Array[Seal] = []
var causeway_gate: StaticBody3D
var portals: Array[Dictionary] = []
var floors: Array[Rect2] = []          ## off-map interiors that need navmesh
var gate_boom: Node3D
var gate_broken := false
var lab_door: Door

var _world: StaticBody3D
var _source := NavigationMeshSourceGeometryData3D.new()
var _region: NavigationRegion3D
var _rng := RandomNumberGenerator.new()
var _los := PhysicsRayQueryParameters3D.new()


func build() -> void:
	_rng.seed = 31
	Game.city = self
	_world = StaticBody3D.new()   # enters the tree when complete, so the body is built once
	_world.collision_layer = 1
	_world.collision_mask = 0
	_los.collision_mask = 1 | 8
	_ground()
	_campus()
	_hospital()
	_southwest()
	_southeast()
	_outskirts()
	_basement()
	_street_furniture()
	_define_places()
	QuarterBlocks.build(self)
	QuarterZavod.build(self)
	QuarterPort.build(self)
	Confluence.build(self)
	_dress_buildings()
	add_child(_world)
	_bake()
	_make_portals()


## ------------------------------------------------------------------ queries

func clear_line(a: Vector3, b: Vector3) -> bool:
	_los.from = Vector3(a.x, 1.3, a.z)
	_los.to = Vector3(b.x, 1.3, b.z)
	if _los.from.distance_squared_to(_los.to) < 0.01:
		return true
	return get_world_3d().direct_space_state.intersect_ray(_los).is_empty()


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	_route.map = get_world_3d().navigation_map
	_route.start_position = from
	_route.target_position = to
	_route.path_search_max_polygons = 0   # the default gives up after 4096, and the city has more
	NavigationServer3D.query_path(_route, _found)
	return _found.path


func snap(pos: Vector3) -> Vector3:
	var p := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, pos)
	return Vector3(p.x, 0, p.z)


func in_basement(pos: Vector3) -> bool:
	return pos.x < -200.0


func inside_building(pos: Vector3) -> bool:
	for b in buildings:
		if b.inside and b.rect.has_point(Vector2(pos.x, pos.z)):
			return true
	return in_basement(pos)


func is_freezing(pos: Vector3) -> bool:
	return Rect2(270, 198, 36, 30).has_point(Vector2(pos.x, pos.z))   # the Cold Store


func on_campus(pos: Vector3) -> bool:
	return pos.x > -72 and pos.x < -8 and pos.z > -62 and pos.z < -8.5


## Pavement corners: six by six per quarter, two per road on each axis.
func walk_node(i: int, j: int, q := 0) -> Vector3:
	var d: Dictionary = QUARTERS[q]
	return d.c + Vector3(d.xs[i / 2] + (6.5 if i % 2 else -6.5), 0, d.zs[j / 2] + (6.5 if j % 2 else -6.5))


## Index into QUARTERS. The island counts as the Port, interiors as the
## quarter their door is in.
func quarter_at(pos: Vector3) -> int:
	if in_basement(pos):
		for p in portals:
			if p.inside.distance_to(pos) < 36.0:
				return quarter_at(p.outside)
		return 0
	if ISLAND.has_point(Vector2(pos.x, pos.z)):
		return 3
	return (0 if pos.z < 124.0 else 3) if pos.x < 129.0 else (1 if pos.z < 124.0 else 2)


func checkpoint_sites(q := 0) -> Array[Vector3]:
	var d: Dictionary = QUARTERS[q]
	return [d.c + Vector3(d.xs[1], 0, (d.zs[0] + d.zs[1]) / 2.0), d.c + Vector3((d.xs[1] + d.xs[2]) / 2.0, 0, d.zs[1]), d.c + Vector3(d.xs[1], 0, (d.zs[1] + d.zs[2]) / 2.0)]


## ------------------------------------------------------------- build helpers

func _solid(x1: float, z1: float, x2: float, z2: float, h := 3.0) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(absf(x2 - x1), h, absf(z2 - z1))
	c.shape = b
	c.position = Vector3((x1 + x2) / 2, h / 2, (z1 + z2) / 2)
	_world.add_child(c)
	# Anything thinner than two navmesh cells could slip between cell centres.
	var px := maxf(0.0, 0.52 - absf(x2 - x1)) / 2.0
	var pz := maxf(0.0, 0.52 - absf(z2 - z1)) / 2.0
	var ax := minf(x1, x2) - px
	var bx := maxf(x1, x2) + px
	var az := minf(z1, z2) - pz
	var bz := maxf(z1, z2) + pz
	_source.add_projected_obstruction(PackedVector3Array([
		Vector3(ax, 0, az), Vector3(bx, 0, az), Vector3(bx, 0, bz), Vector3(ax, 0, bz)]), -0.5, 3.0, false)


func _slab(x1: float, z1: float, x2: float, z2: float, y: float, mat: Material) -> MeshInstance3D:
	var m := Mats.add_box(self, Vector3((x1 + x2) / 2, y - 0.05, (z1 + z2) / 2), Vector3(absf(x2 - x1), 0.1, absf(z2 - z1)), mat)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _prop(pos: Vector3, size: Vector3, c: Color, collide := true) -> MeshInstance3D:
	var m := Mats.add_box(self, pos + Vector3(0, size.y / 2, 0), size, Mats.solid(c))
	if collide:
		_solid(pos.x - size.x / 2, pos.z - size.z / 2, pos.x + size.x / 2, pos.z + size.z / 2, size.y)   # low props do not block sight
	return m


## Puts a Kit mesh where a _prop of `size` would stand, with the same collision.
func _thing(pos: Vector3, size: Vector3, mesh: Mesh, yaw := 0.0, collide := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Mats.paint()
	m.position = pos
	m.rotation.y = yaw
	add_child(m)
	if collide:
		_solid(pos.x - size.x / 2, pos.z - size.z / 2, pos.x + size.x / 2, pos.z + size.z / 2, size.y)
	return m


## A piece from assets/furniture, solid over `size`. Models are built to stand in exactly that space.
func _furnish(piece: String, pos: Vector3, size := Vector3.ZERO, yaw := 0.0) -> MeshInstance3D:
	return _thing(pos, size, load("res://assets/furniture/%s.res" % piece), yaw, size != Vector3.ZERO)


## `flats` have balconies; anything else has pilasters.
func _block(x1: float, z1: float, x2: float, z2: float, h: float, c: Color, lit := 0.3, flats := true) -> void:
	var m := Mats.add_box(self, Vector3((x1 + x2) / 2, h / 2, (z1 + z2) / 2), Vector3(x2 - x1, h, z2 - z1), Mats.facade(c, true, lit))
	_solid(x1, z1, x2, z2)
	buildings.append({"rect": Rect2(x1, z1, x2 - x1, z2 - z1), "height": h, "meshes": [m], "inside": false, "stump": true, "fade": 1.0, "colour": c, "flats": flats and h > 13.0})
	m.set_instance_shader_parameter("stump", 1.1)


## Splits a wall into solid pieces around `gaps` ([centre, width] along the wall).
func _segments(a: float, b: float, gaps: Array) -> Array:
	var out := []
	var at := a
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(p, q): return p[0] < q[0])
	for g in sorted:
		out.append([at, g[0] - g[1] / 2.0])
		at = g[0] + g[1] / 2.0
	out.append([at, b])
	return out.filter(func(s): return s[1] - s[0] > 0.01)


func _inner(along_x: bool, fixed: float, a: float, b: float, gaps: Array, c := Color("8b9296")) -> void:
	for s in _segments(a, b, gaps):
		var mid: float = (s[0] + s[1]) / 2.0
		var length: float = s[1] - s[0]
		if along_x:
			Mats.add_box(self, Vector3(mid, WALL_LOW / 2, fixed), Vector3(length, WALL_LOW, 0.2), Mats.solid(c))
			_solid(s[0], fixed - 0.1, s[1], fixed + 0.1)
		else:
			Mats.add_box(self, Vector3(fixed, WALL_LOW / 2, mid), Vector3(0.2, WALL_LOW, length), Mats.solid(c))
			_solid(fixed - 0.1, s[0], fixed + 0.1, s[1])


## An enterable building. Low walls always show; the upper shell and roof fade
## when the player is inside. gaps: {"n"|"s"|"e"|"w": [[centre, width]...]}
func _enterable(x1: float, z1: float, x2: float, z2: float, h: float, c: Color, gaps: Dictionary, floor_c: Color, lit := 0.35) -> void:
	_slab(x1, z1, x2, z2, 0.07, Mats.solid(floor_c, 0.5))
	var mat := Mats.facade(c, true, lit)
	var shell: Array = []
	for side in ["n", "s", "e", "w"]:
		var along_x: bool = side in ["n", "s"]
		var fixed: float = {"n": z1, "s": z2, "e": x2, "w": x1}[side]
		var g: Array = gaps.get(side, [])
		for s in _segments(x1 if along_x else z1, x2 if along_x else z2, g):
			var mid: float = (s[0] + s[1]) / 2.0
			var length: float = s[1] - s[0]
			var low := Vector3(mid, WALL_LOW / 2, fixed) if along_x else Vector3(fixed, WALL_LOW / 2, mid)
			var size := Vector3(length, WALL_LOW, 0.3) if along_x else Vector3(0.3, WALL_LOW, length)
			Mats.add_box(self, low, size, mat)
			var up := low
			up.y = (WALL_LOW + h) / 2
			size.y = h - WALL_LOW
			shell.append(Mats.add_box(self, up, size, mat))
			if along_x:
				_solid(s[0], fixed - 0.15, s[1], fixed + 0.15)
			else:
				_solid(fixed - 0.15, s[0], fixed + 0.15, s[1])
		for o in g:
			var pos := Vector3(o[0], (2.4 + h) / 2, fixed) if along_x else Vector3(fixed, (2.4 + h) / 2, o[0])
			shell.append(Mats.add_box(self, pos, Vector3(o[1], h - 2.4, 0.3) if along_x else Vector3(0.3, h - 2.4, o[1]), mat))
	shell.append(Mats.add_box(self, Vector3((x1 + x2) / 2, h, (z1 + z2) / 2), Vector3(x2 - x1 + 0.4, 0.3, z2 - z1 + 0.4), mat))
	buildings.append({"rect": Rect2(x1, z1, x2 - x1, z2 - z1), "height": h, "meshes": shell, "inside": true, "fade": 1.0, "colour": c, "flats": false})


## Once every sign is up: hang the balconies, ledges and roof clutter around them.
func _dress_buildings() -> void:
	var signs := []
	for l in get_children():
		if l is Label3D:
			signs.append(l)
	for b in buildings:
		if not b.has("colour"):
			continue
		var r: Rect2 = b.rect
		var keep := []
		for l: Label3D in signs:
			var half: float = l.text.length() * l.font_size * l.pixel_size * 0.3
			var p := l.position
			if p.x > r.position.x - 2.0 and p.x < r.end.x + 2.0 and absf(p.z - r.end.y) < 2.5:
				keep.append([true, p.x, p.y, half])
			if p.z > r.position.y - 2.0 and p.z < r.end.y + 2.0 and absf(p.x - r.end.x) < 2.5:
				keep.append([false, p.z, p.y, half])
		var m := MeshInstance3D.new()
		m.mesh = Kit.facade(r, b.height, b.colour, b.flats, keep)
		m.material_override = Mats.detail()
		add_child(m)
		if b.has("stump"):
			m.set_instance_shader_parameter("stump", 1.1)
		b.meshes.append(m)
		for w: MeshInstance3D in b.meshes:
			w.set_instance_shader_parameter("rect", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
			w.set_instance_shader_parameter("top", b.height)


func _door(pos: Vector3, width: float, along_x: bool, tags: Array, label: String) -> Door:
	var d := Door.new()
	d.position = pos
	add_child(d)
	d.setup(width, along_x, tags, label)
	doors.append(d)
	return d


func _light(pos: Vector3, c: Color, energy: float, range_: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = energy
	l.omni_range = range_
	l.omni_attenuation = 1.3
	l.distance_fade_enabled = true
	l.distance_fade_begin = 55.0
	l.distance_fade_length = 15.0
	add_child(l)
	return l


func _lamp(x: float, z: float, toward: Vector2) -> void:
	_thing(Vector3(x, 0, z), Vector3.ZERO, Kit.lamp(), atan2(toward.x, toward.y), false)
	_post(x, z)
	var l := _light(Vector3(x + toward.x * 1.3, 4.7, z + toward.y * 1.3), Color("ff9a3d"), 3.6, 15.0)
	l.omni_attenuation = 0.6   # wide pools rather than hot spots
	lamps.append(l)


## Collision for a thin upright. Low, so it never blocks sight.
func _post(x: float, z: float, r := 0.08) -> void:
	_solid(x - r, z - r, x + r, z + r, 1.2)


func _sign(text: String, pos: Vector3, c: Color, size := 64, yaw := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.014
	l.modulate = c
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.position = pos
	l.rotation.y = yaw
	l.double_sided = false
	add_child(l)
	return l


func _tree(x: float, z: float) -> void:
	var s := _rng.randf_range(0.8, 1.3)
	var kind := _rng.randi() % Kit.TREES.size()
	var m := _thing(Vector3(x, 0, z), Vector3.ZERO, load("res://assets/world/%s.res" % Kit.TREES[kind]), _rng.randf() * TAU, false)
	m.scale = Vector3.ONE * s
	for i in 8:
		_rng.randf()   # keeps every later random placement where it was
	_solid(x - 0.2, z - 0.2, x + 0.2, z + 0.2)


## Opens to the south, or to the east when not along_x; `flip` turns it round.
func _bench(x: float, z: float, along_x := true, flip := false) -> void:
	var s := Vector3(1.8, 0.12, 0.5) if along_x else Vector3(0.5, 0.12, 1.8)
	_thing(Vector3(x, 0, z), Vector3.ZERO, load("res://assets/world/bench.res"), (0.0 if along_x else PI / 2.0) + (PI if flip else 0.0), false)
	_solid(x - s.x / 2, z - s.z / 2, x + s.x / 2, z + s.z / 2, 0.6)


## ------------------------------------------------------------------ districts

func _ground() -> void:
	var dirt := Mats.ground(Color("3a3e40"), 0.72)
	var bank := Mats.solid(Color("55595c"))
	_slab(-260, -260, 107, 102, 0.0, dirt)
	_slab(151, -260, 560, 102, 0.0, dirt)
	_slab(151, 146, 560, 540, 0.0, dirt)
	_slab(-260, 146, 107, 540, 0.0, dirt)
	_slab(-260, -260, 560, 540, -0.6, Mats.solid(Color("1c2a30"), 0.12))
	for i in 90:   # drifting ice on the half-frozen rivers
		var across := _rng.randf_range(4, 40)
		var along := _rng.randf_range(-105, 350)
		var p := Vector3(107 + across, -0.52, along) if i % 2 else Vector3(along, -0.52, 102 + across)
		var ice := Mats.add_box(self, p, Vector3(_rng.randf_range(3, 9), 0.1, _rng.randf_range(3, 9)), Mats.solid(Color("8fa3ad"), 0.3))
		ice.rotation.y = _rng.randf() * TAU
	for q in QUARTERS:
		_roads(q)
	# Embankments: a wall along every river edge, open where a bridge lands.
	for x in [107.0, 151.0]:
		_bank(false, x, -104, 102, [[0.0, 14.0], [-70.0, 5.0]], bank)
		_bank(false, x, 146.0 if x > 120 else 151.0, 352, [[248.0, 14.0], [318.0, 5.0]], bank)
	for z in [102.0, 146.0]:
		_bank(true, z, -116, 107.0 if z < 120 else 102.0, [[0.0, 14.0]], bank)
		_bank(true, z, 151, 374, [[258.0, 14.0]], bank)
	# The end of the world.
	for r in [[-116, -104, -114, 352], [372, -104, 374, 352], [-116, -104, 374, -102], [-116, 350, 374, 352]]:
		_solid(r[0], r[1], r[2], r[3], 6)
	for b in BRIDGES:
		_bridge(b[0], b[1], b[2])
	var greys := [Color("6a6f70"), Color("5d6668"), Color("746e64"), Color("586064")]
	for k in range(-100, 351, 38):   # more panel blocks in the fog, so the city does not end
		for side in [[-150.0, k], [402.0, k], [k * 1.1, -138.0], [k * 1.1, 386.0]]:
			Mats.add_box(self, Vector3(side[0], 14, side[1]), Vector3(14, 28, 22), Mats.facade(greys[absi(k) % 4], true, 0.25))


func _bank(along_x: bool, fixed: float, a: float, b: float, gaps: Array, mat: Material) -> void:
	for s in _segments(a, b, gaps.filter(func(g): return g[0] > a and g[0] < b)):
		var mid: float = (s[0] + s[1]) / 2.0
		var length: float = s[1] - s[0]
		if along_x:
			Mats.add_box(self, Vector3(mid, 0, fixed), Vector3(length, 1.3, 0.8), mat)
			_solid(s[0], fixed - 0.4, s[1], fixed + 0.4, 1.0)
		else:
			Mats.add_box(self, Vector3(fixed, 0, mid), Vector3(0.8, 1.3, length), mat)
			_solid(fixed - 0.4, s[0], fixed + 0.4, s[1], 1.0)


func _bridge(r: Rect2, along_x: bool, cars: bool) -> void:
	var walk := Mats.ground(Color("4d5154"), 0.4)
	_slab(r.position.x - 0.5, r.position.y, r.end.x + 0.5, r.end.y, 0.03, walk)
	if cars:
		var road := Mats.ground(Color("1d2023"), 0.2)
		if along_x:
			_slab(r.position.x - 23, r.position.y + 2, r.end.x + 23, r.end.y - 2, 0.04, road)
		else:
			_slab(r.position.x + 2, r.position.y - 27, r.end.x - 2, r.end.y + 27, 0.04, road)
	var steel := Mats.solid(Color("4c5257"))
	for side in [0, 1]:
		if along_x:
			var z := r.position.y if side == 0 else r.end.y
			_solid(r.position.x, z - 0.2, r.end.x, z + 0.2, 1.1)
			Mats.add_box(self, Vector3(r.get_center().x, 0.5, z), Vector3(r.size.x, 1.0, 0.25), steel)
			if cars:
				for x in [r.position.x + 6, r.end.x - 6]:
					Mats.add_box(self, Vector3(x, 3, z), Vector3(0.8, 6, 0.8), steel)
		else:
			var x := r.position.x if side == 0 else r.end.x
			_solid(x - 0.2, r.position.y, x + 0.2, r.end.y, 1.1)
			Mats.add_box(self, Vector3(x, 0.5, r.get_center().y), Vector3(0.25, 1.0, r.size.y), steel)
			if cars:
				for z in [r.position.y + 6, r.end.y - 6]:
					Mats.add_box(self, Vector3(x, 3, z), Vector3(0.8, 6, 0.8), steel)
	var c := r.get_center()
	for k in [-0.36, 0.0, 0.36]:
		_light(Vector3(c.x + (r.size.x * k if along_x else 0.0), 4.5, c.y + (0.0 if along_x else r.size.y * k)), Color("ffb06a"), 3.0, 16)
	var seal := Seal.new()
	seal.position = Vector3(c.x, 0, c.y)
	add_child(seal)
	seal.setup(r.size.y if along_x else r.size.x, along_x)
	seals.append(seal)


func _roads(q: Dictionary) -> void:
	var c: Vector3 = q.c
	var walk := Mats.ground(Color("4d5154"), 0.45)
	var road := Mats.ground(Color("1d2023"), 0.27)
	var paint := Mats.solid(Color("8b8f8a"))
	var x0: float = c.x + q.xs[0]
	var x2: float = c.x + q.xs[2]
	var z0: float = c.z + q.zs[0]
	var z2: float = c.z + q.zs[2]
	for x in q.xs:
		_slab(c.x + x - 8, z0 - 8, c.x + x + 8, z2 + 8, 0.02, walk)
		_slab(c.x + x - 5, z0 - 5, c.x + x + 5, z2 + 5, 0.035, road)
	for z in q.zs:
		_slab(x0 - 8, c.z + z - 8, x2 + 8, c.z + z + 8, 0.025, walk)
		_slab(x0 - 5, c.z + z - 5, x2 + 5, c.z + z + 5, 0.04, road)
	for x in q.xs:   # lane markings, not across junctions
		var at := z0 + 9
		while at < z2 - 8:
			if q.zs.all(func(z): return absf(at - c.z - z) > 8.5):
				_slab(c.x + x - 0.08, at - 1, c.x + x + 0.08, at + 1, 0.05, paint)
			at += 5.0
	for z in q.zs:
		var at := x0 + 9
		while at < x2 - 8:
			if q.xs.all(func(x): return absf(at - c.x - x) > 8.5):
				_slab(at - 1, c.z + z - 0.08, at + 1, c.z + z + 0.08, 0.05, paint)
			at += 5.0
	for xi in 3:   # crosswalks
		for zi in 3:
			var x: float = c.x + q.xs[xi]
			var z: float = c.z + q.zs[zi]
			for k in range(-4, 5):
				for side in [-6.4, 6.4]:
					if not (xi == 0 and side < 0) and not (xi == 2 and side > 0):
						_slab(x + side - 0.9, z + k - 0.25, x + side + 0.9, z + k + 0.25, 0.052, paint)
					if not (zi == 0 and side < 0) and not (zi == 2 and side > 0):
						_slab(x + k - 0.25, z + side - 0.9, x + k + 0.25, z + side + 0.9, 0.052, paint)


func _campus() -> void:
	_slab(-72, -62, -8, -8.5, 0.045, Mats.ground(Color("2a2e31"), 0.3))
	for s in [[-71.5, -61.5, -71.2, -8.8], [-8.8, -61.5, -8.5, -8.8], [-71.5, -61.5, -8.5, -61.2], [-71.5, -8.8, -44.5, -8.5], [-35.5, -8.8, -34.6, -8.5], [-32.8, -8.8, -8.5, -8.5]]:
		_solid(s[0], s[1], s[2], s[3])
		Mats.add_box(self, Vector3((s[0] + s[2]) / 2, 0.7, (s[1] + s[3]) / 2), Vector3(maxf(s[2] - s[0], 0.15), 1.4, maxf(s[3] - s[1], 0.15)), Mats.solid(Color("5a666c")))
	# Vehicle gate: a boom a fast car can break.
	gate_boom = Node3D.new()
	gate_boom.position = Vector3(-44.5, 1.0, -8.65)
	add_child(gate_boom)
	Mats.add_box(gate_boom, Vector3(4.5, 0, 0), Vector3(9.0, 0.16, 0.16), Mats.solid(Color("d2523a")))
	_thing(Vector3(-49, 0, -11), Vector3(2.4, 2.6, 2.4), Kit.kiosk(Vector3(2.4, 2.6, 2.4), Color("6a7880")))
	_enterable(-62, -54, -18, -26, 15, Color("71858f"), {"s": [[-40.0, 2.6]]}, Color("7f878b"), 0.18)
	_sign("MERIDIAN BIOSCIENCES", Vector3(-40, 5.2, -25.7), Color("9fe8d8"), 110)
	_sign("Caring, professionally.", Vector3(-40, 3.6, -25.7), Color("cfdad8"), 48)
	_door(Vector3(-40, 0, -26), 2.6, true, ["staff"], "Meridian front door: staff badge")
	_inner(false, -50, -54, -26, [[-31.0, 1.8], [-45.0, 1.8]])
	_inner(true, -37, -62, -50, [])
	_door(Vector3(-50, 0, -31), 1.8, false, [], "Guard room")
	_door(Vector3(-50, 0, -45), 1.8, false, ["staff"], "Lockers: staff badge")
	_inner(true, -42, -46, -18, [[-34.0, 2.0]])
	_inner(false, -46, -54, -42, [])
	lab_door = _door(Vector3(-34, 0, -42), 2.0, true, ["lab"], "Lab floor: science clearance")
	_inner(false, -30, -38, -26, [[-32.0, 1.8]])
	_inner(true, -38, -30, -18, [])
	# Guard room, lockers, office, lobby
	_furnish("desk_guard", Vector3(-59.6, 0, -28), Vector3(1, 0.8, 2.6), PI / 2.0)
	_furnish("chair_office", Vector3(-57.9, 0, -29), Vector3.ZERO, PI / 2.0)
	_furnish("coat_rack", Vector3(-61.3, 0, -30.6))
	for i in 7:
		_furnish("lockers", Vector3(-61.4, 0, -52.6 + i * 1.5), Vector3(0.7, 1.9, 1.2), PI / 2.0)
	Mats.add_box(self, Vector3(-61.0, 1.2, -46.6), Vector3(0.06, 0.4, 0.4), Mats.glow(Color("ffd27a"), 1.0))
	_furnish("bench_locker", Vector3(-55, 0, -49), Vector3(3, 0.5, 0.7))
	_furnish("desk_3", Vector3(-24, 0, -30.4), Vector3(3, 0.8, 1.2), PI)
	_furnish("vending", Vector3(-44, 0, -41.4), Vector3(1.4, 1.7, 0.7))
	_furnish("reception_4", Vector3(-37, 0, -34), Vector3(4, 1.0, 1.2))
	_furnish("plant", Vector3(-48, 0, -28), Vector3(0.9, 1.1, 0.9))
	# Lab
	for x in [-42.0, -26.0]:
		_furnish("bench_lab", Vector3(x, 0, -48), Vector3(4, 0.9, 1.4))
	_furnish("console", Vector3(-32, 0, -53), Vector3(3.2, 1.2, 0.8))
	for z in [-52.0, -49.5]:
		_furnish("tank", Vector3(-19.4, 0, z), Vector3(1.6, 2.2, 1.6))
	_light(Vector3(-56, 3, -31), Color("8fb7d6"), 1.6, 9)
	_light(Vector3(-56, 3, -46), Color("c4d2d8"), 1.6, 9)
	_light(Vector3(-41, 3.2, -33), Color("dce8ea"), 2.2, 13)
	_light(Vector3(-24, 3, -32), Color("ffdba8"), 1.8, 9)
	_light(Vector3(-32, 3.2, -48), Color("7cf0ae"), 2.6, 14)
	_light(Vector3(-40, 3.4, -23), Color("a8f0e0"), 2.0, 9)
	for x in [-60.0, -20.0]:
		_lamp(x, -11, Vector2(0, -1))


func _hospital() -> void:
	_slab(8, -62, 72, -8, 0.045, Mats.ground(Color("34383a"), 0.5))
	_enterable(16, -54, 60, -26, 18, Color("8d9088"), {"s": [[38.0, 2.6]]}, Color("8f9a94"), 0.5)
	_sign("VEL UNIVERSITY HOSPITAL", Vector3(38, 5.4, -25.7), Color("ff8c7a"), 100)
	var front := _door(Vector3(38, 0, -26), 2.6, true, [], "Hospital: restricted, medical staff only")
	front.hospital_entry = true
	_inner(true, -40, 16, 60, [[24.0, 1.8], [40.0, 1.8], [54.0, 1.8]])
	_inner(false, 32, -54, -40, [])
	_inner(false, 48, -54, -40, [])
	_door(Vector3(24, 0, -40), 1.8, true, [], "Ward")
	_door(Vector3(40, 0, -40), 1.8, true, ["medical"], "Operating room: medical staff")
	_door(Vector3(54, 0, -40), 1.8, true, ["medical", "police"], "Archive: medical staff or police")
	for x in [19.0, 23.0, 27.0]:
		_furnish("bed_hospital", Vector3(x, 0, -51.8), Vector3(1.2, 0.55, 2.4))
	_furnish("table_operating", Vector3(40, 0, -49), Vector3(1.0, 0.9, 2.4))
	_furnish("lamp_surgical", Vector3(39.1, 0, -50.4))
	_furnish("trolley", Vector3(38.6, 0, -48.4))
	for z in [-52.5, -49.5, -46.5]:
		_furnish("shelf_files", Vector3(50, 0, z), Vector3(2, 1.8, 0.7))
	_furnish("desk_archive", Vector3(56, 0, -53), Vector3(3, 0.8, 1))
	_furnish("reception_5", Vector3(38, 0, -34), Vector3(5, 1.1, 1.2))
	for x in [20.0, 23.0, 26.0, 52.0, 55.0]:
		_bench(x, -28.5)
	_bench(50.6, -39.3)   # outside the archive: people wait here for a neurologist
	_light(Vector3(24, 3, -47), Color("bcd6e0"), 1.5, 11)
	_light(Vector3(40, 3, -48), Color("e8fff8"), 3.2, 10)
	_light(Vector3(54, 3, -47), Color("aebfc4"), 1.4, 9)
	_light(Vector3(26, 3.2, -33), Color("e8efe8"), 2.0, 12)
	_light(Vector3(48, 3.2, -33), Color("e8efe8"), 2.0, 12)
	_light(Vector3(38, 3.4, -23), Color("ff9a84"), 2.0, 9)
	_block(63, -60, 71, -30, 20, Color("6f6a62"))
	for p in [[12, -20], [12, -34], [12, -50], [66, -20], [64, -12]]:
		_tree(p[0], p[1])


func _southwest() -> void:
	_slab(-72, 8, -8, 62, 0.045, Mats.ground(Color("3d4040"), 0.55))
	# Opera House: a landmark that has been about to reopen since 1987.
	_block(-68, 12, -42, 33, 16, Color("7d705e"), 0.03, false)
	Mats.add_box(self, Vector3(-55, 17.5, 22), Vector3(16, 3.4, 13), Mats.solid(Color("5f7a68")))
	for i in 6:
		_thing(Vector3(-65 + i * 4, 0, 36), Vector3(1.1, 9, 1.1), Kit.column(9, 1.1))
	Mats.add_box(self, Vector3(-55, 9.4, 34.8), Vector3(24, 1, 4), Mats.solid(Color("8c7f6a")))
	_slab(-68, 33, -42, 38.6, 0.16, Mats.solid(Color("807868")))
	_sign("OPERA: CLOSED FOR RENOVATION", Vector3(-55, 10.9, 37.2), Color("e6d3a0"), 80)
	# Bar
	_enterable(-32, 12, -12, 28, 6.5, Color("6b4a3a"), {"n": [[-22.0, 2.2]]}, Color("5a4231"), 0.6)
	_door(Vector3(-22, 0, 12), 2.2, true, [], "Bar")
	buildings.back()["extra"] = [_sign("ZLATÁ KRYSA", Vector3(-15, 7.6, 25), Color("ffb84a"), 96, PI / 4)]   # the camera never sees north faces
	_furnish("bar_12", Vector3(-22, 0, 25), Vector3(12, 1.1, 0.9))
	for x in [-29.0, -25.0, -18.0, -15.0]:
		_furnish("table_bar", Vector3(x, 0, 17.5), Vector3(1.2, 0.75, 1.2))
	_furnish("backbar_12", Vector3(-22, 0, 27.6))
	_light(Vector3(-27, 3, 19), Color("ff9d4a"), 2.4, 10)
	_light(Vector3(-17, 3, 21), Color("ff8a3a"), 2.4, 10)
	_light(Vector3(-22, 3.2, 9.5), Color("ffb84a"), 1.8, 7)
	_block(-32, 33, -12, 41, 21, Color("66706f"))
	# Square with the monument nobody can explain
	_slab(-68, 42, -12, 61, 0.07, Mats.ground(Color("575a5a"), 0.4))
	_prop(Vector3(-42, 0, 51), Vector3(5, 1.2, 5), Color("6b6e6e"))
	var m := Mats.add_box(self, Vector3(-42, 6, 51), Vector3(1.6, 10, 1.6), Mats.solid(Color("7c8080")))
	m.rotation = Vector3(0.08, 0.7, 0.1)
	var ring := Mats.add_box(self, Vector3(-42, 9, 51), Vector3(6, 0.7, 0.7), Mats.solid(Color("8f5f3a"), 0.4))
	ring.rotation = Vector3(0, 0.5, 0.5)
	for p in [[-52, 46], [-34, 46], [-52, 57], [-34, 57]]:
		_bench(p[0], p[1])
	for p in [[-64, 45], [-64, 52], [-64, 59], [-58, 59], [-26, 45], [-28, 60], [-46, 60]]:
		_tree(p[0], p[1])
	_thing(Vector3(-18, 0, 55), Vector3(4, 2.7, 3), Kit.kiosk(Vector3(4, 2.7, 3), Color("4a7f7a")))
	Mats.add_box(self, Vector3(-20.1, 1.6, 55), Vector3(0.1, 0.9, 2.2), Mats.glow(Color("ffd08a"), 1.4))
	_sign("KIOSK", Vector3(-17.5, 3.3, 56.6), Color("ffe0a0"), 60, PI / 4)
	_light(Vector3(-22, 2.6, 55), Color("ffc47a"), 2.0, 7)
	_lamp(-47, 51, Vector2(1, 0))
	_lamp(-37, 51, Vector2(-1, 0))


func _southeast() -> void:
	_slab(8, 8, 72, 62, 0.045, Mats.ground(Color("383c3d"), 0.5))
	# Petrol station
	_slab(36, 10, 70, 27, 0.06, Mats.ground(Color("2d3032"), 0.18))
	var canopy := Mats.add_box(self, Vector3(49, 5, 18), Vector3(16, 0.6, 11), Mats.facade(Color("b8c4c0"), false))
	var trim := Mats.add_box(self, Vector3(49, 5, 18), Vector3(16.3, 0.35, 11.3), Mats.glow(Color("ff5a3c"), 1.4))
	buildings.append({"rect": Rect2(41, 12.5, 16, 11), "height": 5.4, "meshes": [canopy], "extra": [trim], "inside": false, "canopy": true, "fade": 1.0})
	for x in [45.0, 53.0]:
		_thing(Vector3(x, 0, 18), Vector3(0.9, 1.7, 1.6), Kit.pump())
		_thing(Vector3(x, 0, 21.8), Vector3(0.4, 5, 0.4), Kit.column(5, 0.4))
	_block(60, 13, 70, 25, 4.5, Color("a39a86"), 0.95)
	_sign("DRUŽBA PETROL", Vector3(65, 5.6, 25), Color("ff7a5a"), 90, PI / 4)
	_light(Vector3(45, 4.3, 17), Color("fff0d8"), 3.2, 11)
	_light(Vector3(54, 4.3, 18), Color("fff0d8"), 3.2, 11)
	# Payphone
	_thing(Vector3(28, 0, 10.6), Vector3(1.0, 2.3, 0.8), Kit.payphone())
	Mats.add_box(self, Vector3(28, 1.4, 10.15), Vector3(0.6, 0.8, 0.06), Mats.glow(Color("9fd0ff"), 1.2))
	_light(Vector3(28, 2.4, 9.2), Color("9fd0ff"), 1.8, 5)
	# Police station
	_enterable(12, 40, 34, 58, 9, Color("5c6675"), {"s": [[22.0, 2.4]]}, Color("6b6f70"), 0.5)
	_door(Vector3(22, 0, 58), 2.4, true, [], "Police station")
	_sign("POLICIJA", Vector3(22, 3.8, 58.4), Color("8fb8ff"), 96)
	_furnish("reception_police", Vector3(22, 0, 51.5), Vector3(6, 1.1, 0.9))
	_furnish("desk_police", Vector3(20, 0, 43.4), Vector3(2.6, 0.8, 1.2))
	_furnish("desk_police", Vector3(26, 0, 43.4), Vector3(2.6, 0.8, 1.2))
	_inner(false, 29, 40, 48, [])
	_inner(true, 48, 29, 34, [[31.5, 1.6]])
	_light(Vector3(19, 3, 47), Color("cfdcea"), 2.0, 12)
	_light(Vector3(28, 3, 54), Color("cfdcea"), 1.6, 10)
	_light(Vector3(22, 3.2, 60.5), Color("8fb8ff"), 2.0, 7)
	_block(42, 34, 70, 44, 24, Color("70695f"))
	_block(56, 48, 70, 60, 18, Color("5f6a6c"))
	_block(10, 14, 23, 30, 15, Color("76705f"))
	for p in [[27, 22], [32, 30], [38, 31], [47, 50], [51, 55], [10, 35]]:
		_tree(p[0], p[1])


func _outskirts() -> void:
	var greys := [Color("6a6f70"), Color("5d6668"), Color("746e64"), Color("586064"), Color("6e6258")]
	var i := 0
	for r in [[-108, -99, -72, -83], [-66, -99, -34, -83], [-28, -99, 2, -84], [10, -99, 44, -83], [52, -99, 84, -83],
			[-111, -78, -92, -44], [-111, -36, -92, -8], [-111, 6, -92, 34], [-111, 42, -92, 76], [-108, 83, -74, 98]]:
		_block(r[0], r[1], r[2], r[3], 20.0 + (i * 7) % 13, greys[i % greys.size()])
		i += 1
	# Park
	for k in 22:
		var p := Vector2(_rng.randf_range(-68, 20), _rng.randf_range(82, 99))
		if absf(p.x) > 9.5:   # keep the bridge approach clear
			_tree(p.x, p.y)
	# Cemetery
	for s in [[28, 80, 48.5, 80.3], [51.5, 80, 78, 80.3], [28, 80, 28.3, 101], [77.7, 80, 78, 101]]:
		_solid(s[0], s[1], s[2], s[3])
		Mats.add_box(self, Vector3((s[0] + s[2]) / 2, 0.6, (s[1] + s[3]) / 2), Vector3(s[2] - s[0], 1.2, s[3] - s[1]), Mats.solid(Color("2d3133")))
	_sign("SARNOV CEMETERY", Vector3(50, 3.2, 80.4), Color("c9cfd2"), 64, PI / 4)
	for gx in range(32, 77, 5):
		for gz in [86, 91, 97]:
			if absi(gx - 50) < 3:
				continue
			var stone := _thing(Vector3(gx, 0, gz), Vector3.ZERO, Kit.gravestone(Vector3(0.8, 0.9 + snappedf(_rng.randf() * 0.5, 0.1), 0.2)), 0.0, false)
			stone.rotation.z = _rng.randf_range(-0.08, 0.08)
			_solid(gx - 0.4, gz - 0.15, gx + 0.4, gz + 0.15)
	_thing(Vector3(64.5, 0, 90), Vector3.ZERO, load("res://assets/world/birch_a.res"), 0.6, false)
	_solid(64.3, 89.8, 64.7, 90.2)
	_bench(62, 93.3, true, true)   # facing the grave
	_light(Vector3(62, 1.2, 92), Color("ffb36b"), 1.4, 5)
	_lamp(50, 83, Vector2(0, 1))
	# Embankment
	for z in range(-70, 90, 13):
		if absi(z) > 10 and z != -70:
			_tree(98, z)
	for z in [-30, 30]:
		_bench(103, z, false)
	# Heating pipes at the foot of the northern blocks
	for x in [-91, -50, -16, 27, 68]:
		_heating(x, -82.1, 26.0)


## Kept low and against a wall: hung over a street, they would hide whoever walks under them.
func _heating(x: float, z: float, length: float) -> void:
	_thing(Vector3(x, 0, z), Vector3(length, 1.0, 1.0), Kit.heating(length))


func _basement() -> void:
	var o := BASE
	var g := Color("3e474a")
	_slab(o.x - 20, -12, o.x + 12, 12, 0.03, Mats.solid(Color("2e3436"), 0.6))
	_inner(true, -12, o.x - 20, o.x + 12, [], g)
	_inner(true, 12, o.x - 20, o.x + 12, [], g)
	_inner(false, o.x - 20, -12, 12, [], g)
	_inner(false, o.x + 12, -12, 12, [], g)
	_inner(false, o.x - 12, -12, -3, [[-6.0, 0.6]], g)
	_inner(true, -3, o.x - 20, o.x + 12, [[o.x + 9.5, 0.6]], g)
	# Cages
	for i in 4:
		_furnish("cages", Vector3(o.x - 18.6 + i * 1.7, 0, -11.2), Vector3(1.3, 0.7, 0.9))
	_light(o + Vector3(-16, 2.6, -8), Color("7fe0a0"), 1.5, 8)
	# Storage corridor, with cover along the north wall
	for p in [[-9.5, -10.8, 1.6], [-5, -10.6, 2.2], [0, -10.8, 1.6], [4.6, -10.6, 2.0], [-3, -4.2, 1.4], [3.2, -4.2, 1.6]]:
		_furnish("crates_%d" % roundi(p[2] * 10), Vector3(o.x + p[0], 0, p[1]), Vector3(p[2], 1.0, 1.2))
	_light(o + Vector3(-6, 2.8, -7.5), Color("c8d6c8"), 1.6, 9)
	_light(o + Vector3(5, 2.8, -7.5), Color("c8d6c8"), 1.4, 9)
	# Boiler room
	for p in [[6, 4, 3.4], [-1, 7, 3.4], [-8, 2.5, 3.0]]:
		_furnish("boiler_%d" % roundi(p[2] * 10), Vector3(o.x + p[0], 0, p[1]), Vector3(p[2], 1.5, p[2]))
	for z in [-2.75, 11.7]:   # along the walls, never across the view
		_thing(Vector3(o.x - 4, 1.15, z), Vector3.ZERO, Kit.pipe(31, 0.14, Color("7a5a48")), 0.0, false)
	_light(o + Vector3(6, 2.4, 7), Color("ff7a3a"), 2.0, 9)
	_light(o + Vector3(-5, 2.4, 7), Color("ff7a3a"), 1.8, 9)
	_light(o + Vector3(-17, 2.4, 9), Color("a0d8ff"), 2.2, 7)
	Mats.add_box(self, o + Vector3(-18.8, 0.5, 9), Vector3(0.9, 1.0, 1.2), Mats.solid(Color("15191b")))
	_sign("B2  ANIMAL STORAGE", o + Vector3(-16, 1.6, -11.8), Color("8fd6a8"), 34)


func _street_furniture() -> void:
	for q in QUARTERS:
		for z in q.zs:
			for k in 6:
				var x := lerpf(q.xs[0] + 17, q.xs[2] - 15, k / 5.0)
				if q.xs.all(func(r): return absf(x - r) > 9.0):
					_lamp(q.c.x + x, q.c.z + z + 7.4, Vector2(0, -1))
		for x in q.xs:
			for k in 2:
				for f in [0.3, 0.7]:
					_lamp(q.c.x + x + 7.4, q.c.z + lerpf(q.zs[k], q.zs[k + 1], f), Vector2(-1, 0))
	grates = [Vector3(-12, 0, -10.5), Vector3(14, 0, -22), Vector3(-36, 0, 30), Vector3(36, 0, 36), Vector3(24, 0, 84), Vector3(90, 0, -20),
		Vector3(204, 0, -22), Vector3(276, 0, 26), Vector3(236, 0, 78), Vector3(168, 0, -16), Vector3(270, 0, 206), Vector3(236, 0, 270), Vector3(330, 0, 232),
		Vector3(-34, 0, 224), Vector3(20, 0, 282), Vector3(94, 0, 262)]
	for g in grates:
		_thing(g, Vector3.ZERO, Kit.grate(), 0.0, false)
	for p in [Vector3(66, 0, -8.2), Vector3(-12, 0, 63.8)]:  # tram and bus shelters
		Mats.add_box(self, p + Vector3(0, 2.5, 0), Vector3(4.4, 0.12, 1.6), Mats.solid(Color("3d5966")))
		Mats.add_box(self, p + Vector3(0, 1.3, -0.7 if p.z < 0 else 0.7) + Vector3.ZERO, Vector3(4.2, 2.4, 0.08), Mats.solid(Color("7d99a5"), 0.2))
		var back: float = p.z + (-0.7 if p.z < 0 else 0.7)
		_solid(p.x - 2.1, back - 0.05, p.x + 2.1, back + 0.05, 1.2)   # glass: solid, but seen through
	_sign("TRAM 9  ·  DELAYED", Vector3(66, 3.0, -8.2), Color("ffd27a"), 44)


func _define_places() -> void:
	var o := BASE
	places = {
		"rat_start": o + Vector3(-15.5, 0, -6), "tech_a": o + Vector3(-9, 0, -7.4), "tech_b": o + Vector3(9, 0, -7.4),
		"shaft": o + Vector3(-17.6, 0, 9), "vent_out": Vector3(-60.4, 0, -35.8),
		"guard_chair": Vector3(-57.8, 0, -29), "locker": Vector3(-60.4, 0, -46.6),
		"okafor_desk": Vector3(-24, 0, -32), "coffee": Vector3(-44, 0, -40.2), "lab_bench": Vector3(-38, 0, -45.6),
		"terminal": Vector3(-32, 0, -51.8), "hunter_spawn": Vector3(-20.5, 0, -45), "assistant": Vector3(-34, 0, -31),
		"gate": Vector3(-40, 0, -6), "campus_car": Vector3(-46, 0, -19), "campus_car2": Vector3(-30, 0, -19),
		"petrol": Vector3(49, 0, 15), "petrol2": Vector3(57.8, 0, 15.5), "payphone": Vector3(28, 0, 9.3),
		"bus_stop": Vector3(66, 0, -8), "bus_stop2": Vector3(-12, 0, 63.6), "kiosk": Vector3(-21.4, 0, 55), "kiosk_front": Vector3(-18.6, 0, 57.6),
		"hosp_lobby": Vector3(38, 0, -36), "hosp_lobby2": Vector3(45, 0, -31), "volunteer_front": Vector3(45, 0, -28.6), "ward": Vector3(23, 0, -48),
		"bed1": Vector3(19, 0, -50.9), "bed2": Vector3(23, 0, -50.9), "bed3": Vector3(27, 0, -50.9),
		"hosp_door_out": Vector3(42, 0, -23), "hosp_door_out2": Vector3(33, 0, -22),
		"or_table": Vector3(41.4, 0, -49), "archive": Vector3(54, 0, -51.4), "neuro_bench": Vector3(50.6, 0, -38.7),
		"bar_stool": Vector3(-24, 0, 23.8), "bar_table": Vector3(-16.6, 0, 19), "bar_table2": Vector3(-27, 0, 18.8), "barkeep": Vector3(-20, 0, 26.4), "bar_door": Vector3(-19, 0, 9.4),
		"police_desk": Vector3(20, 0, 45), "police_desk2": Vector3(26, 0, 45), "police_smoke": Vector3(26, 0, 60.4),
		"square_bench1": Vector3(-34, 0, 45.9), "square_bench2": Vector3(-52, 0, 45.9), "square_bench3": Vector3(-52, 0, 56.9),
		"monument": Vector3(-38, 0, 52), "opera_steps": Vector3(-49, 0, 37.6), "grave": Vector3(62, 0, 92.6),
		"cemetery_gate": Vector3(50, 0, 78), "bridge": Vector3(106, 0, 0),
	}


func _bake() -> void:
	var ground: Array[Rect2] = [Rect2(BASE.x - 20, -12, 32, 24), ISLAND, CAUSEWAY]
	ground.append_array(floors)
	for q in QUARTERS:
		ground.append(q.rect)
	for br in BRIDGES:
		ground.append(br[0].grow(0.5))
	for r in ground:
		_source.add_faces(PackedVector3Array([
			Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y), Vector3(r.end.x, 0, r.end.y),
			Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y)]), Transform3D.IDENTITY)
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	NavigationServer3D.bake_from_source_geometry_data(nm, _source)
	_region = NavigationRegion3D.new()
	_region.navigation_mesh = nm
	# Build the map now rather than on a worker thread: a game started before the
	# thread finished would have no paths and snap people to the origin.
	var map := get_world_3d().navigation_map
	NavigationServer3D.map_set_use_async_iterations(map, false)
	NavigationServer3D.region_set_use_async_iterations(_region.get_rid(), false)
	add_child(_region)
	NavigationServer3D.map_force_update(map)
	if snap(walk_node(5, 5)).distance_to(walk_node(5, 5)) > 1.0:
		push_error("Navigation map is not ready after the bake")


## Stairs and lifts between the street and rooms that live off the map.
func portal(outside: Vector3, inside: Vector3, label_in: String, label_out: String, tags := []) -> void:
	portals.append({"outside": outside, "inside": inside, "in": label_in, "out": label_out, "tags": tags})


func _make_portals() -> void:
	for p in portals:
		Interactable.make(self, p.outside, func(): return p["in"] if Game.player.body.can_open(p.tags) else "%s: the wrong face" % p["in"],
			func():
				if Game.player.body.can_open(p.tags):
					Game.player.travel(p.inside), 2.0)
		Interactable.make(self, p.inside, func(): return p.out, func(): Game.player.travel(p.outside), 2.0)
	for k in ["ferry_hill", "ferry_blocks", "ferry_zavod", "ferry_port"]:
		_prop(places[k] + Vector3(1.6, 0, 0.6), Vector3(0.4, 2.4, 0.4), Color("5a7f9a"))
		Interactable.make(self, places[k], func():
			if Game.player.body.is_animal or Game.bargains.active.has("crate"):
				return ""
			return "Take the ferry" if Game.flags.get("ferry", false) else "The captain does not know you", func():
			if Game.flags.get("ferry", false):
				_ferry(k), 2.2)
	for i in grates.size():   # sewers: only for things that fit
		Interactable.make(self, grates[i], func(): return "Into the sewer" if Game.player.body.animal == "rat" or (Game.flags.get("underground", false) and not Game.player.body.is_animal) else "", _use_grate.bind(i), 1.6)


## The ferry crosses whatever the bridges say, once the captain owes you.
func _ferry(from: String) -> void:
	var opts := []
	var keys := []
	for k in ["ferry_hill", "ferry_blocks", "ferry_zavod", "ferry_port"]:
		if k != from:
			keys.append(k)
			opts.append({"title": QUARTERS[quarter_at(places[k])].name, "text": ""})
	opts.append({"title": "Stay here", "text": ""})
	var k: int = await Game.hud.choose("The ferry", "\"Where to? Do not tell me why.\"", opts)
	if k < keys.size():
		Game.player.travel(places[keys[k]])


## Rats leave the sewer at the nearest grate in the direction they face.
func _use_grate(i: int) -> void:
	var best := -1
	var score := INF
	for k in grates.size():
		if k == i:
			continue
		var d := grates[k] - grates[i]
		var sc := d.length() * (1.6 - Game.player.aim_dir.dot(d.normalized()))
		if sc < score:
			score = sc
			best = k
	Game.player.travel(grates[best] + Vector3(0, 0, 0.6))


## ------------------------------------------------------------------- runtime

func _process(delta: float) -> void:
	_fade_buildings(delta)
	if gate_boom and not gate_broken:
		_check_gate()
	_explain_grate(delta)


## The first time a human stands by a sewer grate, say what it is for.
func _explain_grate(delta: float) -> void:
	_grate_t -= delta
	if _grate_t > 0.0 or Game.flags.get("grate_told", false):
		return
	_grate_t = 0.5
	var pl := Game.player
	if pl == null or pl.body == null or pl.body.is_animal or pl.body.in_car or not Game.flags.get("night_shift_done", false):
		return
	for g in grates:
		if g.distance_to(pl.body.global_position) < 2.5:
			Game.flags["grate_told"] = true
			Game.hud.toast("Sewer grate", "Too narrow for this body. A rat fits, and comes up from the next grate it was facing.", Color("9fe8d8"))
			return


func _fade_buildings(delta: float) -> void:
	if Game.player == null or Game.camera == null or Game.player.body == null:
		return
	var target := Game.player.focus_position()
	var cam := Game.camera.cam.global_position
	var flat := Vector2(target.x, target.z)
	for b in buildings:
		if b.fade == 1.0 and absf(b.rect.get_center().x - flat.x) + absf(b.rect.get_center().y - flat.y) > 110.0:
			continue
		var want := 1.0
		if b.inside and b.rect.has_point(flat) and Game.player.altitude < 4.0:
			want = 0.0
		else:
			var box := AABB(Vector3(b.rect.position.x, 0, b.rect.position.y), Vector3(b.rect.size.x, b.height, b.rect.size.y)).grow(0.6)
			if b.has("canopy"):
				box = AABB(Vector3(b.rect.position.x, 4.6, b.rect.position.y), Vector3(b.rect.size.x, 1.0, b.rect.size.y)).grow(1.5)
			if box.intersects_segment(cam, target + Vector3(0, 0.8, 0)):
				want = 0.0   # solid blocks keep a low stump, so you still see the footprint
		if b.fade == want:
			continue
		b.fade = move_toward(b.fade, want, delta / maxf(Engine.time_scale, 0.05) * 4.0)
		for m: MeshInstance3D in b.meshes:
			m.visible = b.fade > 0.01 or b.has("stump")
			m.set_instance_shader_parameter("fade", b.fade)
		for m: Node3D in b.get("extra", []):
			m.visible = b.fade > 0.5


func _check_gate() -> void:
	for c in Game.cars:
		if absf(c.global_position.x + 40) < 5.0 and absf(c.global_position.z + 8.65) < 3.0:
			if c.speed_abs() > 4.0:
				gate_broken = true
				Sfx.play_at("crash", c.global_position)
				var tw := create_tween().set_parallel()
				tw.tween_property(gate_boom, "position", gate_boom.position + Vector3(3, 1.5, 7), 0.6)
				tw.tween_property(gate_boom, "rotation", Vector3(0.4, 2.6, 1.2), 0.6)
				tw.chain().tween_property(gate_boom, "position:y", 0.1, 0.25)
			return
