extends Node2D
## Entry point: builds the world, camera and HUD, and handles app lifecycle.

var campus: Campus
var camera_rig: CameraRig
var hud: GameHUD
var _paused_before_focus := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.31, 0.45, 0.52))
	Engine.max_fps = 60
	if OS.get_name() == "Android":
		DisplayServer.screen_set_keep_on(true)
	campus = Campus.new()
	campus.name = "Campus"
	add_child(campus)
	campus.setup(GameState.school)

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.make_current()

	var layer := CanvasLayer.new()
	layer.name = "UILayer"
	layer.layer = 10
	add_child(layer)
	hud = GameHUD.new()
	hud.name = "HUD"
	layer.add_child(hud)
	hud.setup(campus)

	GameState.facilities_changed.connect(_on_facilities_changed)
	GameState.world_reset.connect(_on_world_reset)


func _on_facilities_changed() -> void:
	if campus == null or GameState.school == null:
		return
	if campus.school != GameState.school:
		campus.setup(GameState.school)
	else:
		# Keep the current selection and views; new facilities appear on sync.
		campus.refresh_after_change()


func _on_world_reset() -> void:
	if campus == null or GameState.school == null:
		return
	if hud:
		hud.reset_for_world()
	campus.setup(GameState.school)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if hud and hud.handle_back():
				return
			get_tree().quit()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if GameState.school:
				_paused_before_focus = GameState.paused
				GameState.paused = true
				GameState.save_now()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if not _paused_before_focus:
				GameState.paused = false
			var elapsed := int(Time.get_unix_time_from_system()) - GameState.last_saved_unix
			if elapsed > 90:
				GameState.award_offline(float(elapsed))
