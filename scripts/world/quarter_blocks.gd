class_name QuarterBlocks
## The Blocks: families, pensioners, shift workers. Everyone knows everyone.

const APARTMENT := Vector3(-300, 0, 60)


static func build(c: City) -> void:
	var o: Vector3 = City.QUARTERS[1].c
	var panel := [Color("77706a"), Color("6a7274"), Color("7c7468"), Color("636b70")]
	var yard := Mats.ground(Color("3b4040"), 0.6)
	c._slab(o.x - 72, -56, o.x + 64, 48, 0.012, yard)
	# Panel slabs around the playground; Block 14 is the one with the green door.
	c._block(o.x - 68, -53, o.x - 42, -42, 27, panel[0], 0.45)
	c._block(o.x - 36, -53, o.x - 11, -42, 27, panel[1], 0.45)
	c._sign("14", Vector3(o.x - 23, 6.4, -41.8), Color("9be3a0"), 110)
	c._prop(Vector3(o.x - 23, 0, -41.7), Vector3(2.2, 2.4, 0.4), Color("3f7a55"))
	c._light(Vector3(o.x - 23, 3, -39.6), Color("ffd9a0"), 2.2, 8)
	c._block(o.x - 71, -36, o.x - 61, -12, 24, panel[2], 0.45)
	# Playground
	for p in [[-44, -28], [-38, -22], [-30, -30]]:
		c._prop(o + Vector3(p[0], 0, p[1]), Vector3(2.6, 0.5, 0.3), Color("b8573a"))
	c._prop(o + Vector3(-34, 0, -17), Vector3(0.3, 2.6, 3.4), Color("4a6f8f"))
	c._prop(o + Vector3(-31, 0, -17), Vector3(0.3, 2.6, 3.4), Color("4a6f8f"))
	Mats.add_box(c, o + Vector3(-32.5, 2.6, -17), Vector3(3.3, 0.2, 0.2), Mats.solid(Color("4a6f8f")))
	c._bench(o.x - 26, -22)
	c._bench(o.x - 48, -18)
	# School
	c._enterable(o.x + 18, -46, o.x + 56, -24, 9, Color("8a7a5c"), {"s": [[o.x + 37, 2.4]]}, Color("8b8672"), 0.2)
	c._door(Vector3(o.x + 37, 0, -24), 2.4, true, [], "School")
	c._sign("SCHOOL No. 9", Vector3(o.x + 37, 4.2, -23.7), Color("ffe0a0"), 84)
	for i in 3:
		for k in 2:
			c._prop(o + Vector3(24 + i * 10, 0, -41 + k * 6), Vector3(4, 0.7, 1.2), Color("7a5a3a"))
	c._light(o + Vector3(30, 3, -35), Color("fff0d0"), 2.0, 13)
	c._light(o + Vector3(48, 3, -35), Color("fff0d0"), 2.0, 13)
	for i in 6:   # garages: a Burner nest hides in the last one
		c._prop(o + Vector3(14 + i * 7.6, 0, -13), Vector3(6.6, 2.8, 5), Color("6a5648") if i % 2 else Color("566068"))
	# Sunday Market
	var cloth := [Color("a8483a"), Color("3f7a78"), Color("b08a3a"), Color("5a5f8f")]
	for i in 5:
		for k in 3:
			var p := o + Vector3(-62 + i * 11, 0, 17 + k * 11)
			c._prop(p, Vector3(4.6, 0.9, 1.4), Color("6b4a2c"))
			Mats.add_box(c, p + Vector3(0, 2.5, -0.5), Vector3(5.2, 0.12, 2.8), Mats.solid(cloth[(i + k) % 4]))
			for x in [-2.4, 2.4]:
				Mats.add_box(c, p + Vector3(x, 1.25, -1.7), Vector3(0.08, 2.5, 0.08), Mats.solid(Color("2d2f31")))
				c._post(p.x + x, p.z - 1.7)
			Mats.add_box(c, p + Vector3(0, 1.0, 0), Vector3(3.6, 0.25, 0.9), Mats.solid(cloth[(i * 2 + k + 1) % 4]))
	for p in [[-51, 22], [-29, 22], [-40, 34]]:
		c._light(o + Vector3(p[0], 3.2, p[1]), Color("ffc27a"), 2.4, 12)
	for i in 6:   # strings of bulbs between the rows
		for k in 9:
			Mats.add_box(c, o + Vector3(-66 + i * 11, 3.1 - absf(k - 4) * -0.06, 14 + k * 3.4), Vector3(0.14, 0.18, 0.14), Mats.glow([Color("ffcf7a"), Color("ff8a5a"), Color("9fe8d8")][(i + k) % 3], 3.0))
	c._light(o + Vector3(-37, 3, 30), Color("ffd9a0"), 2.6, 9)
	for p in [[-35, -24], [-18, -34], [-60, -39], [6, -28]]:
		c._light(o + Vector3(p[0], 4.2, p[1]), Color("ffb06a"), 2.8, 15)
	for p in [[-52, -39.6], [-14, -39.6], [-59, -8], [10, 12]]:   # bins and drifts by the stairwells
		c._prop(o + Vector3(p[0], 0, p[1]), Vector3(1.8, 1.2, 1.1), Color("3f5a48"))
	c._sign("SUNDAY MARKET, EVERY DAY", o + Vector3(-40, 4.6, 46), Color("ffd27a"), 80)
	# Tram depot
	c._enterable(o.x + 14, 14, o.x + 60, 42, 8, Color("6d6a5e"), {"s": [[o.x + 24, 5.0], [o.x + 48, 5.0]], "n": [[o.x + 36, 3.0]]}, Color("4c4f50"), 0.1)
	for x in [24, 36, 48]:
		c._prop(o + Vector3(x, 0, 26), Vector3(2.6, 3.0, 12), Color("a23c32") if x != 36 else Color("b9a15a"))
		Mats.add_box(c, o + Vector3(x, 1.9, 26), Vector3(2.7, 0.9, 11), Mats.solid(Color("12181c"), 0.1))
	c._sign("TRAM DEPOT  ·  LINE 9", o + Vector3(36, 5.4, 42.3), Color("ffcf7a"), 80)
	c._light(o + Vector3(30, 4, 34), Color("ffe6bd"), 2.4, 15)
	# South strip: chapel and churchyard, the rehab clinic
	c._block(o.x - 62, 70, o.x - 50, 84, 8, Color("8d8676"), 0.3)
	Mats.add_box(c, o + Vector3(-56, 10, 77), Vector3(3, 5, 3), Mats.solid(Color("4f7a68")))
	for i in 7:
		for k in 2:
			var g := o + Vector3(-44 + i * 5, 0, 78 + k * 8)
			c._prop(g, Vector3(0.8, 1.0, 0.25), Color("72787b"))
	c._light(o + Vector3(-34, 1.4, 88.5), Color("ffb36b"), 1.6, 6)
	c._enterable(o.x + 18, 70, o.x + 46, 88, 7, Color("7f8f8a"), {"n": [[o.x + 32, 2.4]], "s": [[o.x + 32, 2.4]]}, Color("98a29c"), 0.5)
	c._door(Vector3(o.x + 32, 0, 70), 2.4, true, [], "Clinic")
	c._door(Vector3(o.x + 32, 0, 88), 2.4, true, [], "Clinic")
	c._sign("ST. ANNA CLINIC. NO QUESTIONS.", Vector3(o.x + 32, 4, 88.3), Color("a8f0d8"), 60)
	c._prop(o + Vector3(24, 0, 79), Vector3(1.2, 1.0, 5), Color("b7c2bf"))
	c._light(o + Vector3(32, 3, 79), Color("e4f4ec"), 2.4, 14)
	for r in [[-60, -98, -32, -80], [-24, -98, 6, -80], [16, -98, 44, -80], [54, -98, 90, -80], [88, -66, 108, -30], [88, -20, 108, 12], [88, 22, 108, 54], [60, 72, 96, 92]]:
		c._block(o.x + r[0], r[1], o.x + r[2], r[3], 18 + (absi(int(r[0])) * 3) % 12, panel[absi(int(r[1])) % 4], 0.45)
	# Squats along the Mora
	for p in [[-101, -50], [-101, -40], [-96, -30], [-101, 30], [-97, 40]]:
		c._prop(o + Vector3(p[0], 0, p[1]), Vector3(4, 2.1, 3.4), Color("5a4a3a"))
		Mats.add_box(c, o + Vector3(p[0], 2.2, p[1]), Vector3(4.6, 0.12, 4), Mats.solid(Color("4a6a78")))
	c._light(o + Vector3(-97.5, 0.9, -45), Color("ff7a2a"), 3.0, 8)
	Mats.add_box(c, o + Vector3(-97.5, 0.35, -45), Vector3(0.8, 0.7, 0.8), Mats.glow(Color("ff6a2a"), 1.8))
	c._post(o.x - 97.5, o.z - 45, 0.4)
	for z in [-37.5, 11.0]:
		Mats.add_box(c, o + Vector3(-4, 3.8, z), Vector3(136, 0.5, 0.5), Mats.solid(Color("8a8f8c"), 0.5))
	_apartment(c)
	c.portal(o + Vector3(-23, 0, -40.4), APARTMENT + Vector3(6.6, 0, 4), "Climb to the sixth floor", "Go back down")
	c.places.merge({
		"block14": o + Vector3(-23, 0, -38.6), "playground": o + Vector3(-26, 0, -20.6), "playground2": o + Vector3(-41, 0, -25),
		"school_gate": o + Vector3(37, 0, -21), "school_in": o + Vector3(40, 0, -28), "garage_nest": o + Vector3(52, 0, -9.4),
		"selin_stall": o + Vector3(-36.6, 0, 28.2), "selin_front": o + Vector3(-37.4, 0, 30.8), "selin_watch1": o + Vector3(-33, 0, 33), "selin_watch2": o + Vector3(-47, 0, 22.5), "market_a": o + Vector3(-56, 0, 22), "market_b": o + Vector3(-23, 0, 33),
		"depot": o + Vector3(42, 0, 36), "depot_office": o + Vector3(30, 0, 38), "clinic": o + Vector3(30, 0, 79), "clinic_desk_front": o + Vector3(27, 0, 80), "clinic_desk": o + Vector3(22, 0, 79),
		"own_grave": o + Vector3(-34, 0, 87.6), "squat": o + Vector3(-95.5, 0, -45), "tram_stop9": o + Vector3(-12, 0, 6.6),
		"apt_table": APARTMENT + Vector3(-1, 0, 1.6), "apt_box": APARTMENT + Vector3(-6.6, 0, -4), "apt_window": APARTMENT + Vector3(1, 0, -4.6), "daughter_door": o + Vector3(84, 0, -4),
	})


static func _apartment(c: City) -> void:
	var a := APARTMENT
	c.floors.append(Rect2(a.x - 8, a.z - 6, 16, 12))
	c._slab(a.x - 8, a.z - 6, a.x + 8, a.z + 6, 0.05, Mats.solid(Color("6b5136"), 0.6))
	var paper := Color("8c7f63")
	c._inner(true, a.z - 6, a.x - 8, a.x + 8, [], paper)
	c._inner(true, a.z + 6, a.x - 8, a.x + 8, [], paper)
	c._inner(false, a.x - 8, a.z - 6, a.z + 6, [], paper)
	c._inner(false, a.x + 8, a.z - 6, a.z + 6, [], paper)
	c._inner(false, a.x - 3, a.z - 6, a.z + 6, [[a.z - 1.5, 1.8]], paper)
	c._prop(a + Vector3(-1, 0, 3.4), Vector3(2, 0.8, 1.2), Color("5b3f28"))
	c._prop(a + Vector3(4.6, 0, -4.8), Vector3(5, 1.0, 1), Color("b9b29c"))
	c._prop(a + Vector3(-6, 0, 3.8), Vector3(2.4, 0.6, 3.4), Color("6f4a52"))
	c._prop(a + Vector3(-7.2, 0, -5), Vector3(0.9, 0.7, 0.9), Color("a98a5a"))
	Mats.add_box(c, a + Vector3(1, 1.0, -5.9), Vector3(2.2, 0.8, 0.1), Mats.glow(Color("6f86a8"), 0.7))
	c._light(a + Vector3(1.5, 2.6, 1), Color("ffcf8a"), 2.4, 9)
	c._light(a + Vector3(-5.6, 2.4, -1), Color("ffb870"), 1.6, 7)
