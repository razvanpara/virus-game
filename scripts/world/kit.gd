class_name Kit
## Builds detailed street things in code: bevelled boxes and tubes merged into
## one mesh, coloured per vertex, so a lamp or a whole balcony front is one draw.
## Use a new Kit, add shapes, take mesh(). Colours are fixed (slot 0 of paint.gdshader).

const PLAIN := 0.0
const LIT := 6.0 / 8.0       ## glows
const CELL := Vector2(2.8, 3.2)      ## one window bay; must match facade.gdshader
const TREES := ["tree_a", "tree_b", "tree_c", "tree_d", "tree_e", "birch_a", "birch_b"]

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()

static var _cache := {}


## ------------------------------------------------------------------ shapes

func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color) -> void:
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:   # front faces wind clockwise
		var t := b
		b = c
		c = t
		t = nb
		nb = nc
		nc = t
	_v.append_array([a, b, c])
	_n.append_array([na, nb, nc])
	_c.append_array([col, col, col])


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	tri(a, b, c, n, n, n, col)
	tri(a, c, d, n, n, n, col)


## A box with softened edges. `faces` leaves out sides nobody can see.
func box(at: Vector3, size: Vector3, colour: Color, bevel := 0.0, turn := Basis.IDENTITY, slot := PLAIN) -> Kit:
	var col := Color(colour.r, colour.g, colour.b, slot)
	var h := size / 2.0
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.8)
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for i in 3:
		var u: Vector3 = axes[(i + 1) % 3]
		var w: Vector3 = axes[(i + 2) % 3]
		var hu := h.dot(u) - b
		var hw := h.dot(w) - b
		for s in [-1.0, 1.0]:
			var n: Vector3 = axes[i] * s
			var c := n * h.dot(axes[i])
			quad(at + turn * (c - u * hu - w * hw), at + turn * (c + u * hu - w * hw), at + turn * (c + u * hu + w * hw), at + turn * (c - u * hu + w * hw), turn * n, col)
			if b <= 0.0:
				continue
			for t in [-1.0, 1.0]:   # the edge between this face and the next axis
				var m: Vector3 = u * t
				var d := m * h.dot(u)
				var c1 := c + m * hu
				var c2 := d + n * (h.dot(axes[i]) - b)
				tri(at + turn * (c1 - w * hw), at + turn * (c1 + w * hw), at + turn * (c2 + w * hw), turn * n, turn * n, turn * m, col)
				tri(at + turn * (c1 - w * hw), at + turn * (c2 + w * hw), at + turn * (c2 - w * hw), turn * n, turn * m, turn * m, col)
	if b > 0.0:
		for x in [-1.0, 1.0]:
			for y in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					var s := Vector3(x, y, z)
					var k := h * s
					tri(at + turn * (k - Vector3(0, y, z) * b), at + turn * (k - Vector3(x, 0, z) * b), at + turn * (k - Vector3(x, y, 0) * b),
						turn * Vector3(x, 0, 0), turn * Vector3(0, y, 0), turn * Vector3(0, 0, z), col)
	return self


func tube(a: Vector3, b: Vector3, ra: float, rb: float, colour: Color, seg := 8, slot := PLAIN) -> Kit:
	var col := Color(colour.r, colour.g, colour.b, slot)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	for i in seg:
		var d0 := x * cos(TAU * i / seg) + z * sin(TAU * i / seg)
		var d1 := x * cos(TAU * (i + 1) / seg) + z * sin(TAU * (i + 1) / seg)
		tri(a + d0 * ra, a + d1 * ra, b + d1 * rb, d0, d1, d1, col)
		tri(a + d0 * ra, b + d1 * rb, b + d0 * rb, d0, d1, d0, col)
		tri(b, b + d0 * rb, b + d1 * rb, y, y, y, col)
	return self


func mesh() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func is_empty() -> bool:
	return _v.is_empty()


static func _once(key: String, make: Callable) -> Mesh:
	if not _cache.has(key):
		_cache[key] = (make.call() as Kit).mesh()
	return _cache[key]


## A plain box with softened edges, for Mats.box().
static func soft_box(size: Vector3) -> Mesh:
	return Kit.new().box(Vector3.ZERO, size, Color.WHITE, minf(0.05, minf(size.x, minf(size.y, size.z)) * 0.12)).mesh()


## ------------------------------------------------------------- street things
## Each stands on y = 0, centred, and fills the footprint its caller makes solid.

## The arm reaches towards +Z.
static func lamp() -> Mesh:
	return _once("lamp", func():
		var k := Kit.new()
		var iron := Color("3a4045")
		k.box(Vector3(0, 0.12, 0), Vector3(0.42, 0.24, 0.42), Color("6a6e70"), 0.05)
		k.tube(Vector3(0, 0.2, 0), Vector3(0, 1.1, 0), 0.12, 0.1, iron)
		k.tube(Vector3(0, 1.1, 0), Vector3(0, 4.7, 0), 0.075, 0.055, iron)
		var last := Vector3(0, 4.7, 0)
		for i in range(1, 6):
			var t := i / 5.0 * PI / 2.0
			var p := Vector3(0, 4.7 + sin(t) * 0.6, (1.0 - cos(t)) * 0.9)
			k.tube(last, p, 0.052, 0.05, iron, 6)
			last = p
		k.box(Vector3(0, 5.29, 1.25), Vector3(0.3, 0.14, 0.86), iron, 0.05)
		k.box(Vector3(0, 5.2, 1.27), Vector3(0.22, 0.07, 0.66), Color("ffb060"), 0.02, Basis.IDENTITY, LIT)
		return k)


static func pump() -> Mesh:
	return _once("pump", func():
		var k := Kit.new()
		var red := Color("c9452f")
		var cream := Color("dcd6c6")
		k.box(Vector3(0, 0.08, 0), Vector3(0.9, 0.16, 1.6), Color("8a8d8c"), 0.04)
		k.box(Vector3(0, 0.62, 0), Vector3(0.6, 0.95, 1.1), red, 0.08)
		k.box(Vector3(0, 1.36, 0), Vector3(0.62, 0.6, 1.14), cream, 0.08)
		k.box(Vector3(0, 1.72, 0), Vector3(0.66, 0.16, 1.2), red, 0.05)
		for s in [-1.0, 1.0]:
			k.box(Vector3(s * 0.32, 1.42, -0.15), Vector3(0.04, 0.32, 0.6), Color("1a2024"), 0.0)
			k.box(Vector3(s * 0.345, 1.46, -0.15), Vector3(0.01, 0.1, 0.44), Color("9fe8b0"), 0.0, Basis.IDENTITY, LIT)
			k.box(Vector3(s * 0.34, 1.0, 0.36), Vector3(0.12, 0.3, 0.12), Color("1c1e20"), 0.03)   # nozzle
			var last := Vector3(s * 0.34, 0.95, 0.36)
			for i in range(1, 8):
				var t := i / 7.0
				var p := Vector3(s * (0.34 + sin(t * PI) * 0.1), 0.95 - sin(t * PI) * 0.62, 0.36 - t * 0.7)
				k.tube(last, p, 0.028, 0.028, Color("16181a"), 5)
				last = p
		return k)


## A corrugated steel box: shipping containers and goods wagons. Long side on X.
static func container(size: Vector3, colour: Color, wagon := false) -> Mesh:
	return _once("container%s%s%s" % [size, colour.to_html(), wagon], func():
		var k := Kit.new()
		var dark := colour.darkened(0.3)
		var low := 0.75 if wagon else 0.0
		var h := size.y - low
		var y := low + h / 2.0
		k.box(Vector3(0, y, 0), Vector3(size.x - 0.12, h - 0.08, size.z - 0.12), dark)
		var n := int(size.x / 0.42)
		for i in n:   # ribs on the two sides that can be seen, and the roof
			var x := (i + 0.5) / n * (size.x - 0.4) - (size.x - 0.4) / 2.0
			k.box(Vector3(x, y, size.z / 2.0 - 0.06), Vector3(0.24, h - 0.3, 0.09), colour, 0.03)
			k.box(Vector3(x, low + h - 0.05, 0), Vector3(0.24, 0.06, size.z - 0.3), colour, 0.0)
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				k.box(Vector3(x * (size.x / 2 - 0.09), y, z * (size.z / 2 - 0.09)), Vector3(0.18, h, 0.18), colour, 0.03)
			k.box(Vector3(x * (size.x / 2 - 0.08), low + 0.1, 0), Vector3(0.16, 0.2, size.z), colour, 0.03)
			k.box(Vector3(x * (size.x / 2 - 0.08), low + h - 0.09, 0), Vector3(0.16, 0.18, size.z), colour, 0.03)
		for yy in [low + 0.1, low + h - 0.09]:
			k.box(Vector3(0, yy, size.z / 2 - 0.08), Vector3(size.x, 0.19, 0.16), colour, 0.03)
		for z in [-0.27, 0.27]:   # door bars on the east end
			for s in [-1.0, 1.0]:
				k.tube(Vector3(size.x / 2 - 0.02, low + 0.2, z * size.z * 0.5 + s * 0.22), Vector3(size.x / 2 - 0.02, low + h - 0.2, z * size.z * 0.5 + s * 0.22), 0.03, 0.03, Color("a8acad"), 5)
		if wagon:
			k.box(Vector3(0, 0.66, 0), Vector3(size.x, 0.2, size.z * 0.8), Color("26292b"), 0.03)
			k.box(Vector3(0, y, size.z / 2 - 0.0), Vector3(2.2, h - 0.35, 0.07), colour.lightened(0.12), 0.02)
			for x in [-0.36, -0.22, 0.22, 0.36]:
				k.tube(Vector3(x * size.x, 0.4, size.z / 2 - 0.42), Vector3(x * size.x, 0.4, size.z / 2 - 0.26), 0.4, 0.4, Color("1b1d1f"), 12)
				k.tube(Vector3(x * size.x, 0.4, size.z / 2 - 0.26), Vector3(x * size.x, 0.4, size.z / 2 - 0.22), 0.16, 0.12, Color("5a5e60"), 8)
		return k)


## Nose to +Z.
static func tram(colour: Color) -> Mesh:
	return _once("tram" + colour.to_html(), func():
		var k := Kit.new()
		var cream := Color("d8cfb4")
		var glass := Color("11181d")
		k.box(Vector3(0, 0.35, 0), Vector3(2.3, 0.4, 11.2), Color("1b1d1f"), 0.05)
		k.box(Vector3(0, 0.98, 0), Vector3(2.6, 0.95, 12), colour, 0.16)
		k.box(Vector3(0, 1.47, 0), Vector3(2.64, 0.1, 11.9), cream, 0.02)
		k.box(Vector3(0, 1.98, 0), Vector3(2.46, 1.0, 11.7), glass, 0.12)
		k.box(Vector3(0, 2.66, 0), Vector3(2.6, 0.42, 12), cream, 0.16)
		k.box(Vector3(0, 2.92, -1), Vector3(1.4, 0.2, 5), Color("8a8d8a"), 0.06)
		for i in 9:
			var z := -5.6 + i * 1.4
			k.box(Vector3(0, 1.98, z), Vector3(2.56, 1.0, 0.13), cream, 0.02)
		for z in [-3.5, 0.7, 4.9]:   # doors
			k.box(Vector3(1.3, 1.35, z), Vector3(0.06, 2.0, 1.15), colour.darkened(0.25), 0.02)
			k.box(Vector3(1.33, 1.75, z), Vector3(0.03, 0.95, 0.85), glass, 0.0)
		for x in [-0.85, 0.85]:
			k.box(Vector3(x, 0.95, 6.0), Vector3(0.3, 0.2, 0.06), Color("fff0c8"), 0.02)
		k.tube(Vector3(0, 3.0, -1), Vector3(0, 3.7, 0.4), 0.04, 0.04, Color("2b2f32"), 5)
		k.tube(Vector3(0, 3.7, 0.4), Vector3(0, 4.3, -0.8), 0.03, 0.03, Color("2b2f32"), 5)
		k.box(Vector3(0, 4.3, -0.8), Vector3(1.5, 0.05, 0.08), Color("2b2f32"))
		return k)


static func dumpster() -> Mesh:
	return _once("dumpster", func():
		var k := Kit.new()
		var green := Color("4a6a55")
		k.box(Vector3(0, 0.6, 0), Vector3(1.7, 0.85, 1.0), green, 0.06)
		k.box(Vector3(0, 1.0, 0), Vector3(1.8, 0.1, 1.1), green.lightened(0.15), 0.03)
		k.box(Vector3(-0.44, 1.12, 0.02), Vector3(0.86, 0.08, 1.05), Color("2c3a33"), 0.03, Basis(Vector3.RIGHT, 0.1))
		k.box(Vector3(0.44, 1.1, 0), Vector3(0.86, 0.08, 1.05), Color("2c3a33"), 0.03)
		for x in [-0.5, 0.0, 0.5]:
			k.box(Vector3(x, 0.6, 0.51), Vector3(0.08, 0.7, 0.05), green.darkened(0.2), 0.02)
		for x in [-0.7, 0.7]:
			for z in [-0.4, 0.4]:
				k.tube(Vector3(x - 0.04, 0.1, z), Vector3(x + 0.04, 0.1, z), 0.1, 0.1, Color("161819"), 8)
		return k)


## A market stall: counter, crates of goods, striped awning. The customer is at +Z.
static func stall(cloth: Color, goods: Color) -> Mesh:
	return _once("stall" + cloth.to_html() + goods.to_html(), func():
		var k := Kit.new()
		var wood := Color("7a5636")
		for i in 9:
			k.box(Vector3(-2.04 + i * 0.51, 0.42, 0.66), Vector3(0.47, 0.8, 0.06), wood.lightened(0.05 * (i * 7 % 3)), 0.02)
		k.box(Vector3(0, 0.42, 0), Vector3(4.5, 0.76, 1.2), wood.darkened(0.35))
		k.box(Vector3(0, 0.86, 0), Vector3(4.7, 0.08, 1.46), wood.lightened(0.12), 0.02)
		for i in 5:   # crates, tipped towards the customer
			var x := -1.76 + i * 0.88
			var tip := Basis(Vector3.RIGHT, 0.3)
			var fruit: Color = goods.lightened(0.1 * (i % 3)) if i % 2 == 0 else cloth.lightened(0.25)
			k.box(Vector3(x, 1.0, 0.1), Vector3(0.78, 0.16, 0.9), wood.lightened(0.25), 0.02, tip)
			for a in 4:
				for b in 4:
					k.box(Vector3(x - 0.27 + a * 0.18, 1.1, 0.1) + tip * Vector3(0, 0, -0.3 + b * 0.2), Vector3(0.16, 0.14, 0.17), fruit.darkened(0.12 * ((a + b * 3) % 3)), 0.05, tip)
		var slope := Basis(Vector3.RIGHT, 0.14)
		for i in 10:   # stripes
			var c := cloth if i % 2 == 0 else Color("cfc8b6")
			k.box(Vector3(-2.34 + i * 0.52, 2.5, -0.5), Vector3(0.52, 0.05, 2.8), c, 0.0, slope)
			k.box(Vector3(-2.34 + i * 0.52, 2.2, 0.88), Vector3(0.5, 0.24, 0.04), c, 0.015)
		for x in [-2.4, 2.4]:
			k.tube(Vector3(x, 0, -1.7), Vector3(x, 2.66, -1.7), 0.045, 0.04, Color("3a3d3f"), 6)
			k.tube(Vector3(x, 0, 0.62), Vector3(x, 2.32, 0.62), 0.045, 0.04, Color("3a3d3f"), 6)
		return k)


static func payphone() -> Mesh:
	return _once("payphone", func():
		var k := Kit.new()
		var blue := Color("3f6488")
		k.box(Vector3(0, 0.06, 0), Vector3(1.0, 0.12, 0.8), Color("7a7e80"), 0.03)
		for x in [-0.45, 0.45]:
			for z in [-0.35, 0.35]:
				k.box(Vector3(x, 1.12, z), Vector3(0.08, 2.1, 0.08), blue, 0.02)
			k.box(Vector3(x, 1.45, 0), Vector3(0.03, 1.2, 0.64), Color("8fb4c4"))
			k.box(Vector3(x, 0.5, 0), Vector3(0.05, 0.7, 0.64), blue)
		k.box(Vector3(0, 1.12, 0.36), Vector3(0.84, 2.0, 0.05), blue.darkened(0.2))
		k.box(Vector3(0, 1.45, 0.4), Vector3(0.7, 1.1, 0.02), Color("8fb4c4"))
		k.box(Vector3(0, 2.24, 0), Vector3(1.06, 0.2, 0.86), blue, 0.06)
		k.box(Vector3(0, 1.4, 0.22), Vector3(0.4, 0.55, 0.2), Color("24282b"), 0.04)
		return k)


## Door side is west; it is seen from the south and east.
static func kiosk(size: Vector3, colour: Color) -> Mesh:
	return _once("kiosk%s%s" % [size, colour.to_html()], func():
		var k := Kit.new()
		k.box(Vector3(0, size.y / 2 - 0.1, 0), size - Vector3(0.3, 0.2, 0.3), colour, 0.08)
		k.box(Vector3(0, 0.15, 0), Vector3(size.x - 0.1, 0.3, size.z - 0.1), colour.darkened(0.4), 0.04)
		k.box(Vector3(0, size.y - 0.12, 0), Vector3(size.x + 0.3, 0.24, size.z + 0.3), colour.darkened(0.2), 0.07)
		k.box(Vector3(0, 1.55, size.z / 2 - 0.14), Vector3(size.x * 0.76, 1.0, 0.08), Color("ffd59a"), 0.02, Basis.IDENTITY, LIT)
		for i in 5:   # papers and bottles in the window
			k.box(Vector3((i - 2) * size.x * 0.14, 1.3, size.z / 2 - 0.08), Vector3(size.x * 0.1, 0.34 + 0.1 * (i % 2), 0.04), [Color("b0483a"), Color("3f6a8a"), Color("d8cfb4")][i % 3], 0.01)
		for x in [-0.38, 0.0, 0.38]:
			k.box(Vector3(x * size.x, 1.55, size.z / 2 - 0.08), Vector3(0.07, 1.06, 0.07), colour.darkened(0.3), 0.02)
		k.box(Vector3(size.x / 2 - 0.13, 1.1, 0), Vector3(0.06, 2.0, 0.9), colour.darkened(0.3), 0.02)
		k.box(Vector3(0, 2.2, size.z / 2 + 0.25), Vector3(size.x * 0.9, 0.06, 0.9), Color("c9a24a"), 0.02, Basis(Vector3.RIGHT, 0.25))
		return k)


## A gravestone with a rounded head, `size` as the slab it replaces.
static func gravestone(size: Vector3) -> Mesh:
	return _once("grave%s" % size, func():
		var k := Kit.new()
		var grey := Color("8a9093")
		var r := size.x / 2.0
		k.box(Vector3(0, 0.07, 0), Vector3(size.x + 0.2, 0.14, size.z + 0.16), grey.darkened(0.25), 0.03)
		k.box(Vector3(0, (size.y - r) / 2.0, 0), Vector3(size.x, size.y - r, size.z), grey, 0.02)
		k.tube(Vector3(0, size.y - r, -size.z / 2.0), Vector3(0, size.y - r, size.z / 2.0), r, r, grey, 16)
		k.box(Vector3(0, size.y * 0.62, size.z / 2.0 + 0.01), Vector3(size.x * 0.6, 0.05, 0.02), grey.darkened(0.45))
		k.box(Vector3(0, size.y * 0.5, size.z / 2.0 + 0.01), Vector3(size.x * 0.4, 0.04, 0.02), grey.darkened(0.45))
		return k)


static func column(height: float, width: float) -> Mesh:
	return _once("column%.1f_%.1f" % [height, width], func():
		var k := Kit.new()
		var stone := Color("b3a68e")
		k.box(Vector3(0, 0.2, 0), Vector3(width * 1.2, 0.4, width * 1.2), stone, 0.05)
		k.tube(Vector3(0, 0.4, 0), Vector3(0, 0.65, 0), width * 0.56, width * 0.5, stone, 16)
		k.tube(Vector3(0, 0.65, 0), Vector3(0, height - 0.5, 0), width * 0.48, width * 0.4, stone, 16)
		k.tube(Vector3(0, height - 0.5, 0), Vector3(0, height - 0.25, 0), width * 0.42, width * 0.58, stone, 16)
		k.box(Vector3(0, height - 0.13, 0), Vector3(width * 1.25, 0.26, width * 1.25), stone, 0.04)
		return k)


## District heating: two lagged pipes on low trestles, `length` on X, turning
## up into the wall behind them (-Z) at both ends.
static func heating(length: float) -> Mesh:
	return _once("heating%.1f" % length, func():
		var k := Kit.new()
		var lag := Color("9aa3a2")
		for i in 2:
			var z := -0.28 + i * 0.56
			var y := 0.62
			var e := length / 2.0 - 0.4 - i * 0.56
			k.tube(Vector3(-e, y, z), Vector3(e, y, z), 0.2, 0.2, lag.darkened(0.1 * i), 12)
			for s in [-1.0, 1.0]:
				k.tube(Vector3(s * e, y - 0.2, z), Vector3(s * e, 1.9, z), 0.2, 0.2, lag.darkened(0.1 * i), 12)
				k.tube(Vector3(s * e, 1.8, z + 0.2), Vector3(s * e, 1.8, -0.75), 0.18, 0.18, lag.darkened(0.1 * i), 10)
			for j in range(1, int(e * 2.0 / 2.4)):
				var x := -e + j * 2.4
				k.tube(Vector3(x - 0.05, y, z), Vector3(x + 0.05, y, z), 0.225, 0.225, Color("6d7676"), 12)
			if i == 0:
				for j in int(length / 4.0):
					k.box(Vector3((j + 0.5) * 4.0 - int(length / 4.0) * 2.0, 0.2, 0), Vector3(0.24, 0.4, 1.0), Color("7d7a72"), 0.03)
		k.tube(Vector3(0.6, 0.82, 0.28), Vector3(0.6, 1.05, 0.28), 0.04, 0.04, Color("3a4045"), 6)
		k.tube(Vector3(0.6, 1.05, 0.28), Vector3(0.6, 1.09, 0.28), 0.2, 0.2, Color("a8402f"), 12)
		return k)


## One pipe along X at y = 0, with flanges.
static func pipe(length: float, radius: float, colour: Color) -> Mesh:
	return _once("pipe%.1f_%.2f%s" % [length, radius, colour.to_html()], func():
		var k := Kit.new()
		k.tube(Vector3(-length / 2.0, 0, 0), Vector3(length / 2.0, 0, 0), radius, radius, colour, 10)
		for j in range(1, int(length / 2.5)):
			var x := -length / 2.0 + j * 2.5
			k.tube(Vector3(x - 0.04, 0, 0), Vector3(x + 0.04, 0, 0), radius * 1.3, radius * 1.3, colour.darkened(0.3), 10)
		return k)


## A storm drain: iron rim, slots, and a corner bent up where rats get in.
static func grate() -> Mesh:
	return _once("grate", func():
		var k := Kit.new()
		var iron := Color("6a7072")
		k.box(Vector3(0, 0.05, 0), Vector3(1.5, 0.1, 1.2), Color("8a8c88"), 0.03)     # concrete collar
		k.box(Vector3(0, 0.092, 0), Vector3(1.24, 0.03, 0.94), Color("050607"))
		for z in [-0.45, 0.45]:
			k.box(Vector3(0, 0.115, z), Vector3(1.26, 0.05, 0.08), iron, 0.012)
		for x in [-0.6, 0.6]:
			k.box(Vector3(x, 0.115, 0), Vector3(0.08, 0.05, 0.96), iron, 0.012)
		k.box(Vector3(0, 0.118, 0), Vector3(1.16, 0.04, 0.06), iron, 0.01)
		for i in 9:
			var x := -0.48 + i * 0.12
			if i < 6:
				k.box(Vector3(x, 0.115, 0), Vector3(0.045, 0.045, 0.86), iron.lightened(0.08), 0.01)
			else:       # rusted through
				k.box(Vector3(x, 0.115, -0.24), Vector3(0.045, 0.045, 0.4), Color("7a5038"), 0.01)
				k.box(Vector3(x, 0.17, 0.38), Vector3(0.045, 0.045, 0.16), Color("7a5038"), 0.01, Basis(Vector3.RIGHT, -0.7))
		return k)


## An entrance with a little roof over it, facing +Z.
static func doorway(colour: Color) -> Mesh:
	return _once("doorway" + colour.to_html(), func():
		var k := Kit.new()
		var frame := Color("a09a8c")
		k.box(Vector3(0, 1.2, -0.05), Vector3(2.2, 2.4, 0.3), frame, 0.04)
		for x in [-0.47, 0.47]:
			k.box(Vector3(x, 1.1, 0.12), Vector3(0.9, 2.1, 0.1), colour, 0.03)
			k.box(Vector3(x, 1.6, 0.18), Vector3(0.5, 0.7, 0.03), Color("ffd9a0"), 0.01, Basis.IDENTITY, LIT)
			k.box(Vector3(x, 0.6, 0.18), Vector3(0.62, 0.6, 0.04), colour.darkened(0.15), 0.02)
			k.box(Vector3(x * 0.25, 1.1, 0.2), Vector3(0.05, 0.3, 0.06), Color("d0ccc0"), 0.01)
		k.box(Vector3(0, 2.6, 0.35), Vector3(2.8, 0.14, 1.1), frame, 0.04)
		return k)


## A concrete road barrier with a red band, `length` on X.
static func barrier(length: float) -> Mesh:
	return _once("barrier%.2f" % length, func():
		var k := Kit.new()
		k.box(Vector3(0, 0.14, 0), Vector3(length, 0.28, 0.56), Color("b9b5a8"), 0.05)
		k.box(Vector3(0, 0.6, 0), Vector3(length - 0.06, 0.84, 0.3), Color("cfcabb"), 0.06)
		var n := maxi(3, int(length / 0.45))
		for i in n:
			if i % 2 == 0:
				k.box(Vector3((i + 0.5) / n * length - length / 2.0, 0.76, 0), Vector3(length / n, 0.26, 0.33), Color("c8402f"), 0.01)
		return k)


## ------------------------------------------------------------------ facades

## Everything that sticks out of a building: balconies, ledges, parapet, roof
## clutter. Only the south and east faces are ever seen, so only they get any.
## `signs` are rectangles on the facade to keep clear: [axis is x, centre, y, half width].
static func facade(r: Rect2, h: float, base: Color, flats: bool, signs: Array) -> ArrayMesh:
	var k := Kit.new()
	var seed_ := absi(hash("%s%.1f" % [r, h]))
	var trim := base.lightened(0.22)
	var tints: Array = [base.lightened(0.1), base.lightened(0.18), Color("6f8a8c"), Color("a08a5c"), Color("8a5f4c")]
	var paint_: Color = tints[seed_ % tints.size()]
	for along_x in [true, false]:
		var a := r.position.x if along_x else r.position.y
		var b := r.end.x if along_x else r.end.y
		var face := r.end.y if along_x else r.end.x
		var out := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
		var put := func(u: float, y: float, d: float) -> Vector3: return Vector3(u, y, face + d) if along_x else Vector3(face + d, y, u)
		var dim := func(w: float, y: float, d: float) -> Vector3: return Vector3(w, y, d) if along_x else Vector3(d, y, w)
		for i in range(floori(a / CELL.x), ceili(b / CELL.x)):
			var u := (i + 0.5) * CELL.x
			if not flats and i % 2 == 0 and i * CELL.x > a + 0.3 and i * CELL.x < b - 0.3:   # pilasters
				k.box(put.call(i * CELL.x, h / 2.0 + 1.7, 0.08), dim.call(0.42, h - 3.4, 0.2), trim, 0.04)
			if u - 0.85 < a or u + 0.85 > b:
				continue
			var column := absi(hash([seed_, i, along_x]))
			var balcony := flats and column % 5 < 3
			for j in range(0, floori(h / CELL.y)):
				var y := j * CELL.y
				if y + CELL.y * 0.9 > h:
					continue
				var clear := true
				for s in signs:
					if s[0] == along_x and absf(s[1] - u) < s[3] + 1.5 and absf(s[2] - y - 1.6) < 2.6:
						clear = false
				if not clear:
					continue
				var cell := absi(hash([column, j]))
				if balcony and j >= 2:
					k.box(put.call(u, y + 0.2, 0.42), dim.call(2.44, 0.14, 0.86), trim, 0.02)
					k.box(put.call(u, y + 0.72, 0.82), dim.call(2.4, 0.9, 0.07), paint_ if cell % 7 else tints[cell % tints.size()], 0.02)
					for s in [-1.18, 1.18]:
						k.box(put.call(u + s, y + 0.72, 0.42), dim.call(0.06, 0.9, 0.8), paint_.darkened(0.12))
					if cell % 4 == 0:      # somebody glazed theirs in
						k.box(put.call(u, y + 2.62, 0.42), dim.call(2.44, 0.1, 0.9), trim, 0.02)
						for s in [-1.18, -0.4, 0.4, 1.18]:
							k.box(put.call(u + s, y + 1.9, 0.82), dim.call(0.07, 1.4, 0.07), trim)
				else:
					k.box(put.call(u, y + 1.46, 0.09), dim.call(1.66, 0.09, 0.26), trim, 0.02)
					k.box(put.call(u, y + 2.8, 0.05), dim.call(1.6, 0.08, 0.14), trim)
					if cell % 11 == 0 and j >= 1:
						k.box(put.call(u + 0.5, y + 1.05, 0.24), dim.call(0.8, 0.5, 0.36), Color("b9bcbb"), 0.03)
		# Drainpipe at the corner, plinth at the foot.
		k.tube(put.call(b - 0.35, 1.2, 0.1), put.call(b - 0.35, h, 0.1), 0.07, 0.07, base.darkened(0.35), 6)
	_roof(k, r, h, trim, base, seed_)
	return k.mesh()


static func _roof(k: Kit, r: Rect2, h: float, trim: Color, base: Color, seed_: int) -> void:
	var c := r.get_center()
	for s in [-1.0, 1.0]:
		k.box(Vector3(c.x, h + 0.24, c.y + s * (r.size.y / 2 - 0.02)), Vector3(r.size.x + 0.3, 0.55, 0.34), trim, 0.05)
		k.box(Vector3(c.x + s * (r.size.x / 2 - 0.02), h + 0.24, c.y), Vector3(0.34, 0.55, r.size.y + 0.3), trim, 0.05)
	if minf(r.size.x, r.size.y) < 7.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var spot := func(m: float) -> Vector3:
		return Vector3(rng.randf_range(r.position.x + m, r.end.x - m), h + 0.05, rng.randf_range(r.position.y + m, r.end.y - m))
	var p: Vector3 = spot.call(2.6)
	k.box(p + Vector3(0, 0.95, 0), Vector3(2.8, 1.9, 2.4), base.darkened(0.1), 0.06)
	k.box(p + Vector3(0, 1.95, 0), Vector3(3.1, 0.16, 2.7), trim, 0.04)
	k.box(p + Vector3(0, 0.85, 1.21), Vector3(0.9, 1.6, 0.06), Color("4a5257"), 0.02)
	for i in 2 + seed_ % 3:
		p = spot.call(1.4)
		k.box(p + Vector3(0, 0.4, 0), Vector3(0.9, 0.8, 0.7), base.lightened(0.05), 0.05)
		k.box(p + Vector3(0, 0.88, 0), Vector3(1.1, 0.1, 0.9), Color("5d6366"), 0.03)
	for i in 1 + seed_ % 2:
		p = spot.call(1.4)
		k.tube(p, p + Vector3(0, 3.0, 0), 0.04, 0.03, Color("5d6366"), 5)
		for q in 3:
			k.box(p + Vector3(0, 2.2 + q * 0.32, 0), Vector3(1.3 - q * 0.3, 0.04, 0.04), Color("5d6366"))
