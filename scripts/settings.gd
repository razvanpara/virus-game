class_name Settings
## Player preferences, kept apart from the save.

static var path := "user://settings.cfg"
static var master := 0.8
static var music := 0.6
static var shake := 1.0
static var fullscreen := false
static var big_text := false


static func read() -> void:
	var c := ConfigFile.new()
	if c.load(path) == OK:
		master = clampf(float(c.get_value("audio", "master", master)), 0.0, 1.0)
		music = clampf(float(c.get_value("audio", "music", music)), 0.0, 1.0)
		shake = clampf(float(c.get_value("view", "shake", shake)), 0.0, 1.0)
		fullscreen = bool(c.get_value("view", "fullscreen", fullscreen))
		big_text = bool(c.get_value("view", "big_text", big_text))
	apply()


static func write() -> void:
	var c := ConfigFile.new()
	c.set_value("audio", "master", master)
	c.set_value("audio", "music", music)
	c.set_value("view", "shake", shake)
	c.set_value("view", "fullscreen", fullscreen)
	c.set_value("view", "big_text", big_text)
	c.save(path)
	apply()


static func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master, 0.0001)))
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var now := DisplayServer.window_get_mode()
	if (now == DisplayServer.WINDOW_MODE_FULLSCREEN) != fullscreen:
		DisplayServer.window_set_mode(want)
