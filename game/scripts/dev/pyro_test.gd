extends Node
## Dev: --lab --pyrotest. Become a Pyromancer, face two bandits and a boar, call a Meteor, then Flame Dash
## through them, then Cinderburst. Prints their health after each ("PYROTEST ...") and quits.
## With --pyroshots=folder it saves a picture at each moment that matters.

var _lab: Node
var _player: Node3D
var _t := 0.0
var _step := 0
var _foes: Array = []


func _physics_process(delta: float) -> void:
	_t += delta if _step > 0 or Engine.get_process_frames() > 150 else 0.0      # let the loading settle first
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		_lab = get_tree().get_first_node_in_group("build_lab")
		return
	if _step == 0 and _t > 1.2:
		Classes.choose("pyromancer")
		var old := get_tree().get_nodes_in_group("enemy")
		for kind: String in ["cutthroat", "cutthroat", "boar"]:
			_lab.spawn(kind)
		var i := 0
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if e not in old:                       # side by side: spawned on one spot they push each other through the floor
				e.global_position += Vector3((i - 1) * 1.8, 0, (i % 2) * 1.2)
				i += 1
		_foes = get_tree().get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return e.is_alive() and e not in old)
		print("PYROTEST foes %s" % [_foes.map(func(e: Node) -> int: return e.health)])
		_step = 1
	elif _step == 1 and _t > 2.0:
		_player.abilities.use("meteor")
		_shots("meteor", [0.45, 0.8, 1.0, 1.15, 1.5])
		print("PYROTEST meteor cast, cooldown %.2f" % Classes.cooldown_left("meteor"))
		_step = 2
	elif _step == 2 and _t > 4.0:
		print("PYROTEST after meteor %s" % [_foes.map(func(e: Node) -> int: return e.health if is_instance_valid(e) else -1)])
		_player.abilities.use("flame_dash")
		_step = 3
		_shots("dash", [0.12, 0.28, 0.45])
	elif _step == 3 and _t > 6.0:
		_player.abilities.use("cinderburst")
		_shots("burst", [0.12, 0.3, 0.6])
		_step = 4
	elif _step == 4 and _t > 8.0:
		print("PYROTEST after dash + burning %s, player hearts %d" % [_foes.map(func(e: Node) -> int: return e.health if is_instance_valid(e) else -1), _player.health])
		get_tree().quit()


func _shots(what: String, at: Array) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pyroshots="):
			for s: float in at:
				get_tree().create_timer(s).timeout.connect(func() -> void:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [arg.trim_prefix("--pyroshots="), what, int(s * 100)]))
