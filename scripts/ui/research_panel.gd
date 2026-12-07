class_name ResearchPanel
extends SheetPanel
## Curriculum research tree. Insight plus money buys permanent modifiers.


func _fill() -> void:
	var per_day := 1.5 + school.students_avg_academics() / 30.0 \
		+ school.mod("insight", 0.0)
	set_heading("RESEARCH", "%d insight  |  +%.1f/day  |  %d / %d done" % [
		int(school.insight), per_day, school.researched.size(),
		GameContent.RESEARCH_ORDER.size()])
	var intro := UIKit.label(
		"Insight comes from teaching, milestones and student goals. " +
		"Each project is permanent for this campus.", 7, Color(0.38, 0.34, 0.29))
	intro.custom_minimum_size = Vector2(540, 0)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(intro)

	for branch in GameContent.RESEARCH_BRANCHES:
		_section(str(branch).to_upper())
		for id in GameContent.RESEARCH_ORDER:
			var node: Dictionary = GameContent.RESEARCH[id]
			if str(node.branch) != branch:
				continue
			_content.add_child(_node_card(id, node))

	_section("REPEATABLE GRANTS")
	var note := UIKit.label(
		"Once the tree is done, these grants keep stacking. Each level costs more.",
		7, Color(0.42, 0.38, 0.32))
	_content.add_child(note)
	for id in GameContent.REPEATABLE_ORDER:
		_content.add_child(_grant_card(id, GameContent.REPEATABLES[id]))


func _node_card(id: String, node: Dictionary) -> Control:
	var done: bool = school.researched.has(id)
	var req_ok := true
	var missing := ""
	for req in node.get("requires", []):
		if not school.researched.has(req):
			req_ok = false
			missing = str(GameContent.RESEARCH[req].name)
			break
	var card := UIKit.panel_container("panel_blue", 4.0)
	card.custom_minimum_size = Vector2(0, 44)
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
	head.add_child(UIKit.label(str(node.name), 7,
		Color(0.22, 0.48, 0.26) if done else UIKit.INK))
	head.add_child(UIKit.label("%d insight  |  %s" % [int(node.cost),
		UIKit.money(float(node.get("money", 0)))], 7, Color(0.56, 0.42, 0.16)))
	var desc := UIKit.label(str(node.desc), 7, Color(0.36, 0.33, 0.29))
	left.add_child(desc)

	var button: Button
	if done:
		button = UIKit.button("Done", "btn_green", 7, UIKit.INK)
		button.disabled = true
	elif not req_ok:
		button = UIKit.button("Locked", "btn_cream", 7, UIKit.INK)
		button.disabled = true
		var need := UIKit.label("Needs %s" % missing, 7, Color(0.6, 0.32, 0.24))
		left.add_child(need)
	else:
		button = UIKit.button("Research", "btn_gold", 7, UIKit.INK)
		button.disabled = not school.can_research(id)
		button.pressed.connect(_on_research.bind(id))
	button.custom_minimum_size = Vector2(84, 24)
	row.add_child(button)
	return card


func _grant_card(id: String, node: Dictionary) -> Control:
	var level: int = school.repeatable_level(id)
	var cost: Dictionary = school.repeatable_cost(id)
	var card := UIKit.panel_container("panel_blue", 4.0)
	card.custom_minimum_size = Vector2(0, 40)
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
	head.add_child(UIKit.label("%s  Lv%d" % [str(node.name), level], 7, UIKit.INK))
	head.add_child(UIKit.label("%d insight  |  %s" % [int(cost.insight),
		UIKit.money(float(cost.money))], 7, Color(0.56, 0.42, 0.16)))
	left.add_child(UIKit.label(str(node.desc), 7, Color(0.36, 0.33, 0.29)))
	var invest := UIKit.button("Invest", "btn_gold", 7, UIKit.INK)
	invest.custom_minimum_size = Vector2(84, 24)
	invest.disabled = school.repeatable_error(id) != ""
	invest.pressed.connect(_on_repeatable.bind(id))
	row.add_child(invest)
	return card


func _on_research(id: String) -> void:
	var result := GameState.try_research(id)
	if result.get("ok", false):
		GameState.play_sfx("upgrade")
		GameState.toast_requested.emit("Research complete: %s" % str(
			GameContent.RESEARCH[id].name))
	else:
		GameState.play_sfx("error")
		GameState.toast_requested.emit(str(result.get("error", "Could not research.")))
	refresh()


func _on_repeatable(id: String) -> void:
	var result := GameState.try_research_repeatable(id)
	if result.get("ok", false):
		GameState.play_sfx("upgrade")
		GameState.toast_requested.emit("%s level %d." % [str(
			GameContent.REPEATABLES[id].name), int(result.get("level", 1))])
	else:
		GameState.play_sfx("error")
		GameState.toast_requested.emit(str(result.get("error", "Could not invest.")))
	refresh()
