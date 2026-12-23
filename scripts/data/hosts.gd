class_name Hosts
## All authored host content: profiles, Bargains, Grafts and bark pools.
## Adding a host means adding an entry to NAMED and a place in city.gd.

const SKINS := ["e0b79a", "c9966f", "8a5a3c", "6b432c", "edc9ae"]
const COATS := ["3d4a5c", "5a3f3f", "4b5340", "2f3338", "6a5a45", "55606b", "7a4a35", "394b4b"]
const FIRST := ["Milo", "Vesna", "Jakub", "Ilka", "Oren", "Danuta", "Tariq", "Zoya", "Emre", "Petra", "Lazlo", "Nadia", "Bogdan", "Mirela", "Kofi", "Anka"]
const LAST := ["Novak", "Demir", "Kowal", "Stoica", "Ferenc", "Halil", "Marek", "Orlov", "Sava", "Toth", "Bielak", "Yilmaz"]

## vit: seconds of control when healthy. fear: 0..1, scales bark tone and panic.
## cares: what they care about most; a Graft always costs exactly this.
const NAMED := {
	"tomasz": {
		"name": "Tomasz Wrona", "job": "Night guard", "cares": "his daughter's school fees",
		"vit": 260.0, "speed": 3.3, "fear": 0.7, "trust": 20.0, "pitch": 0.72, "swear": "Kurwa",
		"access": ["staff"], "coat": "2b3648", "hair": "8d8d88", "cap": "1d2533", "skin": "e0b79a",
		"spawn": "guard_chair",
		"routine": [{"at": "guard_chair", "act": "sleep", "dur": 9999.0}],
		"intro": ["What... who is moving my hand? Matko Boska, that is not me.", "I had a stroke. Tell me I had a stroke.", "You are IN there. You are in my head."],
		"idle": ["My daughter starts at the good school in January. Four hundred a month. Four hundred.", "I unloaded ships for twenty years. This was meant to be the quiet job.", "Third floor lights at 3 a.m. I never wrote it down. They asked me not to."],
		"bargain": "insulin",
		"graft": {"id": "night_codes", "name": "Night Rounds", "keep": "Every building schedule and door code in the city. Staff doors open for you.", "cost": "He turns up at work and remembers no codes. By Friday he has no job, and no school fees."},
	},
	"okafor": {
		"name": "Dr. Amara Okafor", "job": "Scientist", "cares": "the research she crossed the world for",
		"vit": 280.0, "speed": 3.4, "fear": 0.35, "trust": 15.0, "pitch": 1.15, "swear": "Chineke",
		"access": ["staff", "lab"], "coat": "d8dde2", "hair": "1a1614", "skin": "6b432c", "long": true,
		"spawn": "okafor_desk",
		"routine": [{"at": "okafor_desk", "act": "work", "dur": 9.0}, {"at": "coffee", "act": "phone", "dur": 11.0}, {"at": "lab_bench", "act": "work", "dur": 10.0}, {"at": "coffee", "act": "phone", "dur": 9.0}],
		"intro": ["Motor control gone. Speech gone. Awareness intact. Oh. Oh, you are one of ours.", "Thirty-one. They said you had no mind."],
		"idle": ["I came for a two-year grant. That was nine years ago.", "If you are listening, I never saw the consent forms. I asked once. Only once.", "Lindqvist hums when a trial goes well."],
		"graft": {"id": "clinical_eye", "name": "Clinical Eye", "keep": "Her clearance, and her trained eye. You can read exactly how long a host has left.", "cost": "She looks down a microscope and it is only shapes. The research goes on without her."},
	},
	"haddad": {
		"name": "Dr. Leila Haddad", "job": "Surgeon", "cares": "her hands",
		"vit": 230.0, "speed": 3.6, "fear": 0.25, "trust": 20.0, "pitch": 1.05, "swear": "Ya Allah",
		"access": ["medical"], "coat": "4f8f8a", "hair": "20181a", "skin": "c9966f", "long": true,
		"spawn": "bus_stop",
		"routine": [{"at": "bus_stop", "act": "phone", "dur": 45.0}, {"at": "hosp_lobby", "act": "work", "dur": 20.0}],
		"intro": ["Fever, onset in seconds. Not a stroke. Not drugs. Then what are you?", "Whatever you are, you are using my hands. Be careful with them."],
		"idle": ["Eleven hours on shift. You could at least sit us down.", "They bill the bandages to the dead here. Did you know that?", "Steady. I am always steady."],
		"bargain": "operation",
		"graft": {"id": "steady_hands", "name": "Steady Hands", "keep": "Her hands and her medicine. Every host lasts a quarter longer, and your aim stops shaking.", "cost": "The tremor starts at breakfast. She may never operate again."},
	},
	"dragan": {
		"name": "Insp. Dragan Petrović", "job": "Police inspector", "cares": "the badge, and his dead partner",
		"vit": 270.0, "speed": 3.6, "fear": 0.3, "trust": 10.0, "pitch": 0.65, "swear": "Majku mu",
		"access": ["police"], "armed": true, "coat": "3a3f4a", "hair": "3a3330", "skin": "e0b79a", "cap": "232833",
		"spawn": "police_desk",
		"routine": [{"at": "police_desk", "act": "work", "dur": 25.0}, {"at": "police_smoke", "act": "phone", "dur": 25.0}, {"at": "square_bench2", "act": "phone", "dur": 25.0}],
		"intro": ["I know what an arrest feels like. This is one.", "Twenty years, and I am hijacked by a cold."],
		"idle": ["Miro bought the coffee. Every morning. I still order two.", "Half this street pays my captain. The other half is my captain.", "Do not touch my gun. I mean that."],
		"bargain": "partner",
		"graft": {"id": "marksman", "name": "Marksmanship", "keep": "His aim, his badge number and his gun. You carry them in any body.", "cost": "Nightmares. He is flagged unfit, and they take the badge."},
	},
	"ivanov": {
		"name": "Mr. Ivanov", "job": "Pensioner", "cares": "remembering his wife",
		"vit": 200.0, "speed": 2.5, "fear": 0.1, "trust": 35.0, "pitch": 0.8, "swear": "Bozhe",
		"access": [], "coat": "4a4238", "hair": "d5d5d0", "cap": "3a332a", "skin": "edc9ae",
		"spawn": "square_bench1",
		"routine": [{"at": "square_bench1", "act": "sleep", "dur": 70.0}, {"at": "monument", "act": "idle", "dur": 20.0}],
		"intro": ["Ah. Someone has come in. Wipe your feet.", "At my age, company is company."],
		"idle": ["I speak three languages badly. Olena spoke one, beautifully.", "Nobody knows what the monument is for. I built it. I do not know either.", "You are young. I can hear it."],
		"bargain": "grave",
		"graft": {"id": "overlooked", "name": "Overlooked", "keep": "Fifty years of being ignored. People take a third longer to notice your touch.", "cost": "He sits by a stone with a woman's name on it, and wonders whose it is."},
	},
	"nurse": {
		"name": "Ilse Brandt", "job": "Nurse", "cares": "her patients trusting her",
		"vit": 250.0, "speed": 3.6, "fear": 0.45, "trust": 20.0, "pitch": 1.25, "swear": "Scheiße",
		"access": ["medical"], "coat": "9fb7c9", "hair": "b08a4a", "skin": "edc9ae", "long": true,
		"spawn": "ward",
		"routine": [{"at": "ward", "act": "work", "dur": 12.0}, {"at": "hosp_lobby2", "act": "phone", "dur": 14.0}, {"at": "hosp_door_out", "act": "phone", "dur": 16.0}],
		"intro": ["No, no, no. I washed my hands. I always wash my hands.", "I have six patients. Please. Six."],
		"idle": ["Bed two asks for his son every night. There is no son.", "We ran out of masks in October.", "Hum something. It helps them. It helps me."],
		"graft": {"id": "bedside", "name": "Bedside Manner", "keep": "The voice that calms a ward. Incidents frighten people a quarter less.", "cost": "Her patients flinch when she comes in now. None of them can say why."},
	},
	"drunk": {
		"name": "Old Ferko", "job": "Drunk", "cares": "three years sober, until tonight",
		"vit": 190.0, "speed": 2.7, "fear": 0.2, "trust": 25.0, "pitch": 0.6, "swear": "Do frasa",
		"access": [], "coat": "5b4a2e", "hair": "6a5a4a", "skin": "e0b79a", "drunk": true,
		"spawn": "bar_stool",
		"routine": [{"at": "bar_stool", "act": "phone", "dur": 60.0, "hours": [16, 4]}, {"at": "square_bench3", "act": "sleep", "dur": 80.0}],
		"intro": ["Two of me. Finally someone to split the bill.", "You are not the worst thing I have woken up with."],
		"idle": ["Zlatopramen is not a beer. It is a decision.", "I had three years. Three! There was a little coin.", "Tram nine never comes. Tram nine is a philosophy."],
		"graft": {"id": "numb", "name": "Numbness", "keep": "He stopped feeling things years ago. Injuries hurt your hosts far less.", "cost": "He feels all of it now, and there is only one thing he knows that helps."},
	},
	"commuter": {
		"name": "Radka Simic", "job": "Commuter", "cares": "getting home before the kids sleep",
		"vit": 260.0, "speed": 3.8, "fear": 0.6, "trust": 15.0, "pitch": 1.2, "swear": "Jebiga",
		"access": [], "coat": "8a3b3b", "hair": "3b2417", "skin": "e0b79a", "long": true,
		"spawn": "bus_stop2",
		"routine": [{"at": "bus_stop2", "act": "phone", "dur": 40.0}, {"at": "kiosk", "act": "idle", "dur": 10.0}, {"at": "petrol", "act": "phone", "dur": 20.0}],
		"intro": ["I am going to miss the tram. That is what I am thinking. What is WRONG with me?", "Let go. Let go. I have kids."],
		"idle": ["If I run I can make the 9. I have never made the 9.", "They leave the hall light on for me."],
		"graft": {"id": "rush", "name": "Always Late", "keep": "The commuter's sprint. You run faster, and running no longer burns a host.", "cost": "She keeps missing the last tram. The hall light goes off without her."},
	},
	"student": {
		"name": "Ansel Vuk", "job": "Student", "cares": "being somebody online",
		"vit": 270.0, "speed": 3.8, "fear": 0.5, "trust": 15.0, "pitch": 1.35, "swear": "Bre",
		"access": [], "coat": "b0892f", "hair": "2a1f33", "skin": "c9966f",
		"spawn": "opera_steps",
		"routine": [{"at": "opera_steps", "act": "phone", "dur": 40.0}, {"at": "bar_table", "act": "phone", "dur": 40.0, "hours": [16, 4]}],
		"intro": ["Okay. Okay okay okay. Nobody is going to believe this.", "Can you type? I need to post this. Can you TYPE?"],
		"idle": ["Four thousand followers. That is a stadium. A small one.", "The opera has been closing for renovation since my mum was born."],
		"graft": {"id": "feed", "name": "The Feed", "keep": "His accounts and his timing. You post, the city scrolls on, and Panic fades much faster.", "cost": "His accounts post on their own. Then they are banned. Then nobody asks where he went."},
	},
	"courier": {
		"name": "Yusuf Demirci", "job": "Pizza courier", "cares": "his bike, his route, his freedom",
		"vit": 280.0, "speed": 4.0, "fear": 0.4, "trust": 20.0, "pitch": 1.0, "swear": "Hay Allah",
		"access": [], "coat": "c2542b", "hair": "1b1512", "cap": "c2542b", "skin": "c9966f",
		"spawn": "petrol2",
		"routine": [{"at": "petrol2", "act": "phone", "dur": 25.0}, {"at": "bar_door", "act": "idle", "dur": 10.0}, {"at": "hosp_door_out2", "act": "phone", "dur": 14.0}],
		"intro": ["Brother, I have two margheritas getting cold.", "This is because I skipped the flu shot, isn't it."],
		"idle": ["Nobody looks at the pizza guy. I have been in the Ministry. I have been in the MORGUE.", "Shortcut on the left. No, the other left."],
		"graft": {"id": "shortcuts", "name": "Shortcuts", "keep": "He knows every corner in Sarnov. Anything you drive is faster and grips better.", "cost": "He gets lost on his own street. They give his route to someone else."},
	},
}

## Steps: at = place key, use = hold/press to interact, stay = seconds to wait there.
const BARGAINS := {
	"insulin": {
		"title": "Insulin", "limit": 480.0,
		"ask": "Listen, thing in my head. I am diabetic. My insulin is in my locker, past the lobby. Without it I am no use to either of us. I have a daughter. Please.",
		"steps": [{"at": "locker", "text": "Get Tomasz's insulin from his locker", "use": "Take the insulin"}],
		"thanks": "...Thank you. My hands stopped shaking. You did not have to do that.",
		"declined": "Then I will fight you. Every step. You hear me?",
		"reward": "Tomasz stabilises and trusts you.",
		"broken": "You said you would. I believed a disease.",
	},
	"operation": {
		"title": "Finish the Operation", "limit": 170.0,
		"ask": "I stepped out for air. There is a boy on my table and they cannot close without me. Three minutes. Take me back in and let me finish. Then do what you like.",
		"steps": [{"at": "or_table", "text": "Get Dr. Haddad back to the operating table", "stay": 12.0, "staytext": "Hold still. Let her work."}],
		"thanks": "Closed. Clean. He will live. ...I felt you hold still for me. I will remember that.",
		"declined": "There is a child on that table. Then you will get nothing from these hands.",
		"reward": "Once a day, Dr. Haddad's training can heal any host you are in.",
		"broken": "They called the time without me. He was nine.",
	},
	"partner": {
		"title": "Clear His Name", "limit": 540.0,
		"ask": "They say Miro sold evidence, then shot himself. The autopsy says otherwise, and it is sitting in the hospital archive. Get it. Put it on my desk where nobody can lose it.",
		"steps": [{"at": "archive", "text": "Take Miro's autopsy from the hospital archive", "use": "Take the file"}, {"at": "police_desk", "text": "File it at the police station", "use": "File the report"}],
		"thanks": "Two entry wounds. A man does not do that alone. ...Miro would have hated you. I do not.",
		"declined": "Then you are like the rest of them. I hope this hurts.",
		"reward": "Dragan vouches for you. Police give up sooner and wave you through checkpoints.",
		"broken": "You let them bury him twice.",
	},
	"grave": {
		"title": "Olena", "limit": 480.0,
		"ask": "I would like to see my wife. It is only across the road, but it is far for these knees. The cemetery, by the birch. I have nothing to give you for it.",
		"steps": [{"at": "grave", "text": "Take Mr. Ivanov to his wife's grave", "stay": 6.0, "staytext": "Stay a while."}],
		"thanks": "There. Now she knows I have not forgotten. And you? Who is waiting for you?",
		"declined": "No. Well. I am used to no.",
		"reward": "You remember something: a small kitchen, a kettle, Selin singing the wrong words on purpose.",
		"broken": "The gate is closed now. It does not matter. It does not matter.",
	},
}

## Barks: event -> tone -> lines. Tone comes from trust.
const BARKS := {
	"speeding": {
		"terrified": ["Slow down! SLOW DOWN!", "We are going to die in a stranger's car!"],
		"bargaining": ["The roads are ice. Please.", "If you must crash, crash gently."],
		"cooperative": ["Left lane has less ice.", "I always wanted to do this. Do not tell anyone."]},
	"crash": {
		"terrified": ["My neck! That was MY neck!", "Stop, stop, let me out!"],
		"bargaining": ["That bone was fine this morning.", "You feel that too, yes? Good."],
		"cooperative": ["We are all right. Keep going.", "The car took it. Mostly."]},
	"car": {
		"terrified": ["This is theft. I am stealing. I am STEALING.", "Whose car is this?"],
		"bargaining": ["At least wear the belt.", "The owner will be looking for it."],
		"cooperative": ["Mirrors. Then clutch.", "Go on. I will keep watch."]},
	"shooting": {
		"terrified": ["No! No, I do not want this!", "Those are PEOPLE!"],
		"bargaining": ["You said nobody would be hurt.", "That is my finger on it. Mine."],
		"cooperative": ["Breathe out. Then squeeze.", "I hope you know what you are doing."]},
	"kill": {
		"terrified": ["What did we do. What did we DO.", "They were just standing there."],
		"bargaining": ["I will see that face. Not you. Me."],
		"cooperative": ["I trusted you. Do not make me regret it."]},
	"bite": {
		"terrified": ["Is that BLOOD? In my mouth?"],
		"bargaining": ["You bit somebody. With my teeth."],
		"cooperative": ["There are kinder ways to do that."]},
	"chased": {
		"terrified": ["Help! I am in here! HELP!", "They will shoot us!"],
		"bargaining": ["They want me, not you. I am the one with a face."],
		"cooperative": ["Break their line of sight. Then change bodies.", "Alley. Now."]},
	"hunter": {
		"terrified": ["What is that? What IS that?", "It is smelling us. It is SMELLING us!"],
		"bargaining": ["Whatever that is, run from it."],
		"cooperative": ["It was a person once. Run."]},
	"warning": {
		"terrified": ["So hot... please, get out, get out...", "I can't feel my... my..."],
		"bargaining": ["I am burning up. You are killing me. Find someone else.", "Pleash... let me go..."],
		"cooperative": ["I held on as long as I could. You need to go. Now.", "It'sh all right. But hurry."]},
	"crash_stage": {
		"terrified": ["...no... no no...", "...mama..."],
		"bargaining": ["...plea...se..."],
		"cooperative": ["...go... I'll hold it... go..."]},
	"resist": {
		"terrified": ["HELP! There's something inside me!", "Somebody call a doctor! PLEASE!"],
		"bargaining": ["You said no. So I say no. Legs: stop."],
		"cooperative": ["I am still angry with you."]},
	"touch_fail": {
		"terrified": ["They saw us. They saw my FACE."],
		"bargaining": ["That was clumsy."],
		"cooperative": ["Come from behind next time. Wait for the phone."]},
	"checkpoint": {
		"terrified": ["Police! Thank God. Officer! OFFICER!"],
		"bargaining": ["You will never get my papers past that."],
		"cooperative": ["Not that way. They are checking everyone."]},
	"remember": {
		"terrified": ["No. Not again. I dreamed you.", "You. You're the fever."],
		"bargaining": ["Back again. What do you want this time?"],
		"cooperative": ["Oh. It's you. I wondered.", "You came back. Good. Listen, people are looking for you."]},
	"idle": {
		"terrified": ["Our Father, who art...", "If I hold my breath, do you choke too?", "Why me? There were so many people."],
		"bargaining": ["I have money. Not much. Some.", "How long do you usually stay?"],
		"cooperative": ["Cold tonight.", "What were you? Before?"]},
}

const STRANGER_INTRO := ["What is happening? My arms...", "I didn't do anything! Who are you?", "Is this the flu? They said it was just the flu.", "Get out. Get out of my head."]

const RADIO := [
	["Radio Sarnov. Minus eleven, light snow, heavy sighing. Tram nine is delayed until spring.", "Radio Sarnov. The mayor denies owning a yacht. The yacht declined to comment.", "Radio Sarnov. The Opera House will reopen soon, says a sign from 1987."],
	["Radio Sarnov. A video of a man coughing has more views than our entire station.", "Radio Sarnov. The Ministry says it is only a cold. The Ministry has gone home early.", "Radio Sarnov. Meridian Biosciences reminds you: stay calm, and stay a customer."],
	["Radio Sarnov. Masks are now recommended. Masks are also now sold out.", "Radio Sarnov. Temperature checks on the Hill. If you are hot, please be hot elsewhere.", "Radio Sarnov. Meridian says a vaccine is months away, or weeks, depending on the price."],
	["Radio Sarnov. Checkpoints are active on the Hill. Bring papers. Bring better papers.", "Radio Sarnov. The hospital is closed to anybody who is sick.", "Radio Sarnov. If you feel feverish, do not run. They really dislike running."],
]

const MEMORIES := [
	{"need": 0, "text": "Your name is Kemal Arslan."},
	{"need": 15, "text": "You cleaned floors at night. Meridian Biosciences, floors B2 to 6."},
	{"need": 30, "text": "A voice, close to your ear: \"He won't be missed.\""},
	{"need": 45, "text": "A song from a kitchen radio. You know all of it but the ending."},
	{"need": 55, "text": "You have a sister. Selin. She still pays for a phone number that is yours."},
	{"need": 65, "text": "Selin's face. The gap in her teeth. How she laughs before the joke is finished."},
]


static func stranger(rng: RandomNumberGenerator) -> Dictionary:
	var jobs := ["Passer-by", "Shop clerk", "Tourist", "Shift worker", "Teacher", "Taxi driver", "Pensioner", "Student"]
	return {
		"name": FIRST[rng.randi() % FIRST.size()] + " " + LAST[rng.randi() % LAST.size()],
		"job": jobs[rng.randi() % jobs.size()], "cares": "", "vit": rng.randf_range(150, 220),
		"speed": rng.randf_range(3.2, 3.8), "fear": rng.randf_range(0.3, 0.9), "trust": rng.randf_range(5, 25),
		"pitch": rng.randf_range(0.7, 1.4), "swear": "", "access": [],
		"coat": COATS[rng.randi() % COATS.size()], "hair": ["2a1f18", "5a4030", "8a7a60", "bdb7aa"][rng.randi() % 4],
		"skin": SKINS[rng.randi() % SKINS.size()], "long": rng.randf() < 0.4,
		"intro": [STRANGER_INTRO[rng.randi() % STRANGER_INTRO.size()]], "idle": [],
	}


static func cop(rng: RandomNumberGenerator) -> Dictionary:
	var d := stranger(rng)
	d.merge({"job": "Police officer", "access": ["police"], "armed": true, "coat": "27324a", "cap": "161d2c", "long": false, "vit": 240.0, "speed": 3.6, "cop": true}, true)
	return d


static func rat() -> Dictionary:
	return {"name": "Lab rat", "job": "Rat", "cares": "", "vit": 110.0, "speed": 3.6, "fear": 0.0, "trust": 0.0,
		"pitch": 2.0, "swear": "", "access": [], "intro": [], "idle": [], "rat": true}


static func tone(trust: float) -> String:
	return "terrified" if trust < 30.0 else ("bargaining" if trust < 60.0 else "cooperative")


static func bark(event: String, trust: float) -> String:
	var pool: Array = BARKS[event][tone(trust)]
	return pool[randi() % pool.size()]


static func graft_by_id(id: String) -> Dictionary:
	for k in NAMED:
		if NAMED[k].graft.id == id:
			return NAMED[k].graft
	return {}


static func owner_of_graft(id: String) -> String:
	for k in NAMED:
		if NAMED[k].graft.id == id:
			return k
	return ""
