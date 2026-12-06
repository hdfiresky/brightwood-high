extends Node2D
## Development harness: renders a small slice of the game at real scale so art
## can be judged in context. Not part of the shipping game.

const W := 768
const H := 400
const ORIGIN_X := 368.0

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.32, 0.46, 0.56))
	var ground := _bake_ground()
	var gs := Sprite2D.new()
	gs.texture = ImageTexture.create_from_image(ground)
	gs.centered = false
	gs.position = Vector2(-ORIGIN_X, 0)
	gs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(gs)

	var fac_tex: Texture2D = load("res://assets/facilities/classroom.png")
	var fac := Sprite2D.new()
	fac.texture = fac_tex
	fac.centered = false
	# footprint 3x3 at grid (3,3): base bottom vertex at world (0,48)
	fac.position = Vector2(-64, 48 - 92)
	add_child(fac)

	var lib_tex: Texture2D = load("res://assets/facilities/library.png")
	var lib := Sprite2D.new()
	lib.texture = lib_tex
	lib.centered = false
	lib.position = Vector2(96 - 64, 80 - 92)
	add_child(lib)

	var tree_tex: Texture2D = load("res://assets/props/tree_oak.png")
	var tree := Sprite2D.new()
	tree.texture = tree_tex
	tree.centered = false
	tree.position = Vector2(-120, 108 - 47)
	add_child(tree)

	for i in 3:
		var sheet: Texture2D = load("res://assets/chars/student_%02d.png" % i)
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2(0, 0, 16, 24)
		var s := Sprite2D.new()
		s.texture = at
		s.centered = false
		var tx := 16 + i * 20
		var ty := 176 + i * 10
		s.position = Vector2(tx - 8, ty - 24)
		add_child(s)

	var font := FontFile.new()
	var err := font.load_bitmap_font("res://assets/fonts/font.fnt")
	print("font load err=", err)
	var font2 := FontFile.new()
	font2.load_bitmap_font("res://assets/fonts/font2x.fnt")

	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 7)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	label.text = "Brightwood High - Tap BUILD to add a classroom"
	label.position = Vector2(12, 12)
	add_child(label)

	var label2 := Label.new()
	label2.add_theme_font_override("font", font2)
	label2.add_theme_font_size_override("font_size", 14)
	label2.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	label2.text = "Students 12  Funds $2,480"
	label2.position = Vector2(12, 30)
	add_child(label2)

	var panel_tex: Texture2D = load("res://assets/ui/panel_cream.png")
	var np := NinePatchRect.new()
	np.texture = panel_tex
	np.patch_margin_left = 8
	np.patch_margin_right = 8
	np.patch_margin_top = 8
	np.patch_margin_bottom = 8
	np.size = Vector2(180, 60)
	np.position = Vector2(420, 20)
	add_child(np)
	var pl := Label.new()
	pl.add_theme_font_override("font", font)
	pl.add_theme_font_size_override("font_size", 7)
	pl.add_theme_color_override("font_color", Color(0.28, 0.22, 0.17))
	pl.text = "Cafeteria\nCapacity 6\n+$4 / min"
	pl.position = Vector2(12, 12)
	np.add_child(pl)

	var icon := TextureRect.new()
	icon.texture = load("res://assets/ui/icon_coin.png")
	icon.position = Vector2(430, 90)
	add_child(icon)
	var icon2 := TextureRect.new()
	icon2.texture = load("res://assets/ui/fac_classroom.png")
	icon2.position = Vector2(460, 90)
	add_child(icon2)
	var btn := NinePatchRect.new()
	btn.texture = load("res://assets/ui/btn_green.png")
	btn.patch_margin_left = 6
	btn.patch_margin_right = 6
	btn.patch_margin_top = 6
	btn.patch_margin_bottom = 6
	btn.size = Vector2(110, 26)
	btn.position = Vector2(420, 120)
	add_child(btn)

	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	shot.save_png("res://tools/art/preview/godot_test.png")
	print("saved screenshot ", shot.get_size())
	get_tree().quit()


func _bake_ground() -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.30, 0.44, 0.26))
	var grass: Array[Image] = []
	for i in 4:
		var gi: Image = load("res://assets/tiles/grass_%d.png" % i).get_image()
		grass.append(gi)
	var path_img: Image = load("res://assets/tiles/path_0.png").get_image()
	var plaza_img: Image = load("res://assets/tiles/plaza.png").get_image()
	var water_img: Image = load("res://assets/tiles/water_0.png").get_image()
	for y in range(0, 24):
		for x in range(0, 24):
			var im: Image
			if x >= 4 and x <= 6 and y >= 4 and y <= 6:
				im = plaza_img
			elif x == 8 or y == 8:
				im = path_img
			elif x >= 16 and y >= 16 and x <= 18 and y <= 18:
				im = water_img
			else:
				im = grass[(x * 7 + y * 3) % 4]
			var px := (x - y) * 16 + ORIGIN_X
			var py := (x + y) * 8
			img.blend_rect(im, Rect2i(0, 0, 32, 16), Vector2i(px, py))
	return img
