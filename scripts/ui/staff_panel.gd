class_name StaffPanel
extends SheetPanel
## Teaching staff: specialties, experience, salaries and hiring.


func _fill() -> void:
	set_heading("STAFF", "%d teachers  |  %s/day" % [school.teachers.size(),
		UIKit.money(float(school.teacher_salary_total()))])
	var summary := UIKit.label(
		"Teachers boost class learning. A specialist boosts their own subject. " +
		"They gain experience every term.", 7, Color(0.38, 0.34, 0.29))
	summary.custom_minimum_size = Vector2(540, 0)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(summary)

	var hire_cost: int = school.hire_cost()
	var hire := UIKit.button("Hire a teacher   %s" % UIKit.money(float(hire_cost)),
		"btn_gold", 7, UIKit.INK)
	hire.custom_minimum_size = Vector2(180, 24)
	hire.disabled = school.teachers.size() >= 6 or school.money < float(hire_cost)
	hire.pressed.connect(_on_hire)
	var hire_row := UIKit.hbox(8)
	hire_row.mouse_filter = Control.MOUSE_FILTER_STOP
	hire_row.add_child(hire)
	hire_row.add_child(UIKit.label("+5% class learning per teacher, more at higher levels.",
		7, Color(0.45, 0.4, 0.34)))
	_content.add_child(hire_row)

	_spacer(2)
	_section("YOUR FACULTY")
	for t in school.teachers:
		_content.add_child(_teacher_card(t))


func _teacher_card(t: Dictionary) -> Control:
	var card := UIKit.panel_container("panel_blue", 4.0)
	card.custom_minimum_size = Vector2(0, 48)
	var row := UIKit.hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(row)

	var left := UIKit.vbox(1)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left)
	var head := UIKit.hbox(6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(head)
	head.add_child(UIKit.label(str(t.name), 7, UIKit.INK))
	head.add_child(UIKit.label("Level %d  |  %s" % [int(t.level),
		school.skill_name(str(t.specialty))], 7, Color(0.56, 0.42, 0.16)))
	left.add_child(UIKit.label("Salary %s/day   |   Class bonus +%d%%" % [
		UIKit.money(float(t.salary)), int(round((0.05 + 0.02 * (int(t.level) - 1)) * 100.0))],
		7, Color(0.36, 0.33, 0.29)))
	var xp_needed := 100.0 * float(t.level)
	var xp := UIKit.label("Experience %d / %d" % [int(t.xp), int(xp_needed)], 7,
		Color(0.42, 0.38, 0.33))
	left.add_child(xp)
	left.add_child(_bar(float(t.xp) / xp_needed, 230, Color(0.3, 0.52, 0.72)))

	var fire := UIKit.button("Let go", "btn_red", 7, UIKit.INK)
	fire.custom_minimum_size = Vector2(66, 22)
	fire.disabled = school.teachers.size() <= 1
	fire.pressed.connect(_on_fire.bind(int(t.id)))
	row.add_child(fire)
	return card


func _on_hire() -> void:
	var result := GameState.try_hire_teacher()
	if result.get("ok", false):
		GameState.play_sfx("build")
	else:
		GameState.play_sfx("error")
		GameState.toast_requested.emit(str(result.get("error", "Could not hire.")))
	refresh()


func _on_fire(tid: int) -> void:
	var result := GameState.try_fire_teacher(tid)
	if result.get("ok", false):
		GameState.play_sfx("click")
	else:
		GameState.play_sfx("error")
		GameState.toast_requested.emit(str(result.get("error", "Could not let go.")))
	refresh()
