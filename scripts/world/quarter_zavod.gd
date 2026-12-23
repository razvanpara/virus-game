class_name QuarterZavod
## Zavod: factories, rail yards, smugglers. The Company stops hiding here.


static func build(c: City) -> void:
	var o: Vector3 = City.QUARTERS[2].c
	var yard := Mats.ground(Color("2e3233"), 0.35)
	c._slab(o.x - 72, o.z - 54, o.x + 52, o.z + 66, 0.012, yard)
	var brick := Color("6a4438")
	# Red Dawn Tractor Works
	c._enterable(o.x - 68, o.z - 50, o.x - 14, o.z - 15, 15, brick, {"s": [[o.x - 40, 3.0]], "e": [[o.z - 42, 2.0]]}, Color("4a4541"), 0.12)
	c._door(o + Vector3(-40, 0, -15), 3.0, true, ["zavod"], "Red Dawn: works pass")
	c._door(o + Vector3(-14, 0, -42), 2.0, false, ["zavod"], "Red Dawn: works pass")
	c._sign("RED DAWN TRACTOR WORKS", o + Vector3(-41, 6.5, -14.7), Color("ff6a4a"), 92)
	c._inner(true, o.z - 34, o.x - 68, o.x - 14, [[o.x - 56, 2.0], [o.x - 24, 2.0]], Color("5b4a42"))
	c._door(o + Vector3(-56, 0, -34), 2.0, true, ["zavod"], "Finishing shop: works pass")
	for i in 5:   # the assembly line, half-built tractors
		c._prop(o + Vector3(-62 + i * 10, 0, -25), Vector3(5, 1.2, 2.4), Color("7a3a2c") if i % 2 else Color("4f5a5a"))
		c._prop(o + Vector3(-60 + i * 10, 0, -25), Vector3(1.0, 2.2, 1.8), Color("2f3436"))
	for x in [-62, -48, -34]:   # culture vats
		c._prop(o + Vector3(x, 0, -45), Vector3(3.2, 2.4, 3.2), Color("43565a"))
		Mats.add_box(c, o + Vector3(x, 1.3, -43.35), Vector3(1.6, 1.2, 0.1), Mats.glow(Color("d85a3a"), 2.0))
	for p in [[-55, -40], [-30, -40]]:
		c._light(o + Vector3(p[0], 3.4, p[1]), Color("ff6a4a"), 2.4, 13)
	for p in [[-55, -22], [-28, -22]]:
		c._light(o + Vector3(p[0], 4, p[1]), Color("ffc890"), 2.4, 14)
	for x in [-64, -56]:
		var ch := Mats.add_box(c, o + Vector3(x, 17, -52.5), Vector3(3, 34, 3), Mats.solid(Color("5a3b32")))
		ch.rotation.y = 0.4
		c._solid(o.x + x - 1.7, o.z - 54.2, o.x + x + 1.7, o.z - 50.8)
	# Cold Store
	c._enterable(o.x + 12, o.z - 50, o.x + 48, o.z - 20, 11, Color("7f8d92"), {"s": [[o.x + 30, 2.6]]}, Color("a9b9c0"), 0.02)
	c._door(o + Vector3(30, 0, -20), 2.6, true, ["cold", "police"], "Cold Store: smugglers and guards only")
	c._sign("COLD STORE No. 4", o + Vector3(30, 5, -19.7), Color("a8e0ff"), 90)
	c._inner(true, o.z - 36, o.x + 12, o.x + 48, [[o.x + 18, 1.8]], Color("93a4aa"))
	c._inner(false, o.x + 34, o.z - 50, o.z - 36, [[o.z - 42, 1.8]], Color("93a4aa"))
	for i in 4:
		c._prop(o + Vector3(18 + i * 8, 0, -30), Vector3(4, 1.6, 2), Color("8fa9b5"))
	c._prop(o + Vector3(44, 0, -47.5), Vector3(2.4, 0.5, 4), Color("5c6468"))
	for i in 5:
		Mats.add_box(c, o + Vector3(38, 0.65, -49 + i * 1.6), Vector3(0.12, 1.3, 0.12), Mats.solid(Color("2c3336")))
	c._solid(o.x + 37.94, o.z - 49.1, o.x + 38.06, o.z - 42.5, 1.2)   # cell bars
	c._light(o + Vector3(30, 3.4, -28), Color("bfe8ff"), 2.4, 15)
	c._light(o + Vector3(22, 3, -43), Color("9fd8f0"), 1.8, 10)
	c._light(o + Vector3(42, 3, -43), Color("ff5a4a"), 2.0, 9)
	# Rail yards
	for k in 4:
		var z := o.z + 16 + k * 12
		for s in [-0.7, 0.7]:
			c._slab(o.x - 72, z + s - 0.08, o.x - 8, z + s + 0.08, 0.09, Mats.solid(Color("7a7f82"), 0.3))
	for p in [[-60, 16, 12], [-34, 16, 14], [-52, 28, 14], [-24, 28, 12], [-64, 40, 10], [-40, 40, 14], [-30, 52, 14], [-56, 52, 12]]:
		c._prop(o + Vector3(p[0], 0, p[1]), Vector3(p[2], 2.9, 2.8), [Color("5a3f36"), Color("4b5a4c"), Color("4a5160")][int(p[2]) % 3])
	c._prop(o + Vector3(-14, 0, 60), Vector3(4, 3, 4), Color("6e6250"))
	c._sign("SIGNAL BOX", o + Vector3(-14, 3.8, 62.2), Color("ffd9a0"), 60)
	c._light(o + Vector3(-46, 4.5, 34), Color("ffb06a"), 3.0, 18)
	c._light(o + Vector3(-18, 4.5, 40), Color("ffb06a"), 2.6, 14)
	# Canteen and hostels
	c._enterable(o.x + 14, o.z + 14, o.x + 40, o.z + 32, 6, Color("7a5f42"), {"s": [[o.x + 27, 2.4]]}, Color("5f4c38"), 0.6)
	c._door(o + Vector3(27, 0, 32), 2.4, true, [], "Canteen")
	c._sign("KANTINA  ·  SOUP", o + Vector3(27, 3.8, 32.3), Color("ffc06a"), 80)
	c._prop(o + Vector3(27, 0, 17), Vector3(14, 1.1, 1), Color("7c6a50"))
	for p in [[19, 23], [27, 23], [35, 23], [19, 28], [35, 28]]:
		c._prop(o + Vector3(p[0], 0, p[1]), Vector3(2.4, 0.75, 1.1), Color("5a4430"))
	c._light(o + Vector3(21, 3, 24), Color("ffb060"), 2.2, 11)
	c._light(o + Vector3(33, 3, 24), Color("ffb060"), 2.2, 11)
	c._block(o.x + 14, o.z + 40, o.x + 48, o.z + 52, 15, Color("665c50"), 0.4)
	for r in [[-66, -98, -30, -78], [-20, -98, 10, -78], [22, -98, 52, -78], [76, -60, 100, -26], [76, -14, 100, 14], [76, 26, 100, 60], [20, 86, 60, 98], [-60, 86, -14, 98]]:
		c._block(o.x + r[0], o.z + r[1], o.x + r[2], o.z + r[3], 9 + (absi(int(r[0])) * 5) % 12, brick if int(r[2]) % 4 else Color("5a5f60"), 0.15)
	for p in [[-98, -60], [-98, -40], [-98, 30], [-98, 50]]:
		c._tree(o.x + p[0], o.z + p[1])
	c._prop(o + Vector3(-97, 0, 40), Vector3(7, 2.6, 5), Color("5a4b44"))   # Burner nest shed
	c._light(o + Vector3(-92.6, 2, 40), Color("ff5a3a"), 1.8, 7)
	# Furnace light, floodlit yards, oil drums and pallets.
	for p in [[-46, -9], [-30, -9], [6, -30], [-10, 6]]:
		c._light(o + Vector3(p[0], 4.4, p[1]), Color("ff8a4a"), 3.0, 16)
	for p in [[-60, 24], [-28, 46], [-64, 58], [24, -13], [40, 36]]:
		c._light(o + Vector3(p[0], 5, p[1]), Color("ffc58a"), 3.0, 18)
	c._light(o + Vector3(-48, 2.4, -41), Color("ff5a3a"), 3.4, 9)
	c._light(o + Vector3(-19, 2.6, -45), Color("9fb8c8"), 2.4, 8)
	for p in [[-50, -11.5], [-48.8, -11.8], [-30, -12], [8, -24], [9.2, -23], [-68, 22], [-18, 47], [-17, 46], [44, 24], [-46, -31], [-26, -47]]:
		c._prop(o + Vector3(p[0], 0, p[1]), Vector3(0.9, 1.2, 0.9), Color("8a4a2a") if int(p[0]) % 2 else Color("3f5a6a"))
	for p in [[-58, -10], [-24, 22], [-48, 46], [20, -12], [44, 30]]:
		c._prop(o + Vector3(p[0], 0, p[1]), Vector3(2.4, 0.8, 1.8), Color("7a5f3c"))
	c.places.merge({
		"works_gate": o + Vector3(-40, 0, -11), "works_floor": o + Vector3(-42, 0, -20), "works_floor2": o + Vector3(-22, 0, -20),
		"vat1": o + Vector3(-62, 0, -41.6), "vat2": o + Vector3(-48, 0, -41.6), "vat3": o + Vector3(-34, 0, -41.6), "ines_front": o + Vector3(-19, 0, -43), "ines": o + Vector3(-19, 0, -46),
		"cold_gate": o + Vector3(30, 0, -16), "cold_hall": o + Vector3(30, 0, -26), "cold_guard": o + Vector3(27, 0, -33.4), "cell30": o + Vector3(41, 0, -45), "cell_log": o + Vector3(36.4, 0, -48),
		"rail": o + Vector3(-42, 0, 34), "rail2": o + Vector3(-20, 0, 34), "signal_box": o + Vector3(-14, 0, 56.4),
		"canteen": o + Vector3(27, 0, 25.4), "canteen2": o + Vector3(31, 0, 29), "canteen_bar": o + Vector3(27, 0, 18.6), "canteen_bar_front": o + Vector3(24, 0, 20), "canteen_out": o + Vector3(27, 0, 35),
		"shed_nest": o + Vector3(-91.8, 0, 40),
	})
