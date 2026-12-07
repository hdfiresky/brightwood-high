class_name FacilityView
extends Node2D
## Visual for one facility: building art, level badge, ambient effect and glow.

var facility_id: int = 0
var facility_type := ""
var is_open := false
var footprint := Vector2i(3, 3)

var _sprite: Sprite2D
var _fx: AnimatedSprite2D
var _glow: Sprite2D
var _marker: Sprite2D
var _level_label: Label
var _level_shadow: Label
var _active := false
var _pulse := 0.0
var _ghost_target := 1.0

static var _font: FontFile
static var _glow_tex: Texture2D

const FX_INFO := {
	"classroom": {"name": "sparkle", "offset": Vector2(0, -74)},
	"library": {"name": "sparkle", "offset": Vector2(-18, -86)},
	"laboratory": {"name": "smoke", "offset": Vector2(14, -92)},
	"cafeteria": {"name": "smoke", "offset": Vector2(28, -90)},
	"gym": {"name": "ball", "offset": Vector2(0, -104)},
	"clubroom": {"name": "note", "offset": Vector2(10, -62)},
	"garden": {"name": "sparkle", "offset": Vector2(4, -34)},
	"playground": {"name": "ball", "offset": Vector2(-6, -58)},
	"office": {"name": "sparkle", "offset": Vector2(4, -56)},
}


func setup(f: Dictionary) -> void:
	facility_id = f.id
	facility_type = f.type
	footprint = Vector2i(f.w, f.h)
	var def: Dictionary = GameContent.FACILITIES[facility_type]
	is_open = def.open
	var path := "res://assets/facilities/%s.png" % facility_type
	_sprite = Sprite2D.new()
	_sprite.texture = load(path)
	_sprite.centered = false
	if footprint.x >= 3:
		_sprite.position = Vector2(-64, -92)
	else:
		_sprite.position = Vector2(-32, -60)
	add_child(_sprite)
	# selection bounce target
	if _font == null:
		_font = UIKit.font_big_or_small(7)
	_make_badge()
	_make_fx()
	_make_glow()
	_make_marker()


func _make_badge() -> void:
	var top := -104.0 if footprint.x >= 3 else -66.0
	_level_shadow = Label.new()
	_level_shadow.add_theme_font_override("font", _font)
	_level_shadow.add_theme_font_size_override("font_size", 7)
	_level_shadow.add_theme_color_override("font_color", Color(0.12, 0.1, 0.08, 0.85))
	_level_shadow.position = Vector2(-14, top + 1)
	_level_shadow.z_index = 30
	add_child(_level_shadow)
	_level_label = Label.new()
	_level_label.add_theme_font_override("font", _font)
	_level_label.add_theme_font_size_override("font_size", 7)
	_level_label.add_theme_color_override("font_color", Color(1, 0.93, 0.72))
	_level_label.position = Vector2(-15, top)
	_level_label.z_index = 31
	add_child(_level_label)


func _make_fx() -> void:
	var info: Dictionary = FX_INFO.get(facility_type, {"name": "sparkle", "offset": Vector2(0, -60)})
	_fx = AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("fx")
	sf.set_animation_loop("fx", true)
	sf.set_animation_speed("fx", 7.0)
	var frames := 4
	for i in frames:
		var tex: Texture2D = load("res://assets/fx/%s_%d.png" % [info.name, i])
		if tex == null:
			continue
		sf.add_frame("fx", tex)
	_fx.sprite_frames = sf
	_fx.animation = "fx"
	_fx.position = info.offset
	_fx.visible = false
	_fx.z_index = 20
	add_child(_fx)


func _make_glow() -> void:
	if _glow_tex == null:
		_glow_tex = _make_glow_texture()
	_glow = Sprite2D.new()
	_glow.texture = _glow_tex
	_glow.position = Vector2(0, -34) if footprint.x >= 3 else Vector2(0, -24)
	_glow.modulate = Color(1, 0.9, 0.55, 0.0)
	_glow.z_index = 1
	_glow.material = CanvasItemMaterial.new()
	(_glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(_glow)


func _make_glow_texture() -> Texture2D:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var dx := (x - size * 0.5) / (size * 0.5)
			var dy := (y - size * 0.5) / (size * 0.5)
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 0.86, 0.5, a * a * 0.55))
	return ImageTexture.create_from_image(img)


var _last_level := -1
var _last_active := false


func refresh(f: Dictionary, active: bool) -> void:
	var lv: int = f.level
	if lv != _last_level:
		_last_level = lv
		_level_label.text = "Lv%d" % lv
		_level_shadow.text = _level_label.text
		_level_label.visible = lv > 1
		_level_shadow.visible = lv > 1
	if active != _last_active:
		_last_active = active
		_active = active
		if _fx:
			_fx.visible = active
			if active:
				_fx.play("fx")
			else:
				_fx.stop()


func set_selected(on: bool) -> void:
	if _sprite:
		_sprite.modulate = Color(1.25, 1.22, 1.1) if on else Color.WHITE
	if _marker:
		_marker.visible = on


## Area, in local space, where a walker would be drawn behind this building.
func occlusion_rect() -> Rect2:
	if _sprite == null or _sprite.texture == null:
		return Rect2()
	return Rect2(_sprite.position, Vector2(_sprite.texture.get_width(), _sprite.texture.get_height()))


## Fade the building while someone walks behind it, so nobody disappears
## under a roof. Restores in one step when they are clear.
func set_ghosted(on: bool) -> void:
	_ghost_target = 0.55 if on else 1.0


func is_ghosted() -> bool:
	return _ghost_target < 1.0


func _make_marker() -> void:
	_marker = Sprite2D.new()
	_marker.texture = load("res://assets/ui/icon_star.png") as Texture2D
	_marker.position = Vector2(0, -108) if footprint.x >= 3 else Vector2(0, -72)
	_marker.z_index = 40
	_marker.visible = false
	add_child(_marker)


func _process(delta: float) -> void:
	if _glow != null:
		_pulse += delta
		var target := 0.0
		if _active and (facility_type == "classroom" or facility_type == "office"):
			target = 0.35 + sin(_pulse * 2.0) * 0.08
		_glow.modulate.a = lerpf(_glow.modulate.a, target, delta * 4.0)
	if _marker != null and _marker.visible:
		_marker.position.y = (-108.0 if footprint.x >= 3 else -72.0) + sin(_pulse * 3.0) * 3.0
	if not is_equal_approx(modulate.a, _ghost_target):
		modulate.a = move_toward(modulate.a, _ghost_target, delta * 3.5)
