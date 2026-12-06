extends Camera2D
class_name CameraRig
## Touch camera: one finger pans, two fingers pinch zoom. Mouse wheel zooms on
## desktop for development.

const MIN_ZOOM := 0.8
const MAX_ZOOM := 2.4
const START_POS := Vector2(8, 172)
const START_ZOOM := 0.85

var _touches: Dictionary = {}
var _pinch_distance := 0.0


func _ready() -> void:
	enabled = true
	position = START_POS
	zoom = Vector2(START_ZOOM, START_ZOOM)
	limit_left = -520
	limit_right = 540
	limit_top = -140
	limit_bottom = 512
	limit_smoothed = false
	position_smoothing_enabled = false
	ignore_rotation = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_touches[touch.index] = touch.position
			if _touches.size() == 2:
				_pinch_distance = _touch_distance()
		else:
			_touches.erase(touch.index)
			_pinch_distance = 0.0
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if not _touches.has(drag.index):
			return
		var previous: Vector2 = _touches[drag.index]
		_touches[drag.index] = drag.position
		if _touches.size() == 1:
			position -= (drag.position - previous) / zoom.x
		elif _touches.size() == 2:
			var distance := _touch_distance()
			if _pinch_distance > 1.0 and distance > 1.0:
				var factor := clampf(distance / _pinch_distance, 0.85, 1.18)
				_set_zoom(zoom.x * factor)
			_pinch_distance = distance
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(zoom.x * 1.12)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(zoom.x / 1.12)


func _touch_distance() -> float:
	var keys := _touches.keys()
	if keys.size() < 2:
		return 0.0
	var a: Vector2 = _touches[keys[0]]
	var b: Vector2 = _touches[keys[1]]
	return a.distance_to(b)


func _set_zoom(value: float) -> void:
	var z := clampf(value, MIN_ZOOM, MAX_ZOOM)
	zoom = Vector2(z, z)


func focus_on(world_pos: Vector2) -> void:
	position = world_pos


func reset_view() -> void:
	position = START_POS
	zoom = Vector2(START_ZOOM, START_ZOOM)
