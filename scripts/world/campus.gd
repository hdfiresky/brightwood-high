extends Node2D
class_name Campus
## Owns the isometric world: baked ground, y-sorted buildings, characters,
## props, selection and the build placement ghost.

signal facility_selected(fid: int)
signal selection_cleared
signal build_state_changed(active: bool)
signal build_preview_changed(valid: bool, message: String)
signal facility_built(fid: int)
signal student_selected(sid: int)

const GRID := 24
const GROUND_W := 768
const GROUND_H := 384
const GROUND_ORIGIN := Vector2(-368, 0)
const WATER_PERIOD := 0.55

var school: School
var build_type := ""
var build_tile := Vector2i(-1, -1)
var build_valid := false
var selected_fid := 0

var _ground: Sprite2D
var _ground_textures: Array[ImageTexture] = []
var _water_frame := 0
var _water_timer := 0.0
var _ysort: Node2D
var _ghost: Sprite2D
var _views: Dictionary = {}
var _student_views: Dictionary = {}
var _prop_nodes: Array[Node2D] = []
var _tile_images: Dictionary = {}
var _decals: Array[Image] = []
var _tap_start := Vector2.ZERO
var _tap_time := 0
var _tap_index := -1


func _ready() -> void:
	z_as_relative = true
	_ground = Sprite2D.new()
	_ground.centered = false
	_ground.position = GROUND_ORIGIN
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground.z_index = -20
	add_child(_ground)
	_ysort = Node2D.new()
	_ysort.y_sort_enabled = true
	add_child(_ysort)
	_ghost = Sprite2D.new()
	_ghost.centered = false
	_ghost.visible = false
	_ghost.z_index = 60
	_ghost.modulate = Color(1, 1, 1, 0.7)
	add_child(_ghost)


func setup(school_ref: School) -> void:
	school = school_ref
	_load_tiles()
	_bake_all_ground()
	rebuild()
	if not school.income_pulse.is_connected(_on_income_pulse):
		school.income_pulse.connect(_on_income_pulse)


func _on_income_pulse(amount: float) -> void:
	if school == null:
		return
	GameState.play_sfx("coin")
	var rooms := school.facility_of_type("classroom")
	if rooms.is_empty():
		return
	var f: Dictionary = rooms[0]
	var base := IsoUtil.footprint_vertex(f.gx, f.gy, f.w, f.h)
	var label := UIKit.label("+%s" % UIKit.money(amount), 7, Color(0.99, 0.87, 0.42))
	label.z_index = 70
	label.position = base + Vector2(-14, -96)
	_ysort.add_child(label)
	var tw := create_tween()
	tw.tween_property(label, "position:y", label.position.y - 20.0, 0.9)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 0.9).set_delay(0.25)
	tw.tween_callback(label.queue_free)


# ------------------------------------------------------------------- ground
func _load_tiles() -> void:
	for i in 4:
		_tile_images["grass_%d" % i] = _image("res://assets/tiles/grass_%d.png" % i)
		_tile_images["water_%d" % i] = _image("res://assets/tiles/water_%d.png" % i)
	for i in 3:
		_tile_images["path_%d" % i] = _image("res://assets/tiles/path_%d.png" % i)
		_tile_images["soil_%d" % i] = _image("res://assets/tiles/soil_%d.png" % i)
	_tile_images["plaza"] = _image("res://assets/tiles/plaza.png")
	_decals = [_image("res://assets/tiles/decal_flower_patch.png"),
		_image("res://assets/tiles/decal_leaves.png")]


func _image(path: String) -> Image:
	var tex: Texture2D = load(path)
	if tex == null:
		return Image.create(32, 16, false, Image.FORMAT_RGBA8)
	return tex.get_image()


func _bake_all_ground() -> void:
	_ground_textures.clear()
	for frame in 4:
		var img := _bake_ground(frame)
		_ground_textures.append(ImageTexture.create_from_image(img))
	_ground.texture = _ground_textures[0]


func _bake_ground(frame: int) -> Image:
	var img := Image.create(GROUND_W, GROUND_H, false, Image.FORMAT_RGBA8)
	for y in GRID:
		for x in GRID:
			var key := "grass_%d" % ((x * 7 + y * 3) % 4)
			match school.tile_at(x, y):
				GameContent.TILE_PATH:
					key = "path_%d" % ((x + y) % 3)
				GameContent.TILE_PLAZA:
					key = "plaza"
				GameContent.TILE_WATER:
					key = "water_%d" % frame
				GameContent.TILE_SOIL:
					key = "soil_%d" % ((x + y) % 3)
			var tile: Image = _tile_images[key]
			var target := Vector2i(int(round((x - y) * 16 + 368)), int(round((x + y) * 8)))
			img.blend_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), target)
			# occasional flower / leaf decals on plain grass
			if key.begins_with("grass") and (x * 13 + y * 29) % 17 == 0 and (x + y) % 3 != 0:
				var decal := _decals[(x + y) % _decals.size()]
				img.blend_rect(decal, Rect2i(Vector2i.ZERO, decal.get_size()), target)
	return img


func _process(delta: float) -> void:
	if school == null:
		return
	_water_timer += delta
	if _water_timer >= WATER_PERIOD and _ground_textures.size() == 4:
		_water_timer = 0.0
		_water_frame = (_water_frame + 1) % 4
		_ground.texture = _ground_textures[_water_frame]
	_sync_views()


# --------------------------------------------------------------------- views
func rebuild() -> void:
	if school == null:
		return
	for node in _views.values():
		node.queue_free()
	_views.clear()
	for node in _student_views.values():
		node.queue_free()
	_student_views.clear()
	for node in _prop_nodes:
		node.queue_free()
	_prop_nodes.clear()
	_spawn_props()
	selected_fid = 0
	_sync_views()
	queue_redraw()


func _spawn_props() -> void:
	for p in school.props:
		var kind: String = p.kind
		var path := "res://assets/props/%s.png" % kind
		if not ResourceLoader.exists(path):
			continue
		var sprite := Sprite2D.new()
		sprite.texture = load(path) as Texture2D
		sprite.centered = false
		var tex_size := Vector2(sprite.texture.get_size())
		sprite.position = Vector2(-tex_size.x * 0.5, -tex_size.y + 4)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var node := Node2D.new()
		node.position = IsoUtil.tile_center(int(p.x), int(p.y))
		node.add_child(sprite)
		_ysort.add_child(node)
		_prop_nodes.append(node)


func _sync_views() -> void:
	var live_facs: Dictionary = {}
	for f in school.facilities:
		live_facs[f.id] = true
		var view: FacilityView = _views.get(f.id, null)
		if view == null:
			view = FacilityView.new()
			_ysort.add_child(view)
			# Sort facilities before walkers so an equal y (the tiles beside a
			# building's front corner) leaves the student drawn on top.
			_ysort.move_child(view, 0)
			view.setup(f)
			view.position = IsoUtil.footprint_vertex(f.gx, f.gy, f.w, f.h)
			_views[f.id] = view
		var active: bool = school.occupants_of(f.id) > 0
		view.refresh(f, active)
		view.set_selected(f.id == selected_fid)
	for key in _views.keys():
		if not live_facs.has(key):
			_views[key].queue_free()
			_views.erase(key)
	var live_students: Dictionary = {}
	for s in school.students:
		live_students[s.id] = true
		var sv: StudentView = _student_views.get(s.id, null)
		if sv == null:
			sv = StudentView.new()
			var sheet: Texture2D = load("res://assets/chars/student_%02d.png" % int(s.variant))
			sv.setup(sheet, false, s.id)
			_ysort.add_child(sv)
			_student_views[s.id] = sv
		sv.sync_student(s)
	for key in _student_views.keys():
		if not live_students.has(key):
			_student_views[key].queue_free()
			_student_views.erase(key)
	for t in school.teachers:
		var key := -int(t.id)
		var tv: StudentView = _student_views.get(key, null)
		if tv == null:
			tv = StudentView.new()
			var sheet: Texture2D = load("res://assets/chars/teacher_%02d.png" % int(t.variant))
			tv.setup(sheet, true, key)
			_ysort.add_child(tv)
			_student_views[key] = tv
		tv.sync_teacher(t)
	# teachers removed with their positive-id counterparts is impossible, guard
	for key in _student_views.keys():
		if key < 0:
			var tid := -int(key)
			var found := false
			for t in school.teachers:
				if t.id == tid:
					found = true
					break
			if not found:
				_student_views[key].queue_free()
				_student_views.erase(key)
	_update_occlusion()


## Fade any building that a walker is currently behind, so a student never
## disappears under a roof while walking past.
func _update_occlusion() -> void:
	for id in _views:
		_views[id].set_ghosted(false)
	for key in _student_views:
		var sv: StudentView = _student_views[key]
		if sv == null:
			continue
		for id in _views:
			var view: FacilityView = _views[id]
			if view.occlusion_rect().has_point(sv.position - view.position):
				view.set_ghosted(true)
				break


# ---------------------------------------------------------------- selection
func select_facility(fid: int) -> void:
	selected_fid = fid
	queue_redraw()
	for key in _views.keys():
		_views[key].set_selected(key == fid)
	facility_selected.emit(fid)


func clear_selection() -> void:
	if selected_fid == 0:
		return
	selected_fid = 0
	for key in _views.keys():
		_views[key].set_selected(false)
	queue_redraw()
	selection_cleared.emit()


func selected_facility() -> Dictionary:
	if school == null or selected_fid == 0:
		return {}
	return school.facility_by_id(selected_fid)


# -------------------------------------------------------------------- build
func begin_build(fid_type: String) -> void:
	if school == null or not GameContent.FACILITIES.has(fid_type):
		return
	build_type = fid_type
	selected_fid = 0
	for key in _views.keys():
		_views[key].set_selected(false)
	_ghost.texture = load("res://assets/facilities/%s.png" % fid_type) as Texture2D
	_ghost.visible = true
	_ghost.modulate = Color(1, 1, 1, 0.7)
	var start := _default_build_tile()
	_set_build_tile(start)
	build_state_changed.emit(true)
	selection_cleared.emit()


func cancel_build() -> void:
	if build_type == "":
		return
	build_type = ""
	_ghost.visible = false
	build_tile = Vector2i(-1, -1)
	build_valid = false
	queue_redraw()
	build_state_changed.emit(false)


func confirm_build() -> Dictionary:
	if build_type == "" or not build_valid:
		return {"ok": false, "error": "Invalid placement"}
	var type := build_type
	var result := GameState.try_build(type, build_tile.x, build_tile.y)
	if result.ok:
		var f: Dictionary = result.facility
		cancel_build()
		_sync_views()
		select_facility(f.id)
		facility_built.emit(f.id)
	return result


func _default_build_tile() -> Vector2i:
	var def: Dictionary = GameContent.FACILITIES[build_type]
	var size: int = def.size
	var best := Vector2i(-1, -1)
	var best_score := 9999
	for gy in range(0, GRID - size + 1):
		for gx in range(0, GRID - size + 1):
			if school.placement_error(build_type, gx, gy) != "":
				continue
			var score: int = absi(gx - 12) + absi(gy - 12)
			# prefer open grass over paving over the walkways or the flower beds
			for y in range(gy, gy + size):
				for x in range(gx, gx + size):
					var t: int = school.tile_at(x, y)
					if t == GameContent.TILE_PATH or t == GameContent.TILE_SOIL:
						score += 6
			if score < best_score:
				best_score = score
				best = Vector2i(gx, gy)
	if best.x >= 0:
		return best
	return Vector2i(1, 1)


func _set_build_tile(tile: Vector2i) -> void:
	if build_type == "":
		return
	var def: Dictionary = GameContent.FACILITIES[build_type]
	var size: int = def.size
	tile.x = clampi(tile.x, 0, GRID - size)
	tile.y = clampi(tile.y, 0, GRID - size)
	build_tile = tile
	var error := school.placement_error(build_type, tile.x, tile.y)
	build_valid = error == ""
	_ghost.position = IsoUtil.facility_sprite_pos(tile.x, tile.y, size, size)
	_ghost.modulate = Color(1, 1, 1, 0.75) if build_valid else Color(1, 0.45, 0.4, 0.6)
	queue_redraw()
	build_preview_changed.emit(build_valid, error if error != "" else "Tap Place to build")

# --------------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_tap_start = touch.position
			_tap_time = Time.get_ticks_msec()
			_tap_index = touch.index
		elif touch.index == _tap_index:
			var moved := touch.position.distance_to(_tap_start)
			var elapsed := Time.get_ticks_msec() - _tap_time
			if moved < 14 and elapsed < 600:
				_handle_tap(touch.position)


func _handle_tap(screen_pos: Vector2) -> void:
	if school == null:
		return
	var world: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	var tile := IsoUtil.world_to_tile(world)
	if build_type != "":
		_set_build_tile(tile)
		return
	var f := _facility_under(world, tile)
	if f.is_empty():
		var sid := _student_under(world)
		if sid != 0:
			student_selected.emit(sid)
			return
		clear_selection()
	else:
		select_facility(f.id)


## Returns a tapped student id, or 0. Character sprites stand above their feet
## position, so the hit box reaches upward from the ground point.
func _student_under(world: Vector2) -> int:
	var best := 0
	var best_d := 999.0
	for key in _student_views:
		if int(key) <= 0:
			continue
		var sv: StudentView = _student_views[key]
		var p: Vector2 = sv.position
		if absf(world.x - p.x) > 10.0:
			continue
		if world.y > p.y + 4.0 or world.y < p.y - 28.0:
			continue
		var d: float = absf(world.x - p.x) + absf(world.y - (p.y - 12.0))
		if d < best_d:
			best_d = d
			best = int(key)
	return best


## Facilities are drawn above their footprint, so tapping a roof or wall must
## still select the building. Prefer the ground tile, then the front-most
## sprite rectangle that contains the point.
func _facility_under(world: Vector2, tile: Vector2i) -> Dictionary:
	if tile.x >= 0 and tile.y >= 0 and tile.x < GRID and tile.y < GRID:
		var direct := school.facility_at_tile(tile.x, tile.y)
		if not direct.is_empty():
			return direct
	var best: Dictionary = {}
	var best_depth := -1
	for f in school.facilities:
		var size: Vector2 = Vector2(128, 96) if int(f.w) >= 3 else Vector2(64, 64)
		var rect := Rect2(IsoUtil.facility_sprite_pos(f.gx, f.gy, f.w, f.h), size)
		if not rect.has_point(world):
			continue
		var depth: int = int(f.gx + f.gy)
		if depth > best_depth:
			best_depth = depth
			best = f
	return best


func refresh_after_change() -> void:
	_sync_views()
	queue_redraw()


# ---------------------------------------------------------------------- draw
func _draw() -> void:
	if school == null:
		return
	if selected_fid != 0:
		var f := school.facility_by_id(selected_fid)
		if not f.is_empty():
			_outline_footprint(f.gx, f.gy, f.w, f.h, Color(1.0, 0.86, 0.42, 0.9), 2.0)
	if build_type != "" and build_tile.x >= 0:
		var def: Dictionary = GameContent.FACILITIES[build_type]
		var size: int = def.size
		var color := Color(0.48, 0.86, 0.44, 0.9) if build_valid else Color(0.92, 0.36, 0.32, 0.9)
		var fill := Color(0.48, 0.86, 0.44, 0.18) if build_valid else Color(0.92, 0.36, 0.32, 0.22)
		for y in range(build_tile.y, build_tile.y + size):
			for x in range(build_tile.x, build_tile.x + size):
				var pts := IsoUtil.diamond(x, y)
				draw_colored_polygon(pts, fill)
		_outline_footprint(build_tile.x, build_tile.y, size, size, color, 2.0)


func _outline_footprint(gx: int, gy: int, w: int, h: int, color: Color, width: float) -> void:
	var corners := PackedVector2Array([
		IsoUtil.grid_to_world(float(gx), float(gy)),
		IsoUtil.grid_to_world(float(gx + w), float(gy)),
		IsoUtil.grid_to_world(float(gx + w), float(gy + h)),
		IsoUtil.grid_to_world(float(gx), float(gy + h)),
		IsoUtil.grid_to_world(float(gx), float(gy)),
	])
	draw_polyline(corners, color, width)
