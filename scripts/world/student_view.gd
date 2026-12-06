class_name StudentView
extends Node2D
## Visual for one student. Owns the animated sprite, shadow and emote bubble.

var student_id: int = 0
var sheet_index: int = 0
var is_teacher := false

var _anim: AnimatedSprite2D
var _shadow: Sprite2D
var _bubble: Node2D
var _bubble_icon: Sprite2D
var _last_bubble := ""
var _name_tag: Label

static var _shadow_tex: Texture2D
const ICON_PATHS := {
	"book": "res://assets/fx/book_0.png",
	"note": "res://assets/fx/note_0.png",
	"heart": "res://assets/fx/heart_0.png",
	"apple": "res://assets/fx/apple_0.png",
	"zzz": "res://assets/fx/zzz_0.png",
	"ball": "res://assets/fx/ball_0.png",
	"sparkle": "res://assets/fx/sparkle_0.png",
	"star": "res://assets/ui/icon_star.png",
}


func setup(sheet: Texture2D, teacher: bool, idx: int) -> void:
	student_id = idx
	is_teacher = teacher
	sheet_index = idx
	if _shadow_tex == null:
		_shadow_tex = _make_shadow()
	_shadow = Sprite2D.new()
	_shadow.texture = _shadow_tex
	_shadow.centered = false
	_shadow.position = Vector2(-7, -4)
	_shadow.modulate = Color(1, 1, 1, 0.55)
	add_child(_shadow)
	_anim = AnimatedSprite2D.new()
	_anim.sprite_frames = _build_frames(sheet, teacher)
	_anim.animation = "down"
	_anim.frame = 0
	_anim.centered = false
	_anim.position = Vector2(-8, -24) if not teacher else Vector2(-9, -28)
	add_child(_anim)
	_bubble = Node2D.new()
	_bubble.visible = false
	_bubble.position = Vector2(-10, -40) if not teacher else Vector2(-10, -46)
	var bubble_sprite := Sprite2D.new()
	bubble_sprite.texture = load("res://assets/ui/bubble.png")
	bubble_sprite.centered = false
	_bubble.add_child(bubble_sprite)
	_bubble_icon = Sprite2D.new()
	_bubble_icon.centered = false
	_bubble_icon.position = Vector2(3, 3)
	_bubble.add_child(_bubble_icon)
	add_child(_bubble)


func _build_frames(sheet: Texture2D, teacher: bool) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var fw := 18 if teacher else 16
	var fh := 28 if teacher else 24
	var dirs := ["down", "left", "right", "up"]
	for row in 4:
		var anim_name: String = dirs[row]
		sf.add_animation(anim_name)
		sf.set_animation_loop(anim_name, true)
		sf.set_animation_speed(anim_name, 8.0)
		for f in 4:
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(f * fw, row * fh, fw, fh)
			sf.add_frame(anim_name, at)
	return sf


func _make_shadow() -> Texture2D:
	var img := Image.create(14, 6, false, Image.FORMAT_RGBA8)
	for y in 6:
		for x in 14:
			var nx := (x - 6.5) / 6.5
			var ny := (y - 2.5) / 2.5
			if nx * nx + ny * ny <= 1.0:
				img.set_pixel(x, y, Color(0.06, 0.09, 0.06, 0.45))
	return ImageTexture.create_from_image(img)


func sync_student(s: Dictionary) -> void:
	var world := IsoUtil.grid_to_world(s.x, s.y)
	position = world
	var dir: String = s.dir
	if _anim.animation != dir:
		_anim.animation = dir
	if s.moving:
		_anim.play(dir)
		# walk cycle speed follows movement
		_anim.speed_scale = 1.15
	else:
		_anim.stop()
		_anim.frame = 0
	var show_bubble: bool = s.bubble_t > 0.0 or s.state == "use"
	var bubble_name: String = s.bubble if s.bubble != "" else _bubble_for(s)
	if show_bubble and bubble_name != "":
		_bubble.visible = true
		if bubble_name != _last_bubble:
			_last_bubble = bubble_name
			var path: String = ICON_PATHS.get(bubble_name, ICON_PATHS["sparkle"])
			_bubble_icon.texture = load(path)
			# pale icons (sparkle) would vanish on the cream bubble; tint them gold
			_bubble_icon.modulate = Color(0.88, 0.62, 0.16) if bubble_name == "sparkle" else Color.WHITE
		var t := Time.get_ticks_msec() / 260.0
		_bubble.position.y = (-40 if not is_teacher else -46) + sin(t) * 1.5
	else:
		_bubble.visible = false


func _bubble_for(s: Dictionary) -> String:
	match s.activity:
		"class", "study":
			return "book"
		"eat":
			return "apple"
		"club":
			return "note"
		"play", "sport":
			return "ball"
		"relax":
			return "sparkle"
	return "sparkle"


func sync_teacher(t: Dictionary) -> void:
	position = IsoUtil.grid_to_world(t.x, t.y)
	var dir: String = t.dir
	if _anim.animation != dir:
		_anim.animation = dir
	if t.moving:
		_anim.play(dir)
		_anim.speed_scale = 1.0
	else:
		_anim.stop()
		_anim.frame = 0
	_bubble.visible = false


func set_selected(on: bool) -> void:
	modulate = Color(1.35, 1.3, 1.05) if on else Color.WHITE
