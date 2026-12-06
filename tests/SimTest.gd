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
	var cost: int = s.upgrade_cost(built.facility)
	var up: Dictionary = s.upgrade(fid)
	check(up.get("ok", false) and s.money <= before - 160 - cost + 1, "upgrade succeeds and costs")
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

	print("== long run ==")
	var sim := School.new(424242)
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
	check(ms / 4000.0 < 3.0, "tick cost under 3 ms")

	print("== offline earnings ==")
	var off: Dictionary = sim.offline_earnings(3600.0)
	check(int(off.money) > 0, "one hour away earns money (%d)" % int(off.money))
	var none: Dictionary = sim.offline_earnings(5.0)
	check(int(none.money) == 0, "brief absences earn nothing")
