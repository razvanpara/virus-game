class_name Voice
extends Node
## The host inside your head: introductions, barks and rare idle chatter.

var _cd := 0.0
var _idle := 25.0
var _queue: Array = []
var _busy := 0.0


func _ready() -> void:
	Game.host_changed.connect(_on_host)


func say(who: Person, text: String) -> void:
	if who == null or text == "":
		return
	_queue.append({"who": who.display_name(), "text": text, "pitch": who.profile.get("pitch", 1.0), "fever": Game.player.fever()})


## A Graft speaks up on seeing the person it was taken from.
func echo(from: Person) -> void:
	_queue.append({"who": from.display_name() + "  (what you kept)", "text": from.profile.echo, "pitch": from.profile.get("pitch", 1.0) * 0.8, "fever": 0.4})   # faded, but not slurred


## A line from the bark pools. `force` skips the anti-noise cooldown.
func bark(event: String, force := false) -> void:
	var b := Game.player.body
	if b == null or b.is_animal or (_cd > 0.0 and not force):
		return
	_cd = 9.0
	var line := Hosts.bark(event, b.trust)
	# Panicking hosts slip into their first language.
	var swear: String = b.profile.get("swear", "")
	if swear != "" and b.trust < 45.0 and event in ["crash", "hunter", "shooting", "speeding"] and randf() < 0.5:
		line = swear + "! " + line
	say(b, line)


func _on_host(p: Person) -> void:
	_queue.clear()
	_busy = minf(_busy, 0.4)
	_cd = 6.0
	_idle = randf_range(35, 55)
	if p.is_animal:
		return
	if p.id != "":
		var r := Game.relation(p.id)
		# What you left behind has something new to say, once.
		if r.met and (not p.profile.has("changed") or r.get("returned", false)):
			say(p, Hosts.bark("remember", p.trust))
			return
		r.met = true
		if p.profile.has("changed"):
			r.returned = true
	for line in p.profile.intro:
		say(p, line)


func _process(delta: float) -> void:
	_cd -= delta
	_busy -= delta
	if _busy <= 0.0 and not _queue.is_empty():
		var l: Dictionary = _queue.pop_front()
		_busy = 1.4 + l.text.length() * 0.05
		Game.hud.subtitle(l.who, l.text, l.pitch, _busy + 0.3, l.fever)
	var b := Game.player.body if Game.player else null
	if b == null or b.is_animal or Game.player.mode in [Player.Mode.EJECT, Player.Mode.BUSY]:
		return
	_idle -= delta
	if _idle <= 0.0 and _queue.is_empty() and _busy < -4.0:
		_idle = randf_range(38, 70)
		_chatter(b)


func _chatter(b: Person) -> void:
	# Grafts leak: sometimes the voice you hear is somebody you left.
	if not Game.grafts.is_empty() and randf() < 0.12 * Game.grafts.size():
		var owner_id := Hosts.owner_of_graft(Game.grafts.pick_random())
		if owner_id != b.id:
			var h: Dictionary = Hosts.NAMED[owner_id]
			_queue.append({"who": h.name + "  (you left them)", "text": h.idle.pick_random(), "pitch": h.pitch * 0.8, "fever": 0.5})
			return
	if not b.profile.idle.is_empty() and randf() < 0.75:
		say(b, b.profile.idle.pick_random())
	else:
		bark("idle", true)
