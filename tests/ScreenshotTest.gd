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
			# Occlusion: park a walker on the tile behind the classroom and
			# require the building to fade instead of hiding them.
			var f: Dictionary = classroom[0]
			if not GameState.school.students.is_empty():
				var walker: Dictionary = GameState.school.students[0]
				walker.x = float(f.gx) + 1.5
				walker.y = float(f.gy) - 0.5
				walker.moving = false
				await get_tree().create_timer(0.45).timeout
				var fv: FacilityView = campus._views.get(int(f.id))
				if fv:
					print("occlusion: ghosted=%s alpha=%.2f" % [str(fv.is_ghosted()), fv.modulate.a])
					await _shot("game_12_occlusion")
			if hud:
				hud._on_upgrade()
				await get_tree().create_timer(0.3).timeout
				print("after upgrade: panel=%s campus_sel=%d hud_sel=%d" % [
					str(hud._facility_panel.visible), campus.selected_fid, hud._selected_fid])
				hud._close_facility()
				await get_tree().create_timer(0.2).timeout
				print("after close: panel=%s" % str(hud._facility_panel.visible))
	# Long-game screens: give the demo save some progress to display.
	GameState.school.insight = 26
	GameState.school.money = 4200
	GameState.school.rep = 46
	GameState.school.alumni = 3
	GameState.school.milestones_done = 8
	GameState.school.contract = {"kind": "academics", "target": 45.0,
		"deadline": 12, "money": 526, "insight": 6, "rep": 3}
	var hud2: GameHUD = get_tree().root.find_child("HUD", true, false)
	if hud2:
		hud2._open_roster(0)
		await get_tree().create_timer(0.4).timeout
		await _shot("game_06_students")
		hud2._close_sheets()
		await get_tree().create_timer(0.2).timeout
		hud2._open_staff()
		await get_tree().create_timer(0.3).timeout
		await _shot("game_07_staff")
		hud2._close_sheets()
		await get_tree().create_timer(0.2).timeout
		hud2._open_research()
		await get_tree().create_timer(0.3).timeout
		await _shot("game_08_research")
		hud2._close_sheets()
		await get_tree().create_timer(0.2).timeout
		hud2._open_goals()
		await get_tree().create_timer(0.3).timeout
		await _shot("game_09_goals")
		hud2._close_sheets()
		await get_tree().create_timer(0.2).timeout
		var choice: Dictionary = GameContent.CHOICES["film_crew"]
		GameState.school.pending_choice = {"id": "film_crew", "title": choice.title,
			"body": choice.body, "options": choice.options}
		hud2._on_choice(GameState.school.pending_choice)
		await get_tree().create_timer(0.3).timeout
		await _shot("game_10_decision")
		hud2._choice_ui.visible = false
		GameState.school.pending_choice = {}
		GameState.set_speed(1)
		hud2._on_term({"term": 4, "year": 1, "graduates": 2, "students": 9,
			"credit": 260, "alumni": 5})
		await get_tree().create_timer(0.3).timeout
		await _shot("game_11_term")
		hud2.close_modal()
		hud2._open_settings()
		await get_tree().create_timer(0.3).timeout
		await _shot("game_13_settings")
	print("music: on=%s playing=%s stream=%s" % [
		str(GameState.music_on), str(GameState.is_music_playing()),
		str(GameState._music_player.stream.resource_path if GameState._music_player.stream else "-")])
	var mstream: AudioStream = GameState._music_player.stream
	if mstream is AudioStreamOggVorbis:
		print("music: loop=%s length=%.1fs" % [str((mstream as AudioStreamOggVorbis).loop), mstream.get_length()])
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
