extends Node
## Renders the real game scene at device resolution and saves screenshots for
## visual review. Usage: godot --path . tests/ScreenshotTest.tscn

func _ready() -> void:
	GameState.reset_save()
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game := packed.instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await _shot("game_00")
	var hud: GameHUD = get_tree().root.find_child("HUD", true, false)
	var campus: Campus = get_tree().root.find_child("Campus", true, false)
	if hud:
		hud._open_drawer()
		await get_tree().create_timer(0.25).timeout
		await _shot("game_01_build")
		hud._close_drawer()
	if campus:
		campus.begin_build("garden")
		await get_tree().create_timer(0.25).timeout
		print("ghost tile ", campus.build_tile, " valid ", campus.build_valid)
		await _shot("game_02_ghost")
		var result := campus.confirm_build()
		print("build result ", result.get("ok", false), " ", result.get("error", ""))
		await get_tree().create_timer(0.4).timeout
		await _shot("game_03_built")
		GameState.set_speed(3)
		await get_tree().create_timer(7.0).timeout
		await _shot("game_04_activity")
		GameState.set_speed(1)
		var classroom := GameState.school.facility_of_type("classroom")
		if not classroom.is_empty():
			campus.select_facility(int(classroom[0].id))
			await get_tree().create_timer(0.3).timeout
			await _shot("game_05_facility")
	var school := GameState.school
	print("day %d clock %s money %.0f rep %d students %d" % [
		school.day, school.clock_text(), school.money, school.rep, school.students.size()])
	for s in school.students:
		print("  %s state=%s act=%s tile=(%.1f,%.1f)" % [
			s.name, s.state, s.activity, s.x, s.y])
	get_tree().quit(0)


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "res://tools/art/preview/%s.png" % label
	img.save_png(path)
	print("screenshot %s %s" % [label, img.get_size()])
