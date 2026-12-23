class_name HitFx
extends Node3D
## What a landed blow looks like: a flash, sparks thrown the way you swung, the enemy squashed and jolted, and the
## last kill's body thrown through the air. Also the shared split-second freeze (freeze()).

const SHADER := preload("res://shaders/impact.gdshader")
const POOL := 3

static var _freeze_until := 0       # real time (ms) the freeze ends
static var _freeze_scale := 0.0     # the speed it set (0: no freeze on)

var _flashes: Array[MeshInstance3D] = []
var _ages: Array[float] = []
var _sparks: Array[CPUParticles3D] = []
var _next := 0


func _ready() -> void:
	top_level = true
	add_to_group("warmup")
	for i in POOL:
		var mi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		mi.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_flashes.append(mi)
		_ages.append(1.0)
		var s := _make_sparks()
		add_child(s)
		_sparks.append(s)


## Shown once behind the loading cover, so the first blow doesn't hitch (core/warmup.gd).
func warm(at: Vector3) -> void:
	burst(at + Vector3(0, 1, -2), Vector3.UP, 1.0)


func unwarm() -> void:
	pass


## `dir`: the way the blow travels. `power`: 1 a light hit, 1.5 the combo's last, 2 a heavy blow.
func burst(at: Vector3, dir: Vector3, power: float, tint := Color(1.0, 0.8, 0.45)) -> void:
	_next = (_next + 1) % POOL
	var mi := _flashes[_next]
	mi.global_position = at
	mi.scale = Vector3.ONE * (1.3 + power * 0.8)
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter("color", tint)
	mat.set_shader_parameter("turn", randf() * TAU)
	mat.set_shader_parameter("t", 0.0)
	_ages[_next] = 0.0
	mi.visible = true
	var s := _sparks[_next]
	s.global_position = at
	s.direction = dir + Vector3(0, 0.45, 0)
	s.amount = int(12 * power)
	s.initial_velocity_max = 5.0 + 3.0 * power
	s.color = Color(tint.r * 2.4, tint.g * 2.4, tint.b * 2.4)
	s.restart()


func _process(delta: float) -> void:
	if _freeze_scale > 0.0 and Time.get_ticks_msec() >= _freeze_until:
		if is_equal_approx(Engine.time_scale, _freeze_scale):      # (else something else has taken over the clock)
			Engine.time_scale = 1.0
		_freeze_scale = 0.0
	var real := delta / maxf(Engine.time_scale, 0.3)       # keeps moving a little through the freeze
	for i in POOL:
		if _ages[i] < 1.0:
			_ages[i] += real / 0.24
			_flashes[i].visible = _ages[i] < 1.0
			(_flashes[i].material_override as ShaderMaterial).set_shader_parameter("t", minf(_ages[i], 1.0))


## Thin streaks that fly along their own path.
func _make_sparks() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.42
	p.local_coords = false
	p.spread = 38.0
	p.gravity = Vector3(0, -14, 0)
	p.initial_velocity_min = 3.0
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.5
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1.0))
	shrink.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = shrink
	var streak := BoxMesh.new()
	streak.size = Vector3(0.035, 0.34, 0.035)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	streak.material = mat
	p.mesh = streak
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## The world almost stops for a moment. A longer slow motion already running (a parry, a perfect dodge) is left alone.
## _process lets go of it, so a freeze can never stick.
static func freeze(scale: float, seconds: float) -> void:
	if Engine.time_scale < 1.0 and _freeze_scale == 0.0:
		return
	_freeze_scale = maxf(scale, _freeze_scale)          # the last kill's slow motion wins over the blow's own freeze
	Engine.time_scale = _freeze_scale
	_freeze_until = maxi(_freeze_until, Time.get_ticks_msec() + int(seconds * 1000.0))


## Squashes the enemy and jolts it back; it springs into shape again.
static func jolt(enemy: Node3D, dir: Vector3, power: float) -> void:
	var v := enemy.get("visual") as Node3D
	if v == null or v.has_meta("jolting"):
		return
	v.set_meta("jolting", true)
	var full := v.scale
	var rest := v.position
	v.scale = full * Vector3(1.0 + 0.14 * power, 1.0 - 0.16 * power, 1.0 + 0.14 * power)
	v.position = rest + enemy.global_basis.inverse() * dir * 0.16 * power
	var tw := v.create_tween().set_parallel()
	tw.tween_property(v, "scale", full, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(v, "position", rest, 0.22).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void: v.remove_meta("jolting"))


## A killed animal's body is thrown back in an arc, tumbling, and lands with a bounce (nothing in the way).
static func launch(enemy: Node3D, dir: Vector3, power: float) -> void:
	var body: Node3D = null
	for c: Node3D in enemy.get_tree().get_nodes_in_group("carcass"):
		if c.age < 0.2 and c.global_position.distance_to(enemy.global_position) < 0.6:
			body = c
	if body == null or Carcass.shape == null or enemy.global_position.y < -20.0:
		return
	var from := body.global_position
	var to := from + dir * (1.3 + power * 0.9)
	var ray := PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.6, 0), to + dir * 0.6 + Vector3(0, 0.6, 0))
	if not enemy.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		return
	to.y = Carcass.shape.height_at(to.x, to.z)
	var up := 0.6 + power * 0.35
	var fly := func(t: float) -> void:
		body.global_position = from.lerp(to, t) + Vector3(0, 4.0 * t * (1.0 - t) * up, 0)
	var tw := body.create_tween()
	tw.tween_method(fly, 0.0, 1.0, 0.42)
	tw.tween_method(func(t: float) -> void: body.global_position = to + Vector3(0, 4.0 * t * (1.0 - t) * 0.16, 0), 0.0, 1.0, 0.16)
