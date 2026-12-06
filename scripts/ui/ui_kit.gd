class_name UIKit
extends RefCounted
## Small helper library for the hand-made pixel UI: bitmap fonts, nine-slice
## panels and chunky buttons.

const UI := "res://assets/ui/"

const INK := Color(0.29, 0.23, 0.19)
const CREAM := Color(0.972, 0.937, 0.847)
const GOLD := Color(0.95, 0.76, 0.31)
const WHITE := Color(1, 1, 1)
const SOFT := Color(0.85, 0.9, 0.94)
const MUTED := Color(0.7, 0.66, 0.6)

static var font_small: FontFile
static var font_big: FontFile


static func ensure_fonts() -> void:
	if font_small != null:
		return
	# Load through the resource importer so the font works from an exported PCK,
	# where only the imported fontdata (not the raw .fnt) is shipped.
	font_small = load("res://assets/fonts/font.fnt") as FontFile
	font_big = load("res://assets/fonts/font2x.fnt") as FontFile
	if font_small == null or font_big == null:
		font_small = FontFile.new()
		font_small.load_bitmap_font("res://assets/fonts/font.fnt")
		font_big = FontFile.new()
		font_big.load_bitmap_font("res://assets/fonts/font2x.fnt")


static func font_big_or_small(size: int) -> FontFile:
	ensure_fonts()
	return font_big if size >= 12 else font_small


static func text_size_for(size: int) -> int:
	return 14 if size >= 12 else 7


static func label(text: String, size: int = 7, color: Color = INK) -> Label:
	ensure_fonts()
	var l := Label.new()
	l.add_theme_font_override("font", font_big_or_small(size))
	l.add_theme_font_size_override("font_size", text_size_for(size))
	l.add_theme_color_override("font_color", color)
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func shadowed(text: String, size: int = 7, color: Color = WHITE,
		shadow: Color = Color(0.1, 0.09, 0.08, 0.85)) -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := label(text, size, shadow)
	back.position = Vector2(1, 1)
	holder.add_child(back)
	var front := label(text, size, color)
	holder.add_child(front)
	holder.custom_minimum_size = Vector2(0, text_size_for(size) + 2)
	return holder


static func stylebox(texture_name: String, margin: float = 8.0,
		tint: Color = Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI + texture_name + ".png") as Texture2D
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.modulate_color = tint
	return sb


static func panel(texture_name: String = "panel_cream", margin: float = 8.0) -> NinePatchRect:
	var p := NinePatchRect.new()
	p.texture = load(UI + texture_name + ".png") as Texture2D
	p.patch_margin_left = margin
	p.patch_margin_right = margin
	p.patch_margin_top = margin
	p.patch_margin_bottom = margin
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


static func panel_container(texture_name: String = "panel_cream", margin: float = 8.0) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", stylebox(texture_name, 8.0))
	pc.mouse_filter = Control.MOUSE_FILTER_STOP
	return pc


static func button(text_value: String, texture_name: String = "btn_cream",
		font_size: int = 7, font_color: Color = INK) -> Button:
	ensure_fonts()
	var b := Button.new()
	b.text = text_value
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.add_theme_stylebox_override("normal", stylebox(texture_name, 6.0))
	b.add_theme_stylebox_override("hover", stylebox(texture_name, 6.0, Color(1.08, 1.08, 1.08)))
	b.add_theme_stylebox_override("pressed", stylebox(texture_name, 6.0, Color(0.86, 0.86, 0.86)))
	b.add_theme_stylebox_override("disabled", stylebox(texture_name, 6.0, Color(0.72, 0.72, 0.72)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_override("font", font_big_or_small(font_size))
	b.add_theme_font_size_override("font_size", text_size_for(font_size))
	b.add_theme_color_override("font_color", font_color)
	b.add_theme_color_override("font_hover_color", font_color)
	b.add_theme_color_override("font_pressed_color", font_color)
	b.add_theme_color_override("font_disabled_color", Color(0.4, 0.37, 0.34))
	return b


static func icon_button(icon_name: String, texture_name: String = "btn_cream") -> Button:
	var b := button("", texture_name)
	b.icon = load(UI + "icon_" + icon_name + ".png") as Texture2D
	b.expand_icon = false
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


static func icon(path: String, size: int = 16) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path) as Texture2D
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func ui_icon(name: String, size: int = 16) -> TextureRect:
	return icon(UI + "icon_" + name + ".png", size)


static func fac_icon(name: String, size: int = 16) -> TextureRect:
	return icon(UI + "fac_" + name + ".png", size)


static func hbox(separation: int = 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func vbox(separation: int = 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func money(value: float) -> String:
	var v := int(round(value))
	if v >= 100000:
		return "$%dk" % int(v / 1000)
	if v >= 10000:
		return "$%.1fk" % (v / 1000.0)
	return "$%s" % _thousands(v)


static func _thousands(value: int) -> String:
	var s := str(abs(value))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if value < 0 else "") + out
