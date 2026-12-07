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
		"name": "Cafeteria", "size": 3, "cost": 420, "unlock": 12, "max_level": 4,
		"icon": "fork", "color": "#E08A3C", "capacity": 8, "income": 0.14,
		"skill": "social", "tags": ["eat", "lunch"], "open": false,
		"blurb": "Lunch keeps everyone energized and social.",
		"upgrade_base": 340,
	},
	"clubroom": {
		"name": "Clubroom", "size": 2, "cost": 360, "unlock": 28, "max_level": 4,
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
		"name": "Library", "size": 3, "cost": 520, "unlock": 40, "max_level": 4,
		"icon": "book", "color": "#4C6FA8", "capacity": 5, "income": 0.11,
		"skill": "academics", "tags": ["study"], "open": false,
		"blurb": "Quiet study boosts academics for every visitor.",
		"upgrade_base": 430,
	},
	"laboratory": {
		"name": "Laboratory", "size": 3, "cost": 680, "unlock": 60, "max_level": 4,
		"icon": "flask", "color": "#4FB6A8", "capacity": 4, "income": 0.13,
		"skill": "creativity", "tags": ["study", "class"], "open": false,
		"blurb": "Experiments grow brains and reputation.",
		"upgrade_base": 540,
	},
	"gym": {
		"name": "Gymnasium", "size": 3, "cost": 900, "unlock": 95, "max_level": 4,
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
		"rep": 1, "money": 120, "academics": 4.0,
	},
	"festival": {
		"name": "School Festival", "icon": "star",
		"desc": "A colorful festival brings the whole town in.",
		"rep": 4, "money": 260, "fun": 20.0,
	},
	"sports": {
		"name": "Sports Day", "icon": "ball",
		"desc": "Relays and cheers on the playground.",
		"rep": 2, "money": 160, "athletics": 4.0,
	},
	"graduation": {
		"name": "Graduation", "icon": "trophy",
		"desc": "Caps fly! A class moves on to great things.",
		"rep": 5, "money": 380, "fun": 10.0,
	},
}


# ------------------------------------------------------------------ long game
const TERM_DAYS := 10
const TERMS_PER_YEAR := 4
const GRADUATE_CREDITS := 60.0
const RANK_THRESHOLDS := [0, 50, 120, 220, 350]

const SKILL_NAMES := {
	"academics": "Academics", "athletics": "Athletics",
	"creativity": "Creativity", "social": "Social",
}

const TEACHER_NAMES := ["Mr. Hale", "Ms. Rivera", "Mr. Okafor", "Ms. Ito",
	"Ms. Laurent", "Mr. Banerjee", "Ms. Cole", "Mr. Sato"]

const RESEARCH_BRANCHES := ["Teaching", "Campus", "Community", "Legacy"]

## Each node costs insight and money, may need earlier nodes, and contributes
## modifiers. Multiplier keys accumulate multiplicatively; additive keys sum.
const RESEARCH := {
	"lesson_plans": {"name": "Lesson Plans", "branch": "Teaching", "cost": 4,
		"money": 120, "requires": [], "desc": "Better prepared lessons. +15% learning.",
		"mods": {"learning": 1.15}},
	"small_groups": {"name": "Small Groups", "branch": "Teaching", "cost": 8,
		"money": 220, "requires": ["lesson_plans"],
		"desc": "Fewer students per table. +15% learning.",
		"mods": {"learning": 1.15}},
	"peer_tutoring": {"name": "Peer Tutoring", "branch": "Teaching", "cost": 14,
		"money": 320, "requires": ["small_groups"],
		"desc": "Students teach students. +25% class gain, +10% academics.",
		"mods": {"class": 1.25, "academics": 1.1}},
	"honors_track": {"name": "Honors Track", "branch": "Teaching", "cost": 22,
		"money": 480, "requires": ["peer_tutoring"],
		"desc": "A celebrated program. +30% class gain, +1 reputation a day.",
		"mods": {"class": 1.3, "rep": 1}},
	"master_teachers": {"name": "Master Teachers", "branch": "Teaching", "cost": 34,
		"money": 700, "requires": ["honors_track"],
		"desc": "Your faculty inspire. Teachers are twice as effective, +10% learning.",
		"mods": {"aura": 1.0, "learning": 1.1}},

	"garden_club": {"name": "Garden Club", "branch": "Campus", "cost": 3,
		"money": 80, "requires": [], "desc": "Green thumbs everywhere. +20% fun.",
		"mods": {"fun": 1.2}},
	"comfy_corners": {"name": "Comfy Corners", "branch": "Campus", "cost": 6,
		"money": 160, "requires": [], "desc": "Quiet nooks to recharge. Needs drain 12% slower.",
		"mods": {"needs": 0.88}},
	"cafeteria_menu": {"name": "Cafeteria Menu", "branch": "Campus", "cost": 10,
		"money": 260, "requires": ["comfy_corners"],
		"desc": "A proper hot lunch. Needs drain 10% slower, +10% income.",
		"mods": {"needs": 0.9, "income": 1.1}},
	"energy_retrofit": {"name": "Energy Retrofit", "branch": "Campus", "cost": 16,
		"money": 380, "requires": ["comfy_corners"],
		"desc": "Solar panels on every roof. +25% passive income.",
		"mods": {"passive": 1.25}},
	"campus_wifi": {"name": "Campus Wi-Fi", "branch": "Campus", "cost": 26,
		"money": 560, "requires": ["energy_retrofit"],
		"desc": "Every corner connected. +20% income, +5% learning.",
		"mods": {"income": 1.2, "learning": 1.05}},

	"open_house": {"name": "Open House", "branch": "Community", "cost": 5,
		"money": 140, "requires": [], "desc": "The town visits. +1 reputation a day.",
		"mods": {"rep": 1}},
	"scholarships": {"name": "Scholarships", "branch": "Community", "cost": 9,
		"money": 240, "requires": ["open_house"],
		"desc": "Brighter applicants start further ahead. +4 starting skills, +1 student.",
		"mods": {"enroll": 4, "cap": 1}},
	"sports_program": {"name": "Sports Program", "branch": "Community", "cost": 12,
		"money": 300, "requires": ["open_house"],
		"desc": "Proper coaching. +30% athletics gain, +10% fun.",
		"mods": {"athletics": 1.3, "fun": 1.1}},
	"arts_festival": {"name": "Arts Festival", "branch": "Community", "cost": 12,
		"money": 300, "requires": ["open_house"],
		"desc": "Paint, music and theatre. +30% creativity gain, +10% fun.",
		"mods": {"creativity": 1.3, "fun": 1.1}},
	"alumni_network": {"name": "Alumni Network", "branch": "Community", "cost": 20,
		"money": 460, "requires": ["scholarships"],
		"desc": "Graduates give back. +50% offline earnings, +30% graduation gifts.",
		"mods": {"offline": 1.5, "grad": 1.3}},

	"endowment": {"name": "Endowment", "branch": "Legacy", "cost": 10,
		"money": 300, "requires": [], "desc": "A lasting fund. +10% income and passive income.",
		"mods": {"income": 1.1, "passive": 1.1}},
	"brightwood_brand": {"name": "Brightwood Brand", "branch": "Legacy", "cost": 18,
		"money": 420, "requires": ["endowment"],
		"desc": "The name opens doors. +2 reputation a day.",
		"mods": {"rep": 2}},
	"research_grants": {"name": "Research Grants", "branch": "Legacy", "cost": 18,
		"money": 420, "requires": ["endowment"],
		"desc": "Funding for ideas. +1 insight a day.",
		"mods": {"insight": 1}},
	"academy_charter": {"name": "Academy Charter", "branch": "Legacy", "cost": 30,
		"money": 700, "requires": ["brightwood_brand", "research_grants"],
		"desc": "A formal charter. +4 student places, +2 reputation a day.",
		"mods": {"cap": 4, "rep": 2}},
	"hall_of_fame": {"name": "Hall of Fame", "branch": "Legacy", "cost": 45,
		"money": 1000, "requires": ["campus_wifi", "master_teachers", "alumni_network", "academy_charter"],
		"desc": "A legendary campus. +15% income, +10% learning, +50% offline, +2 reputation.",
		"mods": {"income": 1.15, "learning": 1.1, "offline": 1.5, "rep": 2}},
}

const RESEARCH_ORDER := ["lesson_plans", "small_groups", "peer_tutoring",
	"honors_track", "master_teachers", "garden_club", "comfy_corners",
	"cafeteria_menu", "energy_retrofit", "campus_wifi", "open_house",
	"scholarships", "sports_program", "arts_festival", "alumni_network",
	"endowment", "brightwood_brand", "research_grants", "academy_charter",
	"hall_of_fame"]

## Endless projects: each repeat raises the cost but keeps stacking a small
## permanent bonus, so insight always has somewhere to go.
const REPEATABLES := {
	"teaching_grant": {"name": "Teaching Grant", "branch": "Legacy",
		"insight": 18, "insight_step": 12, "money": 500, "money_step": 400,
		"desc": "+4% learning for every grant.",
		"mods": {"learning": 1.04}},
	"campus_grant": {"name": "Campus Grant", "branch": "Legacy",
		"insight": 18, "insight_step": 12, "money": 600, "money_step": 400,
		"desc": "+5% income for every grant.",
		"mods": {"income": 1.05}},
	"alumni_grant": {"name": "Alumni Fund", "branch": "Legacy",
		"insight": 22, "insight_step": 14, "money": 700, "money_step": 500,
		"desc": "+10% offline earnings and +5% graduation gifts per level.",
		"mods": {"offline": 1.1, "grad": 1.05}},
	"reputation_campaign": {"name": "Reputation Campaign", "branch": "Legacy",
		"insight": 20, "insight_step": 12, "money": 800, "money_step": 600,
		"desc": "+1 reputation every day per level.",
		"mods": {"rep": 1}},
}

const REPEATABLE_ORDER := ["teaching_grant", "campus_grant", "alumni_grant",
	"reputation_campaign"]

## Milestone chain. Each completed goal pays money, insight and sometimes
## reputation. `check` types are evaluated in School.milestone_reached().
const MILESTONES := [
	{"id": "first_garden", "text": "Build a Garden",
		"hint": "Open BUILD and place a garden.", "check": {"type": "built", "id": "garden", "n": 1},
		"money": 100, "insight": 1},
	{"id": "first_upgrade", "text": "Upgrade any facility",
		"hint": "Tap a building, then Upgrade.", "check": {"type": "level", "n": 2},
		"money": 120, "insight": 1},
	{"id": "rep_18", "text": "Reach 18 reputation",
		"hint": "Build, upgrade and host events.", "check": {"type": "rep", "n": 18},
		"money": 150, "insight": 2},
	{"id": "first_festival", "text": "Host the School Festival",
		"hint": "Festivals arrive every few days.", "check": {"type": "stat", "key": "festivals", "n": 1},
		"money": 200, "insight": 2},
	{"id": "six_students", "text": "Enrol 6 students",
		"hint": "Enrolment grows with reputation.", "check": {"type": "students", "n": 6},
		"money": 180, "insight": 2},
	{"id": "cafeteria", "text": "Build a Cafeteria",
		"hint": "Unlocks at 10 reputation.", "check": {"type": "built", "id": "cafeteria", "n": 1},
		"money": 220, "insight": 3},
	{"id": "academics_30", "text": "Reach 30 average academics",
		"hint": "Classrooms, libraries and teachers help.", "check": {"type": "academics", "n": 30},
		"money": 250, "insight": 3},
	{"id": "first_alumni", "text": "Graduate your first student",
		"hint": "Students graduate at the end of a term.", "check": {"type": "alumni", "n": 1},
		"money": 300, "insight": 4},
	{"id": "research_3", "text": "Finish 3 research projects",
		"hint": "Open RESEARCH and spend insight.", "check": {"type": "research", "n": 3},
		"money": 250, "insight": 3},
	{"id": "rep_40", "text": "Reach 40 reputation",
		"hint": "A bigger campus draws a bigger town.", "check": {"type": "rep", "n": 40},
		"money": 350, "insight": 4},
	{"id": "playground", "text": "Build a Playground",
		"hint": "Unlocks at 22 reputation.", "check": {"type": "built", "id": "playground", "n": 1},
		"money": 300, "insight": 3},
	{"id": "academics_45", "text": "Reach 45 average academics",
		"hint": "A library makes study time count.", "check": {"type": "academics", "n": 45},
		"money": 400, "insight": 5},
	{"id": "alumni_5", "text": "Graduate 5 students",
		"hint": "Keep classes full and skills high.", "check": {"type": "alumni", "n": 5},
		"money": 450, "insight": 5},
	{"id": "research_7", "text": "Finish 7 research projects",
		"hint": "Research compounds over the years.", "check": {"type": "research", "n": 7},
		"money": 400, "insight": 5},
	{"id": "library", "text": "Build a Library",
		"hint": "Unlocks at 30 reputation.", "check": {"type": "built", "id": "library", "n": 1},
		"money": 420, "insight": 5},
	{"id": "rep_70", "text": "Reach 90 reputation",
		"hint": "The county is watching now.", "check": {"type": "rep", "n": 90},
		"money": 500, "insight": 6},
	{"id": "laboratory", "text": "Build a Laboratory",
		"hint": "Unlocks at 45 reputation.", "check": {"type": "built", "id": "laboratory", "n": 1},
		"money": 500, "insight": 6},
	{"id": "academics_60", "text": "Reach 60 average academics",
		"hint": "Honors students lift the whole school.", "check": {"type": "academics", "n": 60},
		"money": 600, "insight": 7},
	{"id": "alumni_10", "text": "Graduate 10 students",
		"hint": "A decade of proud alumni.", "check": {"type": "alumni", "n": 10},
		"money": 650, "insight": 7},
	{"id": "gym", "text": "Build the Gymnasium",
		"hint": "Unlocks at 70 reputation.", "check": {"type": "built", "id": "gym", "n": 1},
		"money": 600, "insight": 7},
	{"id": "research_12", "text": "Finish 12 research projects",
		"hint": "Nearly a full curriculum.", "check": {"type": "research", "n": 12},
		"money": 700, "insight": 8},
	{"id": "rank_4", "text": "Earn 4 campus stars",
		"hint": "Reputation, alumni and research all count.", "check": {"type": "rank", "n": 4},
		"money": 800, "insight": 8},
	{"id": "rank_5", "text": "Earn 5 campus stars",
		"hint": "Brightwood at its finest.", "check": {"type": "rank", "n": 5},
		"money": 1000, "insight": 10},
	{"id": "alumni_25", "text": "Graduate 25 students",
		"hint": "A legacy built on generations.", "check": {"type": "alumni", "n": 25},
		"money": 1200, "insight": 12},
]

## Random decisions. Every few days one becomes available; the player picks an
## option and the effects are applied immediately. `min_day` gates early ones.
const CHOICES := {
	"film_crew": {"title": "Film Crew at the Gate", "min_day": 4, "weight": 1.0,
		"body": "A production company wants to shoot a teen drama on campus. The fee is generous, but the trailers will block the paths.",
		"options": [
			{"label": "Allow the shoot", "money": 420, "rep": -2, "fun": 4,
				"result": "The crew pays well and the students loved the cameras."},
			{"label": "Ask for a donation", "money": 180, "rep": 1,
				"result": "They compromise on a smaller shoot and everyone is happy."},
			{"label": "Decline politely", "rep": 2,
				"result": "The campus stays calm and focused."},
		]},
	"roof_leak": {"title": "A Leak in the Roof", "min_day": 6, "weight": 1.0,
		"body": "A storm has opened a leak above the hallway. The ceiling is starting to stain.",
		"options": [
			{"label": "Repair it properly", "money": -200, "rep": 2,
				"result": "A proper repair. No more buckets in the hall."},
			{"label": "Patch it for now", "money": -60, "fun": -8,
				"result": "It holds for now, but the dripping is distracting."},
			{"label": "Ignore it", "rep": -3, "fun": -15,
				"result": "The stain spreads, and so do the complaints."},
		]},
	"guest_lecturer": {"title": "A Visiting Professor", "min_day": 8, "weight": 1.0,
		"body": "A retired professor offers a week of guest lectures, for a modest honorarium.",
		"options": [
			{"label": "Pay the honorarium", "money": -120, "insight": 6, "academics": 3,
				"result": "Her lectures spark a dozen new ideas."},
			{"label": "Decline", "rep": 1,
				"result": "You keep the budget tidy."},
		]},
	"talent_scout": {"title": "Talent Scout", "min_day": 10, "weight": 1.0,
		"body": "A regional scout wants to watch your classes and may offer scholarships to exceptional students.",
		"options": [
			{"label": "Open the doors", "money": 200, "rep": 4,
				"result": "The scout is impressed and leaves a grant."},
			{"label": "Charge an observation fee", "money": 400, "rep": -1,
				"result": "The fee is paid, though the scout seems unimpressed."},
		]},
	"bake_sale": {"title": "Charity Bake Sale", "min_day": 8, "weight": 0.9,
		"body": "The parents' association wants to run a bake sale for new playground equipment.",
		"options": [
			{"label": "Sponsor the ingredients", "money": -80, "rep": 3, "fun": 6,
				"result": "The sale is a hit and the playground fund grows."},
			{"label": "Let them run it alone", "money": 90, "rep": 1,
				"result": "A small share of the takings comes to the school."},
		]},
	"rival_school": {"title": "Rival School Challenge", "min_day": 12, "weight": 1.0,
		"body": "Northgate Academy challenges Brightwood to a friendly academic and athletic contest.",
		"options": [
			{"label": "Accept the challenge", "athletics": 3, "academics": 2, "rep": 3, "fun": 8,
				"result": "A hard-fought contest, and a great day out."},
			{"label": "Forfeit", "rep": -2, "fun": -4,
				"result": "Northgate celebrates. Your students grumble."},
		]},
	"naming_rights": {"title": "Naming Rights Offer", "min_day": 16, "weight": 1.0,
		"body": "A local business offers a large sum to put its name on the gymnasium.",
		"options": [
			{"label": "Accept the offer", "money": 600, "rep": -2,
				"result": "The gym now carries a very large logo."},
			{"label": "Decline", "rep": 3,
				"result": "Brightwood keeps its own name."},
		]},
	"science_fair": {"title": "Science Fair", "min_day": 14, "weight": 0.9,
		"body": "The science department wants funding for a district science fair.",
		"options": [
			{"label": "Fund the fair", "money": -100, "insight": 8, "creativity": 2,
				"result": "Three projects qualify for the regional finals."},
			{"label": "Skip this year", "rep": -1,
				"result": "The lab stays quiet."},
		]},
	"storm": {"title": "Storm Warning", "min_day": 18, "weight": 0.9,
		"body": "A heavy storm is coming in. The buses can leave early, or the school can stay open.",
		"options": [
			{"label": "Send everyone home", "money": -120, "fun": -4, "rep": 2,
				"result": "Safe and sensible. Parents appreciate the call."},
			{"label": "Stay open", "rep": -2, "energy": -10,
				"result": "Classes continue, but everyone arrives home soaked."},
		]},
	"alumni_gift": {"title": "An Alumnus Returns", "min_day": 20, "weight": 1.0,
		"body": "A former student, now a successful engineer, wants to give something back.",
		"options": [
			{"label": "Accept a cash gift", "money": 450, "rep": 1,
				"result": "A generous cheque and a warm speech."},
			{"label": "Ask for a lab upgrade", "money": -50, "insight": 7, "creativity": 3,
				"result": "New equipment arrives within the week."},
		]},
	"inspection": {"title": "Surprise Inspection", "min_day": 22, "weight": 0.8,
		"body": "The district inspector arrives without warning. The records are mostly in order.",
		"options": [
			{"label": "Give a full tour", "money": -150, "rep": 5,
				"result": "The inspector leaves impressed by the campus."},
			{"label": "Keep it brief", "rep": 1,
				"result": "A routine visit. Nothing to report."},
		]},
	"field_trip": {"title": "Field Trip Opportunity", "min_day": 16, "weight": 0.9,
		"body": "The museum offers a discounted field trip, but the buses are not cheap.",
		"options": [
			{"label": "Book the trip", "money": -180, "fun": 14, "academics": 2, "rep": 2,
				"result": "A memorable day among the exhibits."},
			{"label": "Stay on campus", "fun": -3,
				"result": "A normal school day."},
		]},
}

const CHOICE_ORDER := ["film_crew", "roof_leak", "guest_lecturer", "talent_scout",
	"bake_sale", "rival_school", "science_fair", "field_trip", "naming_rights",
	"storm", "alumni_gift", "inspection"]


static func research_def(id: String) -> Dictionary:
	return RESEARCH.get(id, {})


static func milestone_count() -> int:
	return MILESTONES.size()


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
