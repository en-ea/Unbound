extends "res://scripts/ui/look_picker.gd"
## The character screen for the Signature style (player/signature_look.gd): every choice is a picture you
## tap. Six tabs that read left to right: a whole look to start from, then face, hair, clothes, extras and
## colours, with each colour beside the thing it paints. The camera frames whatever the tab changes.

const ICONS := preload("res://assets/ui/signature_icons.webp")
const ICON_ORDER := preload("res://scripts/dev/look_icons.gd")
const SIG_TABS := [["looks", "Looks"], ["face", "Face"], ["hair", "Hair"], ["clothes", "Clothes"], ["extras", "Extras"], ["colours", "Colours"]]
## What each tab holds: [slot, heading], or [colour slot, heading, "color"].
const PAGES := {
	"face": [["Skin", "Skin", "color"], ["eyes", "Eyes"], ["Eyes", "Eye colour", "color"], ["brows", "Brows"], ["nose", "Nose"], ["mouth", "Mouth"], ["ears", "Ears"], ["marks", "Markings"], ["Marks", "Marking colour", "color"]],
	"hair": [["Hair", "Colour", "color"], ["hair", "Hair"], ["beard", "Beard"]],
	"clothes": [["top", "Top"], ["legs", "Trousers"], ["feet", "Boots"]],
	"extras": [["head", "Hats"], ["extra", "Face"], ["shoulders", "Shoulders"], ["back", "Back"]],
}
const VIEWS := {"looks": [5.4, -12.0, Vector3(1.75, 0.12, 0.0)], "face": [2.35, -5.0, Vector3(0.62, 0.62, 0.0)], "hair": [2.7, -6.0, Vector3(0.72, 0.6, 0.0)],
	"clothes": [4.8, -10.0, Vector3(1.55, 0.0, 0.0)], "extras": [3.7, -8.0, Vector3(1.1, 0.45, 0.0)], "colours": [5.0, -10.0, Vector3(1.6, 0.1, 0.0)]}
const CARD := 118.0
const ICON_SIZE := 128
const COLUMNS := 12
const GOLD := Color(1.0, 0.82, 0.42)

var _icon_at := {}
var _scroll: ScrollContainer


func _build() -> void:
	_tab = "looks"
	var i := 0
	for key: String in ICON_ORDER.order():
		_icon_at[key] = i
		i += 1
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel())
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -PANEL_W - 40.0
	panel.offset_right = -40.0
	panel.offset_top = 12.0
	panel.offset_bottom = -12.0
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	_style_switch(column)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	column.add_child(tabs)
	for t: Array in SIG_TABS:
		var b := UIStyle.button(tabs, t[1], Vector2(0, 46), 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_show_tab.bind(t[0]))
		_tab_buttons[t[0]] = b
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 8
	column.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_rows)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	column.add_child(footer)
	for f: Array in [["Shuffle", _randomize], ["Done", _close]]:
		var b := UIStyle.button(footer, f[0], Vector2(0, 52), 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(f[1])
	_refresh()


func _show_tab(tab: String) -> void:
	if VIEWS.has(tab):
		_tab = tab
	_scroll.scroll_vertical = 0
	_refresh()
	_frame_camera()


func _frame_camera() -> void:
	_view(0.7)


func _view(seconds: float) -> void:
	var v: Array = VIEWS[_tab]
	var offset: Vector3 = v[2]
	offset.y *= _visual.hero_look.height
	_camera_rig.set_view(v[0], v[1] + _pitch, offset, seconds)


func _refresh() -> void:
	for child in _rows.get_children():
		child.queue_free()
	for tab: String in _tab_buttons:
		_tab_buttons[tab].modulate = Color(1.0, 0.88, 0.6) if tab == _tab else Color(1, 1, 1, 0.55)
	var look := _visual.hero_look
	if _tab == "looks":
		_heading("Start from a look, then change anything")
		var grid := _grid()
		for l: String in SignatureLook.LOOKS:
			var on: bool = SignatureLook.LOOKS[l]["parts"].keys().all(func(s: String) -> bool: return look.sig_parts[s] == SignatureLook.LOOKS[l]["parts"][s])
			_card(grid, "looks:" + l, l, on).pressed.connect(func() -> void:
				SignatureLook.wear(look, l)
				_changed())
		_heading("Body")
		for s: Array in [["Height", "height", CharacterLook.HEIGHT_RANGE], ["Build", "build", CharacterLook.BUILD_RANGE]]:
			_slider_row(s[0], look.get(s[1]), s[2], func(v: float) -> void:
				look.set(s[1], v)
				_visual.apply_hero_look())
		return
	if _tab == "colours":
		_heading("Colours that go together")
		var grid := _grid()
		for t: String in SignatureLook.THEMES:
			_theme_card(grid, t)
		for slot: String in SignatureLook.SLOT_ORDER:
			_swatches(slot, SignatureLook.COLOR_NAMES[slot])
		return
	for item: Array in PAGES[_tab]:
		if item.size() > 2:
			if item[0] == "Marks" and not look.sig_parts["marks"] in ["freckles", "scar", "warpaint"]:
				continue
			_swatches(item[0], item[1])
			continue
		var slot: String = item[0]
		_heading(item[1])
		var grid := _grid()
		for c: String in SignatureLook.PARTS[slot]:
			_card(grid, slot + ":" + c, SignatureLook.choice_name(c), look.sig_parts[slot] == c).pressed.connect(func() -> void:
				look.sig_parts[slot] = c
				_changed())


func _heading(text: String) -> void:
	UIStyle.label(_rows, text, 18, true)


func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_rows.add_child(grid)
	return grid


## An empty card: soft and dark, a gold edge when it's the one you wear.
func _blank_card(grid: Node, text: String, on: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(CARD, CARD + 18.0)
	b.mouse_filter = Control.MOUSE_FILTER_PASS       # so the page still scrolls when you drag from a card
	for state in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1.0, 0.86, 0.6, 0.2) if on else Color(1, 0.95, 0.85, 0.13 if state == "pressed" else 0.07)
		box.set_corner_radius_all(16)
		box.set_border_width_all(3 if on else 0)
		box.border_color = GOLD
		b.add_theme_stylebox_override(state, box)
	grid.add_child(b)
	var l := UIStyle.label(b, text, 15)
	l.modulate = GOLD if on else Color(1, 1, 1, 0.85)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -25.0
	l.offset_bottom = -4.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _card(grid: Node, icon: String, text: String, on: bool) -> Button:
	var b := _blank_card(grid, text, on)
	var i: int = _icon_at[icon]
	var tex := AtlasTexture.new()
	tex.atlas = ICONS
	tex.region = Rect2((i % COLUMNS) * ICON_SIZE, (i / COLUMNS) * ICON_SIZE, ICON_SIZE, ICON_SIZE)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 7.0
	pic.offset_right = -7.0
	pic.offset_top = 5.0
	pic.offset_bottom = -27.0
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	return b


## A colour theme: its five colours as stripes.
func _theme_card(grid: Node, theme: String) -> void:
	var look := _visual.hero_look
	var colors := SignatureLook.theme_colors(theme)
	var on: bool = colors.keys().all(func(s: String) -> bool: return look.sig_colors[s] == colors[s])
	var b := _blank_card(grid, theme, on)
	b.custom_minimum_size.y = 92.0
	var stripes := HBoxContainer.new()
	stripes.add_theme_constant_override("separation", 0)
	stripes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stripes.offset_left = 14.0
	stripes.offset_right = -14.0
	stripes.offset_top = 13.0
	stripes.offset_bottom = -31.0
	stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(stripes)
	for slot: String in SignatureLook.SLOT_ORDER:
		var c := ColorRect.new()
		c.color = colors[slot]
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_stretch_ratio = 2.0 if slot == "Main" else 1.0
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stripes.add_child(c)
	b.pressed.connect(func() -> void:
		look.sig_colors.merge(colors, true)
		_changed())


func _swatches(slot: String, text: String) -> void:
	_heading(text)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_rows.add_child(flow)
	var look := _visual.hero_look
	for c: Color in SignatureLook.PALETTES[slot]:
		UIStyle.swatch(flow, c, look.sig_colors[slot] == c, 44.0).pressed.connect(func() -> void:
			look.sig_colors[slot] = c
			_changed())


func _randomize() -> void:
	_rng.randomize()
	var spin := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var from := _visual.rotation.y
	spin.tween_method(func(a: float) -> void: _visual.rotation.y = a, from, from + TAU, 0.6)
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		SignatureLook.shuffle(_visual.hero_look, _rng)
		_changed())


## Drag on the open part of the screen to turn the character (up and down tilts).
func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and event.position.x < get_viewport().get_visible_rect().size.x - PANEL_W - 40.0:
		_visual.rotation.y += event.relative.x * 0.012
		if absf(event.relative.y) > absf(event.relative.x) * 0.6:
			_pitch = clampf(_pitch - event.relative.y * 0.15, -30.0, 25.0)
			_view(0.05)
