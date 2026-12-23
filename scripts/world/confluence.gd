class_name Confluence
## Trei Ape Island: the unfinished House of Culture, seen from every quarter,
## entered only at the end.

const VAULT := Vector3(-300, 0, 200)


static func build(c: City) -> void:
	var r := City.ISLAND
	c._slab(r.position.x, r.position.y, r.end.x, r.end.y, 0.0, Mats.ground(Color("474c4e"), 0.6))
	Mats.add_box(c, Vector3(r.get_center().x, -0.5, r.get_center().y), Vector3(r.size.x + 1, 0.9, r.size.y + 1), Mats.solid(Color("4f5457")))
	var w := City.CAUSEWAY
	c._slab(w.position.x, w.position.y, w.end.x, w.end.y, 0.02, Mats.ground(Color("4d5154"), 0.4))
	# Railings all round, open only at the causeway corner.
	c._bank(true, r.position.y, r.position.x, r.end.x, [], Mats.solid(Color("4c5257")))
	c._bank(true, r.end.y, w.end.x, r.end.x, [], Mats.solid(Color("4c5257")))
	c._bank(false, r.end.x, r.position.y, r.end.y, [], Mats.solid(Color("4c5257")))
	c._bank(false, r.position.x, r.position.y, w.position.y, [], Mats.solid(Color("4c5257")))
	c._bank(true, w.position.y, w.position.x, r.position.x, [], Mats.solid(Color("4c5257")))
	c._bank(false, w.position.x, w.position.y, 146, [], Mats.solid(Color("4c5257")))
	c._bank(false, w.end.x, r.end.y, w.end.y, [], Mats.solid(Color("4c5257")))
	c._bank(true, w.end.y, 107, w.end.x, [], Mats.solid(Color("4c5257")))
	# House of Culture
	c._enterable(117, 111, 142, 130, 24, Color("8a8577"), {"s": [[129.5, 3.0]]}, Color("6f6a5e"), 0.04)
	c._door(Vector3(129.5, 0, 130), 3.0, true, [], "House of Culture")
	Mats.add_box(c, Vector3(129.5, 29, 120), Vector3(13, 10, 10), Mats.facade(Color("7a7568"), true, 0.06))
	Mats.add_box(c, Vector3(129.5, 38, 120), Vector3(1.2, 10, 1.2), Mats.solid(Color("6a4a38")))
	Mats.add_box(c, Vector3(129.5, 43, 120), Vector3(1.6, 1.6, 1.6), Mats.glow(Color("ff3a2a"), 5.0))
	c._sign("DOM KULTURY  1974 -", Vector3(129.5, 7.5, 130.3), Color("cfc6a8"), 110)
	for x in [122.0, 137.0]:
		for z in [116.0, 124.0]:
			c._prop(Vector3(x, 0, z), Vector3(1.4, 3.2, 1.4), Color("7d776a"))
	c._prop(Vector3(129.5, 0, 112.4), Vector3(4, 2.4, 0.6), Color("5a6468"))
	c._light(Vector3(129.5, 4, 120), Color("a8c8b0"), 2.4, 16)
	c._light(Vector3(129.5, 3.6, 133), Color("a8f0e0"), 2.6, 11)
	var g := StaticBody3D.new()
	g.collision_layer = 8
	g.collision_mask = 0
	g.position = Vector3(104.5, 0, 146.5)
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(6, 3, 0.8)
	s.shape = b
	s.position.y = 1.5
	g.add_child(s)
	Mats.add_box(g, Vector3(0, 1.1, 0), Vector3(5.4, 2.2, 0.3), Mats.solid(Color("5a666c")))
	c.add_child(g)
	c.causeway_gate = g
	c._sign("NO ENTRY. STRUCTURE UNSAFE.\nMERIDIAN BIOSCIENCES", Vector3(104.5, 3.2, 147), Color("ffb14d"), 44)
	_vault(c)
	c.portal(Vector3(129.5, 0, 114), VAULT + Vector3(0, 0, 17), "Down, under the foundations", "Back up")
	c.places.merge({
		"causeway": Vector3(103, 0, 150), "culture_door": Vector3(129.5, 0, 133), "culture_hall": Vector3(129.5, 0, 121), "culture_stairs": Vector3(129.5, 0, 115),
		"valve_a": VAULT + Vector3(-13, 0, 12), "valve_b": VAULT + Vector3(13, 0, 12), "valve_c": VAULT + Vector3(-13, 0, -10),
		"vault_in": VAULT + Vector3(0, 0, 14), "vault_mid": VAULT, "tank": VAULT + Vector3(0, 0, -12), "tank_near": VAULT + Vector3(0, 0, -7), "tank_front": VAULT + Vector3(0, 0, -9),
	})


static func open_causeway() -> void:
	var g: StaticBody3D = Game.city.causeway_gate
	if is_instance_valid(g):
		g.queue_free()


static func _vault(c: City) -> void:
	var v := VAULT
	var w := Color("48524f")
	c.floors.append(Rect2(v.x - 16, v.z - 18, 32, 38))
	c._slab(v.x - 16, v.z - 18, v.x + 16, v.z + 20, 0.05, Mats.solid(Color("363d3c"), 0.4))
	c._inner(true, v.z - 18, v.x - 16, v.x + 16, [], w)
	c._inner(true, v.z + 20, v.x - 16, v.x + 16, [], w)
	c._inner(false, v.x - 16, v.z - 18, v.z + 20, [], w)
	c._inner(false, v.x + 16, v.z - 18, v.z + 20, [], w)
	c._inner(true, v.z + 8, v.x - 16, v.x + 16, [[v.x - 9, 2.0], [v.x + 9, 2.0]], w)
	c._inner(true, v.z - 5, v.x - 16, v.x + 16, [[v.x, 2.4]], w)
	for i in 6:   # thirty cells, most of them empty
		for s in [-1, 1]:
			c._prop(v + Vector3(s * 12.5, 0, -3.4 + i * 1.9), Vector3(4.6, 1.1, 0.5), Color("566260"))
	for x in [-6, -3, 3, 6]:
		c._prop(v + Vector3(x, 0, -15.8), Vector3(1.6, 2.6, 1.6), Color("3a4a4a"))
		Mats.add_box(c, v + Vector3(x, 1.4, -14.95), Vector3(1.1, 1.8, 0.08), Mats.glow(Color("3fae7a"), 1.2))
	c._light(v + Vector3(0, 3.4, -12), Color("7cf0ae"), 3.2, 13)
	for x in [-9, 9]:
		c._light(v + Vector3(x, 3, 2), Color("8fb8b0"), 1.8, 11)
	c._light(v + Vector3(0, 3, 14), Color("b8c8c0"), 2.6, 15)
	c._light(v + Vector3(0, 3, 1), Color("9fd8c0"), 2.6, 14)
	for k in ["a", "b", "c"]:
		var p: Vector3 = {"a": Vector3(-14.6, 0, 12), "b": Vector3(14.6, 0, 12), "c": Vector3(-14.6, 0, -10)}[k]
		Mats.add_box(c, v + p + Vector3(0, 1.2, 0), Vector3(0.5, 2.4, 1.4), Mats.solid(Color("6a4a3a")))
		c._solid(v.x + p.x - 0.25, v.z + p.z - 0.7, v.x + p.x + 0.25, v.z + p.z + 0.7)
		Mats.add_box(c, v + p + Vector3(-signf(p.x) * 0.4, 1.3, 0), Vector3(0.12, 0.8, 0.8), Mats.glow(Color("ff5a3a"), 2.4))
		c._light(v + p + Vector3(-signf(p.x) * 1.6, 2.4, 0), Color("ff7a5a"), 2.2, 7)
	# The feed: pipes from every cell to the big tank.
	Mats.add_box(c, v + Vector3(0, 1.9, -16.4), Vector3(3.2, 3.8, 1.8), Mats.solid(Color("3a4a4a")))
	c._solid(v.x - 1.6, v.z - 17.3, v.x + 1.6, v.z - 15.5)
	Mats.add_box(c, v + Vector3(0, 2.0, -15.45), Vector3(2.4, 3.0, 0.1), Mats.glow(Color("5fe8a0"), 2.0))
	for x in [-8.6, 8.6]:
		Mats.add_box(c, v + Vector3(x, 0.14, 1), Vector3(0.3, 0.2, 11), Mats.glow(Color("2f8a5a"), 0.9))
