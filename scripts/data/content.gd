class_name GameContent
extends RefCounted
## Static content tables. Pure data so the simulation stays testable.

const GRID := 24
const MAP_SEED := 20261207

const TILE_GRASS := 0
const TILE_PATH := 1
const TILE_PLAZA := 2
const TILE_WATER := 3
const TILE_SOIL := 4

const STUDENT_NAMES := [
	"Mia Park", "Leo Tanaka", "Ava Brooks", "Noah Reyes", "Sofia Lin",
	"Ethan Cole", "Ruby Shah", "Kai Morgan", "Elena Cruz", "Owen Blake",
	"Iris Chen", "Milo Fraser", "Zoe Adler", "Finn Walsh", "Nora Sato",
	"Luca Moretti", "Hazel Kim", "Theo Grant", "Cleo Barnes", "Jonah Ellis",
	"Priya Nair", "Dylan Ross", "Maya Silva", "Arlo Bennett",
]

const TRAITS := {
	"eager": {"name": "Eager", "academics": 0.18, "athletics": -0.05, "creativity": 0.02,
		"social": 0.0, "desc": "Studies hard, loves class."},
	"athlete": {"name": "Athlete", "academics": -0.04, "athletics": 0.22, "creativity": 0.0,
		"social": 0.06, "desc": "Lives for the playground."},
	"artist": {"name": "Artist", "academics": 0.0, "athletics": -0.04, "creativity": 0.22,
		"social": 0.04, "desc": "Happiest in the clubroom."},
	"socialite": {"name": "Socialite", "academics": 0.02, "athletics": 0.02, "creativity": 0.02,
		"social": 0.2, "desc": "Makes friends everywhere."},
	"foodie": {"name": "Foodie", "academics": 0.04, "athletics": 0.0, "creativity": 0.02,
		"social": 0.08, "desc": "The cafeteria is home."},
	"dreamer": {"name": "Dreamer", "academics": 0.06, "athletics": -0.06, "creativity": 0.14,
		"social": 0.0, "desc": "Quiet, imaginative, curious."},
}

const FACILITIES := {
	"classroom": {
		"name": "Classroom", "size": 3, "cost": 320, "unlock": 0, "max_level": 5,
		"icon": "book", "color": "#D0554A", "capacity": 6, "income": 0.0,
		"skill": "academics", "tags": ["class"], "open": false,
		"blurb": "Lessons earn tuition and build academics.",
		"upgrade_base": 260,
	},
	"office": {
		"name": "Office", "size": 2, "cost": 300, "unlock": 0, "max_level": 4,
		"icon": "star", "color": "#69B36C", "capacity": 2, "income": 0.06,
		"skill": "social", "tags": ["admin"], "open": false,
		"blurb": "Runs the school. Small steady income and prestige.",
		"upgrade_base": 240,
	},
	"garden": {
		"name": "Garden", "size": 2, "cost": 160, "unlock": 0, "max_level": 4,
		"icon": "flower", "color": "#7CC24A", "capacity": 4, "income": 0.05,
		"skill": "creativity", "tags": ["relax", "club"], "open": true,
		"blurb": "A calm green corner. Students relax and create.",
		"upgrade_base": 140,
	},
	"cafeteria": {
		"name": "Cafeteria", "size": 3, "cost": 420, "unlock": 10, "max_level": 4,
		"icon": "fork", "color": "#E08A3C", "capacity": 8, "income": 0.14,
		"skill": "social", "tags": ["eat", "lunch"], "open": false,
		"blurb": "Lunch keeps everyone energized and social.",
		"upgrade_base": 340,
	},
	"clubroom": {
		"name": "Clubroom", "size": 2, "cost": 360, "unlock": 18, "max_level": 4,
		"icon": "note", "color": "#9A7BC9", "capacity": 4, "income": 0.08,
		"skill": "creativity", "tags": ["club", "study"], "open": false,
		"blurb": "Music and clubs spark creativity and friendships.",
		"upgrade_base": 300,
	},
	"playground": {
		"name": "Playground", "size": 3, "cost": 380, "unlock": 22, "max_level": 4,
		"icon": "ball", "color": "#F08A3C", "capacity": 8, "income": 0.08,
		"skill": "athletics", "tags": ["play", "club", "sport"], "open": true,
		"blurb": "Slides, swings and games build athletics.",
		"upgrade_base": 320,
	},
	"library": {
		"name": "Library", "size": 3, "cost": 520, "unlock": 30, "max_level": 4,
		"icon": "book", "color": "#4C6FA8", "capacity": 5, "income": 0.11,
		"skill": "academics", "tags": ["study"], "open": false,
		"blurb": "Quiet study boosts academics for every visitor.",
		"upgrade_base": 430,
	},
	"laboratory": {
		"name": "Laboratory", "size": 3, "cost": 680, "unlock": 45, "max_level": 4,
		"icon": "flask", "color": "#4FB6A8", "capacity": 4, "income": 0.13,
		"skill": "creativity", "tags": ["study", "class"], "open": false,
		"blurb": "Experiments grow brains and reputation.",
		"upgrade_base": 540,
	},
	"gym": {
		"name": "Gymnasium", "size": 3, "cost": 900, "unlock": 70, "max_level": 4,
		"icon": "ball", "color": "#5C8FD6", "capacity": 10, "income": 0.12,
		"skill": "athletics", "tags": ["sport", "club", "play"], "open": false,
		"blurb": "The pride of the campus. Sports and events.",
		"upgrade_base": 700,
	},
}

const FACILITY_ORDER := ["classroom", "garden", "office", "cafeteria", "playground",
	"clubroom", "library", "laboratory", "gym"]

const TRAIT_KEYS := ["eager", "athlete", "artist", "socialite", "foodie", "dreamer"]

# Sprite variant to trait mapping keeps faces consistent with personalities.
const TRAIT_VARIANT := {
	"eager": [0, 8], "athlete": [3, 6], "artist": [1, 4], "socialite": [2, 7],
	"foodie": [5, 9], "dreamer": [4, 1],
}

const EVENTS := {
	"exam": {
		"name": "Examinations", "icon": "book",
		"desc": "Exam week! Students hit the books.",
		"rep": 3, "money": 120, "academics": 4.0,
	},
	"festival": {
		"name": "School Festival", "icon": "star",
		"desc": "A colorful festival brings the whole town in.",
		"rep": 8, "money": 260, "fun": 20.0,
	},
	"sports": {
		"name": "Sports Day", "icon": "ball",
		"desc": "Relays and cheers on the playground.",
		"rep": 5, "money": 160, "athletics": 4.0,
	},
	"graduation": {
		"name": "Graduation", "icon": "trophy",
		"desc": "Caps fly! A class moves on to great things.",
		"rep": 10, "money": 380, "fun": 10.0,
	},
}


static func facility_def(id: String) -> Dictionary:
	return FACILITIES.get(id, {})


static func facility_name(id: String) -> String:
	return str(FACILITIES.get(id, {}).get("name", id.capitalize()))


static func unlock_for_day(day: int) -> String:
	# A gentle repeating festival calendar with exams in between.
	if day <= 1:
		return ""
	if day % 20 == 0:
		return "graduation"
	var cycle := (day - 2) % 6
	match cycle:
		0:
			return "exam"
		2:
			return "festival"
		4:
			return "sports"
	return ""


static func make_student_name(index: int) -> String:
	return STUDENT_NAMES[index % STUDENT_NAMES.size()]
