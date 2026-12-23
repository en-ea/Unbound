extends Node3D
## Dev only: photographs every Signature choice for the character screen's cards, into one sheet
## (assets/ui/signature_icons.webp) read by ui/style_picker.gd. Run after make_signature.py:
##   <godot> --path game res://scenes/look_icons.tscn

const SIZE := 128
const COLUMNS := 12
const OUT := "res://assets/ui/signature_icons.webp"
## What the camera frames for each slot: [height, size, turn].
const FRAMES := {"eyes": [1.675, 0.36, 0.0], "brows": [1.69, 0.36, 0.0], "nose": [1.65, 0.36, 34.0], "mouth": [1.62, 0.34, 0.0], "ears": [1.7, 0.5, 26.0],
	"marks": [1.66, 0.4, 10.0], "beard": [1.64, 0.42, 18.0], "hair": [1.7, 0.64, 28.0], "head": [1.79, 0.9, 24.0], "extra": [1.7, 0.56, 24.0],
	"top": [1.16, 1.22, 18.0], "legs": [0.56, 1.2, 14.0], "feet": [0.25, 0.84, 34.0], "shoulders": [1.45, 0.86, 30.0], "back": [1.2, 1.45, 148.0], "looks": [1.1, 2.3, 18.0]}


## The order of the pictures: "slot:choice", then "looks:name".
static func order() -> Array[String]:
	var out: Array[String] = []
	for slot: String in SignatureLook.PARTS:
		for c: String in SignatureLook.PARTS[slot]:
			out.append(slot + ":" + c)
	for l: String in SignatureLook.LOOKS:
		out.append("looks:" + l)
	return out


func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE * 2, SIZE * 2)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	env.environment.ambient_light_energy = 0.5
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 30, 0)
	sun.light_energy = 0.85
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(cam)
	var v := CharacterVisual.new()
	v.is_player_look = false
	v.hero_look = CharacterLook.new()
	v.hero_look.style = "signature"
	view.add_child(v)
	var names := order()
	var sheet := Image.create_empty(COLUMNS * SIZE, ceili(names.size() / float(COLUMNS)) * SIZE, false, Image.FORMAT_RGBA8)
	for i in names.size():
		var slot := names[i].get_slice(":", 0)
		var choice := names[i].get_slice(":", 1)
		var look := CharacterLook.new()
		look.style = "signature"
		look.sig_parts.merge({"top": "artisan", "head": "none", "hair": "parted"}, true)
		look.sig_colors["Skin"] = SignatureLook.SKINS[2]
		if slot == "looks":
			SignatureLook.wear(look, choice)
		else:
			look.sig_parts[slot] = choice
		if slot in ["beard", "marks", "ears"]:
			look.sig_parts["hair"] = "cropped"
		elif slot == "head":
			look.sig_parts["hair"] = "bob"
		v.hero_look = look
		v.apply_hero_look()
		var f: Array = FRAMES[slot]
		v.rotation_degrees.y = f[2]
		cam.position = Vector3(0, f[0], 4)
		cam.size = f[1]
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var shot := view.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		shot.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(shot, Rect2i(0, 0, SIZE, SIZE), Vector2i(i % COLUMNS, i / COLUMNS) * SIZE)
	sheet.save_webp(ProjectSettings.globalize_path(OUT), true, 0.9)
	print("ICONS ", names.size())
	get_tree().quit()
