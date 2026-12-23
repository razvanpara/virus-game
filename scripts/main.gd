extends Node3D
## Boots the world and moves between title, Night Shift and free roam.

var night_shift: NightShift
var _title_t := 0.0
var _started := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.reset()
	var world := Node3D.new()   # everything here stops when the game is paused
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	var hud := Hud.new()
	Game.hud = hud
	add_child(hud)
	var city := City.new()
	world.add_child(city)
	city.build()
	Game.camera = _add(world, CameraRig.new())
	Game.player = _add(world, Player.new())
	_add(world, Atmosphere.new())
	Game.population = _add(world, Population.new())
	Game.voice = _add(world, Voice.new())
	Game.bargains = _add(world, Bargains.new())
	Game.company = _add(world, Company.new())
	Game.story = _add(world, Story.new())
	night_shift = _add(world, NightShift.new())
	hud.main = self
	Game.population.populate_ambient()
	hud.show_title()


func _add(parent: Node, n: Node) -> Variant:
	parent.add_child(n)
	return n


func _process(delta: float) -> void:
	if _started:
		return
	_title_t += delta
	var a := 0.6 + sin(_title_t * 0.05) * 0.35
	var c := Vector3(-30, 0, 40)
	var cam := Game.camera.cam
	cam.global_position = c + Vector3(sin(a) * 58, 27, cos(a) * 58)
	cam.look_at(c + Vector3(0, 4, 0))


func new_game() -> void:
	_started = true
	await Game.hud.fade(true, 0.5)
	Game.population.populate(true)
	night_shift.begin()
	var rat := Game.population.spawn(Hosts.rat(), Game.city.places.rat_start)
	Game.player.possess(rat)
	Game.camera.snap()
	Game.running = true
	Game.hud.enter_game(false)
	await Game.hud.card("NIGHT SHIFT", [
		"You remember a name, a song, and a voice saying [i]\"he won't be missed.\"[/i]", "",
		"You do not remember having a tail."], "Wake up")
	Game.hud.fade(false, 1.6)


func continue_game() -> void:
	if not Game.load_game():
		Game.hud.toast("The save could not be read", "Starting over is always possible.", Color("e4543a"))
		return
	_started = true
	await Game.hud.fade(true, 0.5)
	Game.population.populate(false)
	Game.population._on_panic(Game.panic_level)
	var rat := Game.population.spawn(Hosts.rat(), Game.city.snap(Game.city.places[["payphone", "block14", "canteen_out", "fountain"][Game.quarter]] + Vector3(3, 0, 0)))
	Game.player.possess(rat)
	Game.camera.snap()
	Game.running = true
	Game.story.resume()
	Game.hud.enter_game(true)
	await Game.hud.fade(false, 1.2)
	Game.hud.toast("You slept in a wall", "%s. Nobody noticed. Nobody ever does." % City.QUARTERS[Game.quarter].name, Color("8fb3a0"))


func restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Sfx.alarm(false)
	get_tree().reload_current_scene()
