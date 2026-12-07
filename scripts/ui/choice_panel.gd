class_name ChoicePanel
extends Control
## Event decision: a short story with two or three concrete options.

signal resolved(result_text: String)

var _title: Label
var _body: Label
var _options: VBoxContainer
var _choice: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.07, 0.09, 0.68)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UIKit.panel_container("panel_cream")
	panel.custom_minimum_size = Vector2(530, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)
	var v := UIKit.vbox(6)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_child(v)
	var tag := UIKit.label("A DECISION", 7, Color(0.6, 0.42, 0.14))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tag)
	_title = UIKit.label("", 14, UIKit.INK)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)
	_body = UIKit.label("", 7, Color(0.36, 0.33, 0.29))
	_body.custom_minimum_size = Vector2(490, 0)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_body)
	_options = UIKit.vbox(5)
	_options.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(_options)


func open_choice(choice: Dictionary) -> void:
	_choice = choice
	_title.text = str(choice.get("title", "A decision"))
	_body.text = str(choice.get("body", ""))
	for child in _options.get_children():
		_options.remove_child(child)
		child.queue_free()
	var options: Array = choice.get("options", [])
	for i in options.size():
		_options.add_child(_option_row(i, options[i]))
	visible = true
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.18)


func _option_row(index: int, option: Dictionary) -> Control:
	var row := UIKit.hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	var label := UIKit.label(str(option.get("label", "Option")), 7, UIKit.INK)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var effect := UIKit.label(_effects(option), 7, Color(0.46, 0.38, 0.24))
	effect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(effect)
	var pick := UIKit.button("Choose", "btn_green", 7, UIKit.INK)
	pick.custom_minimum_size = Vector2(74, 24)
	pick.disabled = not GameState.school.choice_option_available(index)
	pick.pressed.connect(_on_pick.bind(index))
	row.add_child(pick)
	return row


func _effects(option: Dictionary) -> String:
	var parts: Array = []
	var money := float(option.get("money", 0))
	if money > 0:
		parts.append("+%s" % UIKit.money(money))
	elif money < 0:
		parts.append("-%s" % UIKit.money(-money))
	var rep := int(option.get("rep", 0))
	if rep != 0:
		parts.append("%+d rep" % rep)
	var insight := int(option.get("insight", 0))
	if insight != 0:
		parts.append("+%d insight" % insight)
	for key in ["academics", "athletics", "creativity", "social"]:
		var value := float(option.get(key, 0))
		if value != 0.0:
			parts.append("+%d %s" % [int(value), key.capitalize()])
	for key in ["fun", "energy", "hunger"]:
		var value2 := float(option.get(key, 0))
		if value2 != 0.0:
			parts.append("%+d %s" % [int(value2), key])
	return "   ".join(parts)


func _on_pick(index: int) -> void:
	var result := GameState.resolve_choice(index)
	if not result.get("ok", false):
		GameState.play_sfx("error")
		GameState.toast_requested.emit(str(result.get("error", "Could not decide.")))
		return
	visible = false
	GameState.play_sfx("select")
	resolved.emit(str(result.get("result", "")))
