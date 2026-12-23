extends RefCounted
## The settings screen's pieces: section tabs, setting cards, on/off switches, side-by-side choices, and the
## picture cards of the three control types.

const Look := preload("res://scripts/ui/button_look.gd")
const Pad := preload("res://scripts/ui/thumb_pad.gd")
const CARD := Color(1.0, 0.9, 0.75, 0.055)
const INK_DARK := Color(0.14, 0.1, 0.07)


static func _box(bg: Color, radius: int, edge := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.set_corner_radius_all(radius)
	b.border_color = edge
	b.set_border_width_all(width)
	return b


static func _styles(b: Button, normal: StyleBox, pressed: StyleBox = null) -> void:
	b.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, pressed if pressed and state == "pressed" else normal)


## A section's tab: its symbol and name, gold when it's the open one.
static func tab(parent: Node, id: String, text: String, here: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(212, 58)
	_styles(b, _box(Color(UIStyle.GOLD, 0.17) if here else Color.TRANSPARENT, 14, Color(UIStyle.GOLD, 0.55), 1 if here else 0),
		_box(Color(UIStyle.GOLD, 0.25), 14))
	parent.add_child(b)
	var ink := UIStyle.GOLD if here else Color(UIStyle.TEXT, 0.72)
	b.draw.connect(func() -> void:
		_tab_symbol(b, id, Vector2(32, b.size.y * 0.5), 11.0, ink)
		b.draw_string(b.get_theme_default_font(), Vector2(60, b.size.y * 0.5 + 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink))
	return b


static func _tab_symbol(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color) -> void:
	match id:
		"controls":                     # a stick
			ci.draw_arc(c, s, 0, TAU, 32, col, 2.0, true)
			ci.draw_circle(c + Vector2(s * 0.2, -s * 0.2), s * 0.45, col, true, -1, true)
		"picture":                      # a sun over hills
			ci.draw_circle(c + Vector2(s * 0.45, -s * 0.5), s * 0.3, col, true, -1, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 1.1, s * 0.8), c + Vector2(-s * 0.3, -s * 0.5), c + Vector2(s * 0.25, s * 0.3),
				c + Vector2(s * 0.55, -s * 0.05), c + Vector2(s * 1.1, s * 0.8)]), col)
		"sound":                        # a speaker
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.35), c + Vector2(-s * 0.5, -s * 0.35), c + Vector2(0, -s * 0.85),
				c + Vector2(0, s * 0.85), c + Vector2(-s * 0.5, s * 0.35), c + Vector2(-s, s * 0.35)]), col)
			ci.draw_arc(c, s * 0.55, -0.8, 0.8, 12, col, 2.0, true)
			ci.draw_arc(c, s, -0.8, 0.8, 16, col, 2.0, true)
		"game":
			Pad.symbol(ci, "shield", c, s, col)
		"testing":                      # a flask
			ci.draw_line(c + Vector2(-s * 0.45, -s), c + Vector2(s * 0.45, -s), col, 2.5, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.25, -s), c + Vector2(s * 0.25, -s), c + Vector2(s * 0.25, -s * 0.25),
				c + Vector2(s * 0.85, s * 0.9), c + Vector2(-s * 0.85, s * 0.9), c + Vector2(-s * 0.25, -s * 0.25)]), col)


## A setting's card: its name and a line about it. Returns the row its control goes on (at the right).
static func card(parent: Node, label: String, about: String) -> HBoxContainer:
	var p := PanelContainer.new()
	var box := _box(CARD, 16)
	box.content_margin_left = 20
	box.content_margin_right = 14
	box.content_margin_top = 11
	box.content_margin_bottom = 11
	p.add_theme_stylebox_override("panel", box)
	p.custom_minimum_size.y = 76
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	p.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	UIStyle.label(words, label, 22)
	if about != "":
		UIStyle.label(words, about, 15, true)
	return row


## An on/off switch.
static func toggle(row: Node, on: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(84, 50)
	_styles(b, StyleBoxEmpty.new())
	row.add_child(b)
	b.draw.connect(func() -> void:
		var track := Rect2(5, b.size.y * 0.5 - 18, 74, 36)
		b.draw_style_box(_box(UIStyle.GOLD.darkened(0.12) if on else Color(0.05, 0.04, 0.035, 0.9), 18, Color(1, 0.9, 0.7, 0.75 if on else 0.22), 1), track)
		var knob := Vector2(track.end.x - 18 if on else track.position.x + 18, b.size.y * 0.5)
		Look.blob(b, knob + Vector2(0, 2), Vector2.ONE * 19, Color(0, 0, 0, 0.45))
		b.draw_circle(knob, 13.5, Color(1, 0.97, 0.9) if on else Color(0.62, 0.56, 0.5), true, -1, true))
	return b


## A few choices side by side, the chosen one gold.
static func segments(row: Node, names: Array, chosen: int, pick: Callable) -> void:
	var tray := PanelContainer.new()
	var box := _box(Color(0.05, 0.04, 0.035, 0.85), 14, Color(1, 0.9, 0.7, 0.16), 1)
	box.set_content_margin_all(4)
	tray.add_theme_stylebox_override("panel", box)
	row.add_child(tray)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 2)
	tray.add_child(line)
	for i in names.size():
		var b := Button.new()
		b.text = names[i]
		b.custom_minimum_size = Vector2(92, 44)
		b.add_theme_font_size_override("font_size", 19)
		_styles(b, _box(UIStyle.GOLD if i == chosen else Color.TRANSPARENT, 11), _box(Color(UIStyle.GOLD, 0.45), 11))
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(state, INK_DARK if i == chosen else Color(UIStyle.TEXT, 0.75))
		line.add_child(b)
		b.pressed.connect(pick.bind(i))


## A control type's card: a little phone screen showing where its buttons go, its name and a line about it.
static func control_card(parent: Node, id: String, title: String, about: String, chosen: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(216, 268)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_styles(b, _box(Color(UIStyle.GOLD, 0.13) if chosen else CARD, 18, Color(UIStyle.GOLD, 0.95) if chosen else Color(1, 0.9, 0.7, 0.14), 2 if chosen else 1),
		_box(Color(UIStyle.GOLD, 0.2), 18, UIStyle.GOLD, 2))
	parent.add_child(b)
	var words := VBoxContainer.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_top = 164
	words.offset_left = 14
	words.offset_right = -14
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 2)
	b.add_child(words)
	var name_label := UIStyle.label(words, title, 21)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if chosen:
		name_label.add_theme_color_override("font_color", UIStyle.GOLD)
	var line := UIStyle.label(words, about, 15, true)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.draw.connect(func() -> void: _phone(b, id, Rect2(14, 14, b.size.x - 28, 142)))
	return b


static func _phone(ci: Control, id: String, r: Rect2) -> void:
	ci.draw_style_box(_box(Color(0.34, 0.45, 0.3), 14, Color(0.03, 0.02, 0.02), 4), r)      # a meadow under a pale sky
	var sky := _box(Color(0.66, 0.74, 0.76), 10)
	sky.corner_radius_bottom_left = 0
	sky.corner_radius_bottom_right = 0
	ci.draw_style_box(sky, Rect2(r.position + Vector2(4, 4), Vector2(r.size.x - 8, r.size.y * 0.36)))
	var stick := r.position + Vector2(36, r.size.y - 36)
	ci.draw_circle(stick, 19, Color(0.05, 0.04, 0.045, 0.4), true, -1, true)
	Look.metal_ring(ci, stick, 19, 2.0, Color(1.0, 0.93, 0.68), Color(0.46, 0.28, 0.1))
	ci.draw_circle(stick, 8, Color(0.92, 0.85, 0.72), true, -1, true)
	var c := r.end - Vector2(46, 45)
	var fire := Color(1.0, 0.5, 0.18)
	if id == "thumb":
		Pad.dial(ci, c, 36, 0.36, false, "", Vector2.ZERO, "", true)
		for a: float in [-176.0, -136.0, -96.0]:
			_dot(ci, c + Vector2.from_angle(deg_to_rad(a)) * 52, 10, fire, "")
		return
	c = r.end - Vector2(36, 36)
	_dot(ci, c, 20, Color(1.0, 0.8, 0.42), "sword")
	_dot(ci, c + Vector2(-37, 11), 13, Color(0.5, 0.85, 0.42), "roll")
	if id == "buttons":
		_dot(ci, c + Vector2(-31, -20), 12, Color(1.0, 0.5, 0.24), "heavy")
		_dot(ci, c + Vector2(-8, -36), 12, Color(0.42, 0.68, 1.0), "shield")
	else:                               # the flicks
		for d: Vector2 in [Vector2(0, -1), Vector2(-1, 0)]:
			var tip := c + d * 31
			var side := Vector2(-d.y, d.x)
			ci.draw_colored_polygon(PackedVector2Array([tip + d * 5, tip + side * 5, tip - side * 5]), UIStyle.GOLD)
	for a: float in [-166.0, -133.0, -100.0]:
		_dot(ci, c + Vector2.from_angle(deg_to_rad(a)) * 65, 10, fire, "")


static func _dot(ci: CanvasItem, c: Vector2, r: float, col: Color, icon: String) -> void:
	ci.draw_circle(c, r, Color(0.06, 0.05, 0.05, 0.92), true, -1, true)
	Look.blob(ci, c, Vector2.ONE * r, Color(col, 0.75))
	Look.metal_ring(ci, c, r, 1.8, col.lightened(0.5), col.darkened(0.4))
	if icon != "":
		Pad.symbol(ci, icon, c, r * 0.55, Color(1, 0.97, 0.9))
