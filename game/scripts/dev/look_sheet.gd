extends Node3D
## Dev only: a plain studio that lines characters up and saves a picture, without loading the world.
##   <godot> --path game res://scenes/look_sheet.tscn -- --out=path.png [--motion=walk,run,sprint] [--style=signature]
##     [--looks=a,b,c (ready-made outfits)] [--parts=hair:long,head:hood;hair:bun (one figure per ;)] [--face] [--turn=0,90]

func _arg(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.trim_prefix("--" + key + "=")
	return fallback


func _ready() -> void:
	var face := OS.get_cmdline_user_args().has("--face")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.46, 0.55, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	env.environment.ambient_light_energy = 0.42
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	add_child(sun)
	var figures: Array[CharacterVisual] = []
	var motion := _arg("motion")
	var turns := Array(_arg("turn", "20").split(",")).map(func(t: String) -> float: return float(t))
	if motion != "":
		for m in motion.split(","):
			for k in 5:
				var v := _figure()
				figures.append(v)
				v.rotation_degrees.y = 90.0
				v.play_motion({"walk": 1.6, "run": 5.4, "sprint": 7.4}[m])
				v._anim.advance(0.3)
				v._lean.amount = v.LEAN_FIX.get(v._current, 0.0)
				v._anim.seek(v._anim.current_animation_length * k / 5.0, true)
				v._anim.speed_scale = 0.0
				v._speed_felt = v._speed_now
	else:
		var sets: Array = []
		for o in _arg("looks").split(",", false):
			sets.append({"outfit": o})
		for p in _arg("parts").split(";", false):
			var d := {}
			for bit in p.split(","):
				d[bit.get_slice(":", 0)] = bit.get_slice(":", 1)
			sets.append({"parts": d})
		for s: Dictionary in sets:
			for t: float in turns:
				var v := _figure()
				figures.append(v)
				if v.hero_look.style == "signature":
					_dress_signature(v.hero_look, s)
					v.apply_hero_look()
					v.rotation_degrees.y = t
					continue
				if s.has("outfit"):
					v.hero_look.set_outfit(s.outfit)
				for slot: String in s.get("parts", {}):
					if CharacterLook.PALETTES.has(slot):
						v.hero_look.colors[slot] = int(s.parts[slot])
					elif slot == "outfit":
						v.hero_look.set_outfit(s.parts[slot])
					else:
						v.hero_look.parts[slot] = s.parts[slot]
				v.apply_hero_look()
				v.rotation_degrees.y = t
	var per_row := int(_arg("row", "7" if not face else "6"))
	var gap := 1.25 if not face else 0.72
	if motion != "":
		per_row = 5
		gap = 1.5
	var rise := 2.3 if not face else 0.8
	var rows := ceili(float(figures.size()) / per_row)
	for i in figures.size():
		figures[i].position = Vector3((i % per_row - (per_row - 1) * 0.5) * gap, -(i / per_row) * rise, 0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(rows * rise, per_row * gap * 9.0 / 16.0)
	cam.position = Vector3(0, (1.05 if not face else 1.72) - (rows - 1) * rise * 0.5, 8)
	add_child(cam)
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_arg("out"))
	get_tree().quit()


func _dress_signature(look: CharacterLook, s: Dictionary) -> void:
	if s.has("outfit"):
		SignatureLook.wear(look, s.outfit)
	for slot: String in s.get("parts", {}):
		if slot == "look":
			SignatureLook.wear(look, s.parts[slot])
		elif slot == "theme":
			look.sig_colors.merge(SignatureLook.theme_colors(s.parts[slot]), true)
		elif SignatureLook.PALETTES.has(slot):
			look.sig_colors[slot] = SignatureLook.PALETTES[slot][int(s.parts[slot])]
		else:
			look.sig_parts[slot] = s.parts[slot]


func _figure() -> CharacterVisual:
	var v := CharacterVisual.new()
	v.hero_look = CharacterLook.new()
	v.hero_look.style = _arg("style", "classic")
	v.is_player_look = false
	add_child(v)
	return v
