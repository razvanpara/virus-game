class_name Story
extends Node
## Runs Missions.LIST. A step ends by arriving, waiting, pressing Interact or a
## polled method; then its card and its `do` method run. Every finished step is
## saved, and `resume()` can restage any step, so quitting mid-mission is safe.

const ENDINGS := ["cure", "return", "plague"]

var tracked := ""
var actors := {}              ## actor key -> Person
var _busy := false
var _stay := 0.0
var _ensure_t := 0.0
var _start_t := 3.0


func _ready() -> void:
	for id in Missions.ORDER:
		var steps: Array = Missions.LIST[id].steps
		for i in steps.size():
			if steps[i].has("use"):
				Interactable.make(self, Game.city.places[steps[i].at], _label.bind(id, i), _use.bind(id, i), 2.4)
	Game.host_changed.connect(_on_host)


## --------------------------------------------------------------- queries

func is_done(id: String) -> bool:
	if id == "night_shift":
		return Game.flags.get("night_shift_done", false)
	return Game.story_steps.get(id, 0) == -1


func is_open(id: String) -> bool:
	return Game.story_steps.get(id, -1) >= 0


func open_missions() -> Array:
	return Missions.ORDER.filter(is_open)


func step_of(id: String) -> Dictionary:
	return Missions.LIST[id].steps[Game.story_steps[id]] if is_open(id) else {}


## While a mission stages its own Hunters, the Company's random ones hold off.
func is_scripted() -> bool:
	for id in open_missions():
		var s := step_of(id)
		if s.has("hunters") or s.has("thirty") or s.get("sub", "") == "HUNT":
			return true
	return false


func fits(step: Dictionary) -> bool:
	var b := Game.player.body
	if b.is_animal and not step.get("any", false):
		return false
	return not step.has("need") or b.can_open(step.need)


func track_next() -> void:
	var open := open_missions()
	if open.size() > 1:
		tracked = open[(open.find(tracked) + 1) % open.size()]
		Game.hud.toast(Missions.LIST[tracked].title, Missions.LIST[tracked].lead, Color("9fe8d8"))


func objective() -> Dictionary:
	if not is_open(tracked):
		return {}
	var step := step_of(tracked)
	var out := {"text": step.text, "sub": step.get("sub", ""), "pos": Game.city.places[step.at] if step.has("at") else null}
	if out.sub == "HUNT":
		out.sub = "%s sprint. %s throws it off when it reaches you." % [Game.hud.glyph("sprint"), Game.hud.glyph("bite")]
	if Game.player.body.is_animal and not step.get("any", false):
		out.text = "Find a body with hands"
		out.sub = "Then: " + step.text
	elif not fits(step):
		out.text = step.needtext
		out.sub = "Then: " + step.text
		var k := _key_holder(step.need)
		if k:
			out.pos = k.global_position
	elif step.has("stay") and _stay > 0.0:
		out.text = "%s  %d%%" % [step.staytext, int(100.0 * _stay / step.stay)]
	if out.pos != null:
		out.pos = route(out.pos)
	return out


## Rooms off the street map are reached by stairs and lifts: point at those.
static func route(pos: Vector3) -> Vector3:
	var me := Game.player.focus_position()
	var here := Game.city.in_basement(me)
	if me.distance_to(pos) < 45.0 and here == Game.city.in_basement(pos):
		return pos
	for p in Game.city.portals:
		if here and p.inside.distance_to(me) < 45.0:
			return p.inside
	for p in Game.city.portals:
		if Game.city.in_basement(pos) and p.inside.distance_to(pos) < 45.0:
			return p.outside
	return pos


func _key_holder(tags: Array) -> Person:
	var best: Person = null
	var bd := INF
	for p in Game.people:
		if p.possessed or p.state == Person.State.DEAD or not p.can_infect():
			continue
		for t in tags:
			var d := p.global_position.distance_to(Game.player.focus_position())
			if t in p.profile.get("access", []) and d < bd:
				bd = d
				best = p
	return best


## ------------------------------------------------------------------ tick

func _physics_process(delta: float) -> void:
	if not Game.running or _busy or Game.player.mode not in [Player.Mode.FOOT, Player.Mode.CAR]:
		return
	if not Game.flags.get("night_shift_done", false):
		return
	if Input.is_action_just_pressed("track"):
		track_next()
	_start_t -= delta
	if _start_t <= 0.0:
		_start_t = 2.0
		_open_new()
	for id in open_missions():
		if _tick_step(id, delta):
			return


func _open_new() -> void:
	for id in Missions.ORDER:
		if Game.story_steps.has(id) or not Missions.NEEDS[id].all(is_done):
			continue
		Game.story_steps[id] = 0
		if id == "treiape":
			Confluence.open_causeway()
		if not is_open(tracked):
			tracked = id
		_enter(id)
		Game.hud.toast(Missions.LIST[id].title.to_upper(), Missions.LIST[id].lead, Color("9fe8d8"))
		return
	if not is_open(tracked) and not open_missions().is_empty():
		tracked = open_missions()[0]


func _tick_step(id: String, delta: float) -> bool:
	var step := step_of(id)
	_ensure(step, delta)
	if step.has("fn"):
		if call(step.fn):
			_finish(id)
			return true
		return false
	if step.has("use") or not fits(step):
		return false
	var d := Game.player.focus_position().distance_to(Game.city.places[step.at])
	if step.has("stay"):
		var still := d < 2.6 and Game.player.body.in_car == null and Game.player.body.velocity.length() < 0.6
		_stay = _stay + delta if still else (maxf(0.0, _stay - delta) if id == tracked else _stay)
		if _stay < step.stay:
			return false
	elif d > step.get("near", 3.5):
		return false
	tracked = id
	_finish(id)
	return true


## If everybody with the right pass is dead, the city hires another.
func _ensure(step: Dictionary, delta: float) -> void:
	if not step.has("need"):
		return
	_ensure_t -= delta
	if _ensure_t > 0.0:
		return
	_ensure_t = 4.0
	if fits(step) or _key_holder(step.need) != null:
		return
	var tag: String = step.need[0]
	var at: String = {"medical": "hosp_door_out", "cold": "rail2", "zavod": "canteen", "exec": "ministry_office", "gov": "fountain"}.get(tag, "fountain")
	var prof := Hosts.stranger(Game.population.rng)
	prof.merge({"job": {"medical": "Agency nurse", "cold": "Night driver", "zavod": "New hire", "exec": "Acting director"}.get(tag, "Clerk"),
		"access": step.need + (["gov"] if tag == "exec" else []), "routine": [{"at": at, "act": "phone", "dur": 999.0}]}, true)
	Game.population.spawn(prof, Game.city.places[at])


func _label(id: String, i: int) -> String:
	if _busy or not is_open(id) or Game.story_steps[id] != i or not fits(Missions.LIST[id].steps[i]):
		return ""
	return Missions.LIST[id].steps[i].use


func _use(id: String, i: int) -> void:
	if is_open(id) and Game.story_steps[id] == i and not _busy:
		tracked = id
		_finish(id)


## A `do` method that returns false keeps the step open.
func _finish(id: String) -> void:
	_busy = true
	_stay = 0.0
	var step := step_of(id)
	if step.has("card"):
		await Game.hud.card(step.card[0], step.card[1], step.card[2])
	if step.has("do"):
		var r: Variant = await call(step.do)
		if r is bool and r == false:
			_busy = false
			return
	Game.story_steps[id] += 1
	if Game.story_steps[id] >= Missions.LIST[id].steps.size():
		_complete(id)
	else:
		_enter(id)
	Sfx.play("good", -12.0)
	Game.save_game()
	_busy = false


func _complete(id: String) -> void:
	Game.story_steps[id] = -1
	_stage([])
	Game.add_power(4.0)
	Game.hud.toast(Missions.LIST[id].title.to_upper() + ": COMPLETE", Missions.LIST[id].done, Color("e8c98a"))
	_start_t = 5.0
	var open := open_missions()
	tracked = open[0] if not open.is_empty() else ""


## Restage every open step after loading.
func resume() -> void:
	if is_open("treiape") or is_done("treiape"):
		Confluence.open_causeway()
	for id in open_missions():
		if tracked == "":
			tracked = id
		if id == "treiape" and Game.story_steps[id] in range(3, 6):
			Game.story_steps[id] = 2   # he starts over too
		_enter(id, false)


func _enter(id: String, hunt := true) -> void:
	var step := step_of(id)
	var cast := []
	for o in open_missions():
		cast.append_array(step_of(o).get("actors", []))
	_stage(cast)
	if hunt and step.has("hunters") and Game.company.hunters.is_empty():
		for k in step.hunters:
			Game.company.hunter_at(Game.city.places[k], 3.0)
	if step.get("thirty", false) and Game.company.hunters.is_empty():
		Game.company.hunter_at(Game.city.places.tank_front, 3.0, Missions.ACTORS.thirty.look)


func _stage(cast: Array) -> void:
	for k in actors.keys():
		if k not in cast:
			if is_instance_valid(actors[k]) and not actors[k].possessed:
				actors[k].queue_free()
			actors.erase(k)
	for k in cast:
		if actors.has(k) and is_instance_valid(actors[k]):
			continue
		var a: Dictionary = Missions.ACTORS[k]
		var prof := Hosts.stranger(Game.population.rng)
		prof.erase("cap")
		prof.merge(a.look, true)
		prof.idle = []
		var p := Game.population.spawn(prof, Game.city.places[a.at])
		p.pinned = true
		p.act = a.act
		p.rotation.y = a.yaw
		p.figure.set_mask(false)
		actors[k] = p


func _on_host(p: Person) -> void:
	if p.id != "selin" or Game.flags.get("selin_infected", false):
		return
	Game.flags.selin_infected = true
	p.trust = 0.0
	Game.relation("selin").trust = 0.0
	Game.add_humanity(-25.0)
	Game.add_power(12.0)
	Game.hud.toast("You could have just said hello", "She is humming to keep you quiet. It is your song. She knows it is you.", Color("e4543a"))


## ------------------------------------------------- polled step conditions

func _lost_them() -> bool:
	return Game.company.hunters.is_empty()


func _away_from_selin() -> bool:
	var far := Game.player.focus_position().distance_to(Game.city.places.selin_front) > 55.0
	if far:
		Game.add_humanity(5.0)
	return far


## ------------------------------------------------------------ step scripts

func _file() -> void:
	var lines := ["Admitted 03:40. Male, 31, custodial staff, Meridian Biosciences.",
		"Pronounced dead 03:52. Signed: [i]V. Lindqvist[/i].", "",
		"Clipped behind it, not meant to be:", "[color=#7cf0ae]04:15. Core temperature 34. Heart rate 41. Transferred.[/color]", "",
		"Nobody transfers a dead man at a heart rate of forty-one.", "",
		"Next of kin: Selin Arslan, Block 14. Informed: [color=#ff7a5a]deceased[/color]."]
	if Game.relation("haddad").grafted:
		lines.append_array(["", "In the corridor a woman with shaking hands waits for a neurologist. She used to run this floor."])
	await Game.hud.card("ARSLAN, K.", lines, "Put it back")
	Game.add_humanity(4.0)


func _volunteer() -> void:
	var k: int = await Game.hud.choose("The Volunteer",
		"\"Good evening. I have been told you can hear me. I agreed to this. My name does not matter. Dr. Lindqvist says he is sorry, and that you are the first one who could be told so. He offers a stabiliser. Your hosts would last longer. He asks only that you do not hide from him.\"", [
		{"title": "Take the vial", "text": "Every host lasts longer. He will know roughly where you are."},
		{"title": "Leave it on the bench", "text": "He nods, as if he had been told you might."},
		{"title": "Ask him why he agreed", "text": ""}])
	if k == 2:
		k = await Game.hud.choose("The Volunteer", "\"My wife was number twenty-two. I wanted to stand where somebody could finally answer me.\" He holds out the vial. His hand is perfectly steady.", [
			{"title": "Take the vial", "text": "Every host lasts longer. He will know roughly where you are."}, {"title": "Leave it on the bench", "text": ""}])
		Game.add_humanity(4.0)
	if k == 0:
		Game.flags.stabiliser = true
		Game.add_trace(20.0)
		Game.player.body.refresh_vitality_max()
		Game.player.body.vitality = Game.player.body.vitality_max
	Game.hud.toast("Behind him, a door opens", "He looks as surprised as you are.", Color("ff5a3c"))


func _box() -> void:
	await Game.hud.card("A BOX", ["A staff badge. You were smiling.", "A blue folder, empty. Somebody got here first.",
		"A cassette, in her handwriting: [color=#7cf0ae]KEMAL, THE WHOLE SONG THIS TIME, DO NOT TAPE OVER[/color].", "",
		"And a receipt from a stonemason. Paid in eleven instalments. The last one was this month."], "Take the tape")
	Game.flags.tape = true
	Game.add_humanity(6.0)
	Game.hud.toast("The tape", "You know all of it but the ending. The ending is on side B.", Color("e8c98a"))


func _stone() -> void:
	await Game.hud.card("KEMAL ARSLAN", ["[center]HE WAS GOING TO CALL BACK[/center]", "",
		"It is a small stone and a good one. There is nobody under it. They gave her an urn full of floor sweepings, and she carried it here on the tram.", "",
		"The flowers are from today."], "Stand up")
	Game.add_humanity(6.0)


func _singing() -> void:
	var s := _selin()
	if s == null:
		await Game.hud.card("THE STALL IS SHUT", ["There is a candle on the table and a photograph of two people.", "You did this."], "Stay a moment")
		return
	Game.voice.say(s, "Looking is free. Touching is also free. Buying is preferred.")
	Game.hud.toast("The gap in her teeth", "It is still there. She laughs before the joke is finished.", Color("e8c98a"))
	Game.add_humanity(5.0)


func _tape() -> void:
	var s := _selin()
	if s == null:
		return
	var k: int = await Game.hud.choose("Selin", "She turns the cassette over. She reads her own handwriting. She does not breathe for a while. \"Where did you get this?\"", [
		{"title": "Sing the wrong words. On purpose.", "text": "With a stranger's voice, in the wrong key."},
		{"title": "\"He was going to call back.\"", "text": "And nothing else."},
		{"title": "Say nothing", "text": "Put it down. Let her have the tape, and not this."}])
	match k:
		0:
			Game.flags.selin_knows = true
			Game.add_humanity(14.0)
			await Game.hud.card("SELIN", ["\"That is not how it goes,\" she says. Then her hand is over her mouth.", "",
				"\"[i]That is not how it GOES, you idiot,[/i]\" she says to a person she has never met, and she is laughing, and she is not laughing.", "",
				"She does not ask how. She looks past you, at two men in good coats. \"They came last week. They asked if anybody had been... [i]odd[/i] with me. Go. GO. Call me back.\""], "Go")
		1:
			Game.flags.selin_hopes = true
			Game.add_humanity(9.0)
			await Game.hud.card("SELIN", ["She looks at you for a long time. At your hands. At how you stand.", "",
				"\"If you see him,\" she says carefully, \"tell him I am still paying for the phone.\"", "",
				"Behind you, two men in good coats have stopped pretending to read."], "Go")
		_:
			Game.add_humanity(4.0)
			await Game.hud.card("SELIN", ["She plays it as you walk away. It carries across the market. The whole song this time.", "", "So that is how it ends."], "Go")
	Game.flags.song = true


func _selin() -> Person:
	for p in Game.people:
		if p.id == "selin" and p.state != Person.State.DEAD:
			return p
	return null


func _log() -> void:
	await Game.hud.card("SUBJECTS 1 TO 30", [
		"1 to 9: defence contract. No survivors. 10 to 16: no mind. Issued to Security as [color=#ff7a5a]Hunters[/color].",
		"17, INES. A paramedic. Held at Red Dawn. [i]Still asks for things.[/i]",
		"18 to 29: Burners. Placed in the city.",
		"[color=#ff7a5a]30. A schoolteacher. Escaped.[/color] Discovered that a host lasts for years if nothing of the host is left.", "",
		"The last entry is in a different ink:",
		"[color=#7cf0ae]31's body kept viable at Trei Ape for baseline data. 30 has asked for it. Director Rusev has agreed, in exchange for his cooperation.[/color]"], "Close the log")
	Game.add_trace(5.0)


func _thirty_speaks() -> void:
	await Game.hud.card("A STRANGER AT THE GATE", ["He is leaning on the wall in a coat too thin for the weather. He does not have a cone of breath in front of him.", "",
		"\"You read my wall,\" he says. \"I was very dramatic. You will be too.\"", "",
		"\"I have been wearing you, you know. You are comfortable. You have a bad knee and a good heart. Come and see, when you are finished being [i]kind[/i] to people.\"", "",
		"The man blinks, looks at his thin coat, and begins to shiver."], "He is gone")


func _vat() -> void:
	Game.camera.shake(0.5)
	Sfx.play("crash", -3.0)
	Game.add_trace(-6.0)
	Game.incident("fire", Game.player.focus_position(), 4.0)


func _ines() -> void:
	var k: int = await Game.hud.choose("Ines, Subject 17", "It is chained to a radiator and it has folded its hands so you can see them. \"I was. Ambulance. I was good.\" Every word is lifted from somewhere heavy. \"Nobody ever. Asked me. What I wanted.\"", [
		{"title": "\"What do you want?\"", "text": "She has had the answer ready for six years."},
		{"title": "Break the chain", "text": "Whatever she does next, she will be the one doing it."},
		{"title": "Take what is left of her", "text": "She is already finished. You are not."}])
	match k:
		0:
			Game.flags.ines = "rest"
			Game.add_humanity(10.0)
			await Game.hud.card("INES", ["\"To stop,\" she says. \"And for somebody. To stay. While.\"", "",
				"You stay. It takes eleven minutes. She tells you how to find the others by smell, because it might help, because she was good."], "Fold her hands")
		1:
			Game.flags.ines = "free"
			Game.add_humanity(5.0)
			Game.add_trace(8.0)
			await Game.hud.card("INES", ["She looks at the end of the chain for a while.", "", "\"I will. Be where you need,\" she says. \"I was always. On time.\"", "", "She goes out through the wall."], "Go")
		_:
			Game.flags.ines = "eaten"
			Game.add_humanity(-14.0)
			Game.add_power(22.0)
			await Game.hud.card("INES", ["It is easier than you expected. There is less of her than you expected.", "", "The last thing you get is a street address, and a cat's name."], "Go")
	Game.flags.scent = true   # nobody leaves Red Dawn without this
	Game.hud.toast("Ines", "You can smell Hunters from far away now, and there is room in you for one more Graft.", Color("9be36f"))


func _lindqvist() -> void:
	var asked := "\"You refused my vial. Good. I would have, too.\"" if not Game.flags.get("stabiliser", false) else "\"The stabiliser is working. I am glad. I mean that.\""
	var k: int = await Game.hud.choose("Dr. Viktor Lindqvist", asked + " He is in a sealed suit, with a cup of tea he cannot drink. \"Thirty-one. I built thirty weapons and one witness. I could learn from you how a mind outlives its body. Nobody would ever have to die again. Come in willingly. I will even say please.\"", [
		{"title": "\"You signed for me at 03:52. I was alive.\"", "text": "Make him say it."},
		{"title": "\"What would you do with me?\"", "text": "Hear him out."},
		{"title": "Put this body's hands on his air hose", "text": ""}])
	match k:
		0:
			Game.flags.lindqvist = "confessed"
			Game.add_humanity(6.0)
			await Game.hud.card("LINDQVIST", ["\"Yes,\" he says, after some time. \"You were alive. You asked me to call your sister. I told you I would.\"", "",
				"He takes a key from around his neck and puts it on the desk. \"The cabinet. Behind me. I would like to not see which you choose.\""], "Take the key")
		1:
			Game.flags.lindqvist = "heard"
			await Game.hud.card("LINDQVIST", ["He tells you. It takes a long time and it is brilliant. At the end of it there are eleven thousand people in beds, and he has not noticed that he said so.", "",
				"\"The key is on the hook,\" he says, still drawing."], "Take the key")
		_:
			Game.flags.lindqvist = "dead"
			Game.add_humanity(-10.0)
			Game.add_power(10.0)
			Game.stats.killed += 1
			await Game.hud.card("LINDQVIST", ["He does not fight. He looks at the gauge with interest.", "", "\"Write down,\" he says, \"how long...\""], "Take the key")


func _vaccine() -> void:
	var k: int = await Game.hud.choose("The cold cabinet", "Forty thousand doses, and one sheet of paper with the formula on it. It works. It has always worked. Four hundred each.", [
		{"title": "Send the formula to everyone", "text": "Every newsroom, every hospital, every pharmacist with a kettle. It will hurt you too."},
		{"title": "Pull the plug", "text": "By morning it is warm soup. Nobody sells it. Nobody gets it. You stay strong."},
		{"title": "Close the cabinet", "text": "Let them sell it. You have somewhere to be."}])
	match k:
		0:
			Game.flags.vaccine = "free"
			Game.flags.vaccinated = true
			Game.add_humanity(15.0)
			Game.set_panic(minf(Game.panic, 30.0))
		1:
			Game.flags.vaccine = "ruined"
			Game.flags.vaccine_ruined = true
			Game.add_humanity(-8.0)
			Game.add_power(12.0)
			Game.set_panic(Game.panic + 15.0)
		_:
			Game.flags.vaccine = "sold"
			Game.add_humanity(-4.0)
	Game.vaccine_t = -1.0
	await Game.hud.card("THE CABINET", ["Under the vials there is a floor plan. The House of Culture on Trei Ape Island. The part that was never finished is the part above ground.", "",
		"One room is marked [color=#7cf0ae]31, BASELINE. KEEP WARM.[/color]"], "Leave")


func _vault_lines() -> void:
	await Game.hud.card("UNDER THE HOUSE OF CULTURE", ["Thirty doors. Each one has a number and, underneath, in pencil, in a careful round hand, a name.", "",
		"A schoolteacher's handwriting. He came back to label them."], "Walk on")


func _meet_thirty() -> void:
	var lines := ["Your face. Your bad knee. He is wearing your work shirt, and it has been ironed.", "",
		"\"I taught nine-year-olds,\" he says with your mouth. \"I remember that the way you remember a film. You still have all of yours. It must be [i]unbearable[/i].\"", ""]
	if Game.humanity < 35.0:
		lines.append("\"No. Look at you. You are nearly there. You have been eating too.\"")
	else:
		lines.append("\"You stayed small to stay kind. I would like to know how. I would like that very much. Hold still.\"")
	await Game.hud.card("SUBJECT 30", lines, "The tank feeds him. Cut it off")


func _valve() -> void:
	Sfx.play("door", -2.0, 0.6)
	Game.camera.shake(0.3)
	if Game.flags.get("ines", "") == "free" and not Game.flags.get("ines_helped", false):
		Game.flags.ines_helped = true
		for h in Game.company.hunters:
			h.stagger(9.0, Vector3(0, 0, -2))
		Game.hud.toast("On time", "Something comes through the wall and takes hold of him. It used to drive an ambulance.", Color("e8c98a"))


func _thirty_falls() -> void:
	_valve()
	Game.company.clear_hunters()
	Game.player.hunter_near = false
	await Game.hud.card("SUBJECT 30", ["He sits down on the floor, the way you do, knee first.", "",
		"\"Oh,\" he says. \"There was one called Tobias. He could not say his R's.\" He looks so pleased.", "",
		"Then there is only a body, breathing. Yours. The lights on the tank go from red to green."], "Go to the glass")


## ---------------------------------------------------------------- endings

func _ending() -> bool:
	var k: int = await Game.hud.choose("KEMAL ARSLAN, 31", "Heart rate forty-one. It would fit you. It might fit you. Above you is a city that is afraid of you, and it is only partly wrong.", [
		{"title": "Cure", "text": "Send everything: the files, the names, the thirty doors. And then let go."},
		{"title": "Return", "text": "Go back in. Find out whether it is still yours."},
		{"title": "Plague", "text": "You do not need a body. You never needed just one."}])
	var id: String = ENDINGS[k]
	var seen: Array = Game.flags.get("endings", [])
	if id not in seen:
		seen.append(id)
	Game.flags.endings = seen
	Sfx.play("good" if k < 2 else "bad", -4.0)
	await Game.hud.fade(true, 1.5)
	await Game.hud.card(["CURE", "RETURN", "PLAGUE"][k], ending_text(id), "...")
	await Game.hud.card("SARNOV, AFTERWARDS", epilogue(id), "...")
	var s := Game.stats
	await Game.hud.card("HOST", ["%d people carried you. You left %d of them clean, and %d did not survive you." % [s.hosts, s.clean, s.burned],
		"You kept %d promises and broke %d." % [s.kept, s.broken], "Humanity %d. Power %d." % [roundi(Game.humanity), roundi(Game.power)], "",
		"Endings seen: %d of 3. The city is still there. So is the glass." % seen.size()], "Back to the title")
	Game.save_game()
	if Game.hud.auto_answer < 0:
		Game.hud.main.restart()
	else:
		await Game.hud.fade(false, 0.1)
	return false   # the choice stays open for another evening


static func ending_text(id: String) -> Array:
	var human := Game.humanity >= 50.0
	match id:
		"cure":
			return ["You use a dead man's staff login. It still works. Nobody ever told the computers.", "",
				"The files go everywhere at once. Then you sit down with your back against the glass, in a borrowed body, and tell its owner how to get home.", "",
				"You let go. It is like putting down shopping." if human else "You let go. You had to look up your own name to sign it.", "",
				"[i]You hum the ending.[/i]" if Game.flags.get("song", false) else "[i]You never did learn the ending.[/i]"]
		"return":
			return ["Cold. Then heavy. Then one knee hurts, and it is the best thing you have ever felt.", "",
				"You hold up a hand and it is the hand you were expecting." if human else "You hold up a hand. You wait for it to feel like somebody's.", "",
				"The heart does not quite know you. It keeps asking. You keep saying yes." if human else "The heart asks who is there. You open the mouth to answer, and a teacher's voice says: [i]good. Now everybody sit down.[/i]"]
	return ["You leave the thing in the tank where it is. It looks like somebody you used to clean up after.", "",
		"Upstairs a guard is asleep. Then the ferry captain. Then the tram, the nine, on time at last, with sixty people on it, all humming.", "",
		"There was a word for what you were before. It is not in any of the sixty." if human else "There was a word for what you were before. You do not look for it."]


static func epilogue(id: String) -> Array:
	var out := []
	var sel := Game.relation("selin")
	if sel.dead:
		out.append("The stall at the Sunday Market is empty. People still leave flowers on it.")
	elif id == "plague":
		out.append("Selin's phone rings. She answers on the first tone. The whole city says hello.")
	elif sel.grafted:
		out.append("Selin sells her last radio. She does not know why she kept paying for that number.")
	elif Game.flags.get("selin_infected", false):
		out.append("Selin keeps a chair against the door at night. Some nights she moves it away.")
	elif id == "return":
		out.append("The number she still pays for rings, and this time somebody calls back.")
	elif Game.flags.get("selin_knows", false):
		out.append("Selin sings the wrong words at the stall, on purpose, in case.")
	else:
		out.append("Selin plays the tape on Sundays. The whole market knows it by now.")
	match Game.flags.get("vaccine", "sold"):
		"free": out.append("A pharmacist in the Blocks makes the first batch in a soup pot. It costs nothing. It tastes of soup.")
		"ruined": out.append("There is no vaccine. There is a winter, and then slowly there is a spring.")
		_: out.append("Four hundred a dose. The queue goes over two bridges.")
	match Game.flags.get("lindqvist", ""):
		"confessed": out.append("Lindqvist walks into a police station and asks for paper. A great deal of paper.")
		"heard": out.append("Lindqvist is still drawing.")
		"dead": out.append("They name a wing after Lindqvist.")
	match Game.flags.get("ines", ""):
		"rest": out.append("Somebody has put a number seventeen on a grave by the chapel, and under it, a name.")
		"free": out.append("People in Zavod say an ambulance comes now even when nobody calls one.")
		"eaten": out.append("A cat waits at an address that you know.")
	for h in [["tomasz", "Tomasz pays the January fees, and writes down every light he sees.", "Tomasz looks for work. He is good with doors, he says. He cannot say which."],
			["haddad", "Dr. Haddad operates on a Tuesday. Her hands are steady.", "Dr. Haddad teaches now. She keeps her hands in her pockets."],
			["dragan", "Dragan orders one coffee now. He says it is a start.", "Dragan rings a bakery every night. They have started leaving the light on."],
			["ivanov", "Mr. Ivanov tells Olena about the winter. He leaves out the fever.", "The keeper has given the old man a blanket, and told him her name. He asks again on Mondays."],
			["pavel", "Misko is up to six hundred and twelve.", "Misko counts by himself."]]:
		var r := Game.relation(h[0])
		if r.dead:
			continue
		if r.grafted:
			out.append(h[2])
		elif r.met:
			out.append(h[1])
	return out
