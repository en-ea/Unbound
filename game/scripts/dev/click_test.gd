extends Node
## Dev: --clicktest --class=pyromancer. Standing beside someone to talk to, clicks the Meteor button with a real mouse
## click in each control type: it must cast and must not talk. Then taps the thumb dial: that must talk.


func _ready() -> void:
	await get_tree().create_timer(4.0).timeout
	var hud := get_tree().get_first_node_in_group("hud")
	print("CLICK beside someone: tap would be '%s'" % hud._hands.attack_verb())
	for mode: String in ["buttons", "compact", "thumb"]:
		Settings.compact_controls = mode == "compact"          # (not saved)
		Settings.thumb_controls = mode == "thumb"
		Settings.changed.emit()
		Classes.start_cooldown("meteor", 0.0)
		await get_tree().process_frame
		await _click(hud._hands.orb_at("power:meteor"))
		print("CLICK %s: %s" % [mode, "PASS" if Classes.cooldown_left("meteor") > 0.0 and not Controls.locked else "FAIL cast=%s talked=%s" % [Classes.cooldown_left("meteor") > 0.0, Controls.locked]])
	await _click(hud._hands.centres().hand)
	await get_tree().create_timer(0.1).timeout
	print("CLICK dial talks: %s" % ("PASS" if Controls.locked else "FAIL"))
	get_tree().quit()


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = get_viewport().get_screen_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
