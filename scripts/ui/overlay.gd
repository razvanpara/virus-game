class_name Overlay
extends Control
## Everything drawn over the 3D view each frame: infection rings, target
## markers, speech above heads, objective pointers and the minimap.

const GREEN := Color("6fe39a")
const AMBER := Color("ffb14d")
const RED := Color("ff5a3c")
const MAP_SIZE := 186.0
const MAP_SCALE := 1.15      ## pixels per metre

var texts := {}              ## Person -> {text, t}
var heart := 0.0
var font: Font


func _process(delta: float) -> void:
	heart = maxf(0.0, heart - delta * 1.6)
	for k in texts.keys():
		texts[k].t -= delta
		if texts[k].t <= 0.0 or not is_instance_valid(k):
			texts.erase(k)
	queue_redraw()


func _draw() -> void:
	var pl := Game.player
	if pl == null or not is_instance_valid(pl.body) or not Game.running:
		return
	var cam := Game.camera.cam
	_draw_speech(cam)
	_draw_target(pl, cam)
	if pl.hunter and is_instance_valid(pl.hunter) and pl.mode == Player.Mode.FOOT:
		draw_arc(_screen(cam, pl.hunter.global_position + Vector3(0, 0.15, 0)), 36, 0, TAU, 36, RED, 4, true)
		_text(_screen(cam, pl.hunter.global_position + Vector3(0, 2.5, 0)), "%s throw it off" % Game.hud.glyph("bite"), 22, RED)
	_draw_objectives(cam)
	if not Game.city.in_basement(pl.focus_position()):
		_draw_map(pl)


func _screen(cam: Camera3D, p: Vector3) -> Vector2:
	return cam.unproject_position(p)


func _text(pos: Vector2, s: String, size_: int, c: Color, centred := true) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	var p := pos - Vector2(w / 2 if centred else 0.0, 0)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 5, Color(0.02, 0.03, 0.04, 0.85 * c.a))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)


func _draw_speech(cam: Camera3D) -> void:
	for p: Person in texts:
		if not is_instance_valid(p) or p.global_position.distance_to(Game.player.focus_position()) > 30.0:
			continue
		_text(_screen(cam, p.global_position + Vector3(0, 2.5, 0)), texts[p].text, 17, Color(1, 0.96, 0.88, minf(1.0, texts[p].t)))


func _draw_target(pl: Player, cam: Camera3D) -> void:
	var t := pl.target
	if t == null or not is_instance_valid(t) or pl.mode in [Player.Mode.BUSY, Player.Mode.CAR]:
		return
	var c := _screen(cam, t.global_position + Vector3(0, 0.15, 0))
	var up := _screen(cam, t.global_position + Vector3(0, 2.35, 0))
	if pl.mode == Player.Mode.EJECT:
		draw_arc(c, 40, 0, TAU, 40, GREEN, 4, true)
		_text(up, "JUMP  %s" % Game.hud.glyph("touch"), 24, GREEN)
		return
	if pl.bite_t >= 0.0:
		draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * pl.bite_t / Player.BITE_TIME, 40, RED, 6, true)
		return
	if pl.touch_t >= 0.0:
		draw_arc(c, 34, 0, TAU, 40, Color(0, 0, 0, 0.5), 8, true)
		draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * pl.touch_t / Player.TOUCH_TIME, 40, GREEN, 6, true)
		draw_arc(c, 44, 0, TAU, 40, Color(0, 0, 0, 0.4), 5, true)
		draw_arc(c, 44, -PI / 2, -PI / 2 + TAU * minf(pl.awareness, 1.0), 40, AMBER.lerp(RED, pl.awareness), 4, true)
		_text(up, "they notice" if pl.awareness > 0.65 else "hold still", 17, AMBER if pl.awareness > 0.65 else GREEN)
		return
	# Read the target before committing: colour says how a touch would go.
	var risk := t.awareness_rate(pl.body) * Player.TOUCH_TIME
	var col := GREEN if risk < 0.75 else (AMBER if risk < 1.0 else RED)
	draw_arc(c, 28, 0, TAU, 32, col, 2.5, true)
	var mood := "asleep"
	if t.state == Person.State.DOWN:
		mood = "unconscious"
	elif t.is_awake():
		mood = "distracted" if t.is_distracted() else ("wary" if t.wary else "alert")
	_text(up, t.display_name(), 18, Color("f2efe6"))
	_text(up + Vector2(0, 19), "%s, %s" % [t.profile.job, mood], 15, col)


func _draw_objectives(cam: Camera3D) -> void:
	for o in Game.hud.markers:
		if o.pos == null:
			continue
		var pos: Vector3 = o.pos
		var d: float = pos.distance_to(Game.player.focus_position())
		if d < 2.5:
			continue
		var p := _screen(cam, pos + Vector3(0, 2.2, 0))
		var r := Rect2(Vector2(70, 120), size - Vector2(140, 260))
		var c: Color = o.color
		if r.has_point(p) and not cam.is_position_behind(pos):
			var b := 1.0 + 0.35 * heart
			draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -14) * b, p + Vector2(9, -14) * b, p]), c)
			_text(p + Vector2(0, -20), "%d m" % int(d), 14, c)
		else:
			var centre := size / 2
			var world_d := pos - Game.player.focus_position()
			var dir := Vector2(world_d.dot(CameraRig.to_world(Vector2.RIGHT)), world_d.dot(CameraRig.to_world(Vector2.DOWN)) * 0.8).normalized()
			var e := centre + dir * minf(absf((r.size.x / 2) / (dir.x if absf(dir.x) > 0.001 else 0.001)), absf((r.size.y / 2) / (dir.y if absf(dir.y) > 0.001 else 0.001)))
			var n := dir.orthogonal()
			draw_colored_polygon(PackedVector2Array([e + dir * 14, e - dir * 6 + n * 10, e - dir * 6 - n * 10]), c)
			_text(e - dir * 26 + Vector2(0, 5), "%d m" % int(d), 14, c)


## Rotated so that up on the map is up on the screen.
func _map_point(rel: Vector3) -> Vector2:
	return Vector2(rel.dot(CameraRig.to_world(Vector2.RIGHT)), rel.dot(CameraRig.to_world(Vector2.DOWN))) * MAP_SCALE


func _draw_map(pl: Player) -> void:
	var c := Vector2(size.x - MAP_SIZE / 2 - 24, size.y - MAP_SIZE / 2 - 24)
	var rad := MAP_SIZE / 2
	var me := pl.focus_position()
	draw_circle(c, rad + 3, Color(0.02, 0.03, 0.04, 0.9))
	draw_circle(c, rad, Color(0.11, 0.13, 0.15, 0.92))
	var water := Color("20404d")
	_map_line(c, rad, Vector3(129, 0, -120) - me, Vector3(129, 0, 370) - me, 40, water)
	_map_line(c, rad, Vector3(-130, 0, 124) - me, Vector3(390, 0, 124) - me, 40, water)
	var isl := City.ISLAND.get_center()
	_map_line(c, rad, Vector3(isl.x - 16, 0, isl.y) - me, Vector3(isl.x + 16, 0, isl.y) - me, 30, Color("3b4448"))
	var road := Color("363d43")
	for q in City.QUARTERS:
		for x in q.xs:
			_map_line(c, rad, q.c + Vector3(x, 0, q.zs[0]) - me, q.c + Vector3(x, 0, q.zs[2]) - me, 11, road)
		for z in q.zs:
			_map_line(c, rad, q.c + Vector3(q.xs[0], 0, z) - me, q.c + Vector3(q.xs[2], 0, z) - me, 11, road)
	for i in City.BRIDGES.size():
		var br: Rect2 = City.BRIDGES[i][0]
		var mid := br.get_center()
		var half := Vector3(br.size.x / 2 + 22, 0, 0) if City.BRIDGES[i][1] else Vector3(0, 0, br.size.y / 2 + 26)
		var shut: bool = Game.city.seals[i].active and not Seal.lets_through(pl.body)
		_map_line(c, rad, Vector3(mid.x, 0, mid.y) - half - me, Vector3(mid.x, 0, mid.y) + half - me, 10 if City.BRIDGES[i][2] else 4, Color("7a3a34") if shut else road)
	for b in Game.city.buildings:
		if b.has("canopy"):
			continue
		var r: Rect2 = b.rect
		var mid := _map_point(Vector3(r.get_center().x, 0, r.get_center().y) - me)
		if mid.length() > rad + 20:
			continue
		var poly := PackedVector2Array()
		for q in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var v := _map_point(Vector3(q.x, 0, q.y) - me)
			poly.append(c + v.limit_length(rad - 1))
		if Geometry2D.triangulate_polygon(poly).size() > 0:
			draw_colored_polygon(poly, Color("6b7780") if b.inside else Color("4a5258"))
	for p in Game.people:
		if p.is_cop and not p.possessed and p.state != Person.State.DEAD:
			_map_dot(c, rad, p.global_position - me, 3.5, Color("ff4a3a") if p.state == Person.State.CHASE else Color("6fa0ff"), false)
		elif p.is_hunter:
			_map_dot(c, rad, p.global_position - me, 5, RED, true)
		elif p.is_burner and Game.flags.get("scent", false):
			_map_dot(c, rad, p.global_position - me, 4, Color("ff8a5a"), false)
	for cp in Game.population.checkpoints:
		_map_dot(c, rad, cp.global_position - me, 5, AMBER, false)
	for d in Game.company.drones:
		_map_dot(c, rad, d.global_position - me, 3, Color("8fe0ff"), false)
	if pl.body.animal == "rat" or Game.flags.get("underground", false):
		for g in Game.city.grates:
			_map_dot(c, rad, g - me, 3.5, Color("9fe8d8"), true)
	for o in Game.hud.markers:
		if o.pos != null:
			_map_dot(c, rad, o.pos - me, 5, o.color, true)
	var f := _map_point(pl.body.in_car.forward() if pl.body.in_car else pl.body.forward()).normalized()
	draw_colored_polygon(PackedVector2Array([c + f * 9, c - f * 6 + f.orthogonal() * 6, c - f * 6 - f.orthogonal() * 6]), GREEN)
	draw_arc(c, rad, 0, TAU, 64, Color("8b969c") if pl.body.wanted <= 0.0 else RED, 2.5, true)


func _map_line(c: Vector2, rad: float, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	# Clip the segment to the round map.
	var p := _map_point(a)
	var q := _map_point(b)
	var d := q - p
	var qa := d.length_squared()
	var qb := 2.0 * p.dot(d)
	var disc := qb * qb - 4.0 * qa * (p.length_squared() - rad * rad)
	if disc <= 0.0:
		return
	var s := sqrt(disc)
	var t0 := clampf((-qb - s) / (2 * qa), 0, 1)
	var t1 := clampf((-qb + s) / (2 * qa), 0, 1)
	if t1 > t0:
		draw_line(c + p + d * t0, c + p + d * t1, col, w * MAP_SCALE)


func _map_dot(c: Vector2, rad: float, rel: Vector3, r: float, col: Color, pin: bool) -> void:
	var p := _map_point(rel)
	if p.length() > rad - 5:
		if not pin:
			return
		p = p.normalized() * (rad - 5)
	draw_circle(c + p, r + 1.5, Color(0, 0, 0, 0.7))
	draw_circle(c + p, r, col)
