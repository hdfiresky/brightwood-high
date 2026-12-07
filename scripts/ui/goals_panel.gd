class_name GoalsPanel
extends SheetPanel
## Campus overview: stars, the milestone chain, long-term stats and prestige.

var _confirm_prestige := false


func open_panel(focus: int = 0) -> void:
	_confirm_prestige = false
	super.open_panel(focus)


func _fill() -> void:
	set_heading("CAMPUS", "Legacy %d" % school.legacy)
	_content.add_child(_rank_block())
	_spacer(2)
	_content.add_child(_milestone_block())
	_spacer(2)
	_content.add_child(_contract_block())
	_spacer(2)
	_content.add_child(_stats_block())
	_spacer(2)
	_content.add_child(_prestige_block())


func _rank_block() -> Control:
	var card := UIKit.panel_container("panel_gold", 4.0)
	card.custom_minimum_size = Vector2(0, 52)
	var row := UIKit.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(row)
	var stars := UIKit.hbox(2)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(stars)
	var earned: int = school.campus_stars()
	for i in 5:
		var icon := UIKit.ui_icon("star", 18)
		icon.modulate = Color(1, 0.84, 0.32) if i < earned else Color(0.55, 0.5, 0.42, 0.55)
		stars.add_child(icon)
	var v := UIKit.vbox(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	v.add_child(UIKit.label("Campus rank %d of 5" % earned, 7, UIKit.INK))
	var next_score := school.next_star_score()
	if earned >= 5:
		v.add_child(UIKit.label("Brightwood is a legendary academy.", 7,
			Color(0.42, 0.34, 0.16)))
	else:
		v.add_child(UIKit.label("%d / %d rank points to the next star" % [
			int(school.rank_score()), int(next_score)], 7, Color(0.42, 0.34, 0.16)))
		v.add_child(_bar(school.rank_score() / maxf(next_score, 1.0), 300,
			Color(0.78, 0.56, 0.12)))
	return card


func _milestone_block() -> Control:
	var card := UIKit.panel_container("panel_cream", 4.0)
	card.custom_minimum_size = Vector2(0, 0)
	var v := UIKit.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(v)
	var current: Dictionary = school.current_milestone()
	if current.is_empty():
		v.add_child(UIKit.label("All milestones complete.", 7, UIKit.INK))
		v.add_child(UIKit.label("Keep growing, or begin a legacy campus below.", 7,
			Color(0.42, 0.38, 0.32)))
		return card
	v.add_child(UIKit.label("CURRENT GOAL", 7, Color(0.6, 0.42, 0.14)))
	v.add_child(UIKit.label(str(current.text), 7, UIKit.INK))
	v.add_child(UIKit.label(str(current.hint), 7, Color(0.42, 0.38, 0.32)))
	var progress := UIKit.label(str(school.milestone_progress_text(current)), 7,
		Color(0.24, 0.42, 0.26))
	v.add_child(progress)
	v.add_child(UIKit.label("Reward: %s  +%d insight" % [
		UIKit.money(float(current.get("money", 0))), int(current.get("insight", 0))],
		7, Color(0.56, 0.42, 0.16)))
	_spacer(1)
	v.add_child(UIKit.label("UP NEXT", 7, Color(0.6, 0.42, 0.14)))
	for i in range(1, 4):
		var idx: int = school.milestones_done + i
		if idx >= GameContent.MILESTONES.size():
			break
		var m: Dictionary = GameContent.MILESTONES[idx]
		v.add_child(UIKit.label("| %s   (%s)" % [str(m.text),
			str(school.milestone_progress_text(m))], 7, Color(0.42, 0.38, 0.32)))
	return card


func _contract_block() -> Control:
	var card := UIKit.panel_container("panel_cream", 4.0)
	var v := UIKit.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(v)
	v.add_child(UIKit.label("BOARD REQUEST", 7, Color(0.6, 0.42, 0.14)))
	if school.contract.is_empty():
		v.add_child(UIKit.label(
			"No request right now. The board posts a new one every few days.",
			7, Color(0.42, 0.38, 0.32)))
		return card
	var days_left := int(school.contract.get("deadline", 0)) - school.day
	v.add_child(UIKit.label(str(school.contract_text()), 7, UIKit.INK))
	v.add_child(UIKit.label("%s    %d days left" % [school.contract_progress_text(),
		maxi(days_left, 0)], 7, Color(0.24, 0.42, 0.26)))
	v.add_child(UIKit.label("Reward: %s +%d insight +%d reputation" % [
		UIKit.money(float(school.contract.get("money", 0))),
		int(school.contract.get("insight", 0)), int(school.contract.get("rep", 0))],
		7, Color(0.56, 0.42, 0.16)))
	return card


func _stats_block() -> Control:
	var card := UIKit.panel_container("panel_blue", 4.0)
	var row := UIKit.hbox(18)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(row)
	row.add_child(_stat("REPUTATION", str(school.rep)))
	row.add_child(_stat("ACADEMICS", "%d" % int(school.students_avg_academics())))
	row.add_child(_stat("STUDENTS", "%d / %d" % [school.students.size(),
		school.student_count_cap()]))
	row.add_child(_stat("ALUMNI", str(school.alumni)))
	row.add_child(_stat("RESEARCH", "%d / %d" % [school.researched.size(),
		GameContent.RESEARCH_ORDER.size()]))
	row.add_child(_stat("SALARIES", "%s/day" % UIKit.money(float(
		school.teacher_salary_total()))))
	return card


func _stat(title: String, value: String) -> Control:
	var v := UIKit.vbox(1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UIKit.label(title, 7, Color(0.56, 0.42, 0.16)))
	v.add_child(UIKit.label(value, 7, UIKit.INK))
	return v


func _prestige_block() -> Control:
	var card := UIKit.panel_container("panel_cream", 4.0)
	var v := UIKit.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(v)
	v.add_child(UIKit.label("LEGACY", 7, Color(0.6, 0.42, 0.14)))
	if school.can_prestige():
		if _confirm_prestige:
			v.add_child(UIKit.label(
				"Found a new campus? Research, buildings and students reset, " +
				"but your legacy and its permanent bonuses remain.", 7, Color(0.36, 0.33, 0.29)))
			var row := UIKit.hbox(6)
			row.mouse_filter = Control.MOUSE_FILTER_STOP
			var yes := UIKit.button("Yes, begin again", "btn_red", 7, UIKit.INK)
			yes.custom_minimum_size = Vector2(120, 22)
			yes.pressed.connect(_on_prestige)
			row.add_child(yes)
			var no := UIKit.button("Keep playing", "btn_cream", 7, UIKit.INK)
			no.custom_minimum_size = Vector2(90, 22)
			no.pressed.connect(_cancel_prestige)
			row.add_child(no)
			v.add_child(row)
		else:
			v.add_child(UIKit.label(
				"Five stars! Found a legacy campus to start over with " +
				"+10% learning and +15% income per legacy.", 7, Color(0.36, 0.33, 0.29)))
			var b := UIKit.button("Found a legacy campus", "btn_green", 7, UIKit.INK)
			b.custom_minimum_size = Vector2(170, 24)
			b.pressed.connect(func(): _confirm_prestige = true; refresh())
			v.add_child(b)
	else:
		v.add_child(UIKit.label(
			"Reach five campus stars to found a legacy campus. Each legacy " +
			"makes the next school permanently stronger.", 7, Color(0.42, 0.38, 0.32)))
	return card


func _on_prestige() -> void:
	var result := GameState.try_prestige()
	if result.get("ok", false):
		GameState.play_sfx("upgrade")
		GameState.toast_requested.emit("A new campus rises. Legacy %d." % int(
			result.get("legacy", 1)))
		_confirm_prestige = false
		close_panel()
	else:
		GameState.play_sfx("error")
		GameState.toast_requested.emit(str(result.get("error", "Not ready.")))
		refresh()


func _cancel_prestige() -> void:
	_confirm_prestige = false
	refresh()
