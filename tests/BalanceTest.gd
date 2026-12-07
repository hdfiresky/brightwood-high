extends Node
## Long-horizon pacing check: a simple greedy player builds, upgrades,
## researches and answers decisions. Prints the progression every ten days.

var _last_day := 0


func _ready() -> void:
	var s := School.new(20261207)
	_bot(s)
	var days := 150
	for i in days * 300:
		s.tick(0.1, 8.0)
		if s.day != _last_day:
			_last_day = s.day
			_bot(s)
			if s.day % 10 == 0:
				print("day %3d | rep %3d | $%7d | insight %3d | research %2d | alumni %2d | stars %d | milestones %2d | students %2d | acad %d" % [
					s.day, s.rep, int(s.money), int(s.insight), s.researched.size(),
					s.alumni, s.campus_stars(), s.milestones_done, s.students.size(),
					int(s.students_avg_academics())])
	print("final research %d/%d milestones %d/%d alumni %d stars %d" % [
		s.researched.size(), GameContent.RESEARCH_ORDER.size(), s.milestones_done,
		GameContent.MILESTONES.size(), s.alumni, s.campus_stars()])
	var data := s.to_dict()
	var loaded := School.new(1)
	print("save round trip: %s" % str(loaded.load_dict(data)))
	get_tree().quit(0)


func _bot(s: School) -> void:
	# Answer the waiting decision with the first affordable option.
	if not s.pending_choice.is_empty():
		var options: Array = s.pending_choice.get("options", [])
		for i in options.size():
			if s.choice_option_available(i):
				s.resolve_choice(i)
				break
	# Build the next affordable facility.
	for type in GameContent.FACILITY_ORDER:
		if s.money < float(GameContent.FACILITIES[type].cost) * 1.15:
			continue
		if s.facility_of_type(type).size() >= 2:
			continue
		var placed := false
		for gy in range(0, GameContent.GRID - int(GameContent.FACILITIES[type].size) + 1):
			for gx in range(0, GameContent.GRID - int(GameContent.FACILITIES[type].size) + 1):
				if s.can_build(type, gx, gy):
					s.build(type, gx, gy)
					placed = true
					break
			if placed:
				break
		if placed:
			break
	# Upgrade the cheapest facility when there is spare money.
	if s.money > 900.0:
		var best: Dictionary = {}
		var best_cost := 99999
		for f in s.facilities:
			if f.level >= int(GameContent.FACILITIES[f.type].max_level):
				continue
			var cost := s.upgrade_cost(f)
			if cost < best_cost and s.money > float(cost) * 1.4:
				best_cost = cost
				best = f
		if not best.is_empty():
			s.upgrade(best.id)
	# Spend insight on the cheapest available project.
	if not s.pending_choice.is_empty():
		return
	var candidates: Array = []
	for id in GameContent.RESEARCH_ORDER:
		if s.can_research(id):
			candidates.append(id)
	candidates.sort_custom(func(a, b):
		return int(GameContent.RESEARCH[a].cost) < int(GameContent.RESEARCH[b].cost))
	if not candidates.is_empty():
		s.research(str(candidates[0]))
	else:
		var grants: Array = []
		for id in GameContent.REPEATABLE_ORDER:
			if s.repeatable_error(id) == "":
				grants.append(id)
		grants.sort_custom(func(a, b):
			return int(s.repeatable_cost(a).insight) < int(s.repeatable_cost(b).insight))
		if not grants.is_empty():
			s.research_repeatable(str(grants[0]))
	# Add staff once the school is busy.
	if s.teachers.size() < 3 and s.money > 2500.0:
		s.hire_teacher()
