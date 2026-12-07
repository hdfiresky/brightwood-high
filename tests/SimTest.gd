extends Node
## Headless verification of the simulation: pathfinding, economy, building
## rules, save round-trip and long-run stability.

var failures := 0


func _ready() -> void:
	_run()
	await get_tree().process_frame
	if failures == 0:
		print("SIMTEST PASS")
		get_tree().quit(0)
	else:
		print("SIMTEST FAIL failures=%d" % failures)
		get_tree().quit(1)


func check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   %s" % label)
	else:
		failures += 1
		print("  FAIL %s" % label)


func _run() -> void:
	print("== world ==")
	var s := School.new(1234567)
	check(s.tiles.size() == 576, "24x24 tile grid")
	check(s.facilities.size() == 2, "starts with classroom and office")
	check(s.students.size() == 4, "four students enrolled")
	check(s.teachers.size() == 1, "one teacher on staff")
	var cls: Dictionary = s.facility_of_type("classroom")[0]
	var entrance: Vector2i = s.entrance_of(cls)
	print("  classroom entrance: %s" % str(entrance))
	check(s.walkable(entrance.x, entrance.y), "classroom entrance is walkable")
	var gate := Vector2i(21, 21)
	var path: Array = s.find_path(gate, entrance)
	print("  gate->classroom path length: %d" % path.size())
	check(path.size() > 0, "A* reaches the classroom")

	print("== building rules ==")
	check(s.placement_error("garden", 2, 18) == "", "grass is buildable")
	check(s.placement_error("garden", 20, 3) != "", "water rejects buildings")
	check(s.placement_error("garden", 12, 12) != "", "plaza is protected")
	check(s.placement_error("garden", 7, 7) != "", "occupied footprint rejected")
	var before: float = s.money
	var built: Dictionary = s.build("garden", 2, 18)
	check(built.get("ok", false), "garden built")
	check(s.money < before, "building costs funds")
	check(s.blocked[18 * 24 + 2] == 0, "open garden stays walkable")
	var fid: int = built.facility.id
	var before_up: float = s.money
	var cost: int = s.upgrade_cost(built.facility)
	var up: Dictionary = s.upgrade(fid)
	check(up.get("ok", false), "upgrade succeeds")
	check(absf(s.money - (before_up - float(cost) + 120.0)) < 1.0,
		"upgrade costs and pays the milestone")
	var sold: Dictionary = s.sell(fid)
	check(sold.get("ok", false), "facility can be removed")

	print("== classroom flow ==")
	var flow := School.new(99887)
	flow.clock = 9 * 60
	var saw_class := false
	for i in 800:
		flow.tick(0.1, 6.0)
		for st in flow.students:
			if st.state == "use" and st.activity == "class":
				saw_class = true
	check(saw_class, "students attend class")
	check(flow.money > 700.0, "tuition adds income (%.0f)" % flow.money)
	print("  money after 80s x6: %.0f" % flow.money)

	print("== save round trip ==")
	var data: Dictionary = flow.to_dict()
	var loaded := School.new(1)
	check(loaded.load_dict(data), "save loads")
	check(loaded.facilities.size() == flow.facilities.size(), "facilities restored")
	check(loaded.students.size() == flow.students.size(), "students restored")
	check(absf(loaded.money - flow.money) < 0.01, "money restored")
	check(absf(loaded.clock - flow.clock) < 0.01, "clock restored")
	check(int(data.version) == 2, "save format is version 2")

	print("== research tree ==")
	var r := School.new(777)
	r.money = 5000.0
	r.insight = 100.0
	check(r.research_error("small_groups") != "", "prerequisite is enforced")
	check(r.research("lesson_plans").get("ok", false), "first project completes")
	check(r.mod("learning") > 1.14, "learning modifier applied")
	check(r.research("small_groups").get("ok", false), "follow-up project completes")
	check(not r.research("lesson_plans").get("ok", false), "no duplicate research")
	check(r.insight < 100.0, "insight is spent")
	var grant: Dictionary = r.research_repeatable("teaching_grant")
	check(grant.get("ok", false), "repeatable grant can be bought")
	check(r.repeatable_level("teaching_grant") == 1, "grant level rises")
	var grant_cost: Dictionary = r.repeatable_cost("teaching_grant")
	check(int(grant_cost.insight) > 18, "grant cost escalates")

	print("== staff ==")
	var h := School.new(5150)
	h.money = 5000.0
	var staff0: int = h.teachers.size()
	var hire: Dictionary = h.hire_teacher()
	check(hire.get("ok", false), "teacher hired")
	check(h.teachers.size() == staff0 + 1, "staff grew")
	check(h.teacher_salary_total() > 0, "salaries are due")
	var last_teacher: Dictionary = h.teachers[h.teachers.size() - 1]
	check(h.fire_teacher(last_teacher.id).get("ok", false), "teacher can leave")

	print("== terms and graduation ==")
	var g := School.new(31337)
	var grad: Dictionary = g.students[0]
	grad.grade = 4
	grad.credits = 95.0
	var alumni_before: int = g.alumni
	var count_before: int = g.students.size()
	g._end_term()
	check(g.alumni >= alumni_before + 1, "grade 4 student graduates")
	check(g.students.size() <= count_before - 1, "graduate leaves the roster")
	check(int(g.last_term_report.get("graduates", 0)) >= 1, "term report recorded")
	check(g.term_label().begins_with("Y"), "term label available")

	print("== decisions ==")
	var c := School.new(4242)
	c.day = 20
	c.next_choice_day = 1
	c._maybe_choice()
	check(not c.pending_choice.is_empty(), "a decision appears")
	var logs_before: int = c.log_entries.size()
	var resolved: Dictionary = c.resolve_choice(0)
	check(resolved.get("ok", false), "decision resolves")
	check(c.pending_choice.is_empty(), "decision clears")
	check(c.log_entries.size() > logs_before, "decision is recorded")

	print("== board requests ==")
	var ct := School.new(707)
	ct.day = 10
	ct._new_contract()
	check(not ct.contract.is_empty(), "board posts a request")
	check(ct.contract_text() != "", "request has text")
	check(ct.contract_progress_text() != "", "request shows progress")

	print("== milestones and rank ==")
	var m := School.new(808)
	m.build("garden", 2, 18)
	check(m.milestones_done >= 1, "building completes a milestone")
	check(m.milestone_progress_text(m.current_milestone()).length() > 0, "progress text")
	var p := School.new(909)
	p.rep = 300
	p.alumni = 60
	p.researched = GameContent.RESEARCH_ORDER.duplicate()
	check(p.campus_stars() == 5, "five star campus reached")
	var legacy_before: int = p.legacy
	var prest: Dictionary = p.prestige()
	check(prest.get("ok", false), "prestige available at five stars")
	check(p.legacy == legacy_before + 1, "legacy increases")
	check(p.day == 1 and p.alumni == 0, "campus restarts")
	check(p.money > 700.0, "legacy grant applies")

	print("== long run ==")
	var sim := School.new(424242)
	sim.build("garden", 2, 18)
	var t0 := Time.get_ticks_usec()
	var days := 0
	var last_day := sim.day
	for i in 4000:
		sim.tick(0.1, 8.0)
		if sim.day != last_day:
			days += 1
			last_day = sim.day
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	print("  simulated %d days in %.1f ms (%.3f ms/tick)" % [days, ms, ms / 4000.0])
	check(days >= 10, "day cycle advances")
	check(sim.money > 700.0, "economy grows over time (%.0f)" % sim.money)
	check(sim.students.size() <= sim.student_count_cap(), "enrollment respects cap")
	check(sim.rep > 8, "reputation grows")
	check(not sim.last_event.is_empty(), "events fire")
	check(sim.alumni >= 1, "students graduate over time")
	check(sim.milestones_done >= 1, "milestones progress over time")
	check(ms / 4000.0 < 3.0, "tick cost under 3 ms")

	print("== offline earnings ==")
	var off: Dictionary = sim.offline_earnings(3600.0)
	check(int(off.money) > 0, "one hour away earns money (%d)" % int(off.money))
	check(int(off.get("insight", 0)) >= 0, "offline insight is reported")
	var none: Dictionary = sim.offline_earnings(5.0)
	check(int(none.money) == 0, "brief absences earn nothing")
