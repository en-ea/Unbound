class_name Abilities
extends Node
## What your class's abilities do (Classes holds which you have and their cooldowns). The Delver's are in
## player/delver.gd.
## Pyromancer:
## - Flame Dash: a burst forward (through an enemy if one is ahead), untouchable while it lasts (like a
##   roll: time it as a blow lands for a perfect dodge). Whatever you pass through burns, and the ground
##   behind you stays on fire for a moment.
## - Meteor: a glowing ring marks the nearest enemy (or the ground ahead), and a burning star falls on
##   it: a big blast that throws enemies back (breaks shield guards), sets them alight and leaves the
##   ground burning.

const DASH_DISTANCE := 7.5
const DASH_TIME := 0.3
const DASH_WIDTH := 1.7
const DASH_POWER := 2.0          # times a normal sword hit
const METEOR_RADIUS := 4.2
const METEOR_POWER := 5.0
const METEOR_WARN := 0.9         # the ring glows this long before the star lands
const METEOR_REACH := 16.0
const FLASHPOINT_RADIUS := 2.8   # talent: the burst at the end of a dash
const TWIN_POWER := 0.6          # talent: the second star
const BURST_RADIUS := 6.0
const BURST_TIME := 0.4            # the wall of fire takes about this long to reach the edge
const BURST_POWER := 1.5          # everyone in the ring
const POP_POWER := 4.0            # an enemy that was already burning explodes for this
const POP_SPREAD := 3.5           # and sets alight everyone this close to it
const POP_HEAL := 1               # hearts back from each explosion
const POP_HEAL_MAX := 3
const SOUNDS := {
	"burst": preload("res://assets/sounds/fire_burst.wav"),
	"cast": preload("res://assets/sounds/fire_cast.wav"),
	"thud": preload("res://assets/sounds/tree_thud.wav"),
}

@onready var player: CharacterBody3D = get_parent()


var _studio_contacts: Node # studio: measures actual dash segments after native player motion, no creature brain edit
var delver: Delver               # the Delver's abilities (player/delver.gd)
var shade: Shade                 # the Shade's (player/shade.gd)
var tidecaller: Tidecaller # studio: water class (player/tidecaller.gd)


func _ready() -> void:
	_studio_contacts=preload("res://scripts/studio/player/power_contact.gd").new(player) # studio: owned contact runtime
	add_child(_studio_contacts)
	delver = Delver.new()
	delver.name = "Delver"
	add_child(delver)
	shade = Shade.new()
	shade.name = "Shade"
	add_child(shade)
	tidecaller = Tidecaller.new(); tidecaller.name = "Tidecaller"; add_child(tidecaller) # studio: water class


## Class passives on a sword blow: the Shade's Unseen (player/shade.gd), the Pyromancer's Kindled.
## `hit` is [damage, critical].
static func passive_strike(enemy: Node, hit: Array, from: Node3D) -> Array:
	if Classes.current == "pyromancer" and enemy.get_node_or_null("Burning") != null:
		return [maxi(hit[0] + 1, roundi(hit[0] * 1.33)), hit[1]]
	if Classes.current == "tidecaller": return Tidecaller.strike(enemy, hit, from) # studio: water class (Tidebound, frozen x3)
	return Shade.strike(enemy, hit, from)


var _glow: OmniLight3D
var _glow_check := 0.0


## Kindled: a warm light round a Pyromancer at night and underground.
func _process(delta: float) -> void:
	_glow_check -= delta
	if _glow_check > 0.0:
		return
	_glow_check = 1.0
	var want := Classes.current == "pyromancer" and Classes.is_dark()
	if want and not is_instance_valid(_glow):
		_glow = OmniLight3D.new()
		_glow.light_color = Color(1.0, 0.6, 0.3)
		_glow.light_energy = 1.4
		_glow.omni_range = 7.0
		_glow.position = Vector3(0, 1.4, 0)
		player.add_child(_glow)
	elif not want and is_instance_valid(_glow):
		_glow.queue_free()


## The action: an ability button.
func use(ability: String, aim: Dictionary = {}) -> void: # studio: prepared glyph aim; native keyboard default retained
	if player.is_down() or Controls.locked or player.is_rolling() or player.hauling.busy():
		return
	if delver.under:                      # under the ground only Burrow works: it drags a foe down
		if ability == "burrow":
			delver.drag_under()
		return
	if ability == "shadow_dance" and (shade.dancing or shade.dance_targets().is_empty()):
		if not shade.dancing:
			get_tree().call_group("hud", "hint", "No one close enough to dance with")
		return
	if not Classes.use(ability):
		return
	match ability:
		"burrow":
			delver.burrow()
		"fault_line":
			delver.fault_line(aim) # studio: C1 - the arc's drag aims it (a tap: his own aim)
		"sinkhole":
			delver.sinkhole(aim) # studio: C1 - the arc's drag places it (a tap: his own aim)
		"flame_dash":
			_flame_dash(aim) # studio: same ability, explicit preparation
		"meteor":
			_meteor(aim) # studio: same ability, explicit preparation
		"cinderburst":
			_cinderburst(aim) # studio: same ability, explicit preparation
		"shadow_dance":
			shade.shadow_dance()
		"mirage":
			shade.mirage(aim) # studio: C1 - the arc's drag turns the double (a tap: his own facing)
		"switch":
			shade.switch()
		"drown", "tempest", "rime_wave": # studio: water class
			tidecaller.cast(ability, aim) # studio: water class


func _flame_dash(aim: Dictionary = {}) -> void: # studio: optional captured aim
	var dir := Vector3.ZERO
	var m := Controls.get_move()
	if m.length() > 0.2:
		dir = Vector3(m.x, 0, m.y).normalized()
	else:
		dir = Vector3(sin(player.visual.rotation.y), 0, cos(player.visual.rotation.y))
	var foe: Node3D = _nearest(8.0, dir) if aim.is_empty() else null # studio: aiming cannot turn into a different target
	if not aim.is_empty(): dir=aim.get("dir",dir)                  # an enemy ahead: go straight through it
	if foe:
		var to := foe.global_position - player.global_position
		to.y = 0.0
		dir = to.normalized()
	var contact_key := str(aim.get("press_id","dash:%d" % Time.get_ticks_usec())) # studio: one dash/sweep identity
	var start := player.global_position
	_studio_contacts.begin(contact_key,DASH_TIME+0.02,DASH_WIDTH,400,750) # studio: force separate from accepted heat/injury
	player.dash(dir, DASH_DISTANCE / DASH_TIME, DASH_TIME)
	_play("burst", 1.25, -3.0)
	var root := player.get_parent()
	# You go up in flames where you stood, and a wake of fire tears open behind you.
	FireFX.fireball(root, start + Vector3(0, 0.8, 0), 1.3, 0.35)
	FireFX.shock(root, start, 2.4, 0.35)
	FireFX.embers(root, start + Vector3(0, 0.6, 0), 14, 6.0)
	FireFX.wake(root, start, start + dir * DASH_DISTANCE, DASH_TIME, 0.9)
	get_tree().call_group("camera_rig", "punch", -dir, 0.35)
	var trail := FireFX.flames(player, player.global_position + Vector3(0, 0.9, 0), 0.45, 34, 0.45, false, 0.8)
	var struck: Array[Node] = []
	var last := [start]
	for k in 5:                                            # each enemy is hit the moment you go through it
		get_tree().create_timer(DASH_TIME * (k + 1) / 5.0).timeout.connect(func() -> void:
			_dash_through(last[0], player.global_position, dir, struck)
			last[0] = player.global_position)
	get_tree().create_timer(DASH_TIME + 0.02).timeout.connect(func() -> void:
		trail.emitting = false
		get_tree().create_timer(0.7).timeout.connect(trail.queue_free)
		var end := player.global_position
		_dash_through(last[0], end, dir, struck)
		var scorched := Classes.has_talent("scorched_path")
		for k in 3:                                        # the ground you crossed keeps burning
			var at := start.lerp(end, (k + 0.5) / 3.0)
			FireFX.burning_ground(root, at, 1.2, 5.0 if scorched else 2.5, 2 if scorched else 1)
			FireFX.scorch(root, at, 1.5, 5.0)
		if Classes.has_talent("flashpoint"):               # the dash ends in a burst
			FireFX.blast(root, end, FLASHPOINT_RADIUS)
			_play("burst", 1.1, -2.0)
			for e in get_tree().get_nodes_in_group("enemy"):
				if e.is_alive() and (e as Node3D).global_position.distance_to(end) < FLASHPOINT_RADIUS:
					e.take_hit(end, Gear.hit_damage(DASH_POWER)[0], 2.0)
					FireFX.ignite(e, 3.0)
			get_tree().call_group("camera_rig", "shake", 0.15))


## Everyone within reach of this stretch of the dash is cut by the fire, once each.
func _dash_through(from: Vector3, to: Vector3, dir: Vector3, struck: Array[Node]) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.get_meta("crowd_ignore",false) or e in struck: continue # studio: accepted village route once
		if not e.is_alive() or _dist_to_segment((e as Node3D).global_position, from, to) >= DASH_WIDTH:
			continue
		struck.append(e)
		var at := (e as Node3D).global_position
		e.take_burn(Gear.hit_damage(DASH_POWER)[0])
		FireFX.ignite(e, 3.0)
		_impact(e, dir, 1.3)
		FireFX.fireball(player.get_parent(), at + Vector3(0, 0.9, 0), 1.0, 0.35)
		HitFx.freeze(0.06, 0.06)
		get_tree().call_group("camera_rig", "shake", 0.12)
		_play("burst", 1.6, -5.0)


## A blow of fire lands on an enemy: the flash and sparks, the enemy buckles, and a killed one is thrown.
func _impact(e: Node, dir: Vector3, power: float) -> void:
	var fx: HitFx = player.fighter._fx
	if fx:
		fx.burst((e as Node3D).global_position + Vector3(0, 1.0, 0), dir, power, Color(1.0, 0.55, 0.18))
	if e.is_alive():
		HitFx.jolt(e, dir, minf(power, 1.7))
	else:
		HitFx.launch(e, dir, power)


func _meteor(aim: Dictionary = {}) -> void: # studio: optional captured aim
	var foe: Node3D = _nearest(METEOR_REACH, Vector3.ZERO) if aim.is_empty() else null # studio: ring uses the prepared ground point
	var facing := Vector3(sin(player.visual.rotation.y), 0, cos(player.visual.rotation.y))
	var target: Vector3 = aim.get("at",foe.global_position if foe else player.global_position+facing*7.0) # studio: no post-release retarget
	if foe:
		var to := foe.global_position - player.global_position
		player.visual.rotation.y = atan2(to.x, to.z)
	player.visual.play_action("Spell_Simple_Shoot", 1.2)
	_play("cast", 1.0, -2.0)
	_cast_glow()
	_drop_star(foe,target,1.0,str(aim.get("press_id",""))) # studio: cause follows the prepared ring
	if Classes.has_talent("twin_stars"):          # a second, smaller star on another enemy
		var second: Node3D = null
		var best := METEOR_REACH
		for e in get_tree().get_nodes_in_group("enemy"):
			var d: float = (e as Node3D).global_position.distance_to(player.global_position)
			if e != foe and e.is_alive() and d < best:
				best = d
				second = e
		if second:
			get_tree().create_timer(0.35).timeout.connect(func() -> void:
				if is_instance_valid(second):
					_drop_star(second, second.global_position, TWIN_POWER))


## One star: a warning ring on the target, then the fall and the blast. `power` scales it (the twin is smaller).
func _drop_star(foe: Node3D, target: Vector3, power: float, press := "") -> void: # studio: preserve caller identity
	var contact_key := press if press!="" else "star:%d" % Time.get_ticks_usec() # studio: proposal - idempotent area action, no input semantics.
	var root := player.get_parent()
	var radius := _meteor_radius() * (0.75 if power < 1.0 else 1.0)
	# The warning ring on the ground: it tracks the target for most of the wait, then holds still.
	var ring := FireFX.rune(root, target, radius)
	var rm := ring.material_override as ShaderMaterial
	var rt := ring.create_tween()
	rt.tween_method(func(k: float) -> void: rm.set_shader_parameter("t", k), 0.0, 1.0, METEOR_WARN)
	var follow := func() -> void:
		if is_instance_valid(foe) and foe.is_alive() and is_instance_valid(ring):
			ring.global_position = foe.global_position + Vector3(0, 0.08, 0)
			ring.global_basis = FireFX.ground_tilt(foe.global_position)
	for i in 6:
		get_tree().create_timer(METEOR_WARN * 0.1 * (i + 1)).timeout.connect(follow)
	# The star: a jagged rock in a shell of fire, tumbling in from behind and above you, a long tail streaming off it.
	var size := 0.9 if power >= 1.0 else 0.6
	var star := Node3D.new()
	var rock := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 1.8
	ball.radial_segments = 6
	ball.rings = 3
	rock.mesh = ball
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.2, 0.09, 0.06)
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.36, 0.08)
	sm.emission_energy_multiplier = 1.4
	rock.material_override = sm
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	star.add_child(rock)
	star.visible = false
	root.add_child(star)
	var tail := FireFX.flames(star, Vector3.ZERO, size * 0.55, 60, 0.55, false, size * 1.5)
	tail.gravity = Vector3.ZERO
	tail.emitting = false
	var away := player.global_position - target
	away.y = 0.0
	away = (away.normalized().rotated(Vector3.UP, 0.7) if away.length() > 0.5 else Vector3(-0.8, 0, -0.6)) * 9.0
	var from := away + Vector3(0, 24.0, 0)
	get_tree().create_timer(METEOR_WARN * 0.45).timeout.connect(func() -> void:
		var land: Vector3 = ring.global_position if is_instance_valid(ring) else target
		star.global_position = land + from
		star.visible = true
		tail.emitting = true
		_play("cast", 0.55, 0.0)
		var ft := star.create_tween()
		ft.tween_method(func(k: float) -> void:
			var land_now: Vector3 = ring.global_position if is_instance_valid(ring) else land
			rock.rotation = Vector3(k * 7.0, k * 4.0, 0)
			star.global_position = (land_now + from).lerp(land_now, k * k), 0.0, 1.0, METEOR_WARN * 0.55)
		ft.tween_callback(func() -> void:
			var at: Vector3 = star.global_position
			tail.reparent(root)                       # the tail burns out behind it
			tail.emitting = false
			get_tree().create_timer(0.7).timeout.connect(tail.queue_free)
			star.queue_free()
			if is_instance_valid(ring):
				ring.queue_free()
			_meteor_lands(at, power, contact_key))) # studio: proposal - same key follows the actual landing.


## Fire gathers round your hands as you cast.
func _cast_glow() -> void:
	var at := player.global_position + Vector3(0, 1.3, 0)
	FireFX.flames(player, at, 0.35, 16, 0.45, true, 0.4)
	FireFX.flash(player.get_parent(), at, 5.0, 2.5, 0.35)


func _meteor_radius() -> float:
	return METEOR_RADIUS * (1.33 if Classes.has_talent("greater_star") else 1.0)


func _meteor_lands(at: Vector3, power := 1.0, contact_key := "") -> void: # studio: proposal - optional area action key.
	var root := player.get_parent()
	var radius := _meteor_radius() * (0.75 if power < 1.0 else 1.0)
	FireFX.blast(root, at, radius)
	FireFX.fireball(root, at + Vector3(0, 0.5, 0), radius * 0.95, 0.8)
	FireFX.ring_wall(root, at, radius * 1.15, 0.6, 2.4 * power)
	FireFX.embers(root, at + Vector3(0, 0.5, 0), 30, 13.0)
	EarthFX.dirt(root, at, radius * 0.4, 22)
	FireFX.scorch(root, at, radius * 1.05, 9.0)
	_play("burst", 0.7, 2.0)
	_play("thud", 0.5, 0.0)
	var near := clampf(1.3 - at.distance_to(player.global_position) / 20.0, 0.4, 1.0) * power
	get_tree().call_group("camera_rig", "shake", 0.5 * near)
	get_tree().call_group("camera_rig", "punch", Vector3.DOWN, 0.5 * near)
	var hit := false
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.get_meta("crowd_ignore",false):continue # studio: proposal - villager markers use checked fire contact once below.
		if not e.is_alive():
			continue
		var d: float = (e as Node3D).global_position.distance_to(at)
		if d > radius:
			continue
		var dmg := maxi(1, roundi(Gear.hit_damage(METEOR_POWER)[0] * power * lerpf(1.0, 0.5, d / radius)))
		e.take_hit(at, dmg, 2.5)
		var out := (e as Node3D).global_position - at
		out.y = 0.0
		_impact(e, out.normalized() if out.length() > 0.3 else -player.visual.global_basis.z, 2.0)
		FloatText.spawn(get_tree(), (e as Node3D).global_position + Vector3(0, 1.6, 0), str(dmg) + "!", Color(1.0, 0.55, 0.2), true)
		FireFX.ignite(e, 4.0)
		hit = true
	preload("res://scripts/studio/village/contact.gd").area(get_tree(),player,at,radius,contact_key if contact_key!="" else "area:%d" % Time.get_ticks_usec()) # studio: proposal - Meteor reaches eligible village bodies through P1/S once.
	FireFX.burning_ground(root, at, radius * 0.65, 4.0, 1)
	if hit and power >= 1.0:
		HitFx.freeze(0.05, 0.12)


## Cinderburst (our take on the Outriders pyromancer's Overheat): a ring of fire from you. Burning enemies
## in it explode one after another (spreading the fire), and each explosion sends a spark back that heals you.
func _cinderburst(aim: Dictionary = {}) -> void: # studio: optional captured aim
	var root := player.get_parent()
	var here := player.global_position
	var radius := BURST_RADIUS * (1.4 if Classes.has_talent("wide_ring") else 1.0)
	player.visual.play_action("Spell_Simple_Shoot", 1.4)
	player.get_node("Effects").glow_burst(Classes.color(), 60)
	# The fire leaves you as a wall racing outwards, a second lower one behind it.
	FireFX.ring_wall(root, here, radius, BURST_TIME + 0.15, 2.3)
	get_tree().create_timer(0.1).timeout.connect(FireFX.ring_wall.bind(root, here, radius * 0.7, 0.45, 1.3))
	FireFX.fireball(root, here + Vector3(0, 0.6, 0), 1.7, 0.4)
	FireFX.shock(root, here, radius * 1.15, 0.45)
	FireFX.embers(root, here + Vector3(0, 0.8, 0), 34, 11.0)
	FireFX.flash(root, here + Vector3(0, 1.6, 0), radius * 2.5, 6.0, 0.6)
	FireFX.scorch(root, here, radius * 0.75, 6.0)
	_play("burst", 0.9, 1.0)
	_play("thud", 0.8, -3.0)
	get_tree().call_group("camera_rig", "shake", 0.3)
	get_tree().call_group("camera_rig", "punch", Vector3.DOWN, 0.25)
	preload("res://scripts/studio/village/contact.gd").area(get_tree(),player,here,radius,str(aim.get("press_id","burst:%d" % Time.get_ticks_usec())),650) # studio: Burst direct heat, no human spread route yet
	var popping: Array[Node3D] = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.get_meta("crowd_ignore",false): continue # studio: human heat belongs to accepted facts
		var n := e as Node3D
		if not e.is_alive() or n.global_position.distance_to(here) > radius:
			continue
		if e.get_node_or_null("Burning"):
			popping.append(n)
		else:
			get_tree().create_timer(_wall_reaches(n.global_position.distance_to(here) / radius)).timeout.connect(_scorch_hit.bind(n, here))
	popping.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_to(here) < b.global_position.distance_to(here))
	var heal_max := 5 if Classes.has_talent("feed_the_flames") else POP_HEAL_MAX
	for i in popping.size():                     # the explosions ripple outwards
		get_tree().create_timer(_wall_reaches(popping[i].global_position.distance_to(here) / radius) + 0.05 + i * 0.12).timeout.connect(_pop.bind(popping[i], i < heal_max, 1.0))


## Seconds until Cinderburst's wall of fire has covered this share of its reach (FireFX.ring_wall's pace).
func _wall_reaches(share: float) -> float:
	return (BURST_TIME + 0.15) * (1.0 - sqrt(1.0 - clampf(share, 0.0, 0.98)))


## The wall of fire washes over an enemy.
func _scorch_hit(n: Node3D, here: Vector3) -> void:
	if not is_instance_valid(n) or not n.is_alive():
		return
	var dmg: int = Gear.hit_damage(BURST_POWER)[0]
	n.take_hit(here, dmg, 1.2)
	FloatText.spawn(get_tree(), n.global_position + Vector3(0, 1.6, 0), str(dmg), Color(1.0, 0.6, 0.25))
	FireFX.ignite(n, 4.0)
	var out := n.global_position - here
	out.y = 0.0
	_impact(n, out.normalized(), 1.2)


## A burning enemy explodes: big damage, fire on everyone close, and (the first few) a spark of life for you.
## With Chain Reaction, those it sets alight explode too (`power` 0.5, once: no further chain, no sparks).
func _pop(e: Node3D, heals: bool, power: float) -> void:
	if not is_instance_valid(e):
		return
	var root := player.get_parent()
	var at := e.global_position
	FireFX.blast(root, at, POP_SPREAD * 0.7 * power)
	_play("burst", randf_range(1.1, 1.3) / power, -1.0)
	if e.is_alive():
		var dmg := maxi(1, roundi(Gear.hit_damage(POP_POWER)[0] * power))
		e.take_hit(player.global_position, dmg, 2.0 * power)
		var out := at - player.global_position
		out.y = 0.0
		_impact(e, out.normalized(), 1.8 * power)
		HitFx.freeze(0.06, 0.05 * power)
		get_tree().call_group("camera_rig", "shake", 0.22 * power)
		FloatText.spawn(get_tree(), at + Vector3(0, 1.8, 0), str(dmg) + "!", Color(1.0, 0.45, 0.15), power >= 1.0)
	var chain := power >= 1.0 and Classes.has_talent("chain_reaction")
	var wave := 0
	for other in get_tree().get_nodes_in_group("enemy"):
		if other != e and other.is_alive() and (other as Node3D).global_position.distance_to(at) < POP_SPREAD:
			if chain and other.get_node_or_null("Burning") == null:
				wave += 1
				get_tree().create_timer(0.25 + wave * 0.12).timeout.connect(_pop.bind(other, false, 0.5))
			FireFX.ignite(other, 4.0)
	if heals:
		_spark_home(at + Vector3(0, 1.2, 0))


## A little flame that flies from an explosion back into you and heals a heart.
func _spark_home(from: Vector3) -> void:
	var spark := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	ball.radial_segments = 8
	ball.rings = 4
	spark.mesh = ball
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.6, 0.9, 0.4)
	spark.material_override = m
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.get_parent().add_child(spark)
	spark.global_position = from
	var trail := FireFX.flames(spark, Vector3.ZERO, 0.1, 12, 0.3, false, 0.3)
	trail.local_coords = false
	var t := spark.create_tween()
	t.tween_method(func(k: float) -> void:
		var to := player.global_position + Vector3(0, 1.1, 0)
		spark.global_position = from.lerp(to, k * k) + Vector3(0, sin(k * PI) * 1.5, 0), 0.0, 1.0, 0.55)
	t.tween_callback(func() -> void:
		spark.queue_free()
		player.heal(POP_HEAL)
		if Classes.has_talent("feed_the_flames"): # studio: C1 unit 4 - each spark takes Balance.RECOVERY.feed_cut off Flame Dash's cooldown (was: a stamina refill)
			Classes.start_cooldown("flame_dash", maxf(0.0, Classes.cooldown_left("flame_dash") * Classes.cooldown_of("flame_dash") - Balance.RECOVERY["feed_cut"])) # studio:
		player.get_node("Effects").glow_burst(Color(1.0, 0.7, 0.3), 16))


## The closest living enemy within `reach`; if `ahead` is given, only ones roughly that way.
func _nearest(reach: float, ahead: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := reach
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.is_alive():
			continue
		var to: Vector3 = (e as Node3D).global_position - player.global_position
		to.y = 0.0
		if ahead != Vector3.ZERO and to.normalized().dot(ahead) < 0.6:
			continue
		if to.length() < best_d:
			best_d = to.length()
			best = e
	return best


func _dist_to_segment(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := Vector3(b.x - a.x, 0, b.z - a.z)
	var ap := Vector3(p.x - a.x, 0, p.z - a.z)
	var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return (ap - ab * t).length()


func _play(sound: String, pitch: float, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = SOUNDS[sound]
	p.pitch_scale = pitch
	p.volume_db = db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
