class_name QuarterPort
## Port and Government: docks beside ministries, power beside freight.

const BUNKER := Vector3(-300, 0, 120)


static func build(c: City) -> void:
	var o: Vector3 = City.QUARTERS[3].c
	c._slab(o.x - 62, o.z - 62, o.x - 8, o.z - 8, 0.045, Mats.ground(Color("50555a"), 0.35))
	c._slab(o.x + 8, o.z - 62, o.x + 72, o.z - 8, 0.045, Mats.ground(Color("454b4f"), 0.4))
	c._slab(o.x - 62, o.z + 8, o.x + 72, o.z + 42, 0.045, Mats.ground(Color("33383a"), 0.3))
	# Ministry of Health
	c._enterable(o.x - 56, o.z - 56, o.x - 14, o.z - 26, 20, Color("8f8a7c"), {"s": [[o.x - 35, 3.0]]}, Color("8a8478"), 0.3)
	c._door(o + Vector3(-35, 0, -26), 3.0, true, ["gov"], "Ministry of Health: government pass")
	c._sign("MINISTRY OF HEALTH", o + Vector3(-35, 6.4, -25.7), Color("e8dcb0"), 120)
	for i in 8:
		if i not in [3, 4]:
			c._thing(o + Vector3(-54 + i * 5.4, 0, -22.6), Vector3(1.0, 8, 1.0), Kit.column(8, 1.0))
	Mats.add_box(c, o + Vector3(-35, 8.3, -23.4), Vector3(42, 0.9, 4), Mats.solid(Color("979080")))
	c._inner(true, o.z - 42, o.x - 56, o.x - 14, [[o.x - 46, 1.8], [o.x - 22, 1.8]], Color("9a9382"))
	c._inner(false, o.x - 34, o.z - 56, o.z - 42, [], Color("9a9382"))
	c._door(o + Vector3(-22, 0, -42), 1.8, true, ["exec"], "Lower levels: executive pass")
	c._furnish("reception_ministry", o + Vector3(-35, 0, -36), Vector3(6, 1.1, 1.4))
	c._furnish("desk_minister", o + Vector3(-46, 0, -50), Vector3(4, 0.8, 1.6))
	for p in [[-45, -34], [-25, -34], [-46, -48], [-24, -49]]:
		c._light(o + Vector3(p[0], 3.4, p[1]), Color("fff0d0"), 2.0, 12)
	c._furnish("lift_3", o + Vector3(-19, 0, -53.6), Vector3(3, 2.4, 0.6))
	# Meridian Tower and the villa
	c._block(o.x + 14, o.z - 58, o.x + 34, o.z - 38, 44, Color("5f7f8c"), 0.55)
	c._sign("MERIDIAN", o + Vector3(24, 9, -37.7), Color("9fe8d8"), 160)
	c._block(o.x + 46, o.z - 56, o.x + 66, o.z - 40, 9, Color("b3a184"), 0.8)
	c._sign("THE MAYOR IS NOT HOME", o + Vector3(56, 3.4, -39.7), Color("ffd9a0"), 48)
	for p in [[42, -30], [50, -30], [58, -30], [66, -30], [42, -16], [66, -16]]:
		c._tree(o.x + p[0], o.z + p[1])
	c._furnish("fountain", o + Vector3(54, 0, -20), Vector3(8, 0.6, 4))   # a fountain, off since 1991
	c._bench(o.x + 24, o.z - 14)
	c._bench(o.x + 34, o.z - 14)
	# Customs, offices and the container yard
	c._block(o.x - 58, o.z + 13, o.x - 36, o.z + 27, 12, Color("77705f"), 0.4)
	c._sign("CUSTOMS", o + Vector3(-47, 4.4, 27.3), Color("ffe0a0"), 90)
	c._block(o.x - 28, o.z + 13, o.x - 12, o.z + 30, 17, Color("666f74"), 0.5)
	var box := [Color("8a3d30"), Color("2f5a78"), Color("8a7a30"), Color("3f6a4a"), Color("6a6f74")]
	for i in 6:
		for k in 3:
			if (i * 2 + k) % 5 == 4:
				continue
			var p := o + Vector3(16 + i * 10, 0, 14 + k * 10)
			c._thing(p, Vector3(7, 2.8, 2.6), Kit.container(Vector3(7, 2.8, 2.6), box[(i + k * 2) % 5]))
			if (i + k) % 3 == 0:
				c._thing(p + Vector3(0.4, 2.8, 0), Vector3.ZERO, Kit.container(Vector3(7, 2.8, 2.6), box[(i * 3 + k) % 5]), 0.0, false)
	c._light(o + Vector3(30, 5, 24), Color("ffb06a"), 3.0, 17)
	c._light(o + Vector3(56, 5, 24), Color("ffb06a"), 3.0, 17)
	# Docks
	c._slab(o.x - 110, o.z + 64, o.x + 104, o.z + 84, 0.05, Mats.ground(Color("3f4446"), 0.25))
	c._slab(o.x - 114, o.z + 86, o.x + 107, o.z + 102, 0.06, Mats.solid(Color("1c2a30"), 0.12))
	c._solid(o.x - 114, o.z + 85, o.x + 107, o.z + 86, 1.0)
	Mats.add_box(c, o + Vector3(-3.5, 0.3, 85.5), Vector3(221, 0.7, 1.0), Mats.solid(Color("55595c")))
	for x in [-70, -10, 50]:   # cranes
		for s in [-3.5, 3.5]:
			c._prop(o + Vector3(x + s, 0, 80), Vector3(0.8, 14, 0.8), Color("a8862f"))
		Mats.add_box(c, o + Vector3(x, 14, 84), Vector3(8, 1.2, 20), Mats.solid(Color("a8862f")))
	for x in [-88, 14]:   # ships
		Mats.add_box(c, o + Vector3(x, 1.4, 94), Vector3(36, 3.6, 9), Mats.solid(Color("5a2f2a") if x > 0 else Color("2f3f4a")))
		Mats.add_box(c, o + Vector3(x + 12, 4.6, 94), Vector3(7, 4, 6), Mats.facade(Color("b5b3a8"), true, 0.8))
	for p in [[-84, 70], [-50, 70], [-30, 76], [30, 70], [70, 74]]:
		c._furnish("cargo_big", o + Vector3(p[0], 0, p[1]), Vector3(3, 1.6, 2.4))
	c._enterable(o.x + 76, o.z + 62, o.x + 98, o.z + 78, 6, Color("5f5648"), {"s": [[o.x + 87, 2.4]]}, Color("4c4438"), 0.6)
	c._door(o + Vector3(87, 0, 78), 2.4, true, [], "The Anchor")
	c._sign("THE ANCHOR", o + Vector3(87, 3.8, 78.3), Color("ffb84a"), 80)
	c._furnish("bar_10", o + Vector3(87, 0, 65), Vector3(10, 1.1, 1))
	c._furnish("backbar_10", o + Vector3(87, 0, 62.45))
	for p in [[79.5, 70.5], [80.5, 75], [93.5, 70.5], [94.5, 75]]:
		c._furnish("table_bar", o + Vector3(p[0], 0, p[1]), Vector3(1.2, 0.75, 1.2))
	c._light(o + Vector3(87, 3, 70), Color("ffa050"), 2.6, 13)
	c._sign("FERRY", o + Vector3(-28, 3, 84), Color("a8d8ff"), 80)
	for r in [[-60, -98, -14, -84], [16, -98, 60, -84], [-110, -60, -86, -30], [-110, -20, -86, 8], [-110, 18, -86, 50]]:
		c._block(o.x + r[0], o.z + r[1], o.x + r[2], o.z + r[3], 14 + (absi(int(r[1])) * 3) % 10, Color("7d7768") if int(r[0]) % 4 else Color("68727a"), 0.35)
	# Floodlights on the columns, lamps along the quay, and everything a dock leaves lying about.
	for p in [[-50, -20], [-35, -19], [-20, -20], [24, -33], [56, -36], [48, -20]]:
		c._light(o + Vector3(p[0], 4.4, p[1]), Color("ffe2b0"), 2.8, 15)
	for x in range(-100, 100, 25):
		c._light(o + Vector3(x, 4.6, 78), Color("ffb06a"), 3.0, 17)
		Mats.add_box(c, o + Vector3(x, 2.3, 84), Vector3(0.16, 4.6, 0.16), Mats.solid(Color("2d2f31")))
		c._post(o.x + x, o.z + 84)
		Mats.add_box(c, o + Vector3(x, 4.6, 83.6), Vector3(0.4, 0.16, 0.9), Mats.glow(Color("ffb06a"), 4.0))
		c._furnish("bollard", o + Vector3(x + 8, 0, 84), Vector3(0.6, 0.7, 0.6))
	for p in [[-60, 67], [-58, 68.4], [2, 78], [4.4, 78], [3.2, 70], [-20, 68], [44, 77], [60, 68], [-94, 76]]:
		c._furnish("cargo_wood" if int(p[0]) % 2 else "cargo_blue", o + Vector3(p[0], 0, p[1]), Vector3(1.6, 1.3, 1.3))
	for x in [-44, -26]:   # flags for a country that no longer exists
		c._prop(o + Vector3(x, 0, -18), Vector3(0.2, 7, 0.2), Color("9aa2a0"))
		Mats.add_box(c, o + Vector3(x + 1.1, 6, -18), Vector3(2.0, 1.2, 0.06), Mats.solid(Color("8a2f2a")))
	_bunker(c)
	c.portal(o + Vector3(-22, 0, -52.4), BUNKER + Vector3(12, 0, 9), "Take the lift down", "Take the lift up", ["exec"])
	c.places.merge({
		"ministry_gate": o + Vector3(-35, 0, -20), "ministry_lobby": o + Vector3(-35, 0, -31), "ministry_desk": o + Vector3(-35, 0, -38), "ministry_office": o + Vector3(-46, 0, -47.6), "ministry_lift": o + Vector3(-22, 0, -48),
		"tower_plaza": o + Vector3(29, 0, -26), "fountain": o + Vector3(48, 0, -16), "customs": o + Vector3(-47, 0, 31), "office_door": o + Vector3(-20, 0, 33),
		"yard": o + Vector3(41, 0, 29), "dock_a": o + Vector3(-56, 0, 74), "dock_b": o + Vector3(8, 0, 74), "ferry_port": o + Vector3(-28, 0, 82), "anchor": o + Vector3(84, 0, 71), "anchor_bar": o + Vector3(87, 0, 63.6), "anchor_out": o + Vector3(87, 0, 81),
		"bunker_in": BUNKER + Vector3(8, 0, 7), "lindqvist": BUNKER + Vector3(-9, 0, -7), "lindqvist_front": BUNKER + Vector3(-9, 0, -3), "vaccine_front": BUNKER + Vector3(4, 0, -7.6), "vaccine": BUNKER + Vector3(4, 0, -8.6),
		"ferry_hill": Vector3(-60, 0, 98), "ferry_blocks": Vector3(330, 0, 98), "ferry_zavod": Vector3(330, 0, 150),
	})


static func _bunker(c: City) -> void:
	var b := BUNKER
	var w := Color("5c6660")
	c.floors.append(Rect2(b.x - 15, b.z - 12, 30, 24))
	c._slab(b.x - 15, b.z - 12, b.x + 15, b.z + 12, 0.05, Mats.solid(Color("454c4a"), 0.5))
	for f in [-12, 12]:
		c._inner(true, b.z + f, b.x - 15, b.x + 15, [], w)
	for f in [-15, 15]:
		c._inner(false, b.x + f, b.z - 12, b.z + 12, [], w)
	c._inner(true, b.z + 2, b.x - 15, b.x + 15, [[b.x - 2, 2.0]], w)
	c._inner(false, b.x - 3, b.z - 12, b.z + 2, [[b.z - 1.4, 2.0]], w)
	c._furnish("desk_3", b + Vector3(-9, 0, -5), Vector3(3, 0.8, 1.2), PI)
	for x in [2, 6, 10]:
		c._furnish("fridge_vaccine", b + Vector3(x, 0, -10.6), Vector3(2.6, 2.0, 1.4))
	for i in 5:
		c._furnish("cot_green", b + Vector3(-12 + i * 3, 0, 9.6), Vector3(1.1, 0.5, 2.2))
	c._light(b + Vector3(-9, 3, -5), Color("ffe0b0"), 2.4, 10)
	c._light(b + Vector3(6, 3, -6), Color("a8dcff"), 2.4, 11)
	c._light(b + Vector3(2, 3, 7), Color("d8e8d8"), 1.8, 13)
