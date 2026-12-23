extends Control
## Settings: sections down the left (Controls, Picture, Sound, Game, Testing), the chosen one on the right.
## Controls shows its three styles as picture cards. Changes save straight away.
## Testing > Codes: type the code (Paladin) once to open the test menu (class, fighting, items, village); after that
## it opens straight away until the game restarts.

signal closed

const Widgets := preload("res://scripts/ui/settings_widgets.gd")
const CODE := "paladin"
const TITLE_FONT := preload("res://assets/fonts/Cinzel-Variable.ttf")
const TABS := [["controls", "Controls"], ["picture", "Picture"], ["sound", "Sound"], ["game", "Game"], ["testing", "Testing"]]

var _rows: VBoxContainer
var _tabs: VBoxContainer
var _heading: Label
var _scroll: ScrollContainer
var _page := "settings"      # settings / code / cheats
var _msg: Label
var _typed := ""
static var _tab := "controls"  # the section last looked at
static var _unlocked := false  # the code was entered once: the test menu opens straight away until the game restarts


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for arg in OS.get_cmdline_user_args():          # dev: --settings=picture opens on that section
		if arg.begins_with("--settings="):
			_tab = arg.trim_prefix("--settings=")
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.015, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var panel := PanelContainer.new()
	var skin := UIStyle.panel(26)
	skin.set_content_margin_all(0)
	panel.add_theme_stylebox_override("panel", skin)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(1020, 620)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 0)
	panel.add_child(halves)
	# Left: the title, the sections, Done.
	var side := PanelContainer.new()
	var side_box := StyleBoxFlat.new()
	side_box.bg_color = Color(0.05, 0.038, 0.034, 0.75)
	side_box.corner_radius_top_left = 24
	side_box.corner_radius_bottom_left = 24
	side_box.border_color = Color(UIStyle.GOLD, 0.16)
	side_box.border_width_right = 1
	side_box.set_content_margin_all(22)
	side.add_theme_stylebox_override("panel", side_box)
	side.custom_minimum_size.x = 256
	halves.add_child(side)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 18)
	side.add_child(left)
	var title := UIStyle.label(left, "Settings", 34)
	title.add_theme_font_override("font", TITLE_FONT)
	title.add_theme_color_override("font_color", UIStyle.GOLD)
	_tabs = VBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_tabs)
	UIStyle.menu_button(left, "Done", true).pressed.connect(_close)
	left.get_child(-1).custom_minimum_size = Vector2(212, 58)
	# Right: the section.
	var pad := MarginContainer.new()
	for edge: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + edge, 28)
	for edge: String in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + edge, 24)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(pad)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	pad.add_child(right)
	_heading = UIStyle.label(right, "", 24)
	_heading.add_theme_font_override("font", TITLE_FONT)
	_scroll = ScrollContainer.new()                    # more than fits a phone screen
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 8
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 10)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	_refresh()


func _refresh() -> void:
	for c in _rows.get_children() + _tabs.get_children():
		c.queue_free()
	for t: Array in TABS:
		var here: bool = t[0] == (_tab if _page == "settings" else "testing")
		Widgets.tab(_tabs, t[0], t[1], here).pressed.connect(func() -> void:
			_tab = t[0]
			_page = "settings"
			_scroll.scroll_vertical = 0
			_refresh())
	if _page != "settings":
		_heading.text = "Codes" if _page == "code" else "Test menu"
		_page_first()
		return
	for t: Array in TABS:
		if t[0] == _tab:
			_heading.text = t[1]
	match _tab:
		"controls":
			_controls_tab()
		"picture":
			_choice("Frame rate", "Higher is smoother, lower is cooler on the battery", Settings.FPS_CAPS, Settings.FPS_CAPS.map(func(f: int) -> String: return str(f)),
				Settings.fps_cap, Settings.set_fps_cap)
			_choice("Camera", "How far back the view sits", Settings.ZOOMS.keys(), Settings.ZOOMS.values(), Settings.zoom, Settings.set_zoom)
			_switch("Lush grass", "Thick swaying grass; turn off if the phone gets warm", Settings.lush_grass, Settings.set_lush_grass)
			_switch("Minimap", "The round map in the corner", Settings.show_map, Settings.set_show_map)
			_switch("Performance stats", "Frame rate and build, top left", Settings.show_stats, Settings.set_show_stats)
		"sound":
			_switch("Sound", "Everything you hear", Settings.sound_on, Settings.set_sound_on)
			_switch("Music", "", Settings.music_on, Settings.set_music_on)
		"game":
			_switch("Sword always in hand", "Off: it rides on your back until a fight", Settings.sword_in_hand, Settings.set_sword_in_hand)
			_switch("Living village", "Villagers live out their own days", Settings.living_village, Settings.set_living_village)   # studio
			_open_row("Update log", "What's new in each build", "Open", func() -> void: UpdateLog.open(self))
		"testing":
			_open_row("Class", "Switch class on the spot", _class_name(), func() -> void:
				_next_class()
				_refresh())
			_open_row("Codes", "Give yourself items, skip ahead, call enemies", "Test menu" if _unlocked else "Enter code", func() -> void:
				_page = "cheats" if _unlocked else "code"
				_refresh())


## Three ways to play, as pictures; the button options only show with the buttons.
func _controls_tab() -> void:
	var now := "thumb" if Settings.thumb_controls else "compact" if Settings.compact_controls else "buttons"
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	_rows.add_child(cards)
	for c: Array in [["thumb", "Thumb Area", "One big dial: tap to act, flick to fight"],
			["buttons", "All buttons", "A button for every move"],
			["compact", "Compact", "Fewer buttons: flick Attack for the rest"]]:
		Widgets.control_card(cards, c[0], c[1], c[2], now == c[0]).pressed.connect(func() -> void:
			Settings.set_compact_controls(c[0] == "compact")
			Settings.set_thumb_controls(c[0] == "thumb")
			_refresh())
	if now == "thumb":
		var help := UIStyle.label(_rows, "Flick the dial   ↑ hit    → heavy    ← parry (hold to block)    ↓ shove", 18, true)
		help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	_switch("Slide between buttons", "Drag from one button onto another to press it", Settings.slide_buttons, Settings.set_slide_buttons)
	_open_row("Button layout", "Put each button where your thumb likes it", "Move / resize", func() -> void:
		_close()
		get_tree().call_group.call_deferred("hud", "edit_buttons"))


func _page_first() -> void:
	match _page:
		"code":
			_code_page()
		"cheats":
			_cheat_page()


## The iPhone keyboard doesn't open for web text boxes, so the code is typed on letter buttons.
func _code_page() -> void:
	var shown := UIStyle.label(_rows, _typed if _typed != "" else "_", 30)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg = UIStyle.label(_rows, "", 18, true)
	for line: String in ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM<"]:    # a phone-style keyboard
		var keys := HBoxContainer.new()
		keys.alignment = BoxContainer.ALIGNMENT_CENTER
		keys.add_theme_constant_override("separation", 5)
		_rows.add_child(keys)
		for letter in line:
			if letter == "<":
				UIStyle.button(keys, "⌫", Vector2(76, 50), 22).pressed.connect(func() -> void:
					_typed = _typed.left(-1)
					shown.text = _typed if _typed != "" else "_")
				continue
			UIStyle.button(keys, letter, Vector2(48, 50), 21).pressed.connect(func() -> void:
				if _typed.length() < 16:
					_typed += letter
				shown.text = _typed)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_rows.add_child(row)
	UIStyle.button(row, "Back", Vector2(140, 50)).pressed.connect(func() -> void:
		_typed = ""
		_page = "settings"
		_refresh())
	UIStyle.button(row, "Enter", Vector2(140, 50)).pressed.connect(func() -> void:
		if _typed.to_lower() == CODE:
			_typed = ""
			_unlocked = true
			_page = "cheats"
			_refresh()
		else:
			_typed = ""
			shown.text = "_"
			_msg.text = "That code doesn't do anything.")


## Test helpers, in sections: each button does its thing straight away.
func _cheat_page() -> void:
	var top := HBoxContainer.new()
	_rows.add_child(top)
	_msg = UIStyle.label(top, "Tap to give yourself things.", 18, true)
	_msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.button(top, "Back", Vector2(120, 46), 19).pressed.connect(func() -> void:
		_page = "settings"
		_refresh())
	_section("Class")
	var classes := HBoxContainer.new()
	classes.add_theme_constant_override("separation", 10)
	_rows.add_child(classes)
	for id: String in Classes.CLASSES:
		var def: Dictionary = Classes.CLASSES[id]
		if def.get("sealed", false):
			continue
		var here := Classes.current == id
		var b := UIStyle.button(classes, ("● " if here else "") + String(def["name"]), Vector2(164, 50), 18)
		b.add_theme_color_override("font_color", def["color"])
		b.pressed.connect(func() -> void:
			_become(id)
			_refresh())
	_grid([
		["+5 talent points", func() -> void:
			Classes.bonus_points += 5
			Classes.changed.emit()],
		["Talents screen", func() -> void:
			var panel := Control.new()
			panel.set_script(preload("res://scripts/ui/talent_panel.gd"))
			add_child(panel)
			FitToScreen.watch(panel)],
		["Abilities ready now", func() -> void:
			for a: String in Classes.abilities():
				Classes.start_cooldown(a, 0.0)],
		["Reset story (shrine)", func() -> void: Classes.reset()],
	])
	_section("Fighting")
	_grid([
		["Full hearts", func() -> void: get_tree().call_group("player", "heal_full")],
		["One of each rarity", func() -> void:           # swords, Common to Mythic
			for r in Loot.MYTHIC + 1:
				Gear.take("sword", Gear._tool(3, r, Loot.roll_bonuses("weapon", r)))],
		["Armour set (Epic)", func() -> void:
			for slot: String in Armor.SLOTS:
				Armor.give(slot, Armor.piece(3, Loot.EPIC, Loot.roll_bonuses("armor", Loot.EPIC)))],
		["Random gear ×6", func() -> void:
			for i in 6:
				var found := Gear.roll_found("elite")
				Gear.take(found[0], found[1])],
		["Skills +5 levels", func() -> void:
			for sk: String in Skills.SKILLS:
				var target := mini(Skills.level(sk) + 5, Skills.MAX_LEVEL)
				Skills.add(sk, Skills.xp_for(target) - Skills.xp[sk])],
		["Call the Duskmaw", func() -> void:
			var director := get_tree().get_first_node_in_group("hunt_director")
			if director:
				_close()
				director.call_now()],
		["Make it night", func() -> void: get_tree().call_group("day_night", "set_time", 0.96)],
		["Make it day", func() -> void: get_tree().call_group("day_night", "set_time", 0.35)],
		["Go to other area", func() -> void:
			var gate: Dictionary = Region.GATES[Region.current][0]
			_close()
			Region.travel(gate["to"], gate["arrive"])],
		["To the Sunreach harbour", func() -> void:     # just short of the Highlands' harbour gate (the voyage)
			_close()
			Region.travel("highlands", Region.HARBOURS["highlands"])],
	])
	_section("Items")
	_grid([
		["+500 coins", func() -> void: Money.earn(500)],
		["Materials ×25", func() -> void:
			for i: String in ["wood", "stone", "flint", "resin", "shard", "copper", "iron", "hide", "pelt", "fang", "pinewood", "shadow_pelt", "tusk"]:
				Inventory.add(i, 25)],
		["Food ×5", func() -> void:
			for i: String in ["roast_meat", "skewer", "apple_tart", "stew"]:
				Inventory.add(i, 5)
			for i: String in ["raw_meat", "mushroom", "apple", "flower", "glowcap", "tobacco", "cigarette"]:
				Inventory.add(i, 10)],
		["Every item ×10", func() -> void:
			for i: String in Items.DEFS:
				Inventory.add(i, 10)],
		["Biggest bag", func() -> void:
			Gear.bag = Gear.BAGS.size() - 1
			Gear.changed.emit()],
		["Steel tools", func() -> void:
			for slot: String in Gear.SLOTS:
				Gear.give(slot, Gear._tool(Gear.TIERS.size() - 1))],
	])
	_section("Village and home")
	_grid([
		["Build all projects", func() -> void:
			for id: String in Projects.DEFS:
				if not Projects.is_built(id):
					Money.earn(Projects.coins(id))
					for i: String in Projects.cost(id):
						Inventory.add(i, Projects.cost(id)[i])
					Projects.fund(id)],
		["Undo all projects", func() -> void:
			for id: String in Projects.DEFS:
				Projects.unbuild(id)],
		["Unlock home (all needs)", func() -> void:
			for id: String in Projects.DEFS:
				if not Projects.is_built(id):
					Money.earn(Projects.coins(id))
					for i: String in Projects.cost(id):
						Inventory.add(i, Projects.cost(id)[i])
					Projects.fund(id)
			for sk: String in Skills.SKILLS:
				var target := mini(Skills.level(sk) + 9, Skills.MAX_LEVEL)
				Skills.add(sk, Skills.xp_for(target) - Skills.xp[sk])
			Money.earn(Balance.HOME["coins"])],
		["Undo home + yard", func() -> void: Home.reset()],
		["Grand Swoop Home", func() -> void:          # own the Swoop Lodge, done up (free)
			if not Home.owned():
				Home.house = "lodge"
				Home.furniture = Home.STARTER.duplicate(true)
			if not Home.is_grand():
				Home.change_house("lodge")
				Home.upgraded.append("lodge")
				Home._refit(Home.ROOM_HALF, Home.GRAND_HALF)
			Home.changed.emit()
			Home.furniture_changed.emit()],
		["Cinder joins you", func() -> void:          # become a Pyromancer with the fire spirit
			Classes.choose("pyromancer")
			if not Companions.owned.has("cinder"):
				Companions.owned["cinder"] = {"level": 1, "xp": 0}
				Companions.joined.emit("cinder")
			Companions.changed.emit()],
		["A day of rent", func() -> void:
			Home.new_day()
			Lettings.new_day()],
		["One of each furniture", func() -> void:        # put away, so placing them is free
			for id: String in Home.for_sale():
				Home.stored[id] = Home.stored.get(id, 0) + 1
			Home.furniture_changed.emit()],
		["Morrow's job: up to the seal", func() -> void:
			if Quests.status("morrow_seal") == "new":
				Quests.accept("morrow_seal")
			Inventory.add("black_seal", 1)],
	])


func _section(title: String) -> void:
	var l := UIStyle.label(_rows, title.to_upper(), 16)
	l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.5))


func _grid(cheats: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_rows.add_child(grid)
	for c: Array in cheats:
		var b := UIStyle.button(grid, c[0], Vector2(222, 50), 17)
		b.pressed.connect(func() -> void:
			c[1].call()
			if is_instance_valid(_msg):
				_msg.text = "Done: " + c[0])


## Takes a class straight away (the banner and burst play as if chosen at the shrine).
func _become(id: String) -> void:
	Classes.choose(id)
	get_tree().call_group("hud", "_on_class_chosen", id)
	if is_instance_valid(_msg):
		_msg.text = "You're a %s now." % Classes.CLASSES[id]["name"]


func _class_name() -> String:
	return Classes.CLASSES[Classes.current]["name"] if Classes.current != "" else "None"


## The settings row: on to the next open class.
func _next_class() -> void:
	var open: Array[String] = []
	for id: String in Classes.CLASSES:
		if not Classes.CLASSES[id].get("sealed", false):
			open.append(id)
	_become(open[(open.find(Classes.current) + 1) % open.size()])


func _switch(label: String, about: String, on: bool, action: Callable) -> void:
	Widgets.toggle(Widgets.card(_rows, label, about), on).pressed.connect(func() -> void:
		action.call(not on)
		_refresh())


func _choice(label: String, about: String, values: Array, names: Array, now: Variant, action: Callable) -> void:
	Widgets.segments(Widgets.card(_rows, label, about), names, values.find(now), func(i: int) -> void:
		action.call(values[i])
		_refresh())


func _open_row(label: String, about: String, value: String, action: Callable) -> void:
	UIStyle.button(Widgets.card(_rows, label, about), value, Vector2(170, 50), 19).pressed.connect(action)


func _close() -> void:
	closed.emit()
	queue_free()
