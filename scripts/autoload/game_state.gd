extends Node
## Global game state: owns the simulation, drives time, saves and loads.

signal facilities_changed
signal state_ready
signal event_started(event: Dictionary)
signal toast_requested(text: String)
signal offline_earned(info: Dictionary)
signal student_joined(student: Dictionary)
signal settings_changed
signal choice_requested(choice: Dictionary)
signal term_ended(report: Dictionary)
signal research_changed
signal staff_changed
signal world_reset

const SAVE_PATH := "user://brightwood_save.json"
const SETTINGS_PATH := "user://brightwood_settings.json"
const MUSIC_PATH := "res://assets/music/campus_day.ogg"
const MUSIC_DB := -7.0
const AUTOSAVE_INTERVAL := 20.0

var school: School
var speed: int = 1
var paused := false
var sound_on := true
var music_on := true
var has_save := false
var offline_info: Dictionary = {}
var last_saved_unix: int = 0

var _autosave_timer := 0.0
var _ui_timer := 0.0
var _seen_event_key := ""
var _seen_choice_key := ""
var _seen_term_key := 0
var _sfx_player: AudioStreamPlayer
var _sfx_cache: Dictionary = {}
var _music_player: AudioStreamPlayer
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = "Master"
	_sfx_player.volume_db = -6.0
	add_child(_sfx_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	_music_player.volume_db = -40.0
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player)
	load_settings()
	if not load_game():
		new_game()
	state_ready.emit()
	_start_music()


## The campus theme, looped forever. Fades in on start so it never cuts in.
func _start_music() -> void:
	if _music_player == null:
		return
	# Headless runs (tests, exports) have no audio device; skip the loop so it
	# does not hold the decoded stream open at exit.
	if AudioServer.get_driver_name().to_lower() == "dummy":
		return
	if not music_on:
		_stop_music(true)
		return
	if _music_player.playing:
		_fade_music(MUSIC_DB, 0.8)
		return
	if _music_player.stream == null:
		if not ResourceLoader.exists(MUSIC_PATH):
			return
		var stream: AudioStream = load(MUSIC_PATH)
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_music_player.stream = stream
	_music_player.volume_db = -40.0
	_music_player.play()
	_fade_music(MUSIC_DB, 2.5)


func _stop_music(instant: bool = false) -> void:
	if _music_player == null:
		return
	if instant:
		if _music_tween != null and _music_tween.is_valid():
			_music_tween.kill()
		_music_player.stop()
		return
	var tw := _fade_music(-40.0, 0.6)
	tw.tween_callback(_music_player.stop)


func _fade_music(db: float, seconds: float) -> Tween:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", db, seconds)
	return _music_tween


func is_music_playing() -> bool:
	return _music_player != null and _music_player.playing


## Play a short generated effect by name (click, select, coin, build, upgrade,
## error). No-op when sound is off or the effect is missing.
func play_sfx(name: String) -> void:
	if not sound_on or _sfx_player == null:
		return
	if not _sfx_cache.has(name):
		var path := "res://assets/sfx/%s.wav" % name
		if not ResourceLoader.exists(path):
			return
		_sfx_cache[name] = load(path)
	var stream: AudioStream = _sfx_cache[name]
	if stream == null:
		return
	_sfx_player.stream = stream
	_sfx_player.play()


func new_game() -> void:
	school = School.new()
	has_save = false
	offline_info = {}
	_seen_event_key = ""
	_seen_choice_key = ""
	_seen_term_key = 0
	last_saved_unix = int(Time.get_unix_time_from_system())
	speed = 1
	paused = false
	save_now()
	facilities_changed.emit()


func _process(delta: float) -> void:
	if school == null:
		return
	if not paused and speed > 0:
		school.tick(delta, float(speed))
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_now()
	_ui_timer += delta
	if _ui_timer > 0.4:
		_ui_timer = 0.0
		_check_progress()


func _check_progress() -> void:
	# Every simulation system queues player-facing messages here.
	while not school.notices.is_empty():
		toast_requested.emit(str(school.notices.pop_front()))
	if not school.pending_choice.is_empty():
		var choice := school.pending_choice
		var key := "%d_%s" % [school.day, str(choice.get("id", ""))]
		if key != _seen_choice_key:
			_seen_choice_key = key
			paused = true
			choice_requested.emit(choice)
	if not school.last_term_report.is_empty():
		var report := school.last_term_report
		var term_key := int(report.get("key", 0))
		if term_key != _seen_term_key:
			_seen_term_key = term_key
			term_ended.emit(report)
	if not school.last_event.is_empty():
		var ev := school.last_event
		var key2 := "%s_%s" % [ev.get("day", 0), ev.get("type", "")]
		if key2 != _seen_event_key:
			_seen_event_key = key2
			event_started.emit(ev)


func _has_upgraded() -> bool:
	for f in school.facilities:
		if int(f.level) >= 2:
			return true
	return false


func set_speed(value: int) -> void:
	if value == 0:
		paused = true
	else:
		paused = false
		speed = clampi(value, 1, 3)


func cycle_speed() -> void:
	if paused:
		set_speed(1)
	elif speed == 1:
		set_speed(2)
	elif speed == 2:
		set_speed(3)
	else:
		set_speed(0)


func try_build(type: String, gx: int, gy: int) -> Dictionary:
	var result := school.build(type, gx, gy)
	if result.ok:
		facilities_changed.emit()
		save_now()
	return result


func try_upgrade(fid: int) -> Dictionary:
	var result := school.upgrade(fid)
	if result.ok:
		facilities_changed.emit()
		toast_requested.emit("%s is now level %d." % [
			GameContent.facility_name(school.facility_by_id(fid).get("type", "")),
			school.facility_by_id(fid).get("level", 1)])
		save_now()
	return result


func try_sell(fid: int) -> Dictionary:
	var result := school.sell(fid)
	if result.ok:
		facilities_changed.emit()
		toast_requested.emit("Facility removed.")
		save_now()
	return result


func objective() -> Dictionary:
	return school.current_objective()


func try_research(id: String) -> Dictionary:
	var result := school.research(id)
	if result.get("ok", false):
		research_changed.emit()
		save_now()
	return result


func try_research_repeatable(id: String) -> Dictionary:
	var result := school.research_repeatable(id)
	if result.get("ok", false):
		research_changed.emit()
		save_now()
	return result


func try_hire_teacher() -> Dictionary:
	var result := school.hire_teacher()
	if result.get("ok", false):
		staff_changed.emit()
		facilities_changed.emit()
		save_now()
	return result


func try_fire_teacher(tid: int) -> Dictionary:
	var result := school.fire_teacher(tid)
	if result.get("ok", false):
		staff_changed.emit()
		facilities_changed.emit()
		save_now()
	return result


func try_mentor(sid: int) -> Dictionary:
	var result := school.mentor_student(sid)
	if result.get("ok", false):
		save_now()
	return result


func resolve_choice(index: int) -> Dictionary:
	var result := school.resolve_choice(index)
	if result.get("ok", false):
		_seen_choice_key = ""
		paused = false
		save_now()
	return result


func try_prestige() -> Dictionary:
	var result := school.prestige()
	if result.get("ok", false):
		_seen_term_key = 0
		_seen_choice_key = ""
		_seen_event_key = ""
		world_reset.emit()
		save_now()
	return result


# ------------------------------------------------------------------- persist
func save_now() -> void:
	if school == null:
		return
	last_saved_unix = int(Time.get_unix_time_from_system())
	var data := school.to_dict()
	data["saved_unix"] = last_saved_unix
	data["sound_on"] = sound_on
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Could not open save file")
		return
	f.store_string(JSON.stringify(data))
	f.close()
	has_save = true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	if not data.has("version"):
		return false
	var s := School.new()
	if not s.load_dict(data):
		return false
	school = s
	has_save = true
	sound_on = bool(data.get("sound_on", true))
	last_saved_unix = int(data.get("saved_unix", 0))
	if not s.last_event.is_empty():
		_seen_event_key = "%s_%s" % [s.last_event.get("day", 0), s.last_event.get("type", "")]
	if not s.last_term_report.is_empty():
		_seen_term_key = int(s.last_term_report.get("key", 0))
	if not s.pending_choice.is_empty():
		_seen_choice_key = "%d_%s" % [s.day, str(s.pending_choice.get("id", ""))]
	# offline earnings, based on elapsed real time
	if last_saved_unix > 0:
		var elapsed := float(int(Time.get_unix_time_from_system()) - last_saved_unix)
		if elapsed > 300.0:
			var info := school.offline_earnings(elapsed)
			if int(info.money) > 0 or int(info.get("insight", 0)) > 0:
				school.money += float(info.money)
				school.total_earned += float(info.money)
				school.insight += float(info.get("insight", 0))
				offline_info = info
	return true


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	offline_info = {}
	new_game()


func award_offline(seconds: float) -> void:
	if school == null:
		return
	var info := school.offline_earnings(seconds)
	if int(info.money) <= 0 and int(info.get("insight", 0)) <= 0:
		return
	school.money += float(info.money)
	school.total_earned += float(info.money)
	school.insight += float(info.get("insight", 0))
	offline_info = info
	save_now()
	offline_earned.emit(info)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if school != null:
			save_now()
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if _music_tween != null and _music_tween.is_valid():
			_music_tween.kill()
		if _music_player != null:
			_music_player.stop()
			_music_player.stream = null


func _exit_tree() -> void:
	# Release the decoded music before the resource cache is checked at exit.
	if _music_player != null:
		_music_player.stop()
		_music_player.stream = null
		_music_player.free()
		_music_player = null


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		sound_on = bool(parsed.get("sound_on", true))
		music_on = bool(parsed.get("music_on", true))


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"sound_on": sound_on, "music_on": music_on}))
	f.close()


func toggle_sound() -> void:
	sound_on = not sound_on
	save_settings()
	settings_changed.emit()


func toggle_music() -> void:
	music_on = not music_on
	save_settings()
	settings_changed.emit()
	if music_on:
		_start_music()
	else:
		_stop_music()
