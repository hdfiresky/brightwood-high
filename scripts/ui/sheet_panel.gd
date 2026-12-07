class_name SheetPanel
extends Control
## Shared chrome for the full-screen management sheets (students, staff,
## research, campus). Subclasses only fill the scrolling content.

signal closed

var school: School
var focus_id := 0

var _panel: PanelContainer
var _title: Label
var _subtitle: Label
var _content: VBoxContainer
var _scroll: ScrollContainer
var _open := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.07, 0.09, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = UIKit.panel_container("panel_cream")
	_panel.custom_minimum_size = Vector2(590, 304)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(_panel)

	var root := UIKit.vbox(3)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_child(root)

	var head := UIKit.hbox(6)
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(head)
	_title = UIKit.label("", 14, UIKit.INK)
	head.add_child(_title)
	head.add_child(UIKit.spacer())
	_subtitle = UIKit.label("", 7, Color(0.47, 0.42, 0.35))
	_subtitle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_subtitle)
	var close := UIKit.icon_button("close", "btn_cream")
	close.custom_minimum_size = Vector2(24, 20)
	close.pressed.connect(close_panel)
	head.add_child(close)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0, 256)
	_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_scroll)

	_content = UIKit.vbox(4)
	_content.custom_minimum_size = Vector2(552, 0)
	_content.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll.add_child(_content)


func setup(school_ref: School) -> void:
	school = school_ref


func open_panel(focus: int = 0) -> void:
	focus_id = focus
	visible = true
	_open = true
	_scroll.scroll_vertical = 0
	refresh()


func close_panel() -> void:
	if not _open:
		return
	_open = false
	visible = false
	closed.emit()


func is_open() -> bool:
	return _open


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			close_panel()
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			close_panel()


func refresh_if_open() -> void:
	if _open:
		refresh()


func refresh() -> void:
	if not _open or school == null:
		return
	_clear()
	_fill()


func _fill() -> void:
	pass


func _clear() -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()


func set_heading(title_text: String, subtitle_text: String = "") -> void:
	_title.text = title_text
	_subtitle.text = subtitle_text


func _section(text_value: String, color: Color = Color(0.6, 0.42, 0.14)) -> void:
	var row := UIKit.hbox(6)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	_content.add_child(row)
	var label := UIKit.label(text_value, 7, color)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var line := ColorRect.new()
	line.color = Color(0.72, 0.64, 0.5, 0.55)
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)


func _spacer(height: float = 2.0) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(gap)


func _bar(fraction: float, width: float, color: Color) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(width, 6)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := ColorRect.new()
	back.color = Color(0.84, 0.79, 0.68)
	back.size = Vector2(width, 6)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(back)
	var fill := ColorRect.new()
	fill.color = color
	fill.size = Vector2(width * clampf(fraction, 0.0, 1.0), 6)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fill)
	return holder
