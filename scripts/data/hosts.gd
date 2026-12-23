class_name Hosts
## All authored host content: profiles, Bargains, Grafts and bark pools.
## Adding a host means adding an entry to NAMED and a place in city.gd.

const SKINS := ["e0b79a", "c9966f", "8a5a3c", "6b432c", "edc9ae"]
const COATS := ["3d4a5c", "5a3f3f", "4b5340", "2f3338", "6a5a45", "55606b", "7a4a35", "394b4b"]
const FIRST := ["Milo", "Vesna", "Jakub", "Ilka", "Oren", "Danuta", "Tariq", "Zoya", "Emre", "Petra", "Lazlo", "Nadia", "Bogdan", "Mirela", "Kofi", "Anka"]
const LAST := ["Novak", "Demir", "Kowal", "Stoica", "Ferenc", "Halil", "Marek", "Orlov", "Sava", "Toth", "Bielak", "Yilmaz"]

## vit: seconds of control when healthy. fear: 0..1, scales bark tone and panic.
## cares: what they care about most; a Graft always costs exactly this.
## after: who they are once you have taken the Graft. Its keys replace the ones
## above (`drop` removes some), plus: see = said aloud when you come near,
## echo = the part you kept, seeing them, news = read after dormancy,
## ends = [flag, title, text]: a favour they can no longer do for you.
const NAMED := {
	"tomasz": {
		"name": "Tomasz Wrona", "job": "Night guard", "cares": "his daughter's school fees",
		"vit": 260.0, "speed": 3.3, "fear": 0.7, "trust": 20.0, "pitch": 0.72, "swear": "Kurwa",
		"access": ["staff"], "coat": "2b3648", "hair": "8d8d88", "cap": "1d2533", "skin": "e0b79a",
		"spawn": "guard_chair",
		"routine": [{"at": "guard_chair", "act": "sleep", "dur": 9999.0}],
		"intro": ["What... who is moving my hand? Matko Boska, that is not me.", "I had a stroke. Tell me I had a stroke.", "You are IN there. You are in my head."],
		"idle": ["My daughter starts at the good school in January. Four hundred a month. Four hundred.", "I unloaded ships for twenty years. This was meant to be the quiet job.", "Third floor lights at 3 a.m. I never wrote it down. They asked me not to."],
		"bargain": "insulin", "hint": "Tomasz still needs his insulin.",
		"graft": {"id": "night_codes", "name": "Night Rounds", "keep": "Every building schedule and door code in the city. Staff doors open for you.", "cost": "He turns up at work and remembers no codes. By Friday he has no job, and no school fees."},
		"after": {
			"job": "Looking for work", "access": [], "coat": "5a5348", "drop": ["cap"], "spawn": "kiosk_front",
			"routine": [{"at": "kiosk_front", "act": "idle", "dur": 60.0, "yaw": PI, "hours": [6, 21]}, {"at": "petrol", "act": "idle", "dur": 40.0, "yaw": PI, "hours": [6, 21]}, {"at": "gate", "act": "idle", "dur": 60.0, "yaw": PI, "hours": [21, 6]}],
			"see": ["You need a guard? I am good with doors.", "Nights, weekends. I do not sleep much now.", "Four hundred a month. That is all it is.", "There was a number for this gate. I had it."],
			"intro": ["You. I know the weight of you.", "There is a door in my head, and I am standing outside it. What did you take?"],
			"idle": ["She asked if the good school was full. I said yes. I said it was full.", "I press four numbers on every door. They are never the numbers.", "Twenty years on ships I never lost so much as a glove."],
			"echo": "That is my coat. The old one. I only wear it when there is no work.",
			"news": "A card in the kiosk window: \"Night guard, honest, good with doors.\" No doors are named.",
		},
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
		"bargain": "operation", "hint": "A surgeon keeps checking the time at the tram stop by the hospital.",
		"graft": {"id": "steady_hands", "name": "Steady Hands", "keep": "Her hands and her medicine. Every host lasts a quarter longer, and your aim stops shaking.", "cost": "The tremor starts at breakfast. She may never operate again."},
		"after": {
			"job": "Patient", "access": [], "coat": "c9d4d6", "tremor": true, "vit": 200.0, "spawn": "neuro_bench",
			"routine": [{"at": "neuro_bench", "act": "sit", "dur": 9999.0, "yaw": PI}],
			"see": ["It is nothing. It started at breakfast.", "Could you hold this cup? Only for a moment.", "I used to run this floor.", "They said Tuesday. Then they said another Tuesday."],
			"intro": ["No. You do not get to use them twice.", "Go on, then. Try to hold something."],
			"idle": ["I can still name every bone in them.", "The boy on the table would be ten now. Somebody else closes them.", "Steady. I was always steady."],
			"echo": "Look at her hands. No. Do not look at mine.",
			"news": "Vel University Hospital has a vacancy for a night surgeon. Steady hands essential.",
		},
	},
	"dragan": {
		"name": "Insp. Dragan Petrović", "job": "Police inspector", "cares": "the badge, and his dead partner",
		"vit": 270.0, "speed": 3.6, "fear": 0.3, "trust": 10.0, "pitch": 0.65, "swear": "Majku mu",
		"access": ["police"], "armed": true, "coat": "3a3f4a", "hair": "3a3330", "skin": "e0b79a", "cap": "232833",
		"spawn": "police_desk",
		"routine": [{"at": "police_desk", "act": "work", "dur": 25.0}, {"at": "police_smoke", "act": "phone", "dur": 25.0}, {"at": "square_bench2", "act": "phone", "dur": 25.0}],
		"intro": ["I know what an arrest feels like. This is one.", "Twenty years, and I am hijacked by a cold."],
		"idle": ["Miro bought the coffee. Every morning. I still order two.", "Half this street pays my captain. The other half is my captain.", "Do not touch my gun. I mean that."],
		"bargain": "partner", "hint": "An inspector at the police station still orders two coffees.",
		"graft": {"id": "marksman", "name": "Marksmanship", "keep": "His aim, his badge number and his gun. You carry them in any body.", "cost": "Nightmares. He is flagged unfit, and they take the badge."},
		"after": {
			"job": "Suspended", "access": [], "armed": false, "cop": false, "coat": "4a4540", "drop": ["cap"], "fear": 0.6, "spawn": "police_smoke",
			"ends": ["vouched", "Nobody vouches for you now", "The one officer who said you were all right is not an officer."],
			"routine": [{"at": "police_smoke", "act": "idle", "dur": 60.0, "yaw": PI, "hours": [6, 22]}, {"at": "payphone", "act": "phone", "dur": 60.0, "hours": [22, 6]}],
			"see": ["I bought two coffees. Take one. Please.", "They let me stand here. Not inside. Here.", "Do you sleep? What is it like?", "Unfit. One word. Twenty years, one word."],
			"intro": ["There you are. I told them there was somebody. They wrote it down, and then they took my badge.", "Sit, if you are staying. You have seen what it is like in here at night."],
			"idle": ["I close my eyes and Miro asks me what time it is.", "I reach for the gun when a door shuts. There is no gun. There is only the reaching.", "I ring his number at night. It is a bakery now. They are very kind about it."],
			"echo": "Stand up straight, man. They can see you from the window.",
			"news": "The police confirm that an inspector is resting. The police decline to say from what.",
		},
	},
	"ivanov": {
		"name": "Mr. Ivanov", "job": "Pensioner", "cares": "remembering his wife",
		"vit": 200.0, "speed": 2.5, "fear": 0.1, "trust": 35.0, "pitch": 0.8, "swear": "Bozhe",
		"access": [], "coat": "4a4238", "hair": "d5d5d0", "cap": "3a332a", "skin": "edc9ae",
		"spawn": "square_bench1",
		"routine": [{"at": "square_bench1", "act": "sleep", "dur": 70.0}, {"at": "monument", "act": "idle", "dur": 20.0}],
		"intro": ["Ah. Someone has come in. Wipe your feet.", "At my age, company is company."],
		"idle": ["I speak three languages badly. Olena spoke one, beautifully.", "Nobody knows what the monument is for. I built it. I do not know either.", "You are young. I can hear it."],
		"bargain": "grave", "hint": "An old man sleeps on a bench in the square, facing the cemetery.",
		"graft": {"id": "overlooked", "name": "Overlooked", "keep": "Fifty years of being ignored. People take a third longer to notice your touch.", "cost": "He sits by a stone with a woman's name on it, and wonders whose it is."},
		"after": {
			"job": "Visitor", "spawn": "grave", "trust": 35.0,
			"routine": [{"at": "grave", "act": "sit", "dur": 9999.0, "yaw": 0.0}],
			"see": ["Did you know her? It is a pretty name.", "Somebody should bring flowers. She has nobody.", "I come for the quiet. I think it is for the quiet.", "O, L, E. My eyes are fine. It is the rest."],
			"intro": ["Come in, come in. There is a great deal of room now.", "Wipe your feet. Somebody always used to say that."],
			"idle": ["I have two cups at home. I live alone. Why would a man buy two cups?", "I speak three languages badly. I think there was somebody who laughed at that.", "It is far for these knees. But I find that I am here."],
			"echo": "Olena. Her name is Olena. Tell him. Why will you not tell him?",
			"news": "The cemetery keeper asks who sits by the birch until closing. He is no trouble. He is only cold.",
		},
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
	"selin": {
		"name": "Selin Arslan", "job": "Stallholder", "cares": "her brother",
		"vit": 260.0, "speed": 3.6, "fear": 0.3, "trust": 5.0, "pitch": 1.3, "swear": "Allah Allah",
		"access": [], "coat": "b0563f", "hair": "1b1512", "skin": "c9966f", "long": true,
		"spawn": "selin_stall",
		"routine": [{"at": "selin_stall", "act": "work", "dur": 9999.0}],
		"intro": ["...Who is that? Who is humming?", "I know that song. Nobody else knows that song."],
		"idle": ["Kettles, radios, one good coat. Everything on this table was somebody's.", "I still call him. It rings in a drawer somewhere, I think.", "They gave me an urn. It was too light."],
		"graft": {"id": "lullaby", "name": "Her Voice", "keep": "The end of the song. You always know the way back to it.", "cost": "She stops singing at the stall. She stops calling the number. She could not tell you when."},
	},
	"pavel": {
		"name": "Pavel Horak", "job": "Father", "cares": "his son Misko",
		"vit": 260.0, "speed": 3.5, "fear": 0.6, "trust": 20.0, "pitch": 0.9, "swear": "Sakra",
		"access": [], "coat": "4f5f45", "hair": "4a3524", "skin": "e0b79a",
		"spawn": "playground",
		"routine": [{"at": "playground", "act": "phone", "dur": 40.0}, {"at": "tram_stop9", "act": "phone", "dur": 25.0}, {"at": "depot", "act": "work", "dur": 40.0}],
		"intro": ["No. Not today. Any day but today.", "I drive the nine. I have never crashed. Please do not make me crash."],
		"idle": ["He is seven. He counts trams. He is up to four hundred.", "I know every checkpoint on the line. They wave at the nine.", "His mother picks him up on Fridays. This is not Friday."],
		"bargain": "school", "hint": "A tram driver by the playground keeps looking at his watch.",
		"graft": {"id": "charm", "name": "Easy Charm", "keep": "Everybody likes him. When somebody catches you touching them, they laugh it off.", "cost": "There is a cake in the fridge. He cannot think who it is for. Misko is eight."},
		"after": {
			"job": "Waiting for somebody", "coat": "4a4f48", "spawn": "school_gate",
			"routine": [{"at": "school_gate", "act": "idle", "dur": 150.0, "yaw": PI}, {"at": "playground", "act": "idle", "dur": 40.0, "yaw": PI}],
			"see": ["Is this where you wait? What do we wait for?", "I am here at four. Every day. I do not know why.", "A boy said Papa. There was nobody behind me.", "Eight candles. Who buys eight candles?"],
			"intro": ["Oh, good. You will know. Who is it that I am late for?", "There was something here. I keep walking round the edge of it."],
			"idle": ["There are small boots in my hall. I step over them.", "A boy lives with us. He counts everything. He is very polite to me.", "I drove past a stop today. Everybody shouted. I was listening for somebody."],
			"echo": "Four o'clock. I am always here at four. Why does he look like that?",
			"news": "School No. 9 asks the gentleman at the gate to give his name. He says he would like to.",
		},
	},
	"tenant": {
		"name": "Marta Klein", "job": "New tenant", "cares": "a door that locks",
		"vit": 240.0, "speed": 3.4, "fear": 0.7, "trust": 15.0, "pitch": 1.1, "swear": "Verdammt",
		"access": [], "coat": "6f7f6a", "hair": "8a6a4a", "skin": "edc9ae", "long": true,
		"spawn": "apt_window",
		"routine": [{"at": "apt_window", "act": "phone", "dur": 50.0}, {"at": "apt_table", "act": "work", "dur": 40.0}],
		"intro": ["I locked it. I locked it twice. How did you get IN?", "This is my flat. This is my HEAD."],
		"idle": ["The last tenant left a box. I could not throw it out. I do not know why.", "First place I have had with my own key.", "Somebody puts flowers by the stairs on Sundays. Not for me."],
		"graft": {"id": "ordinary", "name": "Ordinary Face", "keep": "Nobody can describe her afterwards. Police forget the body you are in much sooner.", "cost": "The neighbours ask who she is. The landlord has never seen her before. Her key stops working."},
	},
	"luka": {
		"name": "Luka Moravec", "job": "Addict", "cares": "eleven days clean",
		"vit": 170.0, "speed": 3.3, "fear": 0.5, "trust": 25.0, "pitch": 0.95, "swear": "Doprdele",
		"access": [], "coat": "57503f", "hair": "3a2a20", "skin": "e0b79a",
		"spawn": "squat",
		"routine": [{"at": "squat", "act": "idle", "dur": 45.0}, {"at": "tram_stop9", "act": "sleep", "dur": 60.0}],
		"intro": ["Oh good. A new voice. The old ones were getting boring.", "Are you the kind that wants something? Everybody wants something."],
		"idle": ["Under the third bridge there is a door. Under the door there is a city.", "Eleven days. Do you know how long a day is?", "The people down there looked after me. Better than up here."],
		"bargain": "rehab", "hint": "Somebody at the Squats by the river has been clean for eleven days.",
		"graft": {"id": "contacts", "name": "Street Contacts", "keep": "People who see everything and tell nobody. Meridian finds you a third more slowly.", "cost": "He knows nobody to call. By evening he has found somebody to sell to him."},
	},
	"reznik": {
		"name": "Anton Reznik", "job": "Pensioner", "cares": "being let in",
		"vit": 210.0, "speed": 3.0, "fear": 0.2, "trust": 30.0, "pitch": 0.7, "swear": "Hovno",
		"access": [], "coat": "3f3a44", "hair": "9a958c", "skin": "e0b79a", "cap": "2c2830",
		"spawn": "playground2",
		"routine": [{"at": "playground2", "act": "phone", "dur": 50.0}, {"at": "tram_stop9", "act": "phone", "dur": 30.0}],
		"intro": ["Well. This is convenient.", "You can walk me about, can you? My legs are not what they were."],
		"idle": ["She moved without telling me. Can you imagine. Her own father.", "A family should settle things indoors.", "I have the address. I always get the address."],
		"bargain": "daughter", "hint": "An old man near the playground only wants to see his daughter.",
	},
	"gregor": {
		"name": "Gregor Baltag", "job": "Assembly worker", "cares": "his brother Ilie",
		"vit": 290.0, "speed": 3.3, "fear": 0.4, "trust": 15.0, "pitch": 0.6, "swear": "Drace",
		"access": ["zavod"], "coat": "8a5a2a", "hair": "2a1f18", "skin": "c9966f", "cap": "b98a2a",
		"spawn": "canteen",
		"routine": [{"at": "canteen", "act": "phone", "dur": 40.0}, {"at": "canteen_out", "act": "phone", "dur": 25.0}, {"at": "works_gate", "act": "idle", "dur": 25.0}],
		"intro": ["Is this the paint fumes? They said there were no fumes.", "Get out of my arms. I need my arms."],
		"idle": ["We have not built a tractor since spring. Nobody asks what we build.", "The finishing shop. You go in for a bonus. You do not come out for lunch.", "Ilie owes me forty. He can keep it, if he turns up."],
		"bargain": "brother", "hint": "A worker in the Kantina sets out two bowls and eats from one.",
		"graft": {"id": "strong_back", "name": "Strong Back", "keep": "Thirty years of lifting, and his works pass. You throw a Hunter off for far longer.", "cost": "His back goes on the Tuesday. There is no other work he knows. Nobody looks for Ilie now."},
	},
	"bruna": {
		"name": "Bruna Tavares", "job": "Smuggler", "cares": "never being cold again",
		"vit": 280.0, "speed": 3.8, "fear": 0.2, "trust": 10.0, "pitch": 1.0, "swear": "Caralho",
		"access": ["cold"], "coat": "2f4a4f", "hair": "241a16", "skin": "8a5a3c",
		"spawn": "signal_box",
		"routine": [{"at": "signal_box", "act": "phone", "dur": 40.0}, {"at": "rail2", "act": "idle", "dur": 20.0}, {"at": "cold_gate", "act": "phone", "dur": 25.0}],
		"intro": ["Whatever they are paying you, I can do ten percent more.", "Ah. No body. So you cannot be paid. That is a problem."],
		"idle": ["Frozen fish on paper. It is never fish.", "One cell in the back of Number Four. Empty for years. They still heat it.", "I slept in a truck at minus twenty. Once. Never again."],
		"graft": {"id": "cold_blood", "name": "Cold Blood", "keep": "Her keys to the Cold Store and her nerve. The cold does not touch you, and fever shows much later.", "cost": "She cannot get warm. Four coats, a stove, July. She cannot get warm."},
	},
	"nikos": {
		"name": "Nikos Vlahos", "job": "Docker", "cares": "the boat he is building",
		"vit": 300.0, "speed": 3.3, "fear": 0.3, "trust": 20.0, "pitch": 0.55, "swear": "Gamoto",
		"access": [], "coat": "2f4f6a", "hair": "6a6560", "skin": "c9966f", "cap": "20303f",
		"spawn": "dock_a",
		"routine": [{"at": "dock_a", "act": "work", "dur": 35.0}, {"at": "anchor", "act": "phone", "dur": 35.0}, {"at": "ferry_port", "act": "idle", "dur": 20.0}],
		"intro": ["Seasick. On land. That is new.", "You are heavy for something with no weight."],
		"idle": ["Eleven metres. Oak. She will be called Eleni, or she will be called nothing.", "The ferry captain owes me. Everybody owes me. It is how a port works.", "Meridian's crates hum. Fish does not hum."],
		"bargain": "crate", "hint": "A docker at the Port is short one crate and one favour.",
		"graft": {"id": "sea_legs", "name": "Sea Legs", "keep": "He has been hit by everything a dock has. Every host you ride takes a quarter less harm.", "cost": "The boat is under a sheet. He walks around it sometimes. He cannot see what it was going to be."},
	},
	"mirela": {
		"name": "Mirela Pop", "job": "Translator", "cares": "saying exactly what was meant",
		"vit": 250.0, "speed": 3.6, "fear": 0.4, "trust": 20.0, "pitch": 1.2, "swear": "Doamne",
		"access": [], "coat": "5a3f6a", "hair": "3b2417", "skin": "edc9ae", "long": true,
		"spawn": "fountain",
		"routine": [{"at": "fountain", "act": "phone", "dur": 40.0}, {"at": "office_door", "act": "phone", "dur": 30.0}, {"at": "tower_plaza", "act": "idle", "dur": 15.0}],
		"intro": ["You are not speaking. You are... meaning. Directly. How lovely. How awful.", "I should be frightened in at least one of my languages."],
		"idle": ["The minister says 'regrettable'. I am told to translate it as 'planned'.", "Seven languages, and nobody has asked me a question in any of them today.", "There is no word for it. There is never a word for it."],
		"graft": {"id": "tongues", "name": "Tongues", "keep": "Seven languages. You meet every new host in their own, and they fear you less.", "cost": "She opens her mouth in the meeting, and it is only sound. In all seven."},
	},
	"falk": {
		"name": "Otto Falk", "job": "Deputy minister", "cares": "never being the one who signed it",
		"vit": 230.0, "speed": 3.1, "fear": 0.8, "trust": 5.0, "pitch": 0.85, "swear": "Himmel",
		"access": ["gov"], "coat": "2a2a33", "hair": "8a7a60", "skin": "edc9ae",
		"spawn": "ministry_gate",
		"routine": [{"at": "ministry_gate", "act": "phone", "dur": 40.0}, {"at": "fountain", "act": "phone", "dur": 25.0}, {"at": "customs", "act": "phone", "dur": 25.0}],
		"intro": ["I was not informed of this. I want it noted that I was not informed.", "Is this covered? This must be covered."],
		"idle": ["I only countersign. Somebody else always signs first.", "Four hundred a dose. I said it was high. Quietly. To nobody.", "The bunker has a piano. Did you know? For morale."],
		"graft": {"id": "right_papers", "name": "Right Papers", "keep": "His pass, his stamps and his bored expression. Government doors and checkpoints open.", "cost": "There is a document with his name on it. Only his. First signature."},
	},
	"dubois": {
		"name": "Marguerite Dubois", "job": "CEO, Meridian", "cares": "never being touched by it",
		"vit": 240.0, "speed": 3.4, "fear": 0.15, "trust": 0.0, "pitch": 1.0, "swear": "Merde",
		"access": ["gov", "exec"], "coat": "e6e0d2", "hair": "b9b2a4", "skin": "edc9ae", "long": true,
		"spawn": "ministry_office",
		"routine": [{"at": "ministry_office", "act": "phone", "dur": 9999.0}],
		"intro": ["Ah. You are the liability.", "I have never set foot in the laboratory. It seems the laboratory has come to me."],
		"idle": ["Outbreaks are weather. We sell umbrellas.", "Viktor cries, you know. Afterwards. It has never once stopped him.", "Name a number. Everyone I have ever met was a number."],
		"graft": {"id": "entitlement", "name": "Entitlement", "keep": "Every door in the city assumes you own it. Even an arrest takes twice as long.", "cost": "The lawyers stop calling back. The board has never heard of her. Somebody touches her arm and says: next, please."},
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
	"school": {
		"title": "By Four O'Clock", "limit": 400.0, "by": 960.0, "hours": [8, 15], "flag": "route",
		"ask": "What time is it? My son finishes at four. Four. If I am not there he waits outside, he does not go back in, he is stubborn, it is minus eleven. School Number Nine. Be there by four and I will show you how the nine gets past every checkpoint in this city.",
		"steps": [{"at": "school_gate", "text": "Pick up Misko from School No. 9", "use": "\"Papa! Four hundred and six!\""}, {"at": "block14", "text": "Walk Misko home to Block 14", "stay": 3.0, "staytext": "He is counting the stairs."}],
		"thanks": "He told me about a tram with a dent. Eleven minutes about a dent. ...Take the line under the wires. They never stop the nine.",
		"declined": "He is SEVEN. You will not get one straight step out of me.",
		"reward": "Pavel's route: checkpoints wave your car through, and sealed bridges open.",
		"broken": "A neighbour found him at six. His lips were blue. He asked if he had counted wrong.",
	},
	"rehab": {
		"title": "Eleven Days", "limit": 420.0, "flag": "underground",
		"ask": "There is a clinic. St. Anna. No questions. I have walked to it nine times and turned round nine times, because of who stands on the way. You have the legs now. Do not let me stop. Whatever I say to you, do not let me stop.",
		"steps": [{"at": "clinic_desk_front", "text": "Get Luka to St. Anna Clinic", "stay": 5.0, "staytext": "He is signing his own name."}],
		"thanks": "I said some things on the way. I did not mean the last one. ...Knock twice on any grate. Say Luka is inside.",
		"declined": "No, that is fair. That is what I would say too.",
		"reward": "The city underground knows you. Any body can now use the sewers.",
		"broken": "It is all right. Honestly. Ten was always my best number.",
	},
	"daughter": {
		"title": "Take Me to My Daughter", "limit": 420.0, "lie": true,
		"ask": "All I want is to see my daughter. She lives past the market, on the far side. I have not seen her in two years. An old man and his daughter. What could be simpler?",
		"truth": "You go down past the voice, where he keeps things. A hallway. A court stamp: two hundred metres, five years. A woman's arm in plaster. She moved without telling him.",
		"steps": [{"at": "daughter_door", "text": "Take Mr. Reznik to his daughter's door", "use": "Ring the bell"}],
		"thanks": "There she is. Hello, sweetheart. Did you think I would not find you?",
		"declined": "Then we will both be uncomfortable. I am patient.",
		"reward": "She screamed before the door was fully open. You gave your word, and you kept it.",
		"broken": "You are as soft as she is.",
	},
	"brother": {
		"title": "Two Bowls", "limit": 480.0, "flag": "works_open",
		"ask": "My brother went into the finishing shop for a bonus shift. Nine days ago. They say he quit. He would not quit, he owes me forty. There is a wagon in the rail yard they load at night. Look inside. I cannot. I have tried.",
		"steps": [{"at": "rail", "text": "Look inside the wagon in the rail yard", "use": "Open the wagon"}, {"at": "canteen_bar_front", "text": "Take Gregor back to the Kantina", "stay": 4.0, "staytext": "One bowl."}],
		"thanks": "His jacket. His tag. Seventeen other tags. ...The side door at the works sticks. Push low. Go and break something.",
		"declined": "Then you work for them. Everybody works for them.",
		"reward": "The doors of Red Dawn are open to any body you wear.",
		"broken": "I set out two bowls tonight. I will set out two tomorrow.",
	},
	"crate": {
		"title": "Short One Crate", "limit": 420.0, "flag": "ferry",
		"ask": "The captain's crate is in the container yard and my name is on the sheet. If it is not on the ferry I lose my place on the dock, and then who finishes Eleni? Carry it for me. You lift, I complain.",
		"steps": [{"at": "yard", "text": "Fetch the captain's crate from the container yard", "use": "Pick up the crate"}, {"at": "ferry_port", "text": "Bring it to the ferry", "use": "Hand it over"}],
		"thanks": "Good. Now he owes you as well. Bridges close. Water does not.",
		"declined": "Eleven metres of oak, and you say no. Fine. I am heavy when I want to be.",
		"reward": "The ferry takes you to any quarter, in any body, sealed bridges or not.",
		"broken": "They gave my hook to somebody's nephew.",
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
	["Radio Sarnov. The bridges are closed. If you are on the wrong side of the river, you are now on the right one.", "Radio Sarnov. Curfew is at eight. The mayor's yacht has been seen leaving, which it does not exist to do.", "Radio Sarnov. Districts are sealed for your comfort."],
	["This is a recorded message. Remain indoors. This is a recorded message.", "This is a recorded message. Persons with a fever will be assisted. Do not run from assistance."],
	["This is a recorded message. The vaccine is coming. Have payment ready.", "This is a recorded message. Four hundred. Exact change is appreciated."],
]

const MEMORIES := [
	{"need": 0, "text": "Your name is Kemal Arslan."},
	{"need": 15, "text": "You cleaned floors at night. Meridian Biosciences, floors B2 to 6."},
	{"need": 30, "text": "A voice, close to your ear: \"He won't be missed.\""},
	{"need": 45, "text": "A song from a kitchen radio. You know all of it but the ending."},
	{"need": 55, "text": "You have a sister. Selin. She still pays for a phone number that is yours."},
	{"need": 60, "text": "You copied files. A blue folder, behind the mops. You were going to tell somebody."},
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


const ANIMALS := {
	"rat": {"name": "Rat", "vit": 110.0, "speed": 3.6, "text": "Bites. Fits through gaps, under doors and down sewers."},
	"cat": {"name": "Stray cat", "vit": 120.0, "speed": 4.2, "text": "People let a cat come close."},
	"dog": {"name": "Stray dog", "vit": 140.0, "speed": 4.6, "text": "Fast. People bend down to it."},
	"pigeon": {"name": "Pigeon", "vit": 80.0, "speed": 6.2, "text": "Flies over roofs and rivers. Stand still to come down."},
}


static func animal(kind: String) -> Dictionary:
	var d := {"job": kind.capitalize(), "cares": "", "fear": 0.0, "trust": 0.0, "pitch": 2.0, "swear": "",
		"access": [], "intro": [], "idle": [], "animal": kind}
	d.merge(ANIMALS[kind])
	return d


static func rat() -> Dictionary:
	return animal("rat")


static func soldier(rng: RandomNumberGenerator) -> Dictionary:
	var d := cop(rng)
	d.merge({"job": "Soldier", "soldier": true, "coat": "56603f", "cap": "3f4a30", "access": ["police", "gov"]}, true)
	return d


static func hunter() -> Dictionary:
	return {"name": "Hunter", "job": "Hunter", "hunter": true, "vit": 9999.0, "speed": 5.5, "fear": 0.0,
		"trust": 0.0, "pitch": 0.4, "access": ["staff", "lab", "zavod", "cold", "gov", "exec"], "coat": "3b1f1f", "hair": "191112", "skin": "a79a8f", "intro": [], "idle": []}


static func tone(trust: float) -> String:
	return "terrified" if trust < 30.0 else ("bargaining" if trust < 60.0 else "cooperative")


static func bark(event: String, trust: float) -> String:
	var pool: Array = BARKS[event][tone(trust)]
	return pool[randi() % pool.size()]


static func graft_by_id(id: String) -> Dictionary:
	for k in NAMED:
		if NAMED[k].has("graft") and NAMED[k].graft.id == id:
			return NAMED[k].graft
	return {}


## The person a Graft leaves behind: their own profile with `after` laid over it.
static func after(id: String) -> Dictionary:
	var d: Dictionary = NAMED[id].duplicate(true)
	d.merge(d.after, true)
	for k in d.get("drop", []):
		d.erase(k)
	d.changed = true
	return d


static func owner_of_graft(id: String) -> String:
	for k in NAMED:
		if NAMED[k].has("graft") and NAMED[k].graft.id == id:
			return k
	return ""
