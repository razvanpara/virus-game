class_name Hud
extends CanvasLayer
## All interface, built in code: screen effects, HUD, dialogue, choices,
## journal, pause and title. Runs while the game is paused.

signal _picked(index: int)

const INK := Color("0c1013")
const PAPER := Color("efeadd")
const DIM := Color("9aa4a8")
const GREEN := Color("6fe39a")
const AMBER := Color("ffb14d")
const RED := Color("ff5a3c")
const PANIC_NAMES := ["Quiet", "Rumors", "Caution", "Alert", "Quarantine", "Military", "Vaccine"]
const PANIC_TEXT := ["", "People stare. Someone always has a phone out.", "Masks and thermometers. Touching strangers is harder now.", "Checkpoints in every quarter. The hospital wants medical staff or police only.",
	"The bridges are sealed. Officials cross. So do rats, ferries and sewers.", "Soldiers and thermal drones. They shoot at a body they are chasing, and a fever is enough to start.", "A countdown has begun. When it ends, they start selling."]

var main: Node
var overlay: Overlay
var markers: Array = []
var auto_answer := -1            ## automated tests: answer every question with this

var _fx: ShaderMaterial
var _root: Control
var _hud: Control
var _obj: Label
var _obj_sub: Label
var _bargain: Label
var _panic_l: Label
var _panic_bar: Control
var _clock: Label
var _wanted: Label
var _trace: Label
var _host_name: Label
var _host_sub: Label
var _host_state: Label
var _grafts: Label
var _meters: VBoxContainer
var _hum: ProgressBar
var _pow: ProgressBar
var _health: ProgressBar
var _timer: ProgressBar
var _timer_l: Label
var _sub_who: Label
var _sub_text: Label
var _sub_t := 0.0
var _sub_box: Control
var _prompt: Label
var _toast_box: VBoxContainer
var _radio: Label
var _radio_t := 0.0
var _radio_next := 20.0
var _fade: ColorRect
var _flash: ColorRect
var _modal: Control
var _pad := false
var _font: Font
var _meters_on := false
var _eject: Label
var _blip_i := 0
var _blip_t := 0.0
var _blip_pitch := 1.0
var _busy := false
var _scroll: ScrollContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Avenir Next Condensed", "Bahnschrift", "Roboto Condensed", "DejaVu Sans Condensed", "sans-serif"])
	f.font_weight = 600
	_font = f
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 1
	add_child(fx_layer)
	var fx := ColorRect.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx = ShaderMaterial.new()
	_fx.shader = preload("res://shaders/screen_fx.gdshader")
	fx.material = _fx
	fx_layer.add_child(fx)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = _font
	th.default_font_size = 18
	_root.theme = th
	add_child(_root)
	_build_hud()
	_apply_text_size()
	_flash = _rect(Color(0, 0, 0, 0))
	_fade = _rect(Color(0, 0, 0, 0))
	Game.panic_level_changed.connect(_on_panic)
	Game.host_changed.connect(func(_p): _sub_t = 0.0)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_pad = false
	if not Game.running or _busy:
		return
	if event.is_action_pressed("pause"):
		if _modal:
			_close_modal()
		else:
			_open_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("journal"):
		if _modal:
			_close_modal()
		elif Game.player.mode in [Player.Mode.FOOT, Player.Mode.CAR]:
			_open_journal()
		get_viewport().set_input_as_handled()


func glyph(action: String) -> String:
	var pad := {"touch": "X", "bite": "B", "interact": "A", "heal": "Y", "sprint": "LB", "fire": "RT", "handbrake": "RB", "accelerate": "RT", "brake": "LT", "journal": "Back", "cough": "Up", "track": "Right"}
	var key := {"touch": "Q", "bite": "F", "interact": "E", "heal": "H", "sprint": "Shift", "fire": "Mouse", "handbrake": "Space", "accelerate": "W", "brake": "S", "journal": "Tab", "cough": "C", "track": "T"}
	return "[%s]" % (pad if _pad else key)[action]


## ------------------------------------------------------------- construction

func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(r)
	return r


func _label(parent: Node, size_: int, c := PAPER, outline := 5) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.04, 0.85))
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _column(preset: int, pos: Vector2, width: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.set_anchors_preset(preset)
	v.position = pos
	v.custom_minimum_size.x = width
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(v)
	return v


func _bar(parent: Node, c: Color, h := 7.0, w := 210.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(w, h)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.04, 0.05, 0.8)
	var fg := StyleBoxFlat.new()
	fg.bg_color = c
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	return b


func _build_hud() -> void:
	overlay = Overlay.new()
	overlay.font = _font
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(overlay)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.visible = false
	_root.add_child(_hud)

	var tl := _column(Control.PRESET_TOP_LEFT, Vector2(28, 22), 370)
	_obj = _label(tl, 25)
	_obj_sub = _label(tl, 16, DIM)
	for l in [_obj, _obj_sub]:   # keep clear of the radio line
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 370
	_bargain = _label(tl, 18, AMBER)
	_toast_box = VBoxContainer.new()
	_toast_box.add_theme_constant_override("separation", 8)
	var sp := Control.new()
	sp.custom_minimum_size.y = 14
	tl.add_child(sp)
	tl.add_child(_toast_box)

	var tr := _column(Control.PRESET_TOP_RIGHT, Vector2(-268, 22), 240)
	tr.offset_left = -268
	tr.offset_right = -28
	tr.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_clock = _label(tr, 24)
	_panic_l = _label(tr, 18, DIM)
	_panic_bar = Control.new()
	_panic_bar.custom_minimum_size = Vector2(240, 12)
	_panic_bar.draw.connect(_draw_panic)
	tr.add_child(_panic_bar)
	_trace = _label(tr, 16, DIM)
	_wanted = _label(tr, 18, RED)
	for l in [_clock, _panic_l, _trace, _wanted]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wanted.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var bl := _column(Control.PRESET_BOTTOM_LEFT, Vector2.ZERO, 300)
	bl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bl.offset_left = 28
	bl.offset_top = -24
	bl.offset_bottom = -24
	_timer_l = _label(bl, 14, GREEN)
	_timer = _bar(bl, GREEN)
	_host_name = _label(bl, 25)
	_host_sub = _label(bl, 16, DIM)
	_host_state = _label(bl, 16, AMBER)
	_health = _bar(bl, Color("c9c2b0"), 4)
	_meters = VBoxContainer.new()
	_meters.add_theme_constant_override("separation", 2)
	bl.add_child(_meters)
	_label(_meters, 14, Color("e8c98a")).text = "HUMANITY"
	_hum = _bar(_meters, Color("e8c98a"))
	_label(_meters, 14, Color("9be36f")).text = "POWER"
	_pow = _bar(_meters, Color("7ccf4a"))
	_grafts = _label(_meters, 15, DIM)
	_meters.visible = false

	_sub_box = VBoxContainer.new()
	_sub_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sub_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sub_box.offset_bottom = -92
	_sub_box.offset_top = -92
	_sub_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_sub_box)
	_sub_who = _label(_sub_box, 16, GREEN)
	_sub_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_text = _label(_sub_box, 23, PAPER, 7)
	_sub_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_text.custom_minimum_size.x = 620

	_prompt = _label(_hud, 18, PAPER, 6)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.offset_bottom = -34
	_prompt.offset_top = -34
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_radio = _label(_hud, 16, Color("b7c6d6"))
	_radio.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_radio.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_radio.offset_top = 26
	_radio.custom_minimum_size.x = 440
	_radio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_eject = _label(_hud, 34, GREEN, 9)
	_eject.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_eject.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_eject.offset_top = 120
	_eject.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _draw_panic() -> void:
	# One segment per level; the current one fills.
	var n := Game.PANIC_STEPS.size()
	var w := (240.0 - 4.0 * (n - 1)) / n
	for i in n:
		var lo: float = Game.PANIC_STEPS[i]
		var hi: float = Game.PANIC_STEPS[i + 1] if i + 1 < n else Game.PANIC_CAP
		var r := Rect2(i * (w + 4), 2, w, 8)
		_panic_bar.draw_rect(r, Color(0.03, 0.04, 0.05, 0.8))
		var k := clampf((Game.panic - lo) / (hi - lo), 0, 1)
		if Game.panic_level > i:
			k = maxf(k, 0.12)
		_panic_bar.draw_rect(Rect2(r.position, Vector2(w * k, 8)), Color("e8c98a").lerp(RED, float(i) / (n - 1)))


## --------------------------------------------------------------- lifecycle

func enter_game(meters: bool) -> void:
	_hud.visible = true
	_meters_on = meters
	_meters.visible = meters


func show_meters() -> void:
	_meters_on = true
	_meters.visible = true


func heartbeat() -> void:
	overlay.heart = 1.0


func world_text(p: Person, text: String) -> void:
	overlay.texts[p] = {"text": text, "t": maxf(2.8, 1.2 + text.length() * 0.055)}


func subtitle(who: String, text: String, pitch: float, dur: float, fever: float) -> void:
	_sub_who.text = who
	_sub_text.text = _slur(text, fever)
	_sub_text.modulate.a = 1.0 - fever * 0.35
	_sub_t = dur
	_blip_i = clampi(text.length() / 9, 2, 9) if who != "" else 0
	_blip_pitch = pitch


func _slur(t: String, fever: float) -> String:
	return t.replace("s", "sh").replace(". ", "... ") if fever > 0.45 else t


func toast(title: String, text: String, c: Color) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_label(v, 20, c).text = title
	var b := _label(v, 16, PAPER)
	b.text = text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = 340
	_toast_box.add_child(v)
	if _toast_box.get_child_count() > 3:
		_toast_box.get_child(0).queue_free()
	var tw := v.create_tween()
	tw.tween_interval(4.5 + text.length() * 0.04)
	tw.tween_property(v, "modulate:a", 0.0, 0.6)
	tw.tween_callback(v.queue_free)


func radio(text: String) -> void:
	_radio.text = text
	_radio_t = 7.5


func flash(c: Color) -> void:
	_flash.color = c
	create_tween().tween_property(_flash, "color:a", 0.0, 0.45)


func fade(out: bool, t: float) -> void:
	if auto_answer >= 0:
		t = 0.02
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_fade, "color:a", 1.0 if out else 0.0, t)
	await tw.finished


func _on_panic(level: int) -> void:
	if not Game.running:
		return
	Sfx.play("panic", -10.0)
	if not Game.flags.get("night_shift_done", false) and level == 0:
		return
	toast("Panic: " + PANIC_NAMES[level], PANIC_TEXT[level] if level > 0 else "The city finds something else to talk about.", AMBER if level < 3 else RED)
	_radio_next = 3.0


## ------------------------------------------------------------------- update

func _process(delta: float) -> void:
	if is_instance_valid(_scroll):   # the journal scrolls with the movement keys or stick
		_scroll.scroll_vertical += int((Input.get_axis("move_up", "move_down") + Input.get_axis("aim_up", "aim_down")) * delta * 700.0)
	_blip_t -= delta
	if _blip_i > 0 and _blip_t <= 0.0:
		_blip_i -= 1
		_blip_t = 0.085
		Sfx.play("blip", -17.0, _blip_pitch * randf_range(0.85, 1.15))
	_sub_t -= delta
	_sub_box.visible = _sub_t > 0.0
	_radio_t -= delta
	_radio.modulate.a = clampf(_radio_t, 0.0, 1.0)
	var pl := Game.player
	if not Game.running or pl == null or not is_instance_valid(pl.body):
		_set_fx(0.0, 0.0, 0.0, GREEN, 0.0)
		return
	var b := pl.body
	_update_fx(pl, b)
	_update_objective()
	_update_host(pl, b)
	_update_prompt(pl, b)
	_clock.text = "%s   %02d:%02d" % [City.QUARTERS[Game.quarter].name, int(Game.hour()), int(Game.clock) % 60]
	_panic_l.text = "Panic: " + PANIC_NAMES[Game.panic_level]
	_panic_bar.queue_redraw()
	var alarm := []
	if b.wanted > 0.0:
		alarm.append("They know this body. Lose them, or change it.")
	if pl.caged > 0.0:
		alarm.append("Caged: %d" % ceili(pl.caged))
	if Game.vaccine_t > 0.0:
		alarm.append("Vaccine in %d:%02d" % [int(Game.vaccine_t) / 60, int(Game.vaccine_t) % 60])
	_wanted.text = "\n".join(alarm)
	_trace.visible = _meters_on
	_trace.text = "Meridian: " + Company.LABELS[Game.company.level()]
	_trace.modulate = Color.WHITE.lerp(Color(1.4, 0.6, 0.5), Game.trace / 100.0)
	_eject.visible = pl.mode == Player.Mode.EJECT
	if _eject.visible:
		var why: String = {"arrest": "They have your host.", "injury": "Your host is dead.", "burnout": "Your host burned out."}.get(pl.eject_reason, "")
		_eject.text = "%s\n%s" % [why, "Jump: %.1f" % maxf(pl.eject_t, 0.0) if pl.target else "Nobody close enough..."]
	if Game.flags.get("night_shift_done", false) and not get_tree().paused:
		_radio_next -= delta
		if _radio_next <= 0.0:
			_radio_next = randf_range(50, 85)
			radio(Hosts.RADIO[Game.panic_level].pick_random())


func _set_fx(blur: float, desat: float, edge: float, c: Color, wobble: float) -> void:
	_fx.set_shader_parameter("blur", blur)
	_fx.set_shader_parameter("desaturate", desat)
	_fx.set_shader_parameter("edge", edge)
	_fx.set_shader_parameter("edge_color", c)
	_fx.set_shader_parameter("wobble", wobble)


func _update_fx(pl: Player, b: Person) -> void:
	var f := pl.fever()
	# The protagonist's green creeps in as Power rises and Humanity falls.
	var creep := clampf((Game.power - Game.humanity + 55.0) / 130.0, 0.0, 0.75) if _meters_on else 0.0
	if b.is_animal:
		var low := b.animal == "rat"   # only the rat sees the world as smell and blur
		_set_fx(0.75 if low else 0.2, 0.55 if low else 0.15, 0.15 + f * 0.5, Color(0.25, 0.55, 0.3).lerp(Color(0.7, 0.1, 0.05), f), f * 0.5)
	elif pl.mode == Player.Mode.EJECT:
		_set_fx(0.9, 0.7, 0.8, Color(0.15, 0.75, 0.3), 0.6)
	else:
		_set_fx(f * 0.9, 0.0, maxf(creep, f * 0.9), Color(0.15, 0.6, 0.2).lerp(Color(0.75, 0.12, 0.05), f), f)


func _update_objective() -> void:
	markers.clear()
	var o: Dictionary = main.night_shift.objective()
	if o.is_empty():
		o = Game.story.objective()
		if not o.is_empty() and Game.story.open_missions().size() > 1:
			o.sub += ("  " if o.sub != "" else "") + "%s other mission" % glyph("track")
	_obj.visible = not o.is_empty()
	_obj_sub.visible = not o.is_empty() and o.sub != ""
	if not o.is_empty():
		_obj.text = o.text
		_obj_sub.text = o.sub
		markers.append({"pos": o.pos, "color": GREEN})
	var lines := []
	for t in Game.bargains.trackers():
		lines.append("%s   %d:%02d" % [t.text, int(t.left) / 60, int(t.left) % 60])
		markers.append({"pos": Story.route(t.pos), "color": AMBER})
	_bargain.text = "\n".join(lines)
	_bargain.visible = not lines.is_empty()
	if Game.flags.get("night_shift_done", false) and lines.is_empty() and not Game.city.in_basement(Game.player.focus_position()):
		for p in leads():
			if Game.city.quarter_at(p.global_position) == Game.quarter:
				markers.append({"pos": p.global_position, "color": Color("d9c48f")})


## Hosts with a Bargain nobody has heard yet.
func leads() -> Array[Person]:
	var out: Array[Person] = []
	for p in Game.people:
		if p.id != "" and not p.possessed and p.state != Person.State.DEAD and p.profile.has("bargain") \
				and Game.bargain_state.get(p.profile.bargain, "") == "" and not Game.relation(p.id).grafted:
			out.append(p)
	return out


func _update_host(pl: Player, b: Person) -> void:
	_host_name.text = b.display_name()
	_health.value = b.health
	_health.visible = not b.is_animal
	var f := b.vitality / b.vitality_max
	# The clock is visible in the tutorial, then hidden unless you grafted the skill.
	var exact: bool = not Game.flags.get("night_shift_done", false) or Game.has_graft("clinical_eye")
	_timer.visible = exact
	_timer_l.visible = exact
	_timer.value = f * 100.0
	_timer_l.text = "TIME IN THIS BODY   %d:%02d" % [int(b.vitality) / 60, int(b.vitality) % 60]
	_timer.modulate = Color.WHITE if f > 0.2 else Color(2.0, 0.5, 0.4)
	if b.is_animal:
		_host_sub.text = b.profile.get("text", "")
	else:
		_host_sub.text = "%s  ·  %s" % [b.profile.job, {"terrified": "terrified of you", "bargaining": "bargaining with you", "cooperative": "trusts you"}[Hosts.tone(b.trust)]]
	var st := ""
	if f < 0.05:
		st = "Control is slipping. Get out."
	elif f < 0.2:
		st = "Feverish. Hands shaking."
	elif Game.bargains.is_hostile(b.id):
		st = "Fighting you."
	elif b.wary:
		st = ""
	if Game.flags.get("heal_unlocked", false) and Game.heal_used_day != Game.day and not b.is_animal:
		st += ("  " if st != "" else "") + "%s heal, once a day" % glyph("heal")
	if Game.has_strain("cough") and pl.cough_cd <= 0.0 and not b.is_animal:
		st += ("  " if st != "" else "") + "%s cough" % glyph("cough")
	_host_state.text = st
	_host_state.visible = st != ""
	_hum.value = Game.humanity
	_pow.value = Game.power
	var names := []
	for g in Game.grafts:
		names.append(Hosts.graft_by_id(g).name)
	_grafts.text = "Grafts: " + ", ".join(names)
	_grafts.visible = not names.is_empty()


func _update_prompt(pl: Player, b: Person) -> void:
	var parts := []
	if pl.mode == Player.Mode.CAR:
		if b.in_car and b.in_car.speed_abs() < 6.0:
			parts.append("%s get out" % glyph("interact"))
		parts.append("%s accelerate" % glyph("accelerate"))
		parts.append("%s brake, reverse" % glyph("brake"))
		parts.append("%s handbrake" % glyph("handbrake"))
	elif pl.mode == Player.Mode.FOOT and pl.touch_t < 0.0 and pl.bite_t < 0.0:
		if pl.hunter:
			parts.append("%s THROW IT OFF" % glyph("bite"))
		elif pl.near_item:
			parts.append("%s %s" % [glyph("interact"), pl.near_item.label.call()])
		elif pl.near_car:
			parts.append("%s %s" % [glyph("interact"), "take the car" if pl.near_car.ai_loop.is_empty() else "drag them out and take the car"])
		if pl.target and pl.weak_t <= 0.0 and pl.hunter == null:
			parts.append("hold %s touch" % glyph("touch"))
			parts.append("%s bite" % glyph("bite"))
		elif pl.aiming and pl.is_armed():
			parts.append("%s fire" % glyph("fire"))
		if parts.is_empty():
			for d in Game.city.doors:
				if not b.is_animal and not d.is_open() and d.global_position.distance_to(b.global_position) < 2.4 and not b.can_open(d.effective_tags()):
					parts.append(d.label)
	_prompt.text = "      ".join(parts)


## ------------------------------------------------------------------- modals

func _panel(width: float) -> VBoxContainer:
	_modal = _shade()
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(c)
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("12181c")
	sb.set_content_margin_all(30)
	sb.border_width_top = 3
	sb.border_color = GREEN
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.x = width
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	return v


func _shade() -> Control:
	var s := ColorRect.new()
	s.color = Color(0.01, 0.02, 0.03, 0.62)
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(s)
	return s


func _button(parent: Node, title: String, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = title if text == "" else title + "\n" + text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 19)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1d262b") if st == "normal" else Color("2b3a40")
		if st == "focus":
			sb.draw_center = false
			sb.border_color = GREEN
			sb.set_border_width_all(2)
		sb.set_content_margin_all(12)
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", PAPER)
	b.pressed.connect(func():
		Sfx.play("ui", -6.0)
		cb.call())
	parent.add_child(b)
	return b


## Ask the player something. Pauses the world; returns the chosen index.
func choose(title: String, text: String, options: Array) -> int:
	if auto_answer >= 0:
		return mini(auto_answer, options.size() - 1)
	while _busy:
		await get_tree().process_frame
	_close_modal()
	_busy = true
	get_tree().paused = true
	var v := _panel(640)
	_label(v, 28, GREEN, 0).text = title
	var l := _label(v, 20, PAPER, 0)
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var buttons: Array[Button] = []
	for i in options.size():
		var b := _button(v, options[i].title, options[i].text, func(): _picked.emit(i))
		b.disabled = true   # a held button must not answer by accident
		buttons.append(b)
	await get_tree().create_timer(0.35, true, false, true).timeout
	for b in buttons:
		b.disabled = false
	buttons[0].grab_focus()
	var k: int = await _picked
	_busy = false
	_close_modal()
	return k


func card(title: String, lines: Array, button: String) -> void:
	if auto_answer >= 0:
		return
	while _busy:
		await get_tree().process_frame
	_close_modal()
	_busy = true
	get_tree().paused = true
	var v := _panel(660)
	_label(v, 30, GREEN, 0).text = title
	_rich(v, "\n".join(lines))
	var b := _button(v, button, "", func(): _picked.emit(0))
	b.disabled = true
	await get_tree().create_timer(0.5, true, false, true).timeout
	b.disabled = false
	b.grab_focus()
	await _picked
	_busy = false
	_close_modal()


func _rich(parent: Node, text: String) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.add_theme_font_size_override("normal_font_size", 19)
	r.add_theme_font_size_override("italics_font_size", 19)
	r.add_theme_color_override("default_color", PAPER)
	r.text = text
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _close_modal() -> void:
	if _modal:
		_modal.queue_free()
		_modal = null
	get_tree().paused = false


func _open_pause() -> void:
	get_tree().paused = true
	var v := _panel(460)
	_label(v, 30, GREEN, 0).text = "Paused"
	_button(v, "Resume", "", _close_modal).grab_focus()
	_button(v, "Controls", "", _open_controls)
	_button(v, "Settings", "", _open_settings)
	_button(v, "Back to title", "Progress is saved after every mission step and every Bargain.", func(): main.restart())
	_button(v, "Quit", "", func(): get_tree().quit())


func _open_controls() -> void:
	if _modal:
		_modal.queue_free()
	var v := _panel(620)
	_label(v, 30, GREEN, 0).text = "Controls"
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 36)
	v.add_child(g)
	for r in [["", "Gamepad", "Keyboard"], ["Move", "Left stick", "WASD"], ["Drive: accelerate", "RT / R2", "W"], ["Drive: brake, then reverse", "LT / L2", "S"], ["Drive: steer", "Left stick", "A and D"], ["Face / aim", "Right stick or LT", "Hold right mouse"],
			["Touch (quiet, hold 2 s)", "X", "Q"], ["Bite (loud)", "B", "F"], ["Interact, enter or leave car", "A", "E"],
			["Sprint (burns the host)", "LB", "Shift"], ["Drive: handbrake", "RB", "Space"], ["Fire, if the host is armed", "RT", "Left mouse"],
			["Heal, once unlocked", "Y", "H"], ["Cough, once unlocked", "D-pad up", "C"], ["Switch mission", "D-pad right", "T"], ["Journal", "Back", "Tab"], ["Pause", "Start", "Esc"]]:
		for i in 3:
			_label(g, 18, DIM if i == 0 or r[0] == "" else PAPER, 0).text = r[i]
	_button(v, "Back", "", func():
		if Game.running:
			_modal.queue_free()
			_open_pause()
		else:
			show_title()).grab_focus()


func _open_settings() -> void:
	if _modal:
		_modal.queue_free()
	var v := _panel(520)
	_label(v, 30, GREEN, 0).text = "Settings"
	for s in [["Sound", "master"], ["Music", "music"], ["Screen shake", "shake"]]:
		_label(v, 18, DIM, 0).text = s[0]
		var sl := HSlider.new()
		sl.max_value = 1.0
		sl.step = 0.05
		sl.custom_minimum_size.y = 26
		match s[1]:
			"master": sl.value = Settings.master
			"music": sl.value = Settings.music
			"shake": sl.value = Settings.shake
		sl.value_changed.connect(func(x: float):
			match s[1]:
				"master": Settings.master = x
				"music": Settings.music = x
				"shake": Settings.shake = x
			Settings.apply())
		v.add_child(sl)
	for s in [["Fullscreen", "fullscreen"], ["Larger subtitles", "big_text"]]:
		var c := CheckButton.new()
		c.text = s[0]
		c.button_pressed = Settings.fullscreen if s[1] == "fullscreen" else Settings.big_text
		c.toggled.connect(func(on: bool):
			if s[1] == "fullscreen":
				Settings.fullscreen = on
			else:
				Settings.big_text = on
			Settings.apply()
			_apply_text_size())
		v.add_child(c)
	_button(v, "Back", "", func():
		Settings.write()
		if Game.running:
			_modal.queue_free()
			_open_pause()
		else:
			show_title()).grab_focus()


func _apply_text_size() -> void:
	var k := 1.35 if Settings.big_text else 1.0
	_sub_text.add_theme_font_size_override("font_size", int(23 * k))
	_sub_who.add_theme_font_size_override("font_size", int(16 * k))
	_obj.add_theme_font_size_override("font_size", int(25 * (1.0 + (k - 1.0) * 0.5)))


func _open_journal() -> void:
	get_tree().paused = true
	var v := _panel(760)
	_label(v, 30, GREEN, 0).text = "What you still have"
	var t := "[color=#e8c98a]Memories[/color]\n"
	for m in Hosts.MEMORIES:
		if Game.humanity >= m.need:
			t += m.text + "\n"
		else:   # low Humanity blacks out your past
			t += "[color=#4a5358]" + "█".repeat(clampi(m.text.length() / 2, 8, 34)) + "[/color]\n"
	if Game.bargain_state.get("grave", "") == "done":
		t += "A small kitchen. A kettle. Selin singing the wrong words on purpose.\n"
	if Game.flags.get("song", false):
		t += "How the song ends.\n"
	if not Game.story_steps.is_empty():
		t += "\n[color=#9fe8d8]Missions[/color]\n"
		for id in Missions.ORDER:
			if Game.story_steps.has(id):
				var m: Dictionary = Missions.LIST[id]
				t += "%s: %s\n" % [m.title, m.done if Game.story.is_done(id) else m.lead]
	if not Game.strains.is_empty():
		t += "\n[color=#9be36f]Strains[/color]\n"
		for id in Game.strains:
			var info := Player.strain_info(id)
			t += "%s: %s\n" % [info[1], info[2]]
	t += "\n[color=#9be36f]Grafts[/color]  (%d of %d)\n" % [Game.grafts.size(), Game.graft_slots()]
	for g in Game.grafts:
		var gg := Hosts.graft_by_id(g)
		t += "%s: %s [color=#c9705a]%s[/color]\n" % [gg.name, gg.keep, gg.cost]
	if Game.grafts.is_empty():
		t += "[color=#9aa4a8]Nothing stolen yet.[/color]\n"
	t += "\n[color=#ffb14d]Promises[/color]\n"
	var any := false
	for bid in Hosts.BARGAINS:
		var st: String = Game.bargain_state.get(bid, "")
		if st != "":
			any = true
			t += "%s: %s\n" % [Hosts.BARGAINS[bid].title, {"accepted": "you gave your word", "declined": "you refused", "done": "kept", "broken": "broken", "regretted": "kept, and you should not have"}[st]]
	if not any:
		t += "[color=#9aa4a8]Nobody has asked you for anything.[/color]\n"
	if Game.flags.get("night_shift_done", false):
		for p in leads():
			t += "[color=#d9c48f]%s: %s[/color]\n" % [City.QUARTERS[Game.city.quarter_at(p.global_position)].name, p.profile.get("hint", "")]
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(700, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.focus_mode = Control.FOCUS_ALL
	v.add_child(sc)
	var r := _rich(sc, t.strip_edges())
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll = sc
	_button(v, "Close", "", _close_modal).grab_focus()


func show_title() -> void:
	if _modal:
		_modal.queue_free()
	_modal = Control.new()
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_modal)
	var side := ColorRect.new()
	side.color = Color(0.02, 0.03, 0.04, 0.72)
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.offset_right = 470
	_modal.add_child(side)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	v.offset_left = 60
	v.offset_right = 410
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	_modal.add_child(v)
	_label(v, 118, GREEN, 0).text = "HOST"
	var l := _label(v, 21, PAPER, 0)
	l.text = "Every person is a weapon and a key."
	var sp := Control.new()
	sp.custom_minimum_size.y = 26
	v.add_child(sp)
	var first: Button = null
	if Game.has_save():
		first = _button(v, "Continue", "", func(): _begin(main.continue_game))
	var n := _button(v, "Night Shift", "New game", func(): _begin(main.new_game))
	(first if first else n).grab_focus()
	_button(v, "Controls", "", _open_controls)
	_button(v, "Settings", "", _open_settings)
	_button(v, "Quit", "", func(): get_tree().quit())


func _begin(cb: Callable) -> void:
	_close_modal()
	cb.call()
