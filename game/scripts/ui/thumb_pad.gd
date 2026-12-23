extends RefCounted
## How the thumb area and the round power buttons look (studio/player/hands.gd owns their touches and calls these).
## The thumb area is a dial: four petals, one per flick (up hit, right heavy, left parry, down shove), each lighting in
## its own colour as you pull towards it, round a gem in the middle that always shows what a tap would do right now.

const Look := preload("res://scripts/ui/button_look.gd")
const ButtonSkin := preload("res://scripts/studio/player/button_skin.gd")
const AbilityIcons := preload("res://scripts/ui/ability_icons.gd")
const CREAM := Color(1, 0.97, 0.9)
const GOLD := Color(1.0, 0.82, 0.42)
const DARK := Color(0.055, 0.045, 0.05)
## Each flick: its act, the symbol, its word and its colour.
const PETALS := [
	{"dir": Vector2(0, -1), "act": "strike", "icon": "sword", "word": "Hit", "color": Color(1.0, 0.76, 0.34)},
	{"dir": Vector2(1, 0), "act": "heavy", "icon": "heavy", "word": "Heavy", "color": Color(1.0, 0.45, 0.2)},
	{"dir": Vector2(0, 1), "act": "shove", "icon": "hand", "word": "Shove", "color": Color(0.55, 0.85, 0.45)},
	{"dir": Vector2(-1, 0), "act": "guard", "icon": "shield", "word": "Parry", "color": Color(0.42, 0.68, 1.0)},
]
const GEM := 0.43                   # the middle's share of the dial


## `act`: the flick being made ("" none), `finger`: the thumb's pull from the middle, `tap`: what a tap does ("Talk"),
## `strikes`: false while carrying something (no blows).
static func dial(ci: CanvasItem, c: Vector2, r: float, u: float, held: bool, act: String, finger: Vector2, tap: String, strikes: bool) -> void:
	Look.blob(ci, c + Vector2(0, r * 0.08), Vector2.ONE * r * 1.25, Color(0, 0, 0, 0.42))
	ci.draw_circle(c, r, Color(DARK, 0.62), true, -1, true)
	for p: Dictionary in PETALS:
		var on: bool = held and act == p.act
		var able: bool = strikes or p.act in ["guard", "shove"]
		_petal(ci, c, r, u, p, on, 1.0 if able else 0.35)
	# The rim: a slim gold band.
	ci.draw_arc(c, r + 3.5 * u, 0, TAU, 80, Color(0, 0, 0, 0.5), 2 * u, true)
	Look.metal_ring(ci, c, r, 4.5 * u, Color(1.0, 0.93, 0.68), Color(0.46, 0.28, 0.1))
	# The gem.
	var g := r * GEM * (0.94 if held else 1.0)
	var lit := GOLD
	var word := tap
	for p: Dictionary in PETALS:
		if held and act == p.act:
			lit = p.color
			word = p.word
	Look.blob(ci, c, Vector2.ONE * g * 1.35, Color(0, 0, 0, 0.5))
	ci.draw_circle(c, g, Color(0.1, 0.075, 0.06, 0.96), true, -1, true)
	Look.blob(ci, c + Vector2(0, g * 0.25), Vector2.ONE * g * 0.98, Color(lit.darkened(0.1), 0.6 if held else 0.4))
	Look.blob(ci, c - Vector2(0, g * 0.5), Vector2(g * 0.72, g * 0.36), Color(1, 1, 1, 0.16))
	Look.metal_ring(ci, c, g, 3 * u, lit.lightened(0.5), lit.darkened(0.6))
	symbol(ci, _tap_symbol(word), c - Vector2(0, g * 0.18), g * 0.4, CREAM)
	_word(ci, c + Vector2(0, g * 0.66), word, 15.0 * u, g * 1.75)
	# Where the thumb has pulled to.
	if held and finger.length() > 6.0 * u:
		var knob := c + finger.limit_length(r * 0.86)
		Look.blob(ci, knob, Vector2.ONE * 34 * u, Color(lit, 0.75))
		ci.draw_circle(knob, 11 * u, Color(1, 0.98, 0.92, 0.95), true, -1, true)


static func _petal(ci: CanvasItem, c: Vector2, r: float, u: float, p: Dictionary, on: bool, alpha: float) -> void:
	var dir: Vector2 = p.dir
	var col: Color = p.color
	var mid := dir.angle()
	var half := deg_to_rad(42.0)
	var r0 := r * (GEM + 0.09)
	var r1 := r * (0.985 if on else 0.94)
	var pts := PackedVector2Array()
	var tints := PackedColorArray()
	for i in 13:
		pts.append(c + Vector2.from_angle(lerpf(mid - half, mid + half, i / 12.0)) * r1)
		tints.append(Color(col.darkened(0.05 if on else 0.5), (0.95 if on else 0.6) * alpha))
	for i in range(12, -1, -1):
		pts.append(c + Vector2.from_angle(lerpf(mid - half, mid + half, i / 12.0)) * r0)
		tints.append(Color(col.darkened(0.45 if on else 0.82), (0.9 if on else 0.55) * alpha))
	ci.draw_polygon(pts, tints)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(col.lightened(0.35), (1.0 if on else 0.4) * alpha), (2.0 if on else 1.2) * u, true)
	var at := c + dir * r * 0.735
	symbol(ci, p.icon, at, (16.0 if on else 14.0) * u, Color(CREAM, (1.0 if on else 0.9) * alpha))


## A round power button: `left` 0..1 of its cooldown still to wait, `ready` 1..0 its ring flying out, `aimed` while
## a thumb holds it, `word` instead of the symbol.
static func power(ci: CanvasItem, c: Vector2, r: float, u: float, ability: String, col: Color, left: float, seconds: int, ready: float, aimed: bool, word := "") -> void:
	if aimed:
		r *= 0.93
	var up := left <= 0.0
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	Look.blob(ci, c + Vector2(0, r * 0.12), Vector2.ONE * r * 1.35, Color(0, 0, 0, 0.45))
	if up:
		Look.blob(ci, c, Vector2.ONE * r * (1.5 + 0.08 * beat), Color(col, 0.34 + 0.18 * beat + (0.25 if aimed else 0.0)))
	ci.draw_circle(c, r, Color(DARK, 0.94), true, -1, true)
	Look.blob(ci, c + Vector2(0, r * 0.2), Vector2.ONE * r * 0.98, Color(col.darkened(0.12), 0.85 if up else 0.25))
	Look.blob(ci, c + Vector2(0, r * 0.35), Vector2.ONE * r * 0.5, Color(col.lightened(0.45), 0.4 if up else 0.0))
	Look.blob(ci, c - Vector2(0, r * 0.52), Vector2(r * 0.7, r * 0.34), Color(1, 1, 1, 0.2 if up else 0.07))
	ci.draw_arc(c, r + 3 * u, 0, TAU, 48, Color(0, 0, 0, 0.55), 2 * u, true)
	if up:
		Look.metal_ring(ci, c, r, 4 * u, col.lightened(0.65), col.darkened(0.45))
	else:                                # the ring fills back up in its colour
		ci.draw_arc(c, r, 0, TAU, 48, Color(0.16, 0.13, 0.13, 0.95), 4 * u, true)
		ci.draw_arc(c, r, -PI / 2, -PI / 2 + TAU * (1.0 - left), maxi(int(48 * (1.0 - left)), 3), col.lightened(0.15), 4 * u, true)
	if word != "":
		_word(ci, c + Vector2(0, r * 0.14), word, 16.0 * u, r * 1.7)
	elif up:
		var cut := Color(0.09, 0.05, 0.04)
		if AbilityIcons.draw(ci, ability, c + Vector2(0, 2.5 * u), r * 0.55, Color(0, 0, 0, 0.5), cut):
			AbilityIcons.draw(ci, ability, c, r * 0.55, CREAM, cut)
		else:                            # no symbol yet: its name
			_word(ci, c + Vector2(0, r * 0.14), str(Classes.ABILITIES[ability]["short"]), 16.0 * u, r * 1.7)
	else:
		AbilityIcons.draw(ci, ability, c, r * 0.5, Color(CREAM, 0.16), Color(DARK, 0.16))
		_word(ci, c + Vector2(0, r * 0.24), str(seconds), r * 0.72, r * 1.7)
	if ready > 0.0:
		ci.draw_arc(c, r * (1.0 + 0.5 * (1.0 - ready)), 0, TAU, 48, Color(col.lightened(0.5), ready), (1.0 + 4.0 * ready) * u, true)


## A symbol by name: the buttons' drawn ones, an open hand, a speech bubble.
static func symbol(ci: CanvasItem, name: String, at: Vector2, s: float, col: Color) -> void:
	var drop := Vector2(0, maxf(s * 0.12, 1.5))
	var shade := Color(0, 0, 0, 0.5 * col.a)
	match name:
		"hand":
			Look.hand(ci, at + drop, s, shade)
			Look.hand(ci, at, s, col)
		"talk":
			_bubble(ci, at + drop, s, shade)
			_bubble(ci, at, s, col)
			for k in 3:
				ci.draw_circle(at + Vector2((k - 1) * s * 0.42, -s * 0.12), s * 0.12, Color(0.16, 0.1, 0.07, col.a), true, -1, true)
		_:
			var cell := ButtonSkin._cell("icon:%s:%d" % [name, roundi(s * 4.0)], ceili(s * 1.4) + 2, ButtonSkin._paint_icon.bind(name, s))
			if cell.size == Vector2.ZERO:
				return
			var rect := Rect2(at - cell.size * 0.5, cell.size)
			ci.draw_texture_rect_region(ButtonSkin.texture(), Rect2(rect.position + drop, rect.size), cell, shade)
			ci.draw_texture_rect_region(ButtonSkin.texture(), rect, cell, Color(1, 1, 1, col.a))


static func _tap_symbol(word: String) -> String:
	match word:
		"Attack", "Hit":
			return "sword"
		"Heavy":
			return "heavy"
		"Parry":
			return "shield"
		"Talk":
			return "talk"
	return "hand"


static func _bubble(ci: CanvasItem, at: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 25:                         # a rounded bubble, its tail at the bottom left
		var a := deg_to_rad(125.0) - TAU * 0.93 * k / 24.0
		pts.append(at + Vector2(cos(a) * s * 0.95, sin(a) * s * 0.7 - s * 0.12))
	pts.append(at + Vector2(-s * 0.72, s * 0.95))
	ci.draw_colored_polygon(pts, col)


## A centred word with a dark edge, shrunk to fit `width`.
static func _word(ci: CanvasItem, at: Vector2, text: String, size: float, width: float) -> void:
	var font := ThemeDB.fallback_font
	var px := maxi(int(size), 8)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > width:
		px = maxi(int(px * width / w), 8)
		w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := at - Vector2(w * 0.5, 0)
	ci.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(int(px * 0.28), 3), Color(0, 0, 0, 0.7))
	ci.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, CREAM)
