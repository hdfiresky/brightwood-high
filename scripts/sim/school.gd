class_name School
extends RefCounted
## Deterministic school simulation. No nodes, no rendering, so it can run
## headless in tests and at high speed for offline earnings.

signal income_pulse(amount: float)

const DAY_START := 7 * 60
const DAY_END := 22 * 60
const DAY_MINUTES := DAY_END - DAY_START
const DAY_SECONDS := 240.0
const TUITION_RATE := 0.22
const PASSIVE_RATE := 0.5

var tiles: PackedByteArray
var blocked: PackedByteArray
var facilities: Array = []
var students: Array = []
var teachers: Array = []
var props: Array = []
var tuition_pool: float = 0.0

var money: float = 700.0
var day: int = 1
var clock: float = DAY_START
var rep: int = 8
var next_id: int = 1
var total_earned: float = 0.0
var event_bonus: int = 0
var rng := RandomNumberGenerator.new()

var log_entries: Array = []
var last_event: Dictionary = {}
var tutorial_step: int = 0
var sound_on: bool = true
var sim_time: float = 0.0

# Long-game progression
var insight: float = 0.0
var researched: Array = []
var research_counts: Dictionary = {}
var alumni: int = 0
var legacy: int = 0
var milestones_done: int = 0
var pending_choice: Dictionary = {}
var seen_choices: Array = []
var next_choice_day: int = 4
var contract: Dictionary = {}
var next_contract_day: int = 3
var last_term_report: Dictionary = {}
var notices: Array = []
var stats: Dictionary = {"festivals": 0, "graduates": 0, "exams": 0, "sports": 0}
var _mods: Dictionary = {}


func _init(seed_value: int = 20261207) -> void:
	rng.seed = seed_value
	tiles = PackedByteArray()
	tiles.resize(GameContent.GRID * GameContent.GRID)
	blocked = PackedByteArray()
	blocked.resize(GameContent.GRID * GameContent.GRID)
	_seed_starting_state()


# --------------------------------------------------------------------- setup
func _make_campus() -> void:
	for i in tiles.size():
		tiles[i] = GameContent.TILE_GRASS
		blocked[i] = 0
	# quiet pond in the north-east
	for y in range(2, 5):
		for x in range(19, 22):
			tiles[_idx(x, y)] = GameContent.TILE_WATER
	# central plaza
	for y in range(10, 14):
		for x in range(10, 14):
			tiles[_idx(x, y)] = GameContent.TILE_PLAZA
	# main ring path
	for x in range(4, 20):
		tiles[_idx(x, 5)] = GameContent.TILE_PATH
		tiles[_idx(x, 18)] = GameContent.TILE_PATH
	for y in range(5, 19):
		tiles[_idx(4, y)] = GameContent.TILE_PATH
		tiles[_idx(19, y)] = GameContent.TILE_PATH
	# connectors from the plaza
	for y in range(5, 10):
		tiles[_idx(12, y)] = GameContent.TILE_PATH
	for y in range(14, 19):
		tiles[_idx(12, y)] = GameContent.TILE_PATH
	for x in range(4, 10):
		tiles[_idx(x, 12)] = GameContent.TILE_PATH
	for x in range(14, 20):
		tiles[_idx(x, 12)] = GameContent.TILE_PATH
	# entrance road
	for i in range(3):
		tiles[_idx(19 + i, 21)] = GameContent.TILE_PATH
		tiles[_idx(21, 18 + i)] = GameContent.TILE_PATH
	# flower soil beds along the south path
	for x in range(6, 11):
		tiles[_idx(x, 20)] = GameContent.TILE_SOIL
	for x in range(14, 18):
		tiles[_idx(x, 20)] = GameContent.TILE_SOIL
	# decorative tree line (props are non-blocking scenery)
	var tree_spots: Array[Vector2i] = [Vector2i(1, 3), Vector2i(2, 8), Vector2i(1, 21),
		Vector2i(8, 2), Vector2i(14, 2), Vector2i(22, 9), Vector2i(22, 15),
		Vector2i(2, 15), Vector2i(6, 22), Vector2i(11, 22), Vector2i(17, 22),
		Vector2i(22, 21), Vector2i(3, 11), Vector2i(16, 3)]
	for spot in tree_spots:
		props.append({"kind": _tree_kind(spot), "x": spot.x, "y": spot.y})


func _tree_kind(spot: Vector2i) -> String:
	var kinds := ["tree_oak", "tree_pine", "tree_blossom"]
	return kinds[(spot.x + spot.y) % kinds.size()]


func _seed_starting_state() -> void:
	money = 700.0
	day = 1
	clock = DAY_START
	rep = 8
	event_bonus = 0
	total_earned = 0.0
	sim_time = 0.0
	insight = 0.0
	researched.clear()
	research_counts.clear()
	alumni = 0
	milestones_done = 0
	pending_choice = {}
	seen_choices.clear()
	next_choice_day = 4
	contract = {}
	next_contract_day = 3
	last_term_report = {}
	notices.clear()
	stats = {"festivals": 0, "graduates": 0, "exams": 0, "sports": 0}
	_mods = {}
	facilities.clear()
	students.clear()
	teachers.clear()
	props.clear()
	_make_campus()
	for i in blocked.size():
		blocked[i] = 0
	add_facility("classroom", 7, 7)
	add_facility("office", 13, 7)
	for i in 4:
		add_student(i)
	# The opening cohort is part-way through school so the first graduation
	# arrives within the first couple of terms instead of a year away.
	var opening := [[4, 45.0], [4, 30.0], [3, 35.0], [2, 20.0]]
	for i in mini(opening.size(), students.size()):
		students[i].grade = opening[i][0]
		students[i].credits = opening[i][1]
	add_teacher()
	# small decorative props on the plaza
	props.append({"kind": "fountain", "x": 10, "y": 10})
	props.append({"kind": "bench", "x": 13, "y": 12})
	props.append({"kind": "bench", "x": 11, "y": 13})
	props.append({"kind": "lamp", "x": 13, "y": 10})
	props.append({"kind": "lamp", "x": 10, "y": 13})
	# flowers in the soil beds along the south walk
	for spot in [Vector2i(7, 20), Vector2i(8, 20), Vector2i(15, 20), Vector2i(16, 20)]:
		props.append({"kind": "flower_bed", "x": spot.x, "y": spot.y})
	props.append({"kind": "bush_flowers", "x": 6, "y": 21})
	props.append({"kind": "bush", "x": 10, "y": 20})
	props.append({"kind": "vending", "x": 15, "y": 8})
	_recompute_mods()
	# Legacy bonuses carry across fresh campuses.
	if legacy > 0:
		money += 250.0 * legacy
		insight += 5.0 * legacy
	add_log("Welcome to Brightwood High!")


func add_log(text: String) -> void:
	log_entries.append({"day": day, "text": text})
	if log_entries.size() > 40:
		log_entries.pop_front()


func _notice(text: String) -> void:
	notices.append(text)
	if notices.size() > 16:
		notices.pop_front()


# ----------------------------------------------------------------- modifiers
func _recompute_mods() -> void:
	_mods = {
		"learning": 1.0, "class": 1.0, "needs": 1.0, "fun": 1.0,
		"income": 1.0, "passive": 1.0, "offline": 1.0, "grad": 1.0,
		"academics": 1.0, "athletics": 1.0, "creativity": 1.0, "social": 1.0,
		"rep": 0.0, "cap": 0, "enroll": 0.0, "aura": 0.0, "insight": 0.0,
	}
	# Each legacy run makes the next campus a little stronger.
	if legacy > 0:
		_mods.learning *= 1.0 + 0.10 * float(legacy)
		_mods.income *= 1.0 + 0.15 * float(legacy)
	for id in researched:
		var node: Dictionary = GameContent.RESEARCH.get(id, {})
		for key in node.get("mods", {}):
			var value: float = float(node.mods[key])
			if key in ["rep", "cap", "enroll", "aura", "insight"]:
				_mods[key] = float(_mods.get(key, 0.0)) + value
			else:
				_mods[key] = float(_mods.get(key, 1.0)) * value
	for id in research_counts:
		var node2: Dictionary = GameContent.REPEATABLES.get(id, {})
		var count := int(research_counts[id])
		if count <= 0:
			continue
		for key in node2.get("mods", {}):
			var value2: float = float(node2.mods[key])
			if key in ["rep", "cap", "enroll", "aura", "insight"]:
				_mods[key] = float(_mods.get(key, 0.0)) + value2 * float(count)
			else:
				_mods[key] = float(_mods.get(key, 1.0)) * pow(value2, float(count))


func mod(key: String, fallback: float = 1.0) -> float:
	return float(_mods.get(key, fallback))


func research_level(id: String) -> bool:
	return researched.has(id)


func skill_name(skill: String) -> String:
	return str(GameContent.SKILL_NAMES.get(skill, skill.capitalize()))


# --------------------------------------------------------------------- helpers
func _idx(x: int, y: int) -> int:
	return y * GameContent.GRID + x


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < GameContent.GRID and y < GameContent.GRID


func tile_at(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return GameContent.TILE_WATER
	return tiles[_idx(x, y)]


func walkable(x: int, y: int) -> bool:
	if not in_bounds(x, y):
		return false
	if blocked[_idx(x, y)] == 1:
		return false
	return tiles[_idx(x, y)] != GameContent.TILE_WATER


func facility_of_type(type: String) -> Array:
	var out: Array = []
	for f in facilities:
		if f.type == type:
			out.append(f)
	return out


func facility_by_id(fid: int) -> Dictionary:
	for f in facilities:
		if f.id == fid:
			return f
	return {}


func occupants_of(fid: int) -> int:
	var n := 0
	for s in students:
		if s.target_facility == fid and (s.state == "walk" or s.state == "use"):
			n += 1
	return n


func facility_at_tile(x: int, y: int) -> Dictionary:
	for f in facilities:
		if x >= f.gx and y >= f.gy and x < f.gx + f.w and y < f.gy + f.h:
			return f
	return {}


func entrance_of(f: Dictionary) -> Vector2i:
	var ex: int = f.gx + f.w
	var ey: int = f.gy + f.h
	if in_bounds(ex, ey) and walkable(ex, ey):
		return Vector2i(ex, ey)
	# search along the outside of the footprint for the closest walkable tile
	var best := Vector2i(-1, -1)
	var best_d := 9999.0
	for oy in range(-1, f.h + 2):
		for ox in range(-1, f.w + 2):
			if ox >= 0 and oy >= 0 and ox < f.w and oy < f.h:
				continue
			var tx: int = f.gx + ox
			var ty: int = f.gy + oy
			if not walkable(tx, ty):
				continue
			var d := absf(ox - f.w) + absf(oy - f.h)
			if d < best_d:
				best_d = d
				best = Vector2i(tx, ty)
	return best


func interior_tile(f: Dictionary) -> Vector2i:
	for attempt in 12:
		var tx: int = f.gx + rng.randi_range(0, f.w - 1)
		var ty: int = f.gy + rng.randi_range(0, f.h - 1)
		if walkable(tx, ty):
			return Vector2i(tx, ty)
	return entrance_of(f)


func students_avg_academics() -> float:
	if students.is_empty():
		return 0.0
	var sum := 0.0
	for s in students:
		sum += s.skills.academics
	return sum / students.size()


func students_avg_happiness() -> float:
	if students.is_empty():
		return 0.0
	var sum := 0.0
	for s in students:
		sum += _happiness(s)
	return sum / students.size()


func _happiness(s: Dictionary) -> float:
	return clampf((s.needs.energy + s.needs.hunger + s.needs.fun) / 3.0, 0.0, 100.0)


func student_by_id(sid: int) -> Dictionary:
	for s in students:
		if s.id == sid:
			return s
	return {}


func teacher_by_id(tid: int) -> Dictionary:
	for t in teachers:
		if t.id == tid:
			return t
	return {}


func student_count_cap() -> int:
	return clampi(4 + int(rep / 8) + int(mod("cap", 0.0)), 4, 28)


# --------------------------------------------------------------------- creation
func add_student(seed_index: int = -1) -> Dictionary:
	if students.size() >= 28:
		return {}
	var idx := students.size() if seed_index < 0 else seed_index
	var trait_key: String = GameContent.TRAIT_KEYS[idx % GameContent.TRAIT_KEYS.size()]
	var variant_list: Array = GameContent.TRAIT_VARIANT[trait_key]
	var variant: int = variant_list[idx % variant_list.size()]
	var gate := Vector2i(21, 21)
	var start := Vector2(gate.x + 0.5, gate.y + 0.5)
	if not walkable(gate.x, gate.y):
		start = Vector2(20.5, 20.5)
	var bonus := mod("enroll", 0.0)
	var s := {
		"id": next_id,
		"name": GameContent.make_student_name(idx),
		"variant": variant,
		"trait": trait_key,
		"x": start.x, "y": start.y,
		"path": [], "state": "idle", "timer": rng.randf_range(0.5, 2.5),
		"target_facility": 0, "activity": "", "dir": "down",
		"moving": false, "anim": 0.0, "speed": rng.randf_range(2.0, 2.5),
		"skills": {"academics": rng.randf_range(4, 12) + bonus,
			"athletics": rng.randf_range(4, 12) + bonus,
			"creativity": rng.randf_range(4, 12) + bonus,
			"social": rng.randf_range(4, 12) + bonus},
		"needs": {"energy": rng.randf_range(70, 95), "hunger": rng.randf_range(60, 90),
			"fun": rng.randf_range(60, 90)},
		"friendships": {},
		"bubble": "", "bubble_t": 0.0,
		"cooldown": 0.0,
		"arrived": false,
		"grade": 1, "credits": 0.0, "enrolled_day": day,
		"attended": 0, "classes": 0, "goals_done": 0,
		"goal": {}, "goal_done": false, "mentored_day": 0,
	}
	next_id += 1
	students.append(s)
	_assign_goal(s)
	return s


func add_teacher(specialty: String = "") -> Dictionary:
	var idx := teachers.size()
	var skills := ["academics", "athletics", "creativity", "social"]
	var spec: String = specialty if skills.has(specialty) else skills[idx % skills.size()]
	var t := {
		"id": next_id,
		"name": GameContent.TEACHER_NAMES[idx % GameContent.TEACHER_NAMES.size()],
		"variant": idx % 3,
		"x": 12.5, "y": 12.5, "path": [], "state": "idle", "timer": 1.0,
		"target_facility": 0, "dir": "down", "moving": false, "anim": 0.0,
		"speed": 1.9, "room": 0,
		"specialty": spec, "level": 1, "xp": 0.0,
		"salary": 40 + 15 * idx,
	}
	next_id += 1
	teachers.append(t)
	return t


func add_facility(type: String, gx: int, gy: int, level: int = 1) -> Dictionary:
	if not GameContent.FACILITIES.has(type):
		return {}
	var def: Dictionary = GameContent.FACILITIES[type]
	var size: int = def.size
	var f := {
		"id": next_id, "type": type, "gx": gx, "gy": gy, "w": size, "h": size,
		"level": level,
	}
	next_id += 1
	facilities.append(f)
	# building footprints block walking; open facilities stay walkable
	var is_open: bool = def.open
	if not is_open:
		for y in range(gy, gy + size):
			for x in range(gx, gx + size):
				if in_bounds(x, y):
					blocked[_idx(x, y)] = 1
	return f


# ------------------------------------------------------------------- building
func placement_error(type: String, gx: int, gy: int) -> String:
	if not GameContent.FACILITIES.has(type):
		return "Unknown facility"
	var def: Dictionary = GameContent.FACILITIES[type]
	if rep < int(def.unlock):
		return "Reputation %d required" % int(def.unlock)
	if money < float(def.cost):
		return "Not enough funds"
	var size: int = def.size
	for y in range(gy, gy + size):
		for x in range(gx, gx + size):
			if not in_bounds(x, y):
				return "Outside campus"
			var t := tile_at(x, y)
			if t == GameContent.TILE_WATER:
				return "Can't build on water"
			if t == GameContent.TILE_PLAZA:
				return "Keep the plaza open"
			if blocked[_idx(x, y)] == 1:
				return "Space is taken"
	for f in facilities:
		if gx < f.gx + f.w and gx + size > f.gx and gy < f.gy + f.h and gy + size > f.gy:
			return "Space is taken"
	return ""


func can_build(type: String, gx: int, gy: int) -> bool:
	return placement_error(type, gx, gy) == ""


func build(type: String, gx: int, gy: int) -> Dictionary:
	var err := placement_error(type, gx, gy)
	if err != "":
		return {"ok": false, "error": err}
	var def: Dictionary = GameContent.FACILITIES[type]
	money -= float(def.cost)
	var f := add_facility(type, gx, gy)
	rep += 1
	add_log("Built a %s." % def.name)
	evaluate_milestones()
	return {"ok": true, "facility": f}


func upgrade_cost(f: Dictionary) -> int:
	var def: Dictionary = GameContent.FACILITIES[f.type]
	return int(float(def.upgrade_base) * (1.0 + 0.75 * (f.level - 1)))


func upgrade(fid: int) -> Dictionary:
	var f := facility_by_id(fid)
	if f.is_empty():
		return {"ok": false, "error": "Missing facility"}
	var def: Dictionary = GameContent.FACILITIES[f.type]
	if f.level >= int(def.max_level):
		return {"ok": false, "error": "Already at max level"}
	var cost := upgrade_cost(f)
	if money < cost:
		return {"ok": false, "error": "Not enough funds"}
	money -= cost
	f.level += 1
	rep += 1
	add_log("%s upgraded to level %d." % [def.name, f.level])
	evaluate_milestones()
	return {"ok": true}


func sell(fid: int) -> Dictionary:
	var f := facility_by_id(fid)
	if f.is_empty():
		return {"ok": false}
	var def: Dictionary = GameContent.FACILITIES[f.type]
	var refund := int(float(def.cost) * 0.5 * (1.0 + 0.75 * (f.level - 1)))
	money += refund
	facilities.erase(f)
	for y in range(f.gy, f.gy + f.h):
		for x in range(f.gx, f.gx + f.w):
			if in_bounds(x, y):
				blocked[_idx(x, y)] = 0
	add_log("Removed a %s." % def.name)
	return {"ok": true, "refund": refund}


# ------------------------------------------------------------------ research
func research_error(id: String) -> String:
	if not GameContent.RESEARCH.has(id):
		return "Unknown project"
	if researched.has(id):
		return "Already researched"
	var node: Dictionary = GameContent.RESEARCH[id]
	for req in node.get("requires", []):
		if not researched.has(req):
			return "Requires %s" % str(GameContent.RESEARCH[req].name)
	if insight < float(node.cost):
		return "Need %d insight" % int(node.cost)
	if money < float(node.get("money", 0)):
		return "Not enough funds"
	return ""


func can_research(id: String) -> bool:
	return research_error(id) == ""


func research(id: String) -> Dictionary:
	var err := research_error(id)
	if err != "":
		return {"ok": false, "error": err}
	var node: Dictionary = GameContent.RESEARCH[id]
	insight -= float(node.cost)
	money -= float(node.get("money", 0))
	researched.append(id)
	_recompute_mods()
	rep += 1
	add_log("Research complete: %s." % str(node.name))
	_notice("Research complete: %s" % str(node.name))
	evaluate_milestones()
	return {"ok": true, "node": node}


func repeatable_level(id: String) -> int:
	return int(research_counts.get(id, 0))


func research_total() -> int:
	var total := researched.size()
	for id in research_counts:
		total += int(research_counts[id])
	return total


func repeatable_cost(id: String) -> Dictionary:
	var node: Dictionary = GameContent.REPEATABLES.get(id, {})
	var level := repeatable_level(id)
	return {
		"insight": int(node.get("insight", 0)) + int(node.get("insight_step", 0)) * level,
		"money": int(node.get("money", 0)) + int(node.get("money_step", 0)) * level,
	}


func repeatable_error(id: String) -> String:
	if not GameContent.REPEATABLES.has(id):
		return "Unknown grant"
	var cost := repeatable_cost(id)
	if insight < float(cost.insight):
		return "Need %d insight" % int(cost.insight)
	if money < float(cost.money):
		return "Not enough funds"
	return ""


func research_repeatable(id: String) -> Dictionary:
	var err := repeatable_error(id)
	if err != "":
		return {"ok": false, "error": err}
	var cost := repeatable_cost(id)
	var node: Dictionary = GameContent.REPEATABLES[id]
	insight -= float(cost.insight)
	money -= float(cost.money)
	research_counts[id] = repeatable_level(id) + 1
	_recompute_mods()
	add_log("Grant secured: %s level %d." % [str(node.name), repeatable_level(id)])
	_notice("%s level %d secured." % [str(node.name), repeatable_level(id)])
	return {"ok": true, "level": repeatable_level(id)}


# ----------------------------------------------------------------- contracts
func total_facility_levels() -> int:
	var total := 0
	for f in facilities:
		total += int(f.level)
	return total


func _contract_value(kind: String) -> float:
	match kind:
		"earn":
			return total_earned
		"students":
			return float(students.size())
		"academics":
			return students_avg_academics()
		"rep":
			return float(rep)
		"research":
			return float(researched.size())
		"build":
			return float(facilities.size())
		"levels":
			return float(total_facility_levels())
		"festival":
			return float(stats.get("festivals", 0))
	return 0.0


func _new_contract() -> void:
	if not contract.is_empty():
		return
	var options: Array = []
	options.append({"kind": "earn", "target": total_earned + 300.0 + float(rep) * 5.0})
	options.append({"kind": "rep", "target": float(rep + 10)})
	options.append({"kind": "academics", "target": students_avg_academics() + 4.0})
	options.append({"kind": "research", "target": float(researched.size() + 1)})
	options.append({"kind": "build", "target": float(facilities.size() + 1)})
	options.append({"kind": "levels", "target": float(total_facility_levels() + 2)})
	if students.size() < student_count_cap():
		options.append({"kind": "students", "target": float(students.size() + 2)})
	if day >= 8:
		options.append({"kind": "festival", "target": float(stats.get("festivals", 0) + 1)})
	var pick: Dictionary = options[rng.randi_range(0, options.size() - 1)]
	var reward_money := 250.0 + float(rep) * 6.0
	var reward_insight := 4 + int(rep / 20.0)
	contract = {
		"kind": pick.kind, "target": pick.target,
		"deadline": day + 6, "money": reward_money,
		"insight": reward_insight, "rep": 3,
	}
	_notice("Board request: %s by day %d." % [
		contract_text(), int(contract.deadline)])


func contract_text() -> String:
	if contract.is_empty():
		return "No board request right now."
	var kind := str(contract.get("kind", ""))
	var target: float = float(contract.get("target", 0.0))
	match kind:
		"earn":
			return "Reach %s total earnings" % UIKit.money(float(target))
		"students":
			return "Enrol %d students" % int(target)
		"academics":
			return "Reach %d average academics" % int(target)
		"rep":
			return "Reach %d reputation" % int(target)
		"research":
			return "Finish %d research projects" % int(target)
		"build":
			return "Have %d facilities on campus" % int(target)
		"levels":
			return "Have %d total facility levels" % int(target)
		"festival":
			return "Host %d school festivals" % int(target)
	return "Board request"


func contract_progress_text() -> String:
	if contract.is_empty():
		return ""
	var kind := str(contract.get("kind", ""))
	var current := _contract_value(kind)
	var target := float(contract.get("target", 0.0))
	if kind == "earn":
		return "%s / %s earned" % [UIKit.money(current), UIKit.money(target)]
	return "%d / %d" % [int(current), int(target)]


func _check_contract() -> void:
	if contract.is_empty():
		if day >= next_contract_day:
			_new_contract()
		return
	var kind := str(contract.get("kind", ""))
	if _contract_value(kind) >= float(contract.get("target", 0.0)):
		money += float(contract.get("money", 0))
		insight += float(contract.get("insight", 0))
		rep += int(contract.get("rep", 0))
		stats.contracts = int(stats.get("contracts", 0)) + 1
		_notice("Board request complete! +%s, +%d insight." % [
			UIKit.money(float(contract.get("money", 0))), int(contract.get("insight", 0))])
		add_log("Completed a board request: %s." % contract_text())
		contract = {}
		next_contract_day = day + 1
	elif day > int(contract.get("deadline", 0)):
		_notice("Board request expired.")
		contract = {}
		next_contract_day = day + 2


# --------------------------------------------------------------------- staff
func teacher_salary_total() -> int:
	var total := 0
	for t in teachers:
		total += int(t.salary)
	return total


func hire_cost() -> int:
	return 300 + 200 * teachers.size()


func hire_teacher() -> Dictionary:
	if teachers.size() >= 6:
		return {"ok": false, "error": "The staff room is full"}
	var cost := hire_cost()
	if money < float(cost):
		return {"ok": false, "error": "Not enough funds"}
	money -= float(cost)
	var t := add_teacher()
	rep = maxi(0, rep)
	add_log("Hired %s (%s)." % [t.name, skill_name(t.specialty)])
	_notice("Hired %s, a %s specialist." % [t.name, skill_name(t.specialty)])
	return {"ok": true, "teacher": t}


func fire_teacher(tid: int) -> Dictionary:
	if teachers.size() <= 1:
		return {"ok": false, "error": "You need at least one teacher"}
	var t := teacher_by_id(tid)
	if t.is_empty():
		return {"ok": false, "error": "Missing teacher"}
	teachers.erase(t)
	rep = maxi(0, rep - 1)
	add_log("%s left the school." % t.name)
	return {"ok": true}


func mentor_student(sid: int) -> Dictionary:
	var s := student_by_id(sid)
	if s.is_empty():
		return {"ok": false, "error": "Missing student"}
	if int(s.get("mentored_day", 0)) == day:
		return {"ok": false, "error": "Already mentored today"}
	var cost := 75.0
	if money < cost:
		return {"ok": false, "error": "Not enough funds"}
	money -= cost
	s.mentored_day = day
	s.skills.academics = minf(100.0, float(s.skills.academics) + 1.5)
	s.skills.social = minf(100.0, float(s.skills.social) + 1.0)
	s.needs.fun = minf(100.0, float(s.needs.fun) + 8.0)
	s.needs.energy = minf(100.0, float(s.needs.energy) + 5.0)
	add_log("You spent time mentoring %s." % s.name)
	_notice("%s feels encouraged. +academics, +mood" % s.name)
	return {"ok": true}


func teacher_class_bonus() -> float:
	var bonus := 1.0
	for t in teachers:
		bonus += 0.05 + 0.02 * (int(t.level) - 1)
	return bonus * (1.0 + mod("aura", 0.0))


func teacher_specialty_bonus(skill: String) -> float:
	var bonus := 0.0
	for t in teachers:
		if t.specialty == skill:
			bonus += 0.04 * float(t.level)
	return bonus


# ------------------------------------------------------------ student goals
func _assign_goal(s: Dictionary) -> void:
	var kinds := ["academics", "athletics", "creativity", "social", "friends",
		"joy", "attend"]
	var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	var done := int(s.get("goals_done", 0))
	var target := 0
	var desc := ""
	if kind == "friends":
		target = mini(1 + int(done / 2), 4)
		desc = "Make %d friendships" % target
	elif kind == "joy":
		target = 80
		desc = "Feel truly happy (80+)"
	elif kind == "attend":
		target = int(s.get("classes", 0)) + 10 + 4 * done
		desc = "Attend %d more classes" % (target - int(s.get("classes", 0)))
	else:
		target = int(minf(95.0, 16.0 + 6.0 * float(done) + rng.randf_range(0.0, 6.0)))
		desc = "Reach %d %s" % [target, skill_name(kind)]
	s.goal = {
		"kind": kind, "target": target, "desc": desc, "done": false,
		"reward_money": 50 + 15 * done + int(target / 2),
		"reward_insight": 1 + int(done / 3),
	}
	s.goal_wait = 0


func _goal_met(s: Dictionary) -> bool:
	var g: Dictionary = s.get("goal", {})
	if g.is_empty() or bool(g.get("done", false)):
		return false
	var kind := str(g.get("kind", ""))
	var target := float(g.get("target", 0))
	if kind == "friends":
		var n := 0
		for key in s.friendships:
			if float(s.friendships[key]) >= 20.0:
				n += 1
		return float(n) >= target
	if kind == "joy":
		return _happiness(s) >= target
	if kind == "attend":
		return float(s.get("classes", 0)) >= target
	return float(s.skills.get(kind, 0.0)) >= target


func _check_student_goals() -> void:
	for s in students:
		if int(s.get("goal_wait", 0)) > 0:
			s.goal_wait = int(s.goal_wait) - 1
			if int(s.goal_wait) <= 0:
				_assign_goal(s)
			continue
		if _goal_met(s):
			var g: Dictionary = s.goal
			g.done = true
			s.goals_done = int(s.get("goals_done", 0)) + 1
			money += float(g.get("reward_money", 0))
			insight += float(g.get("reward_insight", 0))
			_notice("%s: %s  (+%s, +%d insight)" % [s.name, str(g.desc),
				UIKit.money(float(g.get("reward_money", 0))),
				int(g.get("reward_insight", 0))])
			s.goal_wait = 2


# ----------------------------------------------------------------- milestones
func current_milestone() -> Dictionary:
	if milestones_done >= GameContent.MILESTONES.size():
		return {}
	return GameContent.MILESTONES[milestones_done]


func milestone_reached(m: Dictionary) -> bool:
	var c: Dictionary = m.get("check", {})
	var n := int(c.get("n", 0))
	match str(c.get("type", "")):
		"built":
			return facility_of_type(str(c.get("id", ""))).size() >= n
		"level":
			for f in facilities:
				if int(f.level) >= n:
					return true
			return false
		"rep":
			return rep >= n
		"students":
			return students.size() >= n
		"academics":
			return students_avg_academics() >= float(n)
		"alumni":
			return alumni >= n
		"research":
			return researched.size() >= n
		"rank":
			return campus_stars() >= n
		"stat":
			return int(stats.get(str(c.get("key", "")), 0)) >= n
		"earned":
			return total_earned >= float(n)
		"day":
			return day >= n
	return false


func milestone_progress_text(m: Dictionary) -> String:
	var c: Dictionary = m.get("check", {})
	var n := int(c.get("n", 0))
	match str(c.get("type", "")):
		"built":
			return "%d / %d built" % [facility_of_type(str(c.get("id", ""))).size(), n]
		"level":
			var best := 0
			for f in facilities:
				best = maxi(best, int(f.level))
			return "Best facility: level %d / %d" % [best, n]
		"rep":
			return "Reputation %d / %d" % [rep, n]
		"students":
			return "%d / %d students" % [students.size(), n]
		"academics":
			return "Average academics %d / %d" % [int(students_avg_academics()), n]
		"alumni":
			return "%d / %d alumni" % [alumni, n]
		"research":
			return "%d / %d projects" % [researched.size(), n]
		"rank":
			return "%d / %d stars" % [campus_stars(), n]
		"stat":
			return "%d / %d" % [int(stats.get(str(c.get("key", "")), 0)), n]
		"earned":
			return "%s / %s earned" % [UIKit.money(total_earned), UIKit.money(float(n))]
		"day":
			return "Day %d / %d" % [day, n]
	return "In progress"


func evaluate_milestones() -> Array:
	var completed: Array = []
	var guard := 0
	while milestones_done < GameContent.MILESTONES.size() and guard < 12:
		guard += 1
		var m: Dictionary = GameContent.MILESTONES[milestones_done]
		if not milestone_reached(m):
			break
		milestones_done += 1
		money += float(m.get("money", 0))
		insight += float(m.get("insight", 0))
		add_log("Milestone: %s." % str(m.text))
		_notice("Goal complete: %s" % str(m.text))
		completed.append(m)
	return completed


# ---------------------------------------------------------------- rank/legacy
func rank_score() -> float:
	return rep * 0.5 + facilities.size() * 2.0 + students_avg_academics() * 0.3 \
		+ alumni * 3.0 + researched.size() * 1.5


func campus_stars() -> int:
	var score := rank_score()
	var stars := 1
	for i in range(1, GameContent.RANK_THRESHOLDS.size()):
		if score >= float(GameContent.RANK_THRESHOLDS[i]):
			stars = i + 1
	return stars


func next_star_score() -> float:
	var stars := campus_stars()
	if stars >= GameContent.RANK_THRESHOLDS.size():
		return float(GameContent.RANK_THRESHOLDS[-1])
	return float(GameContent.RANK_THRESHOLDS[stars])


func can_prestige() -> bool:
	return campus_stars() >= GameContent.RANK_THRESHOLDS.size()


func prestige() -> Dictionary:
	if not can_prestige():
		return {"ok": false, "error": "Earn 5 campus stars first"}
	legacy += 1
	var old_alumni := alumni
	_seed_starting_state()
	add_log("Legacy %d: a new campus rises on old foundations." % legacy)
	_notice("Prestige! Legacy %d. Alumni from the old campus: %d." % [legacy, old_alumni])
	return {"ok": true, "legacy": legacy, "alumni": old_alumni}


# --------------------------------------------------------------------- terms
func term_index() -> int:
	return (day - 1) / GameContent.TERM_DAYS + 1


func year_index() -> int:
	return (term_index() - 1) / GameContent.TERMS_PER_YEAR + 1


func term_in_year() -> int:
	return (term_index() - 1) % GameContent.TERMS_PER_YEAR + 1


func term_label() -> String:
	return "Y%d T%d" % [year_index(), term_in_year()]


func _end_term() -> void:
	var graduates: Array = []
	var total_credit := 0.0
	for s in students:
		var gain := 30.0 + float(s.skills.academics) * 0.8 \
			+ minf(15.0, float(s.get("attended", 0)) * 0.4)
		s.credits = float(s.credits) + gain
		total_credit += gain
		s.attended = 0
		while float(s.credits) >= GameContent.GRADUATE_CREDITS:
			if int(s.grade) < 4:
				s.grade = int(s.grade) + 1
				s.credits = float(s.credits) - GameContent.GRADUATE_CREDITS
			else:
				graduates.append(s)
				break
	for s in graduates:
		students.erase(s)
		alumni += 1
		stats.graduates = int(stats.get("graduates", 0)) + 1
		var gift := (150.0 + float(s.skills.academics) * 3.0) * mod("grad", 1.0)
		money += gift
		total_earned += gift
		insight += 3.0
		rep += 4
		add_log("%s graduated! The alumni fund grows." % s.name)
		_notice("%s graduated with %d academics. +%s" % [s.name,
			int(s.skills.academics), UIKit.money(gift)])
	# Teachers improve a little every term they teach.
	for t in teachers:
		t.xp = float(t.xp) + 25.0 + float(students.size())
		while float(t.xp) >= 100.0 * float(t.level) and int(t.level) < 5:
			t.xp = float(t.xp) - 100.0 * float(t.level)
			t.level = int(t.level) + 1
			t.salary = int(t.salary) + 10
			_notice("%s reached teacher level %d." % [t.name, int(t.level)])
	last_term_report = {
		"key": term_index(),
		"term": term_in_year(), "year": year_index(),
		"graduates": graduates.size(),
		"credit": int(total_credit),
		"students": students.size(),
		"alumni": alumni,
	}
	evaluate_milestones()


# ------------------------------------------------------------------- choices
func _maybe_choice() -> void:
	if not pending_choice.is_empty():
		return
	if day < next_choice_day:
		return
	var pool: Array = []
	var total := 0.0
	for id in GameContent.CHOICE_ORDER:
		if seen_choices.has(id):
			continue
		var c: Dictionary = GameContent.CHOICES[id]
		if day < int(c.get("min_day", 0)):
			continue
		pool.append(id)
		total += float(c.get("weight", 1.0))
	if pool.is_empty():
		seen_choices.clear()
		next_choice_day = day + 6
		return
	var roll := rng.randf() * total
	var pick := str(pool[0])
	for id in pool:
		roll -= float(GameContent.CHOICES[id].get("weight", 1.0))
		if roll <= 0.0:
			pick = id
			break
	var c2: Dictionary = GameContent.CHOICES[pick]
	pending_choice = {
		"id": pick, "title": c2.title, "body": c2.body,
		"options": c2.options,
	}
	next_choice_day = day + rng.randi_range(6, 9)
	seen_choices.append(pick)


func choice_option_available(index: int) -> bool:
	if pending_choice.is_empty():
		return false
	var options: Array = pending_choice.get("options", [])
	if index < 0 or index >= options.size():
		return false
	var cost := float(options[index].get("money", 0))
	return cost >= 0.0 or money >= -cost


func resolve_choice(index: int) -> Dictionary:
	if pending_choice.is_empty():
		return {"ok": false, "error": "No decision is waiting"}
	var options: Array = pending_choice.get("options", [])
	if index < 0 or index >= options.size():
		return {"ok": false, "error": "Unknown option"}
	if not choice_option_available(index):
		return {"ok": false, "error": "Not enough funds"}
	var option: Dictionary = options[index]
	money += float(option.get("money", 0))
	rep = maxi(0, rep + int(option.get("rep", 0)))
	insight += float(option.get("insight", 0))
	for s in students:
		for key in ["academics", "athletics", "creativity", "social"]:
			if option.has(key):
				s.skills[key] = minf(100.0, float(s.skills[key]) + float(option[key]))
		for key in ["fun", "energy", "hunger"]:
			if option.has(key):
				s.needs[key] = clampf(float(s.needs[key]) + float(option[key]), 0.0, 100.0)
	if bool(option.get("add_student", false)):
		add_student(students.size())
	var result := str(option.get("result", ""))
	add_log("%s - %s" % [str(pending_choice.get("title", "Decision")), result])
	pending_choice = {}
	evaluate_milestones()
	return {"ok": true, "result": result}


# --------------------------------------------------------------------- phases
func phase() -> String:
	var m := clock
	if m < 8 * 60:
		return "arrive"
	if m < 12 * 60:
		return "class"
	if m < 13 * 60:
		return "lunch"
	if m < 15 * 60 + 30:
		return "class"
	if m < 17 * 60:
		return "club"
	if m < 18 * 60:
		return "dinner"
	if m < 21 * 60:
		return "free"
	return "evening"


func clock_text() -> String:
	var m := int(clock) % (24 * 60)
	return "%02d:%02d" % [m / 60, m % 60]


# ------------------------------------------------------------------- movement
func find_path(start: Vector2i, goal: Vector2i) -> Array:
	if start == goal:
		return []
	if not walkable(goal.x, goal.y):
		return []
	var open: Array = [start]
	var came: Dictionary = {}
	var gscore: Dictionary = {start: 0.0}
	var fscore: Dictionary = {start: _h(start, goal)}
	var closed: Dictionary = {}
	var guard := 0
	while not open.is_empty():
		guard += 1
		if guard > 4000:
			break
		var best_i := 0
		var best_f: float = float(fscore.get(open[0], 99999.0))
		for i in range(1, open.size()):
			var fi: float = float(fscore.get(open[i], 99999.0))
			if fi < best_f:
				best_f = fi
				best_i = i
		var current: Vector2i = open[best_i]
		if current == goal:
			return _reconstruct(came, current)
		open.remove_at(best_i)
		closed[current] = true
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb: Vector2i = current + n
			if not walkable(nb.x, nb.y) or closed.has(nb):
				continue
			var tentative: float = float(gscore.get(current, 0.0)) + 1.0
			if tentative < float(gscore.get(nb, 99999.0)):
				came[nb] = current
				gscore[nb] = tentative
				fscore[nb] = tentative + _h(nb, goal)
				if not open.has(nb):
					open.append(nb)
	return []


func _h(a: Vector2i, b: Vector2i) -> float:
	return absf(a.x - b.x) + absf(a.y - b.y)


func _reconstruct(came: Dictionary, current: Vector2i) -> Array:
	var path: Array = [current]
	while came.has(current):
		current = came[current]
		path.push_front(current)
	path.pop_front()
	return path


# ---------------------------------------------------------------------- ticks
func tick(dt_real: float, speed: float) -> void:
	if dt_real <= 0.0 or speed <= 0.0:
		return
	var sim_dt := dt_real * speed
	sim_time += sim_dt
	var game_minutes := sim_dt * (DAY_MINUTES / DAY_SECONDS)
	clock += game_minutes
	var guard := 0
	while clock >= DAY_END and guard < 4:
		guard += 1
		clock -= DAY_MINUTES
		_new_day()
	if clock < DAY_START:
		clock = DAY_START
	for s in students:
		_tick_student(s, sim_dt)
	for t in teachers:
		_tick_teacher(t, sim_dt)
	_tick_economy(sim_dt, dt_real)


func _new_day() -> void:
	day += 1
	var avg_acad := students_avg_academics()
	rep += 1 + int(avg_acad / 50.0) + int(mod("rep", 0.0))
	insight += 1.0 + avg_acad / 35.0 + mod("insight", 0.0)
	money -= float(teacher_salary_total())
	# Term boundaries are the rhythm of the school year.
	if (day - 1) % GameContent.TERM_DAYS == 0:
		_end_term()
	var ev: String = GameContent.unlock_for_day(day)
	if ev != "":
		_trigger_event(ev)
	# enrollment grows with reputation
	if students.size() < student_count_cap() and rng.randf() < 0.8:
		add_student(students.size())
	_check_student_goals()
	evaluate_milestones()
	_check_contract()
	_maybe_choice()


func _trigger_event(ev: String) -> void:
	var e: Dictionary = GameContent.EVENTS[ev]
	rep += int(e.get("rep", 0))
	event_bonus += int(e.get("rep", 0))
	money += float(e.get("money", 0))
	last_event = {"type": ev, "day": day, "name": e.name, "desc": e.desc, "icon": e.icon}
	if ev == "festival":
		stats.festivals = int(stats.get("festivals", 0)) + 1
	elif ev == "exam":
		stats.exams = int(stats.get("exams", 0)) + 1
	elif ev == "sports":
		stats.sports = int(stats.get("sports", 0)) + 1
	if ev == "graduation":
		var graduates: Array = []
		for s in students:
			if s.skills.academics >= 55.0 and graduates.size() < 3:
				graduates.append(s)
		for s in graduates:
			students.erase(s)
			alumni += 1
			stats.graduates = int(stats.get("graduates", 0)) + 1
			add_log("%s graduated with honors!" % s.name)
			_notice("%s graduated with honors." % s.name)
		if graduates.is_empty():
			add_log("Graduation day - no one quite ready, but the school celebrates!")
		else:
			rep += 2 * graduates.size()
			insight += 2.0 * graduates.size()
	else:
		for s in students:
			if e.has("academics"):
				s.skills.academics = minf(100.0, s.skills.academics + float(e.academics))
			if e.has("athletics"):
				s.skills.athletics = minf(100.0, s.skills.athletics + float(e.athletics))
			if e.has("fun"):
				s.needs.fun = minf(100.0, s.needs.fun + float(e.fun))
	add_log("%s: %s" % [e.name, e.desc])


func _tick_student(s: Dictionary, sim_dt: float) -> void:
	s.timer -= sim_dt
	s.bubble_t = maxf(0.0, s.bubble_t - sim_dt)
	s.cooldown = maxf(0.0, s.cooldown - sim_dt)
	# needs drift
	var nd := mod("needs", 1.0)
	s.needs.hunger = clampf(s.needs.hunger - 0.9 * nd * sim_dt, 0.0, 100.0)
	s.needs.energy = clampf(s.needs.energy - 0.35 * nd * sim_dt, 0.0, 100.0)
	s.needs.fun = clampf(s.needs.fun - 0.55 * nd * sim_dt, 0.0, 100.0)
	if s.state == "walk":
		_move_student(s, sim_dt)
	elif s.state == "use":
		_learning_tick(s, sim_dt)
		if s.timer <= 0.0:
			_finish_use(s)
	else:
		if s.timer <= 0.0:
			_choose_next(s)


func _move_student(s: Dictionary, sim_dt: float) -> void:
	if s.path.is_empty():
		_arrive(s)
		return
	var target: Vector2i = s.path[0]
	var tx := target.x + 0.5
	var ty := target.y + 0.5
	var dx: float = tx - float(s.x)
	var dy: float = ty - float(s.y)
	var dist: float = sqrt(dx * dx + dy * dy)
	var step: float = float(s.speed) * sim_dt
	s.moving = true
	if dist <= step or dist < 0.001:
		s.x = tx
		s.y = ty
		s.path.pop_front()
		if s.path.is_empty():
			_arrive(s)
	else:
		s.x += dx / dist * step
		s.y += dy / dist * step
		s.anim += sim_dt * 7.0
		s.dir = _dir_for(dx, dy)


func _dir_for(dx: float, dy: float) -> String:
	var sx := dx - dy
	var sy := dx + dy
	if absf(sx) > absf(sy):
		return "left" if sx < 0 else "right"
	return "up" if sy < 0 else "down"


func _arrive(s: Dictionary) -> void:
	s.moving = false
	if s.target_facility == 0:
		s.state = "idle"
		s.timer = rng.randf_range(1.0, 2.5)
		return
	var f := facility_by_id(s.target_facility)
	if f.is_empty():
		s.target_facility = 0
		s.state = "idle"
		s.timer = 1.0
		return
	s.state = "use"
	s.arrived = true
	s.timer = rng.randf_range(5.0, 10.0)
	s.bubble = _emote_for(s.activity)
	s.bubble_t = 3.0
	var fun_mul := mod("fun", 1.0)
	if s.activity == "class":
		s.attended = int(s.get("attended", 0)) + 1
		s.classes = int(s.get("classes", 0)) + 1
	# open facilities reward a little extra social time
	if s.activity == "eat":
		s.needs.hunger = minf(100.0, s.needs.hunger + 55.0)
	elif s.activity == "play" or s.activity == "sport":
		s.needs.fun = minf(100.0, s.needs.fun + 35.0 * fun_mul)
	elif s.activity == "relax":
		s.needs.energy = minf(100.0, s.needs.energy + 25.0)
		s.needs.fun = minf(100.0, s.needs.fun + 15.0 * fun_mul)
	elif s.activity == "club":
		s.needs.fun = minf(100.0, s.needs.fun + 25.0 * fun_mul)
	_meet_friends(s, f)


func _learning_tick(s: Dictionary, sim_dt: float) -> void:
	var f := facility_by_id(s.target_facility)
	if f.is_empty():
		return
	var def: Dictionary = GameContent.FACILITIES[f.type]
	var skill: String = def.skill
	var trait_info: Dictionary = GameContent.TRAITS[s.trait]
	var bias: float = 1.0 + float(trait_info.get(skill, 0.0))
	var level_bonus: float = 1.0 + 0.18 * (float(f.level) - 1.0)
	var rate: float = 0.030 * bias * level_bonus * mod("learning", 1.0)
	rate *= mod(skill, 1.0)
	rate *= 1.0 + teacher_specialty_bonus(skill)
	if s.activity == "class":
		rate *= teacher_class_bonus() * mod("class", 1.0)
	s.skills[skill] = minf(100.0, s.skills[skill] + rate * sim_dt)
	# class also improves a second skill a little
	if skill != "academics":
		s.skills.academics = minf(100.0, s.skills.academics + rate * 0.25 * sim_dt)
	if s.needs.fun < 20.0:
		s.skills[skill] = maxf(0.0, s.skills[skill] - 0.02 * sim_dt)


func _finish_use(s: Dictionary) -> void:
	s.state = "idle"
	s.target_facility = 0
	s.activity = ""
	s.arrived = false
	s.timer = rng.randf_range(0.8, 2.2)
	s.cooldown = rng.randf_range(2.0, 5.0)
	s.moving = false


func _choose_next(s: Dictionary) -> void:
	if s.cooldown > 0.0:
		s.timer = 0.5
		return
	var want := _wanted_activity(s)
	var f := _pick_facility(want, s)
	if f.is_empty():
		# fall back to a stroll on the paths
		var target := _wander_target(s)
		if target.x >= 0:
			var p := find_path(Vector2i(int(s.x), int(s.y)), target)
			if not p.is_empty():
				s.path = p
				s.state = "walk"
				s.target_facility = 0
				s.activity = "walk"
				return
		s.timer = rng.randf_range(1.5, 3.0)
		return
	s.target_facility = f.id
	s.state = "walk"
	s.activity = want
	s.path = _path_to_facility(s, f)
	if s.path.is_empty():
		# already there or unreachable
		s.x = float(f.gx) + 0.5
		s.y = float(f.gy) + 0.5
		_arrive(s)


func _wanted_activity(s: Dictionary) -> String:
	if s.needs.hunger < 35.0 and not facility_of_type("cafeteria").is_empty():
		return "eat"
	if s.needs.energy < 22.0:
		return "relax"
	var ph := phase()
	match ph:
		"class":
			return "class"
		"lunch":
			return "eat"
		"dinner":
			return "eat"
		"club":
			var options := ["club", "play", "sport"]
			return options[rng.randi_range(0, options.size() - 1)]
		"arrive":
			return "relax" if rng.randf() < 0.6 else "play"
		"evening":
			return "relax"
		_:
			var options := ["study", "play", "relax", "club"]
			var trait_info: Dictionary = GameContent.TRAITS[s.trait]
			if float(trait_info.get("academics", 0.0)) > 0.1:
				return "study"
			if float(trait_info.get("athletics", 0.0)) > 0.1:
				return "play"
			if float(trait_info.get("creativity", 0.0)) > 0.1:
				return "club"
			return options[rng.randi_range(0, options.size() - 1)]


func _pick_facility(activity: String, s: Dictionary) -> Dictionary:
	var candidates: Array = []
	for f in facilities:
		var def: Dictionary = GameContent.FACILITIES[f.type]
		if not def.tags.has(activity):
			continue
		if not def.open and occupants_of(f.id) >= int(def.capacity):
			continue
		if def.open and occupants_of(f.id) >= int(def.capacity) + 2:
			continue
		candidates.append(f)
	if candidates.is_empty():
		if activity == "class":
			# class has no alternative; wait outside
			return {}
		return {}
	# prefer higher level, then the least crowded
	candidates.sort_custom(func(a, b):
		if a.level != b.level:
			return a.level > b.level
		return occupants_of(a.id) < occupants_of(b.id)
	)
	return candidates[0]


func _path_to_facility(s: Dictionary, f: Dictionary) -> Array:
	var def: Dictionary = GameContent.FACILITIES[f.type]
	var start := Vector2i(int(floor(s.x)), int(floor(s.y)))
	if def.open:
		var target := interior_tile(f)
		return find_path(start, target)
	return find_path(start, entrance_of(f))


func _wander_target(s: Dictionary) -> Vector2i:
	for attempt in 10:
		var tx := rng.randi_range(3, 20)
		var ty := rng.randi_range(3, 20)
		if not walkable(tx, ty):
			continue
		if facility_at_tile(tx, ty).size() > 0:
			continue
		var t := Vector2i(tx, ty)
		if _h(Vector2i(int(s.x), int(s.y)), t) < 2.0:
			continue
		var p := find_path(Vector2i(int(s.x), int(s.y)), t)
		if not p.is_empty():
			return t
	return Vector2i(-1, -1)


func _meet_friends(s: Dictionary, f: Dictionary) -> void:
	for other in students:
		if other.id == s.id:
			continue
		if other.target_facility == f.id and other.state == "use":
			var key := str(other.id)
			var current: float = float(s.friendships.get(key, 0.0))
			s.friendships[key] = minf(100.0, current + 4.0)
			var back := str(s.id)
			var other_current: float = float(other.friendships.get(back, 0.0))
			other.friendships[back] = minf(100.0, other_current + 4.0)
			s.needs.fun = minf(100.0, s.needs.fun + 6.0)
			other.needs.fun = minf(100.0, other.needs.fun + 6.0)
			if s.bubble_t <= 0.0:
				s.bubble = "heart"
				s.bubble_t = 2.5


func _emote_for(activity: String) -> String:
	match activity:
		"class", "study":
			return "book"
		"eat":
			return "apple"
		"club":
			return "note"
		"play", "sport":
			return "ball"
		"relax":
			return "sparkle"
		"admin":
			return "star"
	return "sparkle"


# ------------------------------------------------------------------- teachers
func _tick_teacher(t: Dictionary, sim_dt: float) -> void:
	t.timer -= sim_dt
	if phase() == "class" and not facility_of_type("classroom").is_empty():
		var room: Dictionary = facility_of_type("classroom")[0]
		t.target_facility = room.id
		t.state = "walk"
		var entrance := entrance_of(room)
		var start := Vector2i(int(floor(t.x)), int(floor(t.y)))
		if start != entrance:
			if t.path.is_empty():
				t.path = find_path(start, entrance)
			if not t.path.is_empty():
				var target: Vector2i = t.path[0]
				var dx: float = target.x + 0.5 - float(t.x)
				var dy: float = target.y + 0.5 - float(t.y)
				var dist: float = sqrt(dx * dx + dy * dy)
				var step: float = float(t.speed) * sim_dt
				if dist <= step:
					t.x = target.x + 0.5
					t.y = target.y + 0.5
					t.path.pop_front()
				else:
					t.x += dx / dist * step
					t.y += dy / dist * step
					t.anim += sim_dt * 7.0
					t.dir = _dir_for(dx, dy)
				t.moving = not t.path.is_empty()
	else:
		t.moving = false
		t.target_facility = 0


# -------------------------------------------------------------------- economy
func _tick_economy(sim_dt: float, _dt_real: float) -> void:
	var in_class := 0
	var acad_sum := 0.0
	for s in students:
		if s.state == "use" and s.activity == "class":
			in_class += 1
			acad_sum += s.skills.academics
	if in_class > 0:
		var avg := acad_sum / float(in_class)
		var teacher_bonus := 1.0 + 0.10 * teachers.size()
		var hours := sim_dt / 60.0 * (DAY_MINUTES / DAY_SECONDS)
		var gain := float(in_class) * 6.0 * hours * (1.0 + avg / 150.0) \
			* teacher_bonus * TUITION_RATE * mod("income", 1.0)
		money += gain
		total_earned += gain
		tuition_pool += gain
		if tuition_pool >= 5.0:
			income_pulse.emit(tuition_pool)
			tuition_pool = 0.0
	for f in facilities:
		var def: Dictionary = GameContent.FACILITIES[f.type]
		var passive: float = float(def.income) * float(f.level) * PASSIVE_RATE * sim_dt
		passive *= mod("passive", 1.0) * mod("income", 1.0)
		money += passive
		total_earned += passive


# ------------------------------------------------------------------ utilities
func current_objective() -> Dictionary:
	var m := current_milestone()
	if m.is_empty():
		if can_prestige():
			return {"text": "Found a legacy campus",
				"hint": "Begin again with permanent bonuses. The board keeps posting requests.",
				"progress": "Legacy %d" % legacy}
		return {"text": "Earn 5 campus stars",
			"hint": "Keep teaching, graduate students and finish grants.",
			"progress": "%d / 5 stars" % campus_stars()}
	return {"text": str(m.text), "hint": str(m.hint),
		"progress": milestone_progress_text(m)}


func advance_tutorial(step: int) -> void:
	if step == tutorial_step:
		tutorial_step += 1


func event_hint() -> String:
	if last_event.is_empty():
		return ""
	return "%s" % last_event.get("name", "")


# ---------------------------------------------------------------------- save
func to_dict() -> Dictionary:
	var facs: Array = []
	for f in facilities:
		facs.append({"id": f.id, "type": f.type, "gx": f.gx, "gy": f.gy, "level": f.level})
	var studs: Array = []
	for s in students:
		studs.append({
			"id": s.id, "name": s.name, "variant": s.variant, "trait": s.trait,
			"x": s.x, "y": s.y, "skills": s.skills.duplicate(), "needs": s.needs.duplicate(),
			"friendships": s.friendships.duplicate(),
			"grade": s.grade, "credits": s.credits, "enrolled_day": s.enrolled_day,
			"attended": s.attended, "classes": s.classes, "goals_done": s.goals_done,
			"goal": s.goal.duplicate(), "goal_done": s.goal_done, "goal_wait": s.goal_wait,
			"mentored_day": s.mentored_day,
		})
	var teach: Array = []
	for t in teachers:
		teach.append({"id": t.id, "name": t.name, "variant": t.variant,
			"specialty": t.specialty, "level": t.level, "xp": t.xp, "salary": t.salary})
	return {
		"version": 2,
		"money": money, "day": day, "clock": clock, "rep": rep,
		"next_id": next_id, "total_earned": total_earned, "event_bonus": event_bonus,
		"facilities": facs, "students": studs, "teachers": teach,
		"tutorial_step": tutorial_step, "sound_on": sound_on,
		"last_event": last_event, "log": log_entries,
		"insight": insight, "researched": researched, "alumni": alumni,
		"research_counts": research_counts, "contract": contract,
		"next_contract_day": next_contract_day,
		"legacy": legacy, "milestones_done": milestones_done,
		"pending_choice": pending_choice, "seen_choices": seen_choices,
		"next_choice_day": next_choice_day, "stats": stats,
		"last_term_report": last_term_report,
	}


func load_dict(data: Dictionary) -> bool:
	if not data.has("facilities") or not data.has("students"):
		return false
	money = float(data.get("money", 700.0))
	day = int(data.get("day", 1))
	clock = float(data.get("clock", DAY_START))
	rep = int(data.get("rep", 8))
	next_id = int(data.get("next_id", 10))
	total_earned = float(data.get("total_earned", 0.0))
	event_bonus = int(data.get("event_bonus", 0))
	tutorial_step = int(data.get("tutorial_step", 0))
	sound_on = bool(data.get("sound_on", true))
	last_event = data.get("last_event", {})
	log_entries = data.get("log", [])
	insight = float(data.get("insight", 0.0))
	researched = data.get("researched", [])
	research_counts = data.get("research_counts", {})
	alumni = int(data.get("alumni", 0))
	legacy = int(data.get("legacy", 0))
	milestones_done = int(data.get("milestones_done", 0))
	pending_choice = data.get("pending_choice", {})
	seen_choices = data.get("seen_choices", [])
	next_choice_day = int(data.get("next_choice_day", 4))
	contract = data.get("contract", {})
	next_contract_day = int(data.get("next_contract_day", 3))
	stats = data.get("stats", {"festivals": 0, "graduates": 0, "exams": 0, "sports": 0})
	last_term_report = data.get("last_term_report", {})
	notices.clear()
	facilities.clear()
	students.clear()
	teachers.clear()
	for i in blocked.size():
		blocked[i] = 0
	for fd in data.get("facilities", []):
		var f := {
			"id": int(fd.id), "type": str(fd.type), "gx": int(fd.gx), "gy": int(fd.gy),
			"w": int(GameContent.FACILITIES[fd.type].size),
			"h": int(GameContent.FACILITIES[fd.type].size), "level": int(fd.level),
		}
		facilities.append(f)
		if not GameContent.FACILITIES[f.type].open:
			for y in range(f.gy, f.gy + f.h):
				for x in range(f.gx, f.gx + f.w):
					if in_bounds(x, y):
						blocked[_idx(x, y)] = 1
	for sd in data.get("students", []):
		var s := {
			"id": int(sd.id), "name": str(sd.name), "variant": int(sd.variant),
			"trait": str(sd.trait), "x": float(sd.x), "y": float(sd.y),
			"path": [], "state": "idle", "timer": rng.randf_range(0.5, 2.0),
			"target_facility": 0, "activity": "", "dir": "down", "moving": false,
			"anim": 0.0, "speed": rng.randf_range(2.0, 2.5),
			"skills": {"academics": float(sd.skills.academics),
				"athletics": float(sd.skills.athletics),
				"creativity": float(sd.skills.creativity),
				"social": float(sd.skills.social)},
			"needs": {"energy": float(sd.needs.energy), "hunger": float(sd.needs.hunger),
				"fun": float(sd.needs.fun)},
			"friendships": sd.get("friendships", {}),
			"bubble": "", "bubble_t": 0.0, "cooldown": 0.0, "arrived": false,
			"grade": int(sd.get("grade", 1)), "credits": float(sd.get("credits", 0.0)),
			"enrolled_day": int(sd.get("enrolled_day", day)),
			"attended": int(sd.get("attended", 0)), "classes": int(sd.get("classes", 0)),
			"goals_done": int(sd.get("goals_done", 0)),
			"goal": sd.get("goal", {}), "goal_done": bool(sd.get("goal_done", false)),
			"goal_wait": int(sd.get("goal_wait", 0)),
			"mentored_day": int(sd.get("mentored_day", 0)),
		}
		if s.goal.is_empty():
			_assign_goal(s)
		students.append(s)
	for td in data.get("teachers", []):
		var idx := teachers.size()
		var skills := ["academics", "athletics", "creativity", "social"]
		teachers.append({
			"id": int(td.id), "name": str(td.name), "variant": int(td.variant),
			"x": 12.5, "y": 12.5, "path": [], "state": "idle", "timer": 1.0,
			"target_facility": 0, "dir": "down", "moving": false, "anim": 0.0,
			"speed": 1.9, "room": 0,
			"specialty": str(td.get("specialty", skills[idx % skills.size()])),
			"level": int(td.get("level", 1)), "xp": float(td.get("xp", 0.0)),
			"salary": int(td.get("salary", 40 + 15 * idx)),
		})
	_recompute_mods()
	return true


func offline_earnings(seconds: float) -> Dictionary:
	var capped := clampf(seconds, 0.0, 4.0 * 3600.0)
	if capped < 30.0:
		return {"money": 0, "insight": 0, "seconds": capped}
	var per_sec := 0.03 * float(students.size()) + 0.006 * float(facilities.size())
	var amount := per_sec * capped * mod("offline", 1.0) * mod("income", 1.0)
	var knowledge := capped / 900.0 * (1.0 + mod("insight", 0.0))
	return {"money": int(amount), "insight": int(knowledge), "seconds": capped}
