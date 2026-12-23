extends Node
## Global run state: Humanity, Power, Panic, clock, Grafts, relationships, saving.
## Also the registry other systems use to find each other (player, city, hud...).

signal meters_changed
signal panic_level_changed(level: int)
signal incident_happened(kind: String, pos: Vector3)
signal host_changed(person: Person)
signal grafts_changed

const PANIC_STEPS := [8.0, 35.0, 65.0]   ## MVP: levels 1 to 3 of the six in the design
const PANIC_CAP := 90.0
const MAX_GRAFTS := 3
var save_path := "user://save.json"   ## tests point this elsewhere
const MINUTES_PER_SECOND := 1.0

var player: Player
var city: City
var hud: Hud
var population: Population
var voice: Voice
var bargains: Bargains
var camera: CameraRig

var people: Array[Person] = []
var cars: Array[Car] = []
var interactables: Array[Interactable] = []

var humanity := 60.0
var power := 10.0
var panic := 0.0
var panic_level := 0
var clock := 180.0          ## minutes since midnight; Night Shift starts at 3 a.m.
var day := 0
var grafts: Array[String] = []
var relations := {}         ## host id -> {trust, met, grafted, dead, clean}
var bargain_state := {}     ## bargain id -> offered/accepted/declined/done/broken
var lies := 0
var flags := {}             ## vouched, heal_unlocked, night_shift_done...
var heal_used_day := -1
var running := false
var quiet_time := 0.0
var save_enabled := true


func _enter_tree() -> void:
	_setup_input()


func reset() -> void:
	humanity = 60.0
	power = 10.0
	panic = 0.0
	panic_level = 0
	clock = 180.0
	day = 0
	grafts.clear()
	relations.clear()
	bargain_state.clear()
	flags.clear()
	lies = 0
	heal_used_day = -1
	quiet_time = 0.0
	running = false
	people.clear()
	cars.clear()
	interactables.clear()


func _process(delta: float) -> void:
	if not running or get_tree().paused:
		return
	clock += delta * MINUTES_PER_SECOND
	if clock >= 1440.0:
		clock -= 1440.0
		day += 1
	quiet_time += delta
	if quiet_time > 12.0 and panic > 0.0:
		set_panic(panic - delta * (0.22 if has_graft("feed") else 0.1))


func hour() -> float:
	return clock / 60.0


func in_hours(range_: Array) -> bool:
	var h := hour()
	if range_[0] <= range_[1]:
		return h >= range_[0] and h < range_[1]
	return h >= range_[0] or h < range_[1]


## --- meters ---------------------------------------------------------------

func add_humanity(v: float) -> void:
	humanity = clampf(humanity + v, 0.0, 100.0)
	meters_changed.emit()


func add_power(v: float) -> void:
	power = clampf(power + v, 0.0, 100.0)
	meters_changed.emit()


func set_panic(v: float) -> void:
	panic = clampf(v, 0.0, PANIC_CAP)
	var lvl := panic_level
	while lvl < PANIC_STEPS.size() and panic >= PANIC_STEPS[lvl]:
		lvl += 1
	# A little hysteresis so a level does not flicker at its threshold.
	while lvl > 0 and panic < PANIC_STEPS[lvl - 1] - 4.0:
		lvl -= 1
	if lvl != panic_level:
		panic_level = lvl
		panic_level_changed.emit(lvl)


## Something visible happened. Witnesses react, Panic rises, and any officer
## who saw `culprit` starts hunting that body (not you: the body).
func incident(kind: String, pos: Vector3, base: float, culprit: Person = null) -> int:
	var witnesses := 0
	for p in people:
		if p == culprit or p.possessed or not p.is_awake() or p.is_rat:
			continue
		if p.global_position.distance_to(pos) < 16.0 and city.clear_line(p.global_position, pos):
			witnesses += 1
			p.witness(kind, pos, culprit)
	var amount := base * (0.25 + 0.25 * minf(witnesses, 5))
	if has_graft("bedside"):
		amount *= 0.75
	if witnesses > 0 or kind == "body":
		quiet_time = 0.0
		set_panic(panic + amount)
	incident_happened.emit(kind, pos)
	return witnesses


## --- grafts ---------------------------------------------------------------

func has_graft(id: String) -> bool:
	return id in grafts


func graft_access(tag: String) -> bool:
	match tag:
		"staff": return has_graft("night_codes") or has_graft("clinical_eye")
		"lab": return has_graft("clinical_eye")
		"police": return has_graft("marksman")
	return false


func add_graft(id: String, trust: float, replace := "") -> void:
	if replace != "":
		grafts.erase(replace)
	if id in grafts or grafts.size() >= MAX_GRAFTS:
		return
	grafts.append(id)
	add_power(15.0)
	add_humanity(-(6.0 + trust * 0.14))
	grafts_changed.emit()


func remove_graft(id: String) -> void:
	grafts.erase(id)
	grafts_changed.emit()


func relation(id: String) -> Dictionary:
	if not relations.has(id):
		relations[id] = {"trust": -1.0, "met": false, "grafted": false, "dead": false, "clean": false}
	return relations[id]


## --- saving ---------------------------------------------------------------

func save_game() -> void:
	if not save_enabled:
		return
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write save: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify({
		"version": 1, "humanity": humanity, "power": power, "panic": panic, "clock": clock, "day": day,
		"grafts": grafts, "relations": relations, "bargains": bargain_state, "lies": lies,
		"flags": flags, "heal_used_day": heal_used_day}))


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func load_game() -> bool:
	if not has_save():
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(d) != TYPE_DICTIONARY or int(d.get("version", 0)) != 1:
		return false
	humanity = d.humanity
	power = d.power
	clock = d.clock
	day = int(d.day)
	grafts.assign(d.grafts)
	relations = d.relations
	bargain_state = d.bargains
	for k in bargain_state:  # an interrupted promise can be asked again
		if bargain_state[k] == "accepted":
			bargain_state[k] = ""
	lies = int(d.lies)
	flags = d.flags
	heal_used_day = int(d.heal_used_day)
	set_panic(d.panic)
	return true


## --- input ----------------------------------------------------------------

func _setup_input() -> void:
	_action("move_left", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("move_right", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("move_up", [KEY_W, KEY_UP], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_action("move_down", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_action("aim_left", [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_action("aim_right", [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_action("aim_up", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_action("aim_down", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]])
	_action("touch", [KEY_Q], [JOY_BUTTON_X])
	_action("bite", [KEY_F], [JOY_BUTTON_B])
	_action("interact", [KEY_E], [JOY_BUTTON_A])
	_action("sprint", [KEY_SHIFT], [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_LEFT_STICK])
	_action("handbrake", [KEY_SPACE], [JOY_BUTTON_RIGHT_SHOULDER])
	_action("fire", [], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]], [MOUSE_BUTTON_LEFT])
	_action("aim", [], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]], [MOUSE_BUTTON_RIGHT])
	_action("heal", [KEY_H], [JOY_BUTTON_Y])
	_action("journal", [KEY_TAB, KEY_J], [JOY_BUTTON_BACK])
	_action("pause", [KEY_ESCAPE], [JOY_BUTTON_START])


func _action(name_: String, keys: Array, buttons := [], axes := [], mouse := []) -> void:
	if InputMap.has_action(name_):
		return
	InputMap.add_action(name_, 0.25)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(name_, e)
	for b in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.device = -1
		InputMap.action_add_event(name_, e)
	for a in axes:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		e.device = -1
		InputMap.action_add_event(name_, e)
	for m in mouse:
		var e := InputEventMouseButton.new()
		e.button_index = m
		InputMap.action_add_event(name_, e)
