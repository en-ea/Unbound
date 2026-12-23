extends Node
## Dev only (--region=sands --hurttest): the other lands' people can be hurt by the sword, by a flick aimed
## at them and by fire, fall and get up; then the "Main village" button takes you home. Prints PASS or FAIL.

func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	var player = get_tree().get_first_node_in_group("player")
	var ok := true
	var people := get_tree().get_nodes_in_group("npc_body").filter(func(n: Node) -> bool: return n.is_alive())
	print("HURT people here: ", people.map(func(n: Node) -> String: return n._id))
	var n: Node3D = people[0]
	var place := func() -> void:
		player.global_position = n.global_position + Vector3(0, 0.1, 1.3)
		player.visual.rotation.y = PI
	place.call()
	await get_tree().create_timer(0.4).timeout
	var was: int = n.health
	player.fighter.attack()
	print("HURT busy ", player.fighter._busy, " impact ", player.fighter._impact, " apart ", player.global_position.distance_to(n.global_position), " facing ", player.visual.rotation.y, " locked ", Controls.locked, " bow ", player.fighter.bow_out())
	await get_tree().create_timer(1.2).timeout
	print("HURT apart ", player.global_position - n.global_position)
	print("HURT sword ", was, " -> ", n.health, " talk offered: ", n.is_in_group("interactable"))
	ok = ok and n.health < was and not n.is_in_group("interactable")
	was = n.health
	place.call()
	var intent := {"press_id": "hurttest", "force": 450}
	player.hands.input.aim_target(intent, Vector3(0, 0, -1)) if player.get("hands") and player.hands.get("input") else preload("res://scripts/studio/player/physical_input.gd").new(player).aim_target(intent, Vector3(0, 0, -1))
	player.studio_strike(intent)
	await get_tree().create_timer(1.2).timeout
	print("HURT flick ", was, " -> ", n.health)
	ok = ok and n.health < was
	was = n.health
	player.abilities._meteor_lands(n.global_position)
	await get_tree().create_timer(0.3).timeout
	print("HURT meteor ", was, " -> ", n.health, " down: ", n._down > 0.0)
	ok = ok and n.health < was
	n._hurt(50)
	n._down = 0.2
	await get_tree().create_timer(0.5).timeout
	ok = ok and n.is_alive() and n.health == n.max_health
	print("HURT up again ", n.is_alive(), " ", n.health)
	print("HURT ", "PASS" if ok else "FAIL")
	var went := [false]
	Region.leaving.connect(func(to: String, _at: Vector2) -> void: went[0] = to == "meadow")
	Region.go_to_village()
	await get_tree().process_frame
	print("VILLAGE BUTTON ", "PASS" if went[0] else "FAIL")
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()
