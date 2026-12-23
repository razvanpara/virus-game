class_name Bargains
extends Node
## Favours hosts ask for. Data lives in Hosts.BARGAINS; this runs the clock,
## the steps, and the consequences of accepting, refusing or lying.

var active := {}          ## bargain id -> {host, step, left, stay}
var _offer: Person
var _offer_t := 0.0


func _ready() -> void:
	Game.host_changed.connect(_on_host)
	for bid in Hosts.BARGAINS:
		var steps: Array = Hosts.BARGAINS[bid].steps
		for i in steps.size():
			if steps[i].has("use"):
				Interactable.make(self, Game.city.places[steps[i].at], _step_label.bind(bid, i), _step_use.bind(bid, i), 2.0)


func _step_label(bid: String, i: int) -> String:
	if active.has(bid) and active[bid].step == i and _riding(bid):
		return Hosts.BARGAINS[bid].steps[i].use
	return ""


func _step_use(bid: String, _i: int) -> void:
	_advance(bid)


func _riding(bid: String) -> bool:
	return Game.player.body != null and Game.player.body.id == active[bid].host


func _on_host(p: Person) -> void:
	_offer = null
	if p.id == "" or not p.profile.has("bargain"):
		return
	if Game.bargain_state.get(p.profile.bargain, "") == "" and not Game.relation(p.id).grafted:
		_offer = p
		_offer_t = 7.0 if p.id != "haddad" else 5.0


## A host you refused or lied to works against you.
func is_hostile(host: String) -> bool:
	if host == "" or not Hosts.NAMED.has(host):
		return false
	var bid: String = Hosts.NAMED[host].get("bargain", "")
	return bid != "" and Game.bargain_state.get(bid, "") in ["declined", "broken"]


func _physics_process(delta: float) -> void:
	if Game.player == null or Game.player.mode in [Player.Mode.NONE, Player.Mode.BUSY, Player.Mode.EJECT]:
		return
	if _offer:
		_offer_t -= delta
		if _offer_t <= 0.0 and Game.player.touch_t < 0.0 and Game.player.bite_t < 0.0:
			var p := _offer
			_offer = null
			_make_offer(p)
	for bid in active.keys():
		var a: Dictionary = active[bid]
		a.left -= delta
		var step: Dictionary = Hosts.BARGAINS[bid].steps[a.step]
		if step.has("stay") and _riding(bid) and Game.player.body.in_car == null:
			var near: bool = Game.player.body.global_position.distance_to(Game.city.places[step.at]) < 2.4
			if near and Game.player.body.velocity.length() < 0.6:
				a.stay += delta
				if a.stay >= step.stay:
					_advance(bid)
					continue
		if a.left <= 0.0:
			break_promise(bid)


func _make_offer(p: Person) -> void:
	var bid: String = p.profile.bargain
	var b: Dictionary = Hosts.BARGAINS[bid]
	var k: int = await Game.hud.choose(p.display_name() + " asks", b.ask, [
		{"title": "Give your word", "text": "You will do it. They will remember that you said so."},
		{"title": "Refuse", "text": "You have your own problems. They will not make it easy."},
	])
	if k == 0:
		accept(bid, p.id)
	else:
		decline(bid, p)


func accept(bid: String, host: String) -> void:
	Game.bargain_state[bid] = "accepted"
	active[bid] = {"host": host, "step": 0, "left": float(Hosts.BARGAINS[bid].limit), "stay": 0.0}


func decline(bid: String, p: Person) -> void:
	Game.bargain_state[bid] = "declined"
	p.trust = maxf(0.0, p.trust - 15.0)
	Game.relation(p.id).trust = p.trust
	Game.voice.say(p, Hosts.BARGAINS[bid].declined)


func _advance(bid: String) -> void:
	var a: Dictionary = active[bid]
	a.step += 1
	a.stay = 0.0
	if a.step < Hosts.BARGAINS[bid].steps.size():
		Sfx.play("good", -12.0)
		return
	active.erase(bid)
	Game.bargain_state[bid] = "done"
	var p := Game.player.body
	p.trust = minf(100.0, p.trust + 45.0)
	Game.relation(p.id).trust = p.trust
	p.vitality = p.vitality_max
	p.health = 100.0
	Game.add_humanity(10.0)
	match bid:
		"operation": Game.flags.heal_unlocked = true
		"partner":
			Game.flags.vouched = true
			p.wanted = 0.0
		"grave": Game.add_humanity(6.0)
	Sfx.play("good", -4.0)
	Game.voice.say(p, Hosts.BARGAINS[bid].thanks)
	Game.hud.toast("Kept your word", Hosts.BARGAINS[bid].reward, Color("e8c98a"))
	if Game.flags.get("night_shift_done", false):
		Game.save_game()


func break_promise(bid: String) -> void:
	var a: Dictionary = active[bid]
	active.erase(bid)
	Game.bargain_state[bid] = "broken"
	var r := Game.relation(a.host)
	var trust := maxf(r.trust, 20.0)
	for p in Game.people:
		if p.id == a.host:
			trust = maxf(trust, p.trust)
			p.trust = 0.0
			if p.possessed:
				Game.voice.say(p, Hosts.BARGAINS[bid].broken)
	r.trust = 0.0
	Game.lies += 1
	Game.add_power(18.0)
	Game.add_humanity(-(5.0 + trust * 0.2))
	Sfx.play("bad", -6.0)
	Game.hud.toast("Broke your word", "\"%s\"" % Hosts.BARGAINS[bid].broken, Color("e4543a"))


## Grafting or losing a host while a promise is open breaks it.
func betray(host: String) -> void:
	for bid in active.keys():
		if active[bid].host == host:
			break_promise(bid)


func host_died(host: String) -> void:
	betray(host)
	var bid: String = Hosts.NAMED[host].get("bargain", "")
	if bid != "" and Game.bargain_state.get(bid, "") != "done":
		Game.bargain_state[bid] = "broken"


## What the HUD shows: [{text, left, pos, riding}]
func trackers() -> Array:
	var out := []
	for bid in active:
		var a: Dictionary = active[bid]
		var step: Dictionary = Hosts.BARGAINS[bid].steps[a.step]
		var riding := _riding(bid)
		var pos: Vector3 = Game.city.places[step.at]
		var text: String = step.text
		if not riding:
			text = "Go back to %s" % Hosts.NAMED[a.host].name
			for p in Game.people:
				if p.id == a.host:
					pos = p.global_position
		elif step.has("stay") and a.stay > 0.0:
			text = "%s  %d%%" % [step.staytext, int(100.0 * a.stay / step.stay)]
		out.append({"text": text, "left": a.left, "pos": pos, "riding": riding})
	return out
