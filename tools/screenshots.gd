extends Node
## Renders a set of staged moments to PNG for visual checks.
## godot --path . res://tools/screenshots.tscn -- --out=/abs/dir [--only=rat,bar]
## Add --tour for the places outside Night Shift (names are City.places keys).

var out := "user://shots"
var only: PackedStringArray = []
var tour := false
var main: Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a == "--tour": tour = true
		if a.begins_with("--only="): only = a.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_enabled = false
	Game.save_path = "user://none.json"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	if not tour:
		await _shot("title", 1.5)
	Game.hud.auto_answer = 0
	Game.hud._close_modal()
	await main.new_game()
	var pl := Game.player
	if tour:
		main.night_shift.step = NightShift.Step.DONE
		Game.flags.night_shift_done = true
		Game.hud.show_meters()
		pl.possess(Game.population.spawn_stranger(Vector3(10, 0, 7)))
		await _tour()
		get_tree().quit()
		return
	await _shot("rat", 2.0)
	pl.body.global_position = Game.city.places.vent_out + Vector3(1.6, 0, 5.4)
	main.night_shift.step = NightShift.Step.GUARD
	Game.camera.snap()
	pl.aim_dir = Vector3(1, 0, 0.6).normalized()
	await _shot("guard", 1.2)
	var tom := _find("tomasz")
	pl.possess(tom)
	Game.bargains.accept("insulin", "tomasz")
	Game.bargains._offer = null
	main.night_shift.step = NightShift.Step.LAB
	await _at(Vector3(-42, 0, -36), "lobby", 1.4)
	main.night_shift._read_terminal()
	await _at(Vector3(-25, 0, -45.5), "hunter", 0.8)
	main.night_shift.hunter.global_position = pl.body.global_position + Vector3(1.6, 0, 0.6)
	main.night_shift.hunter._stun = 9.0
	await _shot("hunter_close", 0.4)
	Sfx.alarm(false)
	main.night_shift.hunter.queue_free()
	main.night_shift.step = NightShift.Step.DONE
	Game.flags.night_shift_done = true
	Game.hud.show_meters()
	Game.grafts = ["steady_hands"]
	var s := Game.population.spawn_stranger(Vector3(10, 0, 7))
	pl.possess(s)
	await _at(Vector3(6.5, 0, 9), "street", 1.4)
	await _at(Vector3(-22, 0, 20), "bar", 1.4)
	await _at(Vector3(24, 0, -48), "ward", 1.4)
	await _at(Vector3(-44, 0, 46), "square", 1.4)
	await _at(Vector3(60, 0, 89), "cemetery", 1.4)
	await _at(Vector3(49, 0, 14), "petrol", 1.4)
	var car := Game.population.spawn_car("sedan", Vector3(-3, 0, 60), 0)
	pl.body.global_position = Vector3(-1, 0, 60)
	pl.enter_car(car)
	Input.action_press("accelerate")
	await _shot("driving", 2.6)
	Input.action_release("accelerate")
	pl.exit_car()
	Game.set_panic(50)
	Game.clock = 12 * 60
	await _at(Vector3(34, 0, 6.5), "day_panic3", 1.6)
	pl.body.vitality = pl.body.vitality_max * 0.06
	await _shot("fever", 0.5)
	pl.body.vitality = 200
	Game.hud.auto_answer = -1
	Game.bargains._make_offer(_find("ivanov"))
	await _shot("choice", 0.6)
	await get_tree().create_timer(0.4).timeout
	Game.hud._picked.emit(1)
	await get_tree().create_timer(0.2).timeout
	Game.hud._open_journal()
	await _shot("journal", 0.4)
	print("done")
	get_tree().quit()


## The rest of the city: one look at every place a mission goes.
func _tour() -> void:
	var pl := Game.player
	Game.set_panic(0)
	Game.clock = 19 * 60
	var p := Game.city.places
	Game.bargains.active.clear()
	Game.population._drop_checkpoints()
	Game.story._start_t = INF
	var stops := ["block14", "playground", "selin_front", "depot", "clinic", "own_grave", "squat", "apt_table", "works_gate", "vat2", "cell30", "rail", "canteen",
			"ministry_gate", "ministry_desk", "lindqvist_front", "yard", "dock_b", "anchor", "culture_door", "culture_hall", "vault_mid", "tank_near"]
	for k in only:   # any other place can be asked for by name
		if p.has(k) and k not in stops:
			stops.append(k)
	if "grate" in only:
		await _at(Game.city.grates[0] + Vector3(0.4, 0, 1.3), "grate", 1.0)
	if "pipes" in only:
		await _at(Vector3(-16, 0, -78.5), "pipes", 1.0)
	for k: String in stops:
		if not only.is_empty() and k not in only:
			continue
		pl.body.vitality = pl.body.vitality_max
		await _at(p[k], k, 1.0)
	await _aftermath()
	await _at(Vector3(129, 0, 1), "bridge", 1.2)
	Game.story_steps = {"treiape": 2}
	Game.story._enter("treiape")
	await _at(p.tank_near + Vector3(-3, 0, 1), "thirty", 1.0)
	Game.story_steps = {"reddawn": 4}
	Game.story._enter("reddawn")
	await _at(p.ines_front + Vector3(-2, 0, 1), "ines", 1.0)
	Game.story_steps.clear()
	Game.story._stage([])
	if only.is_empty() or "pigeon" in only:
		var b := Game.population.spawn(Hosts.animal("pigeon"), Vector3(100, 0, 90))
		pl.possess(b)
		pl.bot_move = Vector3(0.7, 0, 0.7)
		await _at(Vector3(100, 0, 90), "pigeon", 2.5)
		pl.bot_move = Vector3.ZERO
	var s := Game.population.spawn_stranger(p.block14)
	pl.possess(s)
	Game.set_panic(80)
	Game.company._drone_next = 0.0
	Game.clock = 11 * 60
	await _at(Vector3(258, 0, 32), "military", 4.0)
	await _at(Vector3(112, 0, 0), "sealed", 1.2)
	for a in ["dog", "cat"]:
		var an := Game.population.spawn(Hosts.animal(a), Vector3(30, 0, 8))
		pl.possess(an)
		await _at(Vector3(30, 0, 8), a, 1.0)
	Game.hud._open_settings()
	await _shot("settings", 0.4)
	Game.hud._close_modal()


## The people Grafts were taken from: after_tomasz, after_haddad, after_pavel.
func _aftermath() -> void:
	for id in Hosts.NAMED:
		if not Hosts.NAMED[id].has("after") or (not only.is_empty() and "after_" + id not in only):
			continue
		var old := _find(id)
		Game.people.erase(old)
		old.queue_free()
		Game.relation(id).grafted = true
		Game.grafts.assign([Hosts.NAMED[id].graft.id])
		var p := Game.population._spawn_after(id)
		Game.population._see_t = 0.0
		await _at(p.global_position + Vector3(2.5, 0, 1.5), "after_" + id, 2.6)
	Game.grafts.clear()


func _find(id: String) -> Person:
	for p in Game.people:
		if p.id == id: return p
	return null


func _at(pos: Vector3, name_: String, wait: float) -> void:
	Game.player.body.global_position = pos
	Game.camera.snap()
	await _shot(name_, wait)


func _shot(name_: String, wait: float) -> void:
	await get_tree().process_frame
	if not only.is_empty() and name_ not in only:
		await get_tree().process_frame
		return
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name_ + ".png"))
	print("%s  fps %d  draws %d  mem %.0f MB" % [name_, Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6])
