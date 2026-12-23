class_name Missions
## Story missions 2 to 8, as data. Story runs them.
##
## Step keys
##   at      place key the marker points to
##   text    objective line; `sub` is the small print
##   use     label: finishes on Interact         stay  seconds standing still there
##   (neither: finishes on arrival within `near` metres)
##   fn      Story method polled instead; true finishes the step
##   need    access tags the body must have; `needtext` replaces the objective
##   any     true when animals may do it too
##   actors  ACTORS who must be on stage         hunters  place keys that spawn Hunters
##   card    [title, lines, button] shown when done; do  Story method run after it

const ORDER := ["visiting", "block14", "selin", "coldstore", "reddawn", "ministry", "treiape"]

const NEEDS := {
	"visiting": ["night_shift"], "block14": ["visiting"], "selin": ["block14"],
	"coldstore": ["selin"], "ministry": ["selin"], "reddawn": ["coldstore"],
	"treiape": ["reddawn", "ministry"],
}

const ACTORS := {
	"volunteer": {"at": "hosp_lobby2", "act": "idle", "yaw": 0.0, "look": {"name": "The Volunteer", "job": "Volunteer", "coat": "d9d4c2", "hair": "bdb7aa", "skin": "edc9ae", "sealed": true}},
	"watcher1": {"at": "selin_watch1", "act": "phone", "yaw": 0.6, "look": {"name": "Man in a good coat", "job": "Meridian security", "coat": "23262b", "cop": true, "armed": true, "access": ["police"]}},
	"watcher2": {"at": "selin_watch2", "act": "phone", "yaw": -1.0, "look": {"name": "Man in a good coat", "job": "Meridian security", "coat": "23262b", "cop": true, "armed": true, "access": ["police"]}},
	"ines": {"at": "ines", "act": "idle", "yaw": 0.0, "look": {"name": "Ines", "job": "Subject 17", "coat": "4a3a34", "hair": "1b1512", "skin": "a79a8f", "long": true, "crude": true, "sealed": true}},
	"lindqvist": {"at": "lindqvist", "act": "work", "yaw": PI, "look": {"name": "Dr. Viktor Lindqvist", "job": "Sealed suit", "coat": "e8e6dc", "cap": "e8e6dc", "hair": "d5d5d0", "skin": "edc9ae", "sealed": true}},
	"thirty": {"at": "tank_front", "act": "idle", "yaw": PI, "look": {"name": "Kemal Arslan", "job": "Subject 30", "coat": "4f6f6a", "hair": "1b1512", "skin": "c9966f", "sealed": true}},
}

const LIST := {
	"visiting": {
		"title": "Visiting Hours", "quarter": 0,
		"lead": "The registry said you were \"administered\". Somebody at Vel University Hospital signed for it.",
		"done": "Your body left that hospital alive. Your sister was told otherwise. She lives across the Mora, in the Blocks.",
		"steps": [
			{"at": "hosp_lobby", "text": "Get inside Vel University Hospital", "sub": "A nurse or a doctor could open the records. Anybody can walk through the door.", "near": 4.0, "any": true},
			{"at": "archive", "text": "Read your own file in the hospital archive", "need": ["medical"], "needtext": "Find medical staff. The records want a badge", "use": "Pull the file: ARSLAN, K.", "do": "_file"},
			{"at": "volunteer_front", "text": "Somebody in the lobby is looking straight at you", "use": "Stand in front of him", "actors": ["volunteer"], "do": "_volunteer"},
			{"at": "hosp_door_out", "text": "It smelled you. Get out of the hospital", "sub": "HUNT", "near": 3.0, "any": true, "hunters": ["archive"]},
			{"fn": "_lost_them", "text": "Lose it in the streets", "sub": "HUNT"},
		]},
	"block14": {
		"title": "Block 14", "quarter": 1,
		"lead": "Block 14, sixth floor. You remember forty-one stairs and a door that sticks.",
		"done": "Fresh flowers, on a Sunday. She sells other people's things at the market.",
		"steps": [
			{"at": "block14", "text": "Cross the river to Block 14", "sub": "The bridge is east of the hospital.", "near": 5.0, "any": true},
			{"at": "apt_table", "text": "Go up to your apartment", "sub": "Forty-one stairs.", "near": 2.4, "any": true, "card": ["SIXTH FLOOR", [
				"The kettle is in the wrong place. The curtains are new. Somebody has painted over the pencil marks on the door frame, the ones with two names and a date for every year.", "",
				"There is a different coat on your hook."], "Look around"]},
			{"at": "apt_box", "text": "The tenant kept a box she could not throw away", "use": "Open the box", "do": "_box"},
			{"at": "own_grave", "text": "The receipt is for a plot. South of the market, by the chapel", "use": "Read the stone", "do": "_stone"},
		]},
	"selin": {
		"title": "Selin", "quarter": 1,
		"lead": "She has a stall at the Sunday Market. You do not have to infect her. You do not have to do anything.",
		"done": "They know about her now. Whatever Meridian is hiding is in Zavod, and whoever pays for it is at the Port.",
		"steps": [
			{"at": "selin_front", "text": "Find Selin at the Sunday Market", "sub": "Go as somebody. Not as her.", "stay": 6.0, "staytext": "She is singing under her breath", "actors": ["watcher1", "watcher2"], "do": "_singing"},
			{"at": "selin_front", "text": "Give her the tape", "use": "Put the tape on her table", "actors": ["watcher1", "watcher2"], "do": "_tape"},
			{"fn": "_away_from_selin", "text": "They followed you to her. Draw them away from the market", "sub": "HUNT", "hunters": ["market_a", "market_b"]},
		]},
	"coldstore": {
		"title": "Cold Store", "quarter": 2,
		"lead": "Subject 30 was kept in Cold Store No. 4, in Zavod. He got out. You would like to know how.",
		"done": "He learned to hold a body for years by eating what was in it. And he knows where yours is.",
		"steps": [
			{"at": "cold_gate", "text": "Get to Cold Store No. 4 in Zavod", "near": 4.0, "any": true},
			{"at": "cell30", "text": "Find Subject 30's cell", "sub": "The cold burns through a host quickly.", "need": ["cold", "police"], "needtext": "Find a smuggler or a guard. The Cold Store wants a face it knows", "use": "Read the wall", "card": ["CELL 30", [
				"Scratches, floor to ceiling. Tally marks for three years. Then words:", "",
				"[i]I WAS A TEACHER\nI WAS A TEACHER\nI WAS A[/i]", "",
				"Lower down, in a steadier hand:", "",
				"[color=#ff7a5a]It is easier when you stop asking them their names.[/color]"], "There is a logbook"]},
			{"at": "cell_log", "text": "Read the Cold Store logbook", "need": ["cold", "police"], "needtext": "You need hands that belong here", "use": "Open the log", "do": "_log"},
			{"at": "cold_gate", "text": "They nest here. Get out of the Cold Store", "sub": "HUNT", "near": 3.5, "any": true, "hunters": ["cold_guard", "cold_hall"], "do": "_thirty_speaks"},
		]},
	"reddawn": {
		"title": "Red Dawn", "quarter": 2,
		"lead": "The Red Dawn works has not built a tractor since spring. The furnaces still run all night.",
		"done": "No more Hunters will come out of Red Dawn.",
		"steps": [
			{"at": "works_gate", "text": "Get to the Red Dawn Tractor Works", "near": 4.0, "any": true},
			{"at": "vat1", "text": "Break the first culture vat in the finishing shop", "need": ["zavod"], "needtext": "Find a worker. The works want a pass", "use": "Open the drain", "do": "_vat"},
			{"at": "vat2", "text": "Break the second vat", "use": "Open the drain", "hunters": ["works_floor"], "sub": "HUNT", "do": "_vat"},
			{"at": "vat3", "text": "Break the third vat", "use": "Open the drain", "sub": "HUNT", "do": "_vat"},
			{"at": "ines_front", "text": "One of them is not hunting you. It is talking", "use": "Listen", "actors": ["ines"], "do": "_ines"},
			{"at": "works_gate", "text": "Get out of Red Dawn", "sub": "HUNT", "near": 4.0, "any": true, "hunters": ["works_floor"]},
		]},
	"ministry": {
		"title": "Ministry", "quarter": 3,
		"lead": "Meridian's vaccine is finished. It has been finished for a year. It is in a bunker under the Ministry of Health, waiting for you to be frightening enough.",
		"done": "The vaccine is out of your hands, and the way is in them: under the House of Culture, on the island.",
		"steps": [
			{"at": "ministry_gate", "text": "Get to the Ministry of Health, by the Port", "near": 5.0, "any": true},
			{"at": "ministry_lift", "text": "Reach the lift to the lower levels", "sub": "Marguerite Dubois keeps an office inside. Her pass opens everything.", "need": ["exec"], "needtext": "Only an executive goes down. Dubois has an office in the Ministry", "near": 3.0},
			{"at": "lindqvist_front", "text": "Take the lift down. Somebody is waiting", "use": "\"Good evening, Mr. Arslan.\"", "actors": ["lindqvist"], "do": "_lindqvist"},
			{"at": "vaccine_front", "text": "Decide what happens to the vaccine", "use": "Open the cold cabinet", "actors": ["lindqvist"], "do": "_vaccine"},
			{"at": "ministry_gate", "text": "Leave the Ministry", "sub": "HUNT", "near": 4.0, "any": true, "hunters": ["ministry_lobby"]},
		]},
	"treiape": {
		"title": "Trei Ape", "quarter": 3,
		"lead": "The House of Culture was never finished, because the part that mattered was underneath. The causeway is open now.",
		"done": "",
		"steps": [
			{"at": "culture_door", "text": "Cross the causeway to Trei Ape Island", "sub": "From the Port side, at the corner where the rivers meet.", "near": 4.0, "any": true},
			{"at": "vault_in", "text": "Go down under the foundations", "near": 5.0, "do": "_vault_lines"},
			{"at": "tank_near", "text": "You know how that man walks", "use": "Look at your own face", "actors": ["thirty"], "do": "_meet_thirty"},
			{"at": "valve_a", "text": "He cannot hold it without the feed. Close the west valve", "sub": "HUNT", "use": "Close the valve", "thirty": true, "do": "_valve"},
			{"at": "valve_b", "text": "Close the east valve", "sub": "HUNT", "use": "Close the valve", "thirty": true, "do": "_valve"},
			{"at": "valve_c", "text": "Close the last valve, by the tank", "sub": "HUNT", "use": "Close the valve", "thirty": true, "do": "_thirty_falls"},
			{"at": "tank_near", "text": "Your body is breathing. Decide", "use": "Put a hand on the glass", "do": "_ending"},
		]},
}
