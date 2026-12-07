class_name RosterPanel
extends SheetPanel
## Student roster: grades, skills, moods, personal goals and mentoring.

const TRAIT_TEXT := {
	"eager": "Eager", "athlete": "Athlete", "artist": "Artist",
	"socialite": "Socialite", "foodie": "Foodie", "dreamer": "Dreamer",
}


func _fill() -> void:
	set_heading("STUDENTS", "%d / %d places" % [school.students.size(),
		school.student_count_cap()])
	var list: Array = school.students.duplicate()
	if focus_id != 0:
		list.sort_custom(func(a, b):
			return int(a.id == focus_id) > int(b.id == focus_id))
	if list.is_empty():
		_content.add_child(UIKit.label("No students enrolled yet.", 7, UIKit.INK))
		return
	for s in list:
		_content.add_child(_student_card(s))


func _student_card(s: Dictionary) -> Control:
	var card := UIKit.panel_container("panel_blue", 4.0)
	card.custom_minimum_size = Vector2(0, 62)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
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
	var selected: bool = int(s.id) == focus_id
	var name_l := UIKit.label(str(s.name), 7,
		Color(0.16, 0.32, 0.5) if selected else UIKit.INK)
	head.add_child(name_l)
	var grade_l := UIKit.label("Grade %d" % int(s.grade), 7, Color(0.56, 0.42, 0.16))
	head.add_child(grade_l)
	var trait_l := UIKit.label(str(TRAIT_TEXT.get(str(s.trait), str(s.trait))),
		7, Color(0.42, 0.38, 0.33))
	head.add_child(trait_l)
	if selected:
		head.add_child(UIKit.label("ON CAMPUS", 7, Color(0.2, 0.48, 0.2)))

	var goal_l := UIKit.label(_goal_text(s), 7, Color(0.3, 0.28, 0.24))
	left.add_child(goal_l)

	var skills_l := UIKit.label(
		"Aca %d   Ath %d   Cre %d   Soc %d   Mood %d" % [
			int(s.skills.academics), int(s.skills.athletics),
			int(s.skills.creativity), int(s.skills.social), _mood(s)], 7,
		Color(0.36, 0.33, 0.29))
	left.add_child(skills_l)

	var right := UIKit.vbox(3)
	right.custom_minimum_size = Vector2(110, 0)
	right.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(right)
	var credits := UIKit.label("Credits %d / %d" % [int(s.credits),
		int(GameContent.GRADUATE_CREDITS)], 7, Color(0.36, 0.33, 0.29))
	right.add_child(credits)
	right.add_child(_bar(float(s.credits) / GameContent.GRADUATE_CREDITS, 106,
		Color(0.32, 0.62, 0.38)))
	var mentor := UIKit.button("Mentor  $75", "btn_green", 7, UIKit.INK)
	mentor.custom_minimum_size = Vector2(106, 20)
	var spent_today: bool = int(s.get("mentored_day", 0)) == school.day
	if spent_today:
		mentor.text = "Mentored today"
		mentor.disabled = true
	elif school.money < 75.0:
		mentor.disabled = true
	mentor.pressed.connect(_on_mentor.bind(int(s.id)))
	right.add_child(mentor)
	return card


func _goal_text(s: Dictionary) -> String:
	var g: Dictionary = s.get("goal", {})
	if g.is_empty():
		return "Goal: settle in"
	if bool(g.get("done", false)):
		return "Goal complete - a new goal is coming"
	var kind := str(g.get("kind", ""))
	var current := 0
	var target := int(g.get("target", 0))
	if kind == "friends":
		for key in s.friendships:
			if float(s.friendships[key]) >= 20.0:
				current += 1
	elif kind == "joy":
		current = _mood(s)
	elif kind == "attend":
		current = int(s.get("classes", 0))
	else:
		current = int(s.skills.get(kind, 0))
	return "Goal: %s  (%d/%d)   +%s +%d insight" % [str(g.get("desc", "")),
		current, target, UIKit.money(float(g.get("reward_money", 0))),
		int(g.get("reward_insight", 0))]


func _mood(s: Dictionary) -> int:
	return int((float(s.needs.energy) + float(s.needs.hunger) + float(s.needs.fun)) / 3.0)


func _on_mentor(sid: int) -> void:
	var result := GameState.try_mentor(sid)
	if result.get("ok", false):
		GameState.play_sfx("upgrade")
	else:
		GameState.play_sfx("error")
		GameState.toast_requested.emit(str(result.get("error", "Could not mentor.")))
	refresh()
