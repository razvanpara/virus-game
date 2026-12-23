extends SceneTree
## Turns the downloaded CC0 packs into the few small files in assets/. Not part of the game.
## Run it in a scratch project that holds the source models (see assets/CREDITS.md):
##   Godot --headless --path <scratch> -s import_models.gd -- <scratch>/out
##
## People: one mesh per outfit and one per head, on a clean skeleton in metres that
## faces -Z. Vertex colour says what a surface is: alpha * 8 is the slot, and the
## colour is a fixed colour (slot 0) or a shade over the slot's own colour.

enum { FIXED, COAT, LEGS, SKIN, HAIR, CAP, GLOW }

const MEN := {
	"suit": "p/JFrLIKqvCH.glb", "casual": "p/gKLBoRsyKe.glb", "tee": "p/kZ3DmIoGip.glb", "worker": "p/Yg2bQZO6Hj.glb",
	"rough": "p/5EGWBMpuXq.glb", "swat": "p/Btfn3G5Xv4.glb", "beach": "p/DojKLcO34E.glb"}
const WOMEN := {"casual": "p/w_qJ2gsTUBHL.glb", "rough": "p/w_ZwF0K7WBmu.glb", "formal": "p/w_nIItLV9nxS.glb"}

## name: [[pack, part, {material: [slot, shade]}], ...]; `tails` adds a coat skirt.
## name: [model, height in metres]
const TREES := {
	"tree_a": ["CommonTree_Dead_1", 5.6], "tree_b": ["CommonTree_Dead_Snow_2", 6.2], "tree_c": ["CommonTree_Dead_Snow_3", 6.4],
	"tree_d": ["CommonTree_Dead_Snow_4", 5.8], "tree_e": ["CommonTree_Dead_Snow_5", 5.4], "birch_a": ["BirchTree_Dead_3", 6.4], "birch_b": ["BirchTree_Dead_Snow_2", 5.6]}
const BARK := {"Wood": "4a3d36", "White": "c9cbc4", "Black": "34332f", "Snow": "c4ccd6"}

## Car palettes: texture colour (or material name) -> [slot, colour].
const GLASS := [0, "0e1418"]
const RUBBER := [0, "141517"]
const CARS := {
	"sedan": ["BasicCar", "CarTexture", {"75708f": RUBBER, "f3e641": [0, "8b8d8c"], "5ea0f2": [1, "ffffff"], "ffffff": [0, "b9bbb8"], "5aebeb": GLASS}],
	"hatch": ["SimpleCarShort", "CarTexture", {"75708f": RUBBER, "5ea0f2": [1, "ffffff"], "ffffff": [1, "a0a0a0"], "5aebeb": GLASS}],
	"police": ["CopCar", "CopTexture", {"251e2d": [1, "ffffff"], "ffffff": [0, "d5d8da"], "5aebeb": GLASS, "d2d2d2": [0, "6d7072"], "ee2d36": [6, "ff3a2c"], "5ea0f2": [6, "3a7dff"]}],
	"taxi": ["Taxi", "TaxiTexture", {"e8df73": [1, "ffffff"], "29291d": RUBBER, "5aebeb": GLASS, "dfdfd9": [0, "8b8d8c"], "ffffff": [6, "fff2cf"]}],
	"ambulance": ["Ambulance", "", {"White": [1, "ffffff"], "Red": [0, "c8402f"], "Windows": GLASS, "Bumper": [0, "3a3c3e"], "Lights": [0, "b9bbb8"], "Grey": [0, "7a7d7f"], "Material": RUBBER}],
	"van": ["Ambulance", "", {"White": [1, "ffffff"], "Red": [1, "d0d0d0"], "Windows": GLASS, "Bumper": [0, "2a2c2e"], "Lights": [0, "b9bbb8"], "Grey": [1, "b0b0b0"], "Material": RUBBER}],
}

var bodies := {
	"man": {
		"coat": {"tails": true, "parts": [["suit", "Body", {"Suit": [COAT, 1.0]}], ["suit", "Legs", {"Suit": [LEGS, 1.0]}], ["suit", "Feet", {}]]},
		"suit": {"parts": [["suit", "Body", {"Suit": [COAT, 1.0]}], ["suit", "Legs", {"Suit": [COAT, 0.85]}], ["suit", "Feet", {}]]},
		"jacket": {"parts": [["casual", "Body", {"Purple": [COAT, 1.0], "White": [COAT, 0.7], "LightBlue": [COAT, 0.7]}], ["tee", "Legs", {"LightBlue": [LEGS, 1.0]}], ["worker", "Feet", {}]]},
		"work": {"parts": [["worker", "Body", {"LightBrown": [COAT, 0.7], "Worker_Vest": [COAT, 1.0]}], ["worker", "Legs", {"Brown": [LEGS, 1.0], "Brown2": [LEGS, 0.8], "LightBrown": [LEGS, 1.0]}], ["worker", "Feet", {}]]},
		"rough": {"parts": [["rough", "Body", {"Green": [COAT, 1.0], "LightGreen": [COAT, 0.75]}], ["rough", "Legs", {"Brown": [LEGS, 1.0], "Brown2": [LEGS, 0.8]}], ["rough", "Feet", {}]]},
		"armour": {"parts": [["swat", "Body", {"Swat": [COAT, 1.0]}], ["swat", "Legs", {"Swat": [COAT, 0.8]}], ["swat", "Feet", {}]]},
		"plain": {"parts": [["tee", "Body", {"White": [COAT, 1.0], "LightBrown": [COAT, 0.85], "Red_Dark": [COAT, 0.85]}], ["tee", "Legs", {"LightBlue": [COAT, 0.9]}], ["suit", "Feet", {}]]},
	},
	"woman": {
		"coat": {"tails": true, "parts": [["casual", "Body", {"White": [COAT, 1.0], "Grey": [COAT, 0.8], "Brown": [COAT, 0.7]}], ["casual", "Legs", {"Orange": [LEGS, 1.0], "Brown": [COAT, 0.7], "Grey": [COAT, 0.7]}], ["casual", "Feet", {}]]},
		"jacket": {"parts": [["rough", "Body", {"Green": [COAT, 0.8], "LightGreen": [COAT, 1.0], "White": [COAT, 1.0], "Brown_02": [COAT, 0.7]}], ["casual", "Legs", {"Orange": [LEGS, 1.0]}], ["rough", "Feet", {}]]},
		"dress": {"parts": [["formal", "Body", {"LimeGreen": [COAT, 1.0], "Gold": [COAT, 0.7]}], ["formal", "Legs", {"LimeGreen": [COAT, 1.0]}], ["casual", "Feet", {}]]},
		"plain": {"parts": [["casual", "Body", {"White": [COAT, 1.0], "Grey": [COAT, 0.85]}], ["casual", "Legs", {"Orange": [COAT, 0.9]}], ["casual", "Feet", {}]]},
	},
}
var heads := {"man": ["suit", "casual", "tee", "beach", "rough"], "woman": ["casual", "formal", "rough"]}

var out := ""


func _init() -> void:
	out = OS.get_cmdline_user_args()[0]
	_people("man", MEN)
	_people("woman", WOMEN)
	for c in CARS:
		_car(c)
	_beast("dog", "m/Dog.fbx", 1.2, {"Dog": [COAT, 1.0]})
	_beast("cat", "m/Cat.fbx", 0.85, {"Grey": [COAT, 1.0]})
	_rat()
	for t in TREES:
		_tree(t)
	_bench()
	quit()


## ------------------------------------------------------------------ people

func _keep(b: String) -> bool:
	return not (b.begins_with("Index") or b.begins_with("Middle") or b.begins_with("Ring") or b.begins_with("Pinky") or b.begins_with("Thumb") or b.begins_with("PT"))


func _people(sex: String, packs: Dictionary) -> void:
	var src := {}
	for k in packs:
		src[k] = load("res://" + packs[k]).instantiate()
	var first: Node = src.values()[0]
	var sk: Skeleton3D = first.find_children("*", "Skeleton3D")[0]
	var arm := _world(sk)
	var turn := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var a := turn * arm                       # skeleton space -> metres, facing -Z
	var k := arm.basis.get_scale().x
	var skin0: Skin = first.find_children("*", "MeshInstance3D")[0].skin
	# The clean skeleton: rest is the bind pose; feet hang from the legs.
	var names: Array[String] = []
	var parent := {}
	var old := {}
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		old[n] = i
		if _keep(n):
			names.append(n)
			parent[n] = sk.get_bone_name(sk.get_bone_parent(i)) if sk.get_bone_parent(i) >= 0 else ""
	parent["Foot.L"] = "LowerLeg.L"
	parent["Foot.R"] = "LowerLeg.R"
	names.sort_custom(func(x, y): return _depth(x, parent) < _depth(y, parent) if _depth(x, parent) != _depth(y, parent) else x < y)
	var bind := {}
	for i in skin0.get_bind_count():
		var n := String(skin0.get_bind_name(i))
		if n == "":
			n = sk.get_bone_name(skin0.get_bind_bone(i))
		bind[n] = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO) * skin0.get_bind_pose(i) * a.affine_inverse()
	var rest := {}
	for n in names:
		rest[n] = (bind[n] as Transform3D).affine_inverse().orthonormalized()
	var clean := Skeleton3D.new()
	clean.name = "Skeleton3D"
	var skin := Skin.new()
	for n in names:
		clean.add_bone(n)
	for i in names.size():
		var n := names[i]
		if parent[n] != "":
			clean.set_bone_parent(i, names.find(parent[n]))
		clean.set_bone_rest(i, (rest[parent[n]] as Transform3D).affine_inverse() * rest[n] if parent[n] != "" else rest[n])
		skin.add_named_bind(n, (rest[n] as Transform3D).affine_inverse())
	clean.reset_bone_poses()
	var ps := PackedScene.new()
	var root := Node3D.new()
	root.name = "Rig"
	root.add_child(clean)
	clean.owner = root
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	root.add_child(ap)
	ap.owner = root
	ap.add_animation_library("", _clips(first, sk, a, k, names, parent))
	ps.pack(root)
	ResourceSaver.save(ps, "%s/%s_rig.scn" % [out, sex], ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(skin, "%s/%s_skin.res" % [out, sex], ResourceSaver.FLAG_COMPRESS)
	for b in bodies[sex]:
		var acc := _new()
		for p in bodies[sex][b].parts:
			_add(acc, _part(src[p[0]], p[1]), a, names, p[2], p[1])
		if bodies[sex][b].get("tails", false):
			_tails(acc, names, rest)
		_save(acc, "%s_%s" % [sex, b])
	for h in heads[sex]:
		var m := _part(src[h], "Head")
		var acc := _new()
		_add(acc, m, a, names, {}, "Head")
		_save(acc, "%s_head_%s" % [sex, h])
		var capped := _new()
		_add(capped, m, a, names, {}, "Head", true)
		_save(capped, "%s_head_%s_cap" % [sex, h])
	print(sex, " bones ", names.size(), " head at ", rest["Head"].origin)


func _depth(n: String, parent: Dictionary) -> int:
	var d := 0
	while parent[n] != "":
		n = parent[n]
		d += 1
	return d


func _world(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n is Node3D:
		t = n.transform * t
		n = n.get_parent()
	return t


func _part(scene: Node, what: String) -> MeshInstance3D:
	for m in scene.find_children("*", "MeshInstance3D"):
		if String(m.name).ends_with(what) or (what == "Legs" and String(m.name).ends_with("Pants")):
			return m
	push_error("no part " + what)
	return null


## Plays each clip on the original rig and writes it down for the clean one.
func _clips(scene: Node, sk: Skeleton3D, a: Transform3D, k: float, names: Array[String], parent: Dictionary) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer")[0]
	for c in [["idle", "Idle_Neutral"], ["walk", "Walk"], ["run", "Run"], ["aim", "Idle_Gun_Pointing"]]:
		var from := ap.get_animation("CharacterArmature|" + c[1])
		var to := Animation.new()
		to.length = from.length
		to.loop_mode = Animation.LOOP_LINEAR
		var rot := {}
		for n in names:
			rot[n] = to.add_track(Animation.TYPE_ROTATION_3D)
			to.track_set_path(rot[n], "Skeleton3D:" + n)
		var hip := to.add_track(Animation.TYPE_POSITION_3D)
		to.track_set_path(hip, "Skeleton3D:Body")
		var foot := [1e9, -1e9]
		var steps := ceili(from.length * 15.0)
		for s in steps + 1:
			var t := from.length * s / steps
			_pose(sk, from, t)
			var g := {}
			for n in names:
				g[n] = (a * _global(sk, sk.find_bone(n))).orthonormalized()
			for n in names:
				var l: Transform3D = g[parent[n]].affine_inverse() * g[n] if parent[n] != "" else g[n]
				to.rotation_track_insert_key(rot[n], t, l.basis.get_rotation_quaternion())
				if n == "Body":
					to.position_track_insert_key(hip, t, l.origin)
			foot = [minf(foot[0], g["Foot.L"].origin.z), maxf(foot[1], g["Foot.L"].origin.z)]
		to.optimize(0.004, 0.004, 3)
		lib.add_animation(c[0], to)
		print("  clip ", c[0], " ", to.length, "s, foot travels ", foot[1] - foot[0], " m, ground speed about ", 2.0 * (foot[1] - foot[0]) / to.length)
	return lib


func _global(sk: Skeleton3D, i: int) -> Transform3D:
	var t := Transform3D.IDENTITY
	while i >= 0:
		t = sk.get_bone_pose(i) * t
		i = sk.get_bone_parent(i)
	return t


## ------------------------------------------------------------------ meshes

func _new() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "i": PackedInt32Array()}


func _slot_colour(slot: int, c: Color) -> Color:
	return Color(c.r, c.g, c.b, slot / 8.0)


func _add(acc: Dictionary, mi: MeshInstance3D, a: Transform3D, names: Array[String], map: Dictionary, part: String, capped := false) -> void:
	var skin := mi.skin
	var sk := mi.get_parent() as Skeleton3D
	var bone_of := []
	var bone_name := []
	for i in skin.get_bind_count():
		var n := String(skin.get_bind_name(i))
		if n == "":
			n = sk.get_bone_name(skin.get_bind_bone(i))
		bone_name.append(n)
		while not n in names:
			n = sk.get_bone_name(sk.get_bone_parent(sk.find_bone(n)))
		bone_of.append(names.find(n))
	var nb := a.basis.orthonormalized()
	# Where a cap sits: on the skull, just above the eyebrows.
	var brim := 1e9
	var brow := []
	if capped:
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(s).resource_name.begins_with("Eyebrow") or mi.mesh.surface_get_material(s).resource_name == "Eye":
				for v in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					brow.append((a * v).y)
		var box := a * mi.mesh.get_aabb()
		brim = (brow.max() + 0.012) if not brow.is_empty() else box.position.y + box.size.y * 0.62
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var mat: BaseMaterial3D = mi.mesh.surface_get_material(s)
		var nm := mat.resource_name
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bs.size() / vs.size()
		var base: int = acc.v.size()
		var hair := part == "Head" and (nm.begins_with("Hair") or nm.begins_with("Eyebrow") or nm == "Moustache" or (nm in ["Red", "Brown"]))
		for i in vs.size():
			var best := 0
			for j in 4:
				if ws[i * per + j] > ws[i * per + best]:
					best = j
				acc.b.append(bone_of[bs[i * per + j]])
				acc.w.append(ws[i * per + j])
			var main: String = bone_name[bs[i * per + best]]
			var col := _slot_colour(FIXED, mat.albedo_color)
			if map.has(nm):
				col = _slot_colour(map[nm][0], Color.WHITE * map[nm][1])
			elif hair:
				col = _slot_colour(HAIR, Color.WHITE)
			elif nm.begins_with("Skin"):
				# It is winter: bare arms and legs become sleeves and trousers.
				var hand := main.begins_with("Wrist") or not _keep(main)
				if part == "Head" or hand or main == "Neck" or main == "Head":
					col = _slot_colour(SKIN, Color.WHITE)
				elif part == "Body":
					col = _slot_colour(COAT, Color.WHITE)
				else:
					col = _slot_colour(LEGS, Color.WHITE)
			acc.v.append(a * vs[i])
			acc.n.append((nb * ns[i]).normalized())
			acc.c.append(col)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			if capped and hair:
				var top := maxf(maxf((a * vs[idx[t]]).y, (a * vs[idx[t + 1]]).y), (a * vs[idx[t + 2]]).y)
				if top > brim + 0.02:
					continue
			for q in 3:
				acc.i.append(base + idx[t + q])
	if capped:
		_cap(acc, brim, names.find("Head"))


func _vert(acc: Dictionary, p: Vector3, n: Vector3, c: Color, bones: Array, weights: Array) -> void:
	acc.v.append(p)
	acc.n.append(n.normalized())
	acc.c.append(c)
	for j in 4:
		acc.b.append(bones[j])
		acc.w.append(weights[j])


## A knitted cap with a short peak, sized to the skull it sits on.
func _cap(acc: Dictionary, y: float, bone: int) -> void:
	var lo := Vector3(1e9, 0, 1e9)
	var hi := Vector3(-1e9, 0, -1e9)
	var top := -1e9
	for v in acc.v:
		top = maxf(top, v.y)
	for i in acc.v.size():
		var v: Vector3 = acc.v[i]
		if roundi(acc.c[i].a * 8.0) == SKIN and v.y > y - 0.03 and v.y < y + 0.05:
			lo = Vector3(minf(lo.x, v.x), 0, minf(lo.z, v.z))
			hi = Vector3(maxf(hi.x, v.x), 0, maxf(hi.z, v.z))
	var c := (lo + hi) / 2.0
	var r := (hi - lo) / 2.0 + Vector3(0.012, 0, 0.012)
	var col := _slot_colour(CAP, Color.WHITE)
	var dark := _slot_colour(CAP, Color.WHITE * 0.65)
	var seg := 14
	var rings := [[0.0, 1.0, dark], [0.028, 1.03, dark], [0.03, 1.0, col], [0.075, 0.9, col], [0.102, 0.6, col], [0.11, 0.0, col]]
	var base: int = acc.v.size()
	for ring in rings:
		for s in seg:
			var t := TAU * s / seg
			var d := Vector3(cos(t), 0, sin(t))
			_vert(acc, c + Vector3(d.x * r.x * ring[1], y + ring[0], d.z * r.z * ring[1]), d + Vector3(0, ring[0] * 9.0, 0), ring[2], [bone, 0, 0, 0], [1, 0, 0, 0])
	for q in rings.size() - 1:
		for s in seg:
			var i0 := base + q * seg + s
			var i1 := base + q * seg + (s + 1) % seg
			acc.i.append_array([i0, i1, i0 + seg, i1, i1 + seg, i0 + seg])
	base = acc.v.size()
	for s in 7:   # the peak
		var t := lerpf(-0.95, 0.95, s / 6.0)
		var d := Vector3(sin(t), 0, -cos(t))
		_vert(acc, c + Vector3(d.x * r.x, y + 0.012, d.z * r.z), Vector3.UP, dark, [bone, 0, 0, 0], [1, 0, 0, 0])
		_vert(acc, c + Vector3(d.x * r.x * 1.05, y - 0.006, d.z * r.z - 0.055 * cos(t)), Vector3.UP, dark, [bone, 0, 0, 0], [1, 0, 0, 0])
	for s in 6:
		var i := base + s * 2
		acc.i.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])


## The lower half of a winter coat: hangs from the hips, follows the thighs.
func _tails(acc: Dictionary, names: Array[String], rest: Dictionary) -> void:
	var hip: float = rest["Hips"].origin.y
	var top := hip + 0.1
	var hem := 0.52
	# Fit it round what is already there.
	var c := Vector3.ZERO
	var lo := Vector3(1e9, 0, 1e9)
	var hi := Vector3(-1e9, 0, -1e9)
	for v in acc.v:
		if absf(v.y - top) < 0.025 and absf(v.x) < 0.3:
			lo = Vector3(minf(lo.x, v.x), 0, minf(lo.z, v.z))
			hi = Vector3(maxf(hi.x, v.x), 0, maxf(hi.z, v.z))
	c = (lo + hi) / 2.0
	var r := (hi - lo) / 2.0 + Vector3(0.012, 0, 0.012)
	var h := names.find("Hips")
	var l := names.find("UpperLeg.L")
	var rr := names.find("UpperLeg.R")
	var left := signf(rest["UpperLeg.L"].origin.x)
	var seg := 18
	var base: int = acc.v.size()
	var rows := 6
	for q in rows:
		var f := maxf(0.0, (q - 1) / float(rows - 2))   # the first row tucks in under the belt
		for s in seg + 1:   # open at the front
			var t := lerpf(0.02, TAU - 0.02, s / float(seg)) - PI / 2.0
			var d := Vector3(cos(t), 0, sin(t))
			var spread := lerpf(1.0, 1.3, pow(f, 0.7)) if q > 0 else 0.8
			var p := Vector3(c.x + d.x * r.x * spread, lerpf(top, hem, f) + (0.012 if q == 0 else 0.0), c.z + d.z * r.z * (lerpf(1.0, 1.4, pow(f, 0.7)) if q > 0 else 0.8))
			var side := smoothstep(-0.1, 0.1, d.x * left)
			var leg := f * 0.72
			var shade := 0.8 if q == rows - 1 or q == 0 else 1.0
			_vert(acc, p, d + Vector3(0, 0.25, 0), _slot_colour(COAT, Color.WHITE * shade), [h, l, rr, 0], [1.0 - leg, leg * side, leg * (1.0 - side), 0])
	for q in rows - 1:
		for s in seg:
			var i0 := base + q * (seg + 1) + s
			acc.i.append_array([i0, i0 + seg + 1, i0 + 1, i0 + 1, i0 + seg + 1, i0 + seg + 2])


func _save(acc: Dictionary, file: String) -> void:
	var m := _mesh(acc)
	ResourceSaver.save(m, "%s/%s.res" % [out, file], ResourceSaver.FLAG_COMPRESS)
	print("  ", file, " ", acc.i.size() / 3, " tris ", m.get_aabb())


func _mesh(acc: Dictionary) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = acc.v
	arr[Mesh.ARRAY_NORMAL] = acc.n
	arr[Mesh.ARRAY_COLOR] = acc.c
	arr[Mesh.ARRAY_INDEX] = acc.i
	if not acc.b.is_empty():
		arr[Mesh.ARRAY_BONES] = acc.b
		arr[Mesh.ARRAY_WEIGHTS] = acc.w
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(60.0, 25.0, [])
	return im.get_mesh()


## ------------------------------------------------------------------ cars

## A body and four wheels, nose to -Z, tyres on the ground, 1.9 m wide.
func _car(kind: String) -> void:
	var spec: Array = CARS[kind]
	var scene: Node = load("res://m/%s.fbx" % spec[0]).instantiate()
	var img: Image = Image.load_from_file("res://m/%s.png" % spec[1]) if spec[1] != "" else null
	var meshes := scene.find_children("*", "MeshInstance3D")
	var body: MeshInstance3D
	for m in meshes:
		if not "heels" in String(m.name):
			body = m
	var box := _world(body) * body.mesh.get_aabb()
	var low := box.position.y
	for m in meshes:
		low = minf(low, (_world(m) * m.mesh.get_aabb()).position.y)
	var k := (2.05 if spec[1] == "" else 1.9) / box.size.x
	var c := box.get_center()
	var fit := Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * k), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -Vector3(c.x, low, c.z))
	var root := Node3D.new()
	root.name = "Car"
	var acc := _new()
	_paint(acc, body, fit * _world(body), img, spec[2])
	# Where the lamps sit: the skin of the car at lamp height.
	var ends := [0.0, 0.0]
	for v in acc.v:
		if absf(v.y - 0.66) < 0.14 and absf(v.x) > 0.4 and absf(v.x) < 0.85:
			ends = [minf(ends[0], v.z), maxf(ends[1], v.z)]
	var span := fit * box
	if ends[1] < span.end.z * 0.85:   # a flat back has no vertices at that height
		ends[1] = span.end.z - 0.03
	root.set_meta("ends", ends)
	root.set_meta("top", (fit * box).end.y)
	_child(root, root, "Body", acc, Vector3.ZERO)
	var wheels := []
	for m in meshes:
		if m == body:
			continue
		for side in [-1.0, 1.0]:
			var w := _new()
			_paint(w, m, fit * _world(m), img, spec[2], side)
			var b := AABB(w.v[0], Vector3.ZERO)
			for v in w.v:
				b = b.expand(v)
			for i in w.v.size():
				w.v[i] -= b.get_center()
			wheels.append([b.get_center(), w])
	wheels.sort_custom(func(x, y): return x[0].x < y[0].x if absf(x[0].x - y[0].x) > 0.3 else x[0].z < y[0].z)
	for i in 4:
		_child(root, root, "Wheel%d" % i, wheels[i][1], wheels[i][0])
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "%s/car_%s.scn" % [out, kind], ResourceSaver.FLAG_COMPRESS)
	print(kind, " ", fit * box, " lamps ", ends, " wheels ", wheels.map(func(x): return x[0]))


func _child(root: Node, parent: Node, nm: String, acc: Dictionary, at: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.name = nm
	m.mesh = _mesh(acc)
	m.position = at
	parent.add_child(m)
	m.owner = root


func _paint(acc: Dictionary, mi: MeshInstance3D, a: Transform3D, img: Image, map: Dictionary, side := 0.0) -> void:
	acc.b = PackedInt32Array()
	var nb := a.basis.orthonormalized()
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var mid: Vector3 = (arr[Mesh.ARRAY_VERTEX][idx[t]] + arr[Mesh.ARRAY_VERTEX][idx[t + 1]] + arr[Mesh.ARRAY_VERTEX][idx[t + 2]]) / 3.0
			if side != 0.0 and signf((a * mid).x) != side:
				continue
			var key: String = mi.mesh.surface_get_material(s).resource_name
			if img:
				var uv: Vector2 = (arr[Mesh.ARRAY_TEX_UV][idx[t]] + arr[Mesh.ARRAY_TEX_UV][idx[t + 1]] + arr[Mesh.ARRAY_TEX_UV][idx[t + 2]]) / 3.0
				key = img.get_pixel(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1), clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1)).to_html(false)
			if side != 0.0 and map.has(key) and map[key][0] == 1:
				key = "tyre"      # the police palette paints its tyres
			var hit: Array = map.get(key, RUBBER)
			for q in 3:
				acc.i.append(acc.v.size())
				acc.v.append(a * arr[Mesh.ARRAY_VERTEX][idx[t + q]])
				acc.n.append((nb * arr[Mesh.ARRAY_NORMAL][idx[t + q]]).normalized())
				acc.c.append(_slot_colour(hit[0], Color(hit[1])))


## --------------------------------------------------------------- animals

func _beast(kind: String, file: String, length: float, map: Dictionary) -> void:
	var scene: Node = load("res://" + file).instantiate()
	var mi: MeshInstance3D = scene.find_children("*", "MeshInstance3D")[0]
	var sk: Skeleton3D = scene.find_children("*", "Skeleton3D")[0]
	var skin0 := mi.skin
	# Measured on the pose it is modelled in, not the bind pose, which lies on its side.
	var a := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO) * _world(sk)
	var posed := []
	var arr := mi.mesh.surface_get_arrays(0)
	var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer")[0]
	var clips := [["idle", "Idle"], ["walk", "Walking"]]
	_pose(sk, _find(ap, "Idle"), 0.0)
	var binds := []
	for i in skin0.get_bind_count():
		var b := sk.find_bone(skin0.get_bind_name(i)) if String(skin0.get_bind_name(i)) != "" else skin0.get_bind_bone(i)
		binds.append([b, _global(sk, b) * skin0.get_bind_pose(i)])
	var per: int = arr[Mesh.ARRAY_BONES].size() / arr[Mesh.ARRAY_VERTEX].size()
	var box := AABB()
	var nose := [1e9, 0, Vector3.ZERO]
	for i in arr[Mesh.ARRAY_VERTEX].size():
		var p := Vector3.ZERO
		for j in per:
			p += (binds[arr[Mesh.ARRAY_BONES][i * per + j]][1] * arr[Mesh.ARRAY_VERTEX][i]) * arr[Mesh.ARRAY_WEIGHTS][i * per + j]
		p = a * p
		box = AABB(p, Vector3.ZERO) if i == 0 else box.expand(p)
		if p.z < nose[0]:
			nose = [p.z, binds[arr[Mesh.ARRAY_BONES][i * per]][0], p]
	var k := length / box.size.z
	a = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -Vector3(box.get_center().x, box.position.y, box.get_center().z)) * a
	var ks := a.basis.get_scale().x
	var names: Array[String] = []
	var parent := {}
	for i in sk.get_bone_count():
		names.append(sk.get_bone_name(i))
		parent[names[i]] = sk.get_bone_name(sk.get_bone_parent(i)) if sk.get_bone_parent(i) >= 0 else ""
	var clean := Skeleton3D.new()
	clean.name = "Skeleton3D"
	var skin := Skin.new()
	var first := {}
	for i in names.size():
		clean.add_bone(names[i])
		first[names[i]] = (a * _global(sk, i)).orthonormalized()
	for i in names.size():
		if parent[names[i]] != "":
			clean.set_bone_parent(i, names.find(parent[names[i]]))
			clean.set_bone_rest(i, first[parent[names[i]]].affine_inverse() * first[names[i]])
		else:
			clean.set_bone_rest(i, first[names[i]])
	for b in names.size():     # in bone order, which is how _add() numbers them
		var pose: Transform3D = first[names[b]].affine_inverse()
		for i in binds.size():
			if binds[i][0] == b:
				pose = Transform3D(Basis.from_scale(Vector3.ONE * ks), Vector3.ZERO) * skin0.get_bind_pose(i) * a.affine_inverse()
		skin.add_named_bind(names[b], pose)
	clean.reset_bone_poses()
	var root := Node3D.new()
	root.name = "Rig"
	root.add_child(clean)
	clean.owner = root
	var lib := AnimationLibrary.new()
	for c in clips:
		var from := _find(ap, c[1])
		var to := Animation.new()
		to.length = from.length
		to.loop_mode = Animation.LOOP_LINEAR
		for n in names:
			to.track_set_path(to.add_track(Animation.TYPE_ROTATION_3D), "Skeleton3D:" + n)
			to.track_set_path(to.add_track(Animation.TYPE_POSITION_3D), "Skeleton3D:" + n)
		var steps := ceili(from.length * 12.0)
		for st in steps + 1:
			var t := from.length * st / steps
			_pose(sk, from, t)
			var g := {}
			for i in names.size():
				g[names[i]] = (a * _global(sk, i)).orthonormalized()
			for i in names.size():
				var n := names[i]
				var l: Transform3D = g[parent[n]].affine_inverse() * g[n] if parent[n] != "" else g[n]
				to.rotation_track_insert_key(i * 2, t, l.basis.get_rotation_quaternion())
				to.position_track_insert_key(i * 2 + 1, t, l.origin)
		to.optimize(0.004, 0.004, 3)
		lib.add_animation(c[0], to)
	var player := AnimationPlayer.new()
	player.name = "Anim"
	root.add_child(player)
	player.owner = root
	player.add_animation_library("", lib)
	var acc := _new()
	_add(acc, mi, a, names, map, "Fur")
	var m := MeshInstance3D.new()
	m.name = "Fur"
	m.mesh = _mesh(acc)
	m.skin = skin
	clean.add_child(m)
	m.owner = root
	m.skeleton = NodePath("..")
	root.set_meta("head", names[nose[1]])
	root.set_meta("nose", Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO) * (nose[2] - Vector3(box.get_center().x, box.position.y, box.get_center().z)))
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "%s/%s.scn" % [out, kind], ResourceSaver.FLAG_COMPRESS)
	print(kind, " ", box.size * k, " head ", root.get_meta("head"), " nose ", root.get_meta("nose"), " bones ", names.size())


func _find(ap: AnimationPlayer, tail: String) -> Animation:
	for n in ap.get_animation_list():
		if n.ends_with(tail):
			return ap.get_animation(n)
	return null


func _pose(sk: Skeleton3D, from: Animation, t: float) -> void:
	sk.reset_bone_poses()
	for tr in from.get_track_count():
		var b := sk.find_bone(from.track_get_path(tr).get_concatenated_subnames())
		if b < 0:
			continue
		match from.track_get_type(tr):
			Animation.TYPE_POSITION_3D: sk.set_bone_pose_position(b, from.position_track_interpolate(tr, t))
			Animation.TYPE_ROTATION_3D: sk.set_bone_pose_rotation(b, from.rotation_track_interpolate(tr, t))
			Animation.TYPE_SCALE_3D: sk.set_bone_pose_scale(b, from.scale_track_interpolate(tr, t))


## The rat keeps its photographed fur as vertex colours, so it needs no texture.
func _rat() -> void:
	var scene: Node = load("res://m/rat/street_rat_1k.gltf").instantiate()
	var mi: MeshInstance3D = scene.find_children("*", "MeshInstance3D")[0]
	var img := Image.load_from_file("res://m/rat/textures/street_rat_diff_1k.jpg")
	var arr := mi.mesh.surface_get_arrays(0)
	var box := mi.mesh.get_aabb()
	var k := 0.95 / box.size.z
	var a := Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * k), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -Vector3(box.get_center().x, box.position.y, box.get_center().z))
	var acc := _new()
	for i in arr[Mesh.ARRAY_VERTEX].size():
		var uv: Vector2 = arr[Mesh.ARRAY_TEX_UV][i]
		var c := img.get_pixel(clampi(int(uv.x * img.get_width()), 0, img.get_width() - 1), clampi(int(uv.y * img.get_height()), 0, img.get_height() - 1))
		acc.v.append(a * arr[Mesh.ARRAY_VERTEX][i])
		acc.n.append(Basis(Vector3.UP, PI) * arr[Mesh.ARRAY_NORMAL][i])
		acc.c.append(_slot_colour(FIXED, c.lightened(0.5)))
	# The scan is far too dense for something this small: keep a light version of it.
	acc.i = arr[Mesh.ARRAY_INDEX]
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = acc.v
	a2[Mesh.ARRAY_NORMAL] = acc.n
	a2[Mesh.ARRAY_INDEX] = acc.i
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a2)
	im.generate_lods(60.0, 25.0, [])
	for l in im.get_surface_lod_count(0):
		acc.i = im.get_surface_lod_indices(0, l)
		if acc.i.size() / 3 < 5000:
			break
	# Drop the vertices nothing uses any more.
	var used := {}
	var small := _new()
	for i in acc.i:
		if not used.has(i):
			used[i] = small.v.size()
			small.v.append(acc.v[i])
			small.n.append(acc.n[i])
			small.c.append(acc.c[i])
		small.i.append(used[i])
	_save(small, "rat")


## ---------------------------------------------------------------- street

func _tree(nm: String) -> void:
	var scene: Node = load("res://n/%s.fbx" % TREES[nm][0]).instantiate()
	var mi: MeshInstance3D = scene.find_children("*", "MeshInstance3D")[0]
	var a := _world(mi)
	var box := a * mi.mesh.get_aabb()
	a = Transform3D(Basis.from_scale(Vector3.ONE * TREES[nm][1] / box.size.y), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -Vector3(0, box.position.y + 0.04, 0)) * a
	var acc := _new()
	var foot := Vector3.ZERO
	var n := 0
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var base: int = acc.v.size()
		var col := Color(BARK.get(mi.mesh.surface_get_material(s).resource_name, "4a3d36"))
		for i in arr[Mesh.ARRAY_VERTEX].size():
			var p: Vector3 = a * arr[Mesh.ARRAY_VERTEX][i]
			acc.v.append(p)
			acc.n.append((a.basis.orthonormalized() * arr[Mesh.ARRAY_NORMAL][i]).normalized())
			acc.c.append(_slot_colour(FIXED, col))
			if p.y < 0.25:
				foot += p
				n += 1
		for i in arr[Mesh.ARRAY_INDEX]:
			acc.i.append(base + i)
	foot = foot / maxi(n, 1) * Vector3(1, 0, 1)
	for i in acc.v.size():   # trunk over the spot that is solid
		acc.v[i] -= foot
	_save(acc, nm)


func _bench() -> void:
	var scene: Node = load("res://n/bench/painted_wooden_bench_1k.gltf").instantiate()
	var mi: MeshInstance3D = scene.find_children("*", "MeshInstance3D")[0]
	var img := Image.load_from_file("res://n/bench/textures/painted_wooden_bench_diff_1k.jpg")
	img.resize(64, 64, Image.INTERPOLATE_LANCZOS)   # flat paint, to match everything else
	var arr := mi.mesh.surface_get_arrays(0)
	var box := mi.mesh.get_aabb()
	var acc := _new()
	for i in arr[Mesh.ARRAY_VERTEX].size():
		var uv: Vector2 = arr[Mesh.ARRAY_TEX_UV][i]
		acc.v.append((arr[Mesh.ARRAY_VERTEX][i] - Vector3(box.get_center().x, box.position.y, box.get_center().z)) * Vector3(1.55, 1.05, 1.0))
		acc.n.append(arr[Mesh.ARRAY_NORMAL][i])
		acc.c.append(_slot_colour(FIXED, img.get_pixel(clampi(int(uv.x * 64), 0, 63), clampi(int(uv.y * 64), 0, 63)).lightened(0.12)))
	acc.i = arr[Mesh.ARRAY_INDEX]
	_save(acc, "bench")
