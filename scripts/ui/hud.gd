extends Control
class_name GameHUD
## All on-screen UI: top status bar, objectives, facility panel, build drawer,
## build confirmation bar, event banner, toasts and modal dialogs.

const UI := "res://assets/ui/"

var campus: Campus

var _money: Label
var _students: Label
var _rep: Label
var _insight: Label
var _day: Label
var _clock: Label
var _pause_btn: Button
var _speed_buttons: Array[Button] = []
var _topbar: PanelContainer

var _goal_panel: PanelContainer
var _goal_text: Label
var _goal_hint: Label

var _facility_panel: PanelContainer
var _fac_name: Label
var _fac_stats: Label
var _fac_blurb: Label
var _upgrade_btn: Button
var _selected_fid := 0

var _drawer: PanelContainer
var _cards: HBoxContainer
var _build_button: Button

var _build_bar: PanelContainer
var _build_icon: TextureRect
var _build_title: Label
var _build_hint: Label
var _place_btn: Button

var _event_panel: PanelContainer
var _event_icon: TextureRect
var _event_title: Label
var _event_desc: Label
var _event_timer := 0.0

var _toasts: VBoxContainer

var _modal: Control
var _modal_body: VBoxContainer
var _modal_title: Label
var _modal_shown_at := 0
var _resume_speed := 1

var _refresh_timer := 0.0
var _build_active := false

var _roster: RosterPanel
var _staff: StaffPanel
var _research: ResearchPanel
var _goals: GoalsPanel
var _choice_ui: ChoicePanel
var _menu_holder: VBoxContainer
var _sheet_speed := 1
var _modal_speed := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.ensure_fonts()
	_build_topbar()
	_build_goal()
	_build_facility_panel()
	_build_drawer()
	_build_build_button()
	_build_buildbar()
	_build_event_banner()
	_build_toasts()
	_build_menu()
	_build_modal()
	_build_sheets()
	_update_speed_buttons()


func setup(campus_ref: Campus) -> void:
	campus = campus_ref
	campus.facility_selected.connect(_on_facility_selected)
	campus.selection_cleared.connect(_on_selection_cleared)
	campus.build_state_changed.connect(_on_build_state)
	campus.build_preview_changed.connect(_on_build_preview)
	campus.student_selected.connect(_on_student_tapped)
	GameState.event_started.connect(_on_event)
	GameState.toast_requested.connect(toast)
	GameState.offline_earned.connect(_on_offline_earned)
	GameState.choice_requested.connect(_on_choice)
	GameState.term_ended.connect(_on_term)
	GameState.research_changed.connect(_on_research_changed)
	GameState.staff_changed.connect(_on_staff_changed)
	_roster.setup(GameState.school)
	_staff.setup(GameState.school)
	_research.setup(GameState.school)
	_goals.setup(GameState.school)
	if not GameState.offline_info.is_empty():
		_on_offline_earned(GameState.offline_info)
	_refresh()


# ------------------------------------------------------------------ top bar
func _build_topbar() -> void:
	_topbar = UIKit.panel_container("panel_dark", 6.0)
	_topbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_topbar.offset_left = 0
	_topbar.offset_right = 0
	_topbar.offset_top = 0
	_topbar.offset_bottom = 30
	add_child(_topbar)
	var row := UIKit.hbox(9)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	_topbar.add_child(row)

	var coin := UIKit.ui_icon("coin", 16)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coin)
	_money = _bar_label(UIKit.money(0), UIKit.GOLD)
	_money.custom_minimum_size = Vector2(54, 0)
	row.add_child(_money)

	var people := UIKit.ui_icon("people", 16)
	people.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(people)
	_students = _bar_label("4", UIKit.SOFT)
	row.add_child(_students)

	var star := UIKit.ui_icon("star", 16)
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(star)
	_rep = _bar_label("Rep 8", UIKit.SOFT)
	row.add_child(_rep)

	var bolt := UIKit.ui_icon("bolt", 16)
	bolt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bolt)
	_insight = _bar_label("0", UIKit.SOFT)
	_insight.custom_minimum_size = Vector2(24, 0)
	row.add_child(_insight)

	row.add_child(UIKit.spacer())

	var cal := UIKit.ui_icon("calendar", 16)
	cal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cal)
	_day = _bar_label("Day 1", UIKit.SOFT)
	row.add_child(_day)

	var clock := UIKit.ui_icon("clock", 16)
	clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(clock)
	_clock = _bar_label("07:00", UIKit.SOFT)
	_clock.custom_minimum_size = Vector2(34, 0)
	row.add_child(_clock)

	row.add_child(UIKit.spacer())

	var speeds := UIKit.hbox(3)
	speeds.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(speeds)
	_pause_btn = UIKit.icon_button("pause", "btn_cream")
	_pause_btn.custom_minimum_size = Vector2(24, 20)
	_pause_btn.pressed.connect(_on_pause)
	speeds.add_child(_pause_btn)
	for s in [1, 2, 3]:
		var b := UIKit.button("%dx" % s, "btn_cream")
		b.custom_minimum_size = Vector2(24, 20)
		b.pressed.connect(_on_speed.bind(s))
		speeds.add_child(b)
		_speed_buttons.append(b)

	var gear := UIKit.icon_button("settings", "btn_cream")
	gear.custom_minimum_size = Vector2(24, 20)
	gear.pressed.connect(_open_settings)
	row.add_child(gear)


func _bar_label(text_value: String, color: Color) -> Label:
	var l := UIKit.label(text_value, 7, color)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


# --------------------------------------------------------------------- goal
func _build_goal() -> void:
	_goal_panel = UIKit.panel_container("panel_cream")
	_goal_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_goal_panel.offset_left = 8
	_goal_panel.offset_right = 250
	_goal_panel.offset_top = -78
	_goal_panel.offset_bottom = -8
	add_child(_goal_panel)
	var v := UIKit.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	_goal_panel.add_child(v)
	var title := UIKit.label("NEXT GOAL", 7, Color(0.6, 0.42, 0.14))
	v.add_child(title)
	_goal_text = UIKit.label("Build a Garden", 7, UIKit.INK)
	_goal_text.custom_minimum_size = Vector2(222, 0)
	_goal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_goal_text)
	_goal_hint = UIKit.label("Tap BUILD, then choose Garden.", 7, Color(0.45, 0.39, 0.32))
	_goal_hint.custom_minimum_size = Vector2(222, 0)
	_goal_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_goal_hint)


# --------------------------------------------------------- facility details
func _build_facility_panel() -> void:
	_facility_panel = UIKit.panel_container("panel_cream")
	_facility_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_facility_panel.offset_left = 8
	_facility_panel.offset_right = 292
	_facility_panel.offset_top = -104
	_facility_panel.offset_bottom = -8
	_facility_panel.visible = false
	add_child(_facility_panel)
	var v := UIKit.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	_facility_panel.add_child(v)
	var head := UIKit.hbox(4)
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(head)
	_fac_name = UIKit.label("Classroom", 14, UIKit.INK)
	head.add_child(_fac_name)
	head.add_child(UIKit.spacer())
	var close := UIKit.icon_button("close", "btn_cream")
	close.custom_minimum_size = Vector2(20, 18)
	close.pressed.connect(_close_facility)
	head.add_child(close)
	_fac_stats = UIKit.label("", 7, Color(0.35, 0.31, 0.26))
	v.add_child(_fac_stats)
	_fac_blurb = UIKit.label("", 7, Color(0.47, 0.42, 0.35))
	_fac_blurb.custom_minimum_size = Vector2(262, 0)
	_fac_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_fac_blurb)
	var buttons := UIKit.hbox(5)
	buttons.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(buttons)
	_upgrade_btn = UIKit.button("Upgrade", "btn_green")
	_upgrade_btn.custom_minimum_size = Vector2(106, 22)
	_upgrade_btn.pressed.connect(_on_upgrade)
	buttons.add_child(_upgrade_btn)
	var remove := UIKit.button("Remove", "btn_red")
	remove.custom_minimum_size = Vector2(70, 22)
	remove.pressed.connect(_on_remove)
	buttons.add_child(remove)
	buttons.add_child(UIKit.spacer())


# ------------------------------------------------------------------- drawer
func _build_drawer() -> void:
	_drawer = UIKit.panel_container("panel_cream")
	_drawer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_drawer.offset_left = 0
	_drawer.offset_right = 0
	_drawer.offset_top = -140
	_drawer.offset_bottom = 0
	_drawer.visible = false
	add_child(_drawer)
	var v := UIKit.vbox(4)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	_drawer.add_child(v)
	var head := UIKit.hbox(6)
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(head)
	head.add_child(UIKit.label("BUILD", 14, UIKit.INK))
	var hint := UIKit.label("Swipe the cards to see more", 7, Color(0.47, 0.42, 0.35))
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(hint)
	head.add_child(UIKit.spacer())
	var close := UIKit.icon_button("close", "btn_cream")
	close.custom_minimum_size = Vector2(22, 20)
	close.pressed.connect(_close_drawer)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 88)
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(scroll)
	_cards = UIKit.hbox(6)
	_cards.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.add_child(_cards)


func _open_drawer() -> void:
	GameState.play_sfx("click")
	_rebuild_cards()
	_drawer.visible = true
	_goal_panel.visible = false
	_facility_panel.visible = false
	_build_button.visible = false
	_update_menu_visibility()


func _close_drawer() -> void:
	_drawer.visible = false
	_goal_panel.visible = true
	_build_button.visible = not _build_active
	_update_menu_visibility()


func _rebuild_cards() -> void:
	for child in _cards.get_children():
		child.queue_free()
	for type in GameContent.FACILITY_ORDER:
		_cards.add_child(_make_card(type))


func _make_card(type: String) -> Button:
	var def: Dictionary = GameContent.FACILITIES[type]
	var unlocked: bool = GameState.school.rep >= int(def.unlock)
	var b := UIKit.button("", "btn_cream")
	b.custom_minimum_size = Vector2(102, 80)
	if not unlocked:
		b.modulate = Color(0.66, 0.62, 0.56, 1)
	var ic := UIKit.fac_icon(type, 26)
	ic.position = Vector2(38, 5)
	b.add_child(ic)
	var name_l := UIKit.label(str(def.name), 7, UIKit.INK)
	name_l.position = Vector2(0, 34)
	name_l.size = Vector2(102, 9)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(name_l)
	var line := UIKit.label("Cap %d" % int(def.capacity), 7, Color(0.45, 0.4, 0.33))
	line.position = Vector2(0, 45)
	line.size = Vector2(102, 9)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(line)
	var cost := UIKit.label(UIKit.money(float(def.cost)), 7, Color(0.36, 0.28, 0.14))
	cost.position = Vector2(0, 57)
	cost.size = Vector2(102, 9)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(cost)
	if not unlocked:
		var lock := UIKit.label("Rep %d" % int(def.unlock), 7, Color(0.62, 0.22, 0.18))
		lock.position = Vector2(0, 68)
		lock.size = Vector2(102, 9)
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(lock)
		b.pressed.connect(_on_locked_card.bind(type))
	else:
		b.pressed.connect(_on_card.bind(type))
	return b


func _on_locked_card(type: String) -> void:
	var def: Dictionary = GameContent.FACILITIES[type]
	toast("Reach reputation %d to unlock the %s." % [int(def.unlock), str(def.name)])


func _on_card(type: String) -> void:
	var def: Dictionary = GameContent.FACILITIES[type]
	if GameState.school.money < float(def.cost):
		GameState.play_sfx("error")
		toast("Not enough funds for the %s." % str(def.name))
		return
	GameState.play_sfx("select")
	_drawer.visible = false
	campus.begin_build(type)


# ---------------------------------------------------------------- build bar
func _build_build_button() -> void:
	_build_button = UIKit.button("BUILD", "btn_gold", 14, UIKit.INK)
	_build_button.icon = load("res://assets/ui/icon_hammer.png") as Texture2D
	_build_button.expand_icon = false
	_build_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_build_button.offset_left = -128
	_build_button.offset_right = -8
	_build_button.offset_top = -54
	_build_button.offset_bottom = -8
	_build_button.pressed.connect(_open_drawer)
	add_child(_build_button)


func _build_buildbar() -> void:
	_build_bar = UIKit.panel_container("panel_dark")
	_build_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_build_bar.offset_left = -198
	_build_bar.offset_right = 198
	_build_bar.offset_top = -58
	_build_bar.offset_bottom = -10
	_build_bar.visible = false
	add_child(_build_bar)
	var row := UIKit.hbox(7)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	_build_bar.add_child(row)
	_build_icon = UIKit.fac_icon("classroom", 26)
	_build_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_build_icon)
	var v := UIKit.vbox(1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	_build_title = UIKit.label("Classroom  $320", 7, UIKit.CREAM)
	v.add_child(_build_title)
	_build_hint = UIKit.label("Tap the campus to position", 7, Color(0.7, 0.78, 0.84))
	v.add_child(_build_hint)
	row.add_child(UIKit.spacer())
	_place_btn = UIKit.button("Place", "btn_green")
	_place_btn.custom_minimum_size = Vector2(66, 26)
	_place_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_place_btn.pressed.connect(_on_place)
	row.add_child(_place_btn)
	var cancel := UIKit.button("Cancel", "btn_red")
	cancel.custom_minimum_size = Vector2(62, 26)
	cancel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(_on_cancel_build)
	row.add_child(cancel)


func _on_place() -> void:
	if campus == null:
		return
	var result := campus.confirm_build()
	if not result.get("ok", false):
		GameState.play_sfx("error")
		toast(str(result.get("error", "Could not build there.")))
	else:
		GameState.play_sfx("build")


func _on_cancel_build() -> void:
	GameState.play_sfx("click")
	campus.cancel_build()


# ------------------------------------------------------------------ events
func _build_event_banner() -> void:
	_event_panel = UIKit.panel_container("panel_gold")
	_event_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_event_panel.offset_left = -162
	_event_panel.offset_right = 162
	_event_panel.offset_top = 34
	_event_panel.offset_bottom = 84
	_event_panel.visible = false
	_event_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_event_panel)
	var row := UIKit.hbox(6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_panel.add_child(row)
	_event_icon = UIKit.ui_icon("star", 26)
	_event_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_event_icon)
	var v := UIKit.vbox(1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	_event_title = UIKit.label("", 7, Color(0.32, 0.2, 0.06))
	v.add_child(_event_title)
	_event_desc = UIKit.label("", 7, Color(0.42, 0.28, 0.1))
	_event_desc.custom_minimum_size = Vector2(280, 0)
	_event_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_event_desc)


func _on_event(ev: Dictionary) -> void:
	_event_title.text = str(ev.get("name", "School event"))
	_event_desc.text = str(ev.get("desc", ""))
	var icon_name := str(ev.get("icon", "star"))
	_event_icon.texture = load("res://assets/ui/icon_%s.png" % icon_name) as Texture2D
	_event_panel.visible = true
	_event_panel.modulate.a = 0.0
	_event_timer = 6.0
	var tw := create_tween()
	tw.tween_property(_event_panel, "modulate:a", 1.0, 0.25)


func _on_choice(choice: Dictionary) -> void:
	if _choice_ui.visible:
		return
	_close_sheets()
	_sheet_speed = maxi(GameState.speed, 1)
	GameState.set_speed(0)
	GameState.play_sfx("select")
	_choice_ui.open_choice(choice)


func _on_choice_resolved(result_text: String) -> void:
	if result_text != "":
		toast(result_text)
	GameState.set_speed(maxi(_sheet_speed, 1))


func _on_term(report: Dictionary) -> void:
	var graduates := int(report.get("graduates", 0))
	var text := "Term %d of Year %d is complete.  " % [
		int(report.get("term", 1)), int(report.get("year", 1))]
	text += "%d students earned %d credits.  " % [int(report.get("students", 0)),
		int(report.get("credit", 0))]
	if graduates > 0:
		text += "%d graduated, bringing the alumni total to %d." % [graduates,
			int(report.get("alumni", 0))]
	else:
		text += "No graduates this term - credits carry over."
	if _choice_ui != null and _choice_ui.visible:
		toast("Term %d complete." % int(report.get("term", 1)))
		return
	if int(report.get("term", 1)) != 4:
		toast("Term %d complete. %d graduates." % [int(report.get("term", 1)),
			graduates])
		return
	_close_sheets()
	show_modal_paused("End of year", text,
		[{"text": "Continue", "style": "btn_green", "callback": close_modal}])


func show_modal_paused(title: String, body: String, buttons: Array) -> void:
	_modal_speed = maxi(GameState.speed, 1)
	GameState.set_speed(0)
	show_modal(title, body, buttons)


# ------------------------------------------------------------------ toasts
func _build_toasts() -> void:
	_toasts = UIKit.vbox(3)
	_toasts.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toasts.offset_left = -292
	_toasts.offset_right = -8
	_toasts.offset_top = 34
	_toasts.offset_bottom = 150
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)


func toast(text_value: String) -> void:
	var p := UIKit.panel_container("panel_dark")
	p.custom_minimum_size = Vector2(284, 20)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UIKit.label(text_value, 7, UIKit.CREAM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	_toasts.add_child(p)
	while _toasts.get_child_count() > 4:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var tw := create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


# ------------------------------------------------------------------- menu
func _build_menu() -> void:
	var holder := UIKit.vbox(4)
	_menu_holder = holder
	holder.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	holder.offset_left = -84
	holder.offset_right = -8
	holder.offset_top = -222
	holder.offset_bottom = -76
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(holder)
	_menu_button(holder, "cap", "STUDENTS", _on_students_pressed)
	_menu_button(holder, "people", "STAFF", _open_staff)
	_menu_button(holder, "flask", "RESEARCH", _open_research)
	_menu_button(holder, "trophy", "GOALS", _open_goals)


func _menu_button(parent: Control, icon_name: String, text_value: String,
		callback: Callable) -> void:
	var b := UIKit.button(text_value, "btn_gold", 7, UIKit.INK)
	b.icon = load("res://assets/ui/icon_%s.png" % icon_name) as Texture2D
	b.expand_icon = false
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(76, 28)
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.pressed.connect(callback)
	parent.add_child(b)


func _update_menu_visibility() -> void:
	if _menu_holder == null:
		return
	# The bottom drawer spans the full width, so the right-hand menu would sit
	# on top of its close button. Hide the menu while a bottom sheet is open.
	_menu_holder.visible = not _drawer.visible and not _build_active


func _build_sheets() -> void:
	_roster = RosterPanel.new()
	_roster.name = "RosterPanel"
	add_child(_roster)
	_staff = StaffPanel.new()
	_staff.name = "StaffPanel"
	add_child(_staff)
	_research = ResearchPanel.new()
	_research.name = "ResearchPanel"
	add_child(_research)
	_goals = GoalsPanel.new()
	_goals.name = "GoalsPanel"
	add_child(_goals)
	for sheet in [_roster, _staff, _research, _goals]:
		sheet.closed.connect(_on_sheet_closed)
	_choice_ui = ChoicePanel.new()
	_choice_ui.name = "ChoicePanel"
	add_child(_choice_ui)
	_choice_ui.resolved.connect(_on_choice_resolved)


func _open_roster(focus: int = 0) -> void:
	_open_sheet(_roster, focus)


func _on_students_pressed() -> void:
	_open_roster(0)


func _on_student_tapped(sid: int) -> void:
	_open_roster(sid)


func _open_staff() -> void:
	_open_sheet(_staff)


func _open_research() -> void:
	_open_sheet(_research)


func _open_goals() -> void:
	_open_sheet(_goals)


func _open_sheet(sheet: SheetPanel, focus: int = 0) -> void:
	if sheet == null or sheet.is_open():
		return
	GameState.play_sfx("select")
	sheet.open_panel(focus)


func _on_sheet_closed() -> void:
	# Management sheets are live views; time keeps running while they are open.
	pass


func _any_sheet_open() -> bool:
	if _roster == null:
		return false
	return _roster.is_open() or _staff.is_open() or _research.is_open() or _goals.is_open()


func _any_overlay() -> bool:
	return _any_sheet_open() or (_choice_ui != null and _choice_ui.visible) or _modal.visible


func _on_research_changed() -> void:
	_research.refresh_if_open()
	_goals.refresh_if_open()


func _on_staff_changed() -> void:
	_staff.refresh_if_open()
	_goals.refresh_if_open()


# ------------------------------------------------------------------- modal
func _build_modal() -> void:
	_modal = Control.new()
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.visible = false
	add_child(_modal)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.07, 0.09, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal.add_child(center)
	var panel := UIKit.panel_container("panel_cream")
	panel.custom_minimum_size = Vector2(360, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)
	var v := UIKit.vbox(6)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_child(v)
	_modal_title = UIKit.label("", 14, UIKit.INK)
	_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_modal_title)
	_modal_body = UIKit.vbox(5)
	_modal_body.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(_modal_body)


func show_modal(title: String, body: String, buttons: Array) -> void:
	_modal_title.text = title
	for child in _modal_body.get_children():
		_modal_body.remove_child(child)
		child.queue_free()
	var text_label := UIKit.label(body, 7, Color(0.32, 0.28, 0.23))
	text_label.custom_minimum_size = Vector2(330, 0)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_body.add_child(text_label)
	var row := UIKit.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_body.add_child(row)
	for entry in buttons:
		var b := UIKit.button(str(entry.text), str(entry.get("style", "btn_green")),
			7, UIKit.INK)
		b.custom_minimum_size = Vector2(maxf(78.0, b.get_minimum_size().x), 26)
		var cb: Callable = entry.callback
		b.pressed.connect(cb)
		row.add_child(b)
	_modal.visible = true
	_modal.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_modal, "modulate:a", 1.0, 0.18)


func close_modal() -> void:
	_modal.visible = false
	if _modal_speed > 0:
		var speed := _modal_speed
		_modal_speed = 0
		GameState.set_speed(speed)


func is_modal_open() -> bool:
	return _modal.visible


func _on_offline_earned(info: Dictionary) -> void:
	var seconds := float(info.get("seconds", 0.0))
	var span := ""
	if seconds >= 3600.0:
		var hours := int(seconds / 3600.0)
		span = "%d %s" % [hours, "hour" if hours == 1 else "hours"]
	else:
		var mins := maxi(int(seconds / 60.0), 1)
		span = "%d %s" % [mins, "minute" if mins == 1 else "minutes"]
	_resume_speed = maxi(GameState.speed, 1)
	GameState.set_speed(0)
	var reward := UIKit.money(float(info.get("money", 0)))
	var insight := int(info.get("insight", 0))
	if insight > 0:
		reward += " and %d insight" % insight
	show_modal("Welcome back!",
		"You were away for %s. Your students kept the campus running and earned %s." %
			[span, reward],
		[{"text": "Collect", "style": "btn_green", "callback": _close_offline}])
	GameState.offline_info = {}


func _close_offline() -> void:
	close_modal()
	GameState.set_speed(_resume_speed)


func _open_settings() -> void:
	var sound := "On" if GameState.sound_on else "Off"
	var music := "On" if GameState.music_on else "Off"
	show_modal("Settings",
		"Brightwood High. Autosaves every few seconds.\nSound effects: %s\nMusic: %s" % [sound, music],
		[
			{"text": "Sound: %s" % sound, "style": "btn_blue", "callback": _toggle_sound},
			{"text": "Music: %s" % music, "style": "btn_blue", "callback": _toggle_music},
			{"text": "Reset save", "style": "btn_red", "callback": _confirm_reset},
			{"text": "Close", "style": "btn_cream", "callback": close_modal},
		])


func _toggle_sound() -> void:
	GameState.toggle_sound()
	_open_settings()


func _toggle_music() -> void:
	GameState.toggle_music()
	_open_settings()


func _confirm_reset() -> void:
	show_modal("Start over?",
		"This erases the current campus and begins a brand new school.",
		[
			{"text": "Erase and restart", "style": "btn_red", "callback": _do_reset},
			{"text": "Keep playing", "style": "btn_cream", "callback": close_modal},
		])


func _do_reset() -> void:
	close_modal()
	GameState.reset_save()
	if campus:
		campus.rebuild()
	_close_drawer()
	_close_facility()
	toast("A new school year begins at Brightwood High.")


# ------------------------------------------------------------------ actions
func _on_pause() -> void:
	if GameState.paused:
		GameState.set_speed(1)
	else:
		GameState.set_speed(0)
	_update_speed_buttons()


func _on_speed(value: int) -> void:
	GameState.set_speed(value)
	_update_speed_buttons()


func _update_speed_buttons() -> void:
	if _pause_btn == null:
		return
	var paused := GameState.paused
	_pause_btn.icon = load("res://assets/ui/icon_%s.png" % ("play" if paused else "pause")) as Texture2D
	for i in _speed_buttons.size():
		var active: bool = not paused and GameState.speed == i + 1
		_style_swap(_speed_buttons[i], "btn_gold" if active else "btn_cream")


func _style_swap(b: Button, texture_name: String) -> void:
	b.add_theme_stylebox_override("normal", UIKit.stylebox(texture_name, 6.0))
	b.add_theme_stylebox_override("hover", UIKit.stylebox(texture_name, 6.0, Color(1.08, 1.08, 1.08)))
	b.add_theme_stylebox_override("pressed", UIKit.stylebox(texture_name, 6.0, Color(0.86, 0.86, 0.86)))


# ------------------------------------------------------------- facility panel
func _on_facility_selected(fid: int) -> void:
	_selected_fid = fid
	_facility_panel.visible = true
	_goal_panel.visible = false
	_drawer.visible = false
	_build_button.visible = true
	_refresh_facility()


func _on_selection_cleared() -> void:
	_selected_fid = 0
	_facility_panel.visible = false
	if not _drawer.visible and not _build_active:
		_goal_panel.visible = true
	_build_button.visible = not _build_active and not _drawer.visible


func _close_facility() -> void:
	if campus != null and campus.selected_fid != 0:
		campus.clear_selection()
	else:
		_on_selection_cleared()


func reset_for_world() -> void:
	_close_sheets()
	_selected_fid = 0
	_facility_panel.visible = false
	_drawer.visible = false
	_build_active = false
	_build_bar.visible = false
	_build_button.visible = true
	_goal_panel.visible = true
	_choice_ui.visible = false
	_modal.visible = false
	_update_menu_visibility()
	_refresh()


func _refresh_facility() -> void:
	if GameState.school == null or _selected_fid == 0:
		return
	var f := GameState.school.facility_by_id(_selected_fid)
	if f.is_empty():
		_on_selection_cleared()
		return
	var def: Dictionary = GameContent.FACILITIES[f.type]
	var inside := GameState.school.occupants_of(_selected_fid)
	_fac_name.text = "%s  Lv%d" % [str(def.name), int(f.level)]
	_fac_stats.text = "Capacity %d    Inside %d    Prestige +%d" % [
		int(def.capacity) + (int(f.level) - 1) * 2, inside, 2 * int(f.level)]
	_fac_blurb.text = str(def.blurb)
	var max_level := int(def.max_level)
	if int(f.level) >= max_level:
		_upgrade_btn.text = "Max level"
		_upgrade_btn.disabled = true
	else:
		var cost: int = GameState.school.upgrade_cost(f)
		_upgrade_btn.text = "Upgrade  %s" % UIKit.money(cost)
		_upgrade_btn.disabled = GameState.school.money < cost


func _on_upgrade() -> void:
	if _selected_fid == 0:
		return
	var f := GameState.school.facility_by_id(_selected_fid)
	var result := GameState.try_upgrade(_selected_fid)
	if not result.get("ok", false):
		GameState.play_sfx("error")
		toast(str(result.get("error", "Could not upgrade.")))
	else:
		GameState.play_sfx("upgrade")
		_refresh_facility()
	if not f.is_empty():
		campus.refresh_after_change()


func _on_remove() -> void:
	if _selected_fid == 0:
		return
	var result := GameState.try_sell(_selected_fid)
	if result.get("ok", false):
		GameState.play_sfx("click")
		toast("Removed. Refund %s." % UIKit.money(float(result.get("refund", 0))))
		_close_facility()
	if campus:
		campus.refresh_after_change()


# ----------------------------------------------------------------- refresh
func _process(delta: float) -> void:
	if GameState.school == null or campus == null:
		return
	_refresh_timer += delta
	if _refresh_timer >= 0.2:
		_refresh_timer = 0.0
		_refresh()
	if _event_timer > 0.0:
		_event_timer -= delta
		if _event_timer <= 0.0:
			var tw := create_tween()
			tw.tween_property(_event_panel, "modulate:a", 0.0, 0.3)
			tw.tween_callback(func(): _event_panel.visible = false)
	if _selected_fid != 0:
		_refresh_facility()


func _refresh() -> void:
	var school := GameState.school
	_money.text = UIKit.money(school.money)
	_students.text = "%d/%d" % [school.students.size(), school.student_count_cap()]
	_rep.text = "Rep %d" % school.rep
	if _insight != null:
		_insight.text = "%d" % int(school.insight)
	_day.text = "%s D%d" % [school.term_label(), school.day]
	_clock.text = school.clock_text()
	var goal := GameState.objective()
	_goal_text.text = str(goal.get("text", ""))
	var hint := str(goal.get("hint", ""))
	var progress := str(goal.get("progress", ""))
	if progress != "":
		hint = "%s  |  %s" % [hint, progress]
	_goal_hint.text = hint
	_update_speed_buttons()
	_place_btn.disabled = not campus.build_valid


func _on_build_state(active: bool) -> void:
	_build_active = active
	_build_bar.visible = active
	_drawer.visible = false
	_facility_panel.visible = false
	_goal_panel.visible = not active
	_build_button.visible = not active
	if active:
		var def: Dictionary = GameContent.FACILITIES[campus.build_type]
		_build_icon.texture = load("res://assets/ui/fac_%s.png" % campus.build_type) as Texture2D
		_build_title.text = "%s  %s" % [str(def.name), UIKit.money(float(def.cost))]
		_build_hint.text = "Tap the campus to position"
	_update_menu_visibility()


func _on_build_preview(valid: bool, message: String) -> void:
	_build_hint.text = message
	_build_hint.add_theme_color_override("font_color",
		Color(0.62, 0.9, 0.6) if valid else Color(0.95, 0.6, 0.52))
	_place_btn.disabled = not valid


func handle_back() -> bool:
	if _choice_ui != null and _choice_ui.visible:
		# A decision must be made before the school continues.
		return true
	if _modal.visible:
		close_modal()
		return true
	if _any_sheet_open():
		_close_sheets()
		return true
	if _build_active:
		campus.cancel_build()
		return true
	if _drawer.visible:
		_close_drawer()
		return true
	if _selected_fid != 0:
		_close_facility()
		return true
	return false


func _close_sheets() -> void:
	if _roster.is_open():
		_roster.close_panel()
	if _staff.is_open():
		_staff.close_panel()
	if _research.is_open():
		_research.close_panel()
	if _goals.is_open():
		_goals.close_panel()
