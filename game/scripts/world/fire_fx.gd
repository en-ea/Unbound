class_name FireFX
## Fire for the Pyromancer: flame particles, burning ground that hurts enemies standing in it, a big
## blast (meteor), and setting an enemy alight (see Burning). All cheap CPU particles, no shadows.

const BURNING := preload("res://scripts/creatures/burning.gd")
const LOOP := preload("res://assets/sounds/fire_loop.wav")
const FLAME := preload("res://shaders/flame.gdshader")
const WALL := preload("res://shaders/fire_wall.gdshader")
const BALL := preload("res://shaders/fireball.gdshader")
const MARK := preload("res://shaders/fire_mark.gdshader")

static var _flame_mat: ShaderMaterial
static var _quads := {}              # flame size -> its mesh (shared, so every fire draws with one material)


static func _flame_quad(size: float) -> QuadMesh:
	if _flame_mat == null:
		_flame_mat = ShaderMaterial.new()
		_flame_mat.shader = FLAME
	var key := snappedf(size, 0.01)
	if not _quads.has(key):
		var quad := QuadMesh.new()
		quad.size = Vector2(1.0, 1.35) * size * 1.5
		quad.material = _flame_mat
		_quads[key] = quad
	return _quads[key]


## Flame particles: `radius` wide, `amount` flames, rising. Returns the emitter (already added).
static func flames(parent: Node, at: Vector3, radius: float, amount: int, life := 0.7, one_shot := false, size := 0.5) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = one_shot
	p.explosiveness = 0.9 if one_shot else 0.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 18.0 if not one_shot else 80.0
	p.gravity = Vector3(0, 2.5, 0)
	p.initial_velocity_min = 0.8 if not one_shot else 3.0
	p.initial_velocity_max = 2.0 if not one_shot else 8.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.mesh = _flame_quad(size)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.72, 0.25, 1.0))
	ramp.add_point(0.4, Color(1.0, 0.42, 0.1, 0.8))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.75, 0.16, 0.05, 0.0))
	p.color_ramp = ramp
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(0.3, 1.0))
	grow.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = grow
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	if one_shot:
		p.finished.connect(p.queue_free)
	return p


## A patch of burning ground: flames and a crackle for `seconds`; enemies inside take `damage` every
## half second and catch fire.
static func burning_ground(parent: Node, at: Vector3, radius: float, seconds: float, damage: int) -> void:
	var patch := Node3D.new()
	parent.add_child(patch)
	patch.global_position = at
	var f := flames(patch, at + Vector3(0, 0.15, 0), radius * 0.8, int(10 + radius * 10), 0.8)
	var crackle := AudioStreamPlayer3D.new()
	var s: AudioStreamWAV = LOOP.duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	crackle.stream = s
	crackle.unit_size = 5.0
	crackle.volume_db = -6.0
	patch.add_child(crackle)
	crackle.play()
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.2)
	light.light_energy = 1.2
	light.omni_range = radius * 3.0
	light.position = Vector3(0, 0.8, 0)
	patch.add_child(light)
	var tree := parent.get_tree()
	if Classes.has_talent("white_heat"):
		damage *= 2
	var ticks := int(seconds / 0.5)
	for i in ticks:
		tree.create_timer(0.5 * (i + 1)).timeout.connect(func() -> void:
			if not is_instance_valid(patch):
				return
			for e in tree.get_nodes_in_group("enemy"):
				if e.is_alive() and (e as Node3D).global_position.distance_to(at) < radius:
					ignite(e, 2.0)
					if e.has_method("take_burn"):
						e.take_burn(damage))
	tree.create_timer(seconds).timeout.connect(func() -> void:
		if is_instance_valid(f):
			f.emitting = false
		var fade := patch.create_tween()
		fade.tween_property(light, "light_energy", 0.0, 0.8)
		fade.tween_callback(patch.queue_free))


## Sets an enemy burning for `seconds` (1 damage every half second, flames on it). Refreshes if already alight.
static func ignite(enemy: Node, seconds: float) -> void:
	if Classes.has_talent("slow_burn"):
		seconds *= 1.5
	var b := enemy.get_node_or_null("Burning")
	if b:
		b.left = maxf(b.left, seconds)
		return
	b = BURNING.new()
	b.name = "Burning"
	b.left = seconds
	enemy.add_child(b)


## A blast: a boiling ball of fire, embers flung out, a flash of light, a shockwave and a scorched patch.
static func blast(parent: Node, at: Vector3, radius: float) -> void:
	fireball(parent, at + Vector3(0, radius * 0.22, 0), radius * 0.62, 0.55)
	flames(parent, at + Vector3(0, 0.3, 0), radius * 0.35, 26, 0.8, true, 0.35 + radius * 0.12)
	embers(parent, at + Vector3(0, 0.4, 0), int(10 + radius * 5), 3.0 + radius * 1.4)
	flash(parent, at + Vector3(0, 1.5, 0), radius * 4.0, 6.0, 0.6)
	shock(parent, at, radius * 1.2, 0.5)
	scorch(parent, at, radius * 0.8, 5.0)


## A ball of fire that swells to `radius` and tears open.
static func fireball(parent: Node, at: Vector3, radius: float, seconds: float) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	ball.mesh = mesh
	var mat := _material(ball, BALL)
	mat.set_shader_parameter("seed", randf() * 20.0)
	_put(parent, ball, at)
	ball.scale = Vector3.ONE * radius * 0.25
	var t := ball.create_tween().set_parallel()
	t.tween_property(ball, "scale", Vector3.ONE * radius, seconds).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(ball, "position:y", ball.position.y + radius * 0.45, seconds)
	t.tween_method(func(v: float) -> void: mat.set_shader_parameter("t", v), 0.0, 1.0, seconds)
	t.chain().tween_callback(ball.queue_free)


## A wall of fire racing outwards from `at` to `radius`.
static func ring_wall(parent: Node, at: Vector3, radius: float, seconds: float, height := 1.7) -> void:
	var ring := MeshInstance3D.new()
	var pipe := CylinderMesh.new()
	pipe.top_radius = 1.08
	pipe.bottom_radius = 1.0
	pipe.height = 1.0
	pipe.radial_segments = 40
	pipe.rings = 1
	pipe.cap_top = false
	pipe.cap_bottom = false
	ring.mesh = pipe
	var mat := _material(ring, WALL)
	mat.set_shader_parameter("along", 5.0 * radius)
	_put(parent, ring, at)
	var grow := func(v: float) -> void:
		var k := 1.0 - pow(1.0 - v, 2.0)
		var r := maxf(radius * k, 0.2)
		ring.scale = Vector3(r, height, r)
		ring.global_position = at + Vector3(0, height * 0.5 - 0.15, 0)
		mat.set_shader_parameter("t", v * 0.96)
	grow.call(0.0)
	var t := ring.create_tween()
	t.tween_method(grow, 0.0, 1.0, seconds)
	t.tween_callback(ring.queue_free)


## The dash's wake: two sheets of fire leaning outwards along the way from `from` to `to`, lit from one end to the
## other in `run` seconds, then burning down over `seconds`.
static func wake(parent: Node, from: Vector3, to: Vector3, run: float, seconds: float) -> void:
	var length := Vector2(to.x - from.x, to.z - from.z).length()
	if length < 0.3:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var foot := side * 0.22
		var tip := side * 1.0
		for v: Array in [[foot, 0.0, 0.0, 0.0, 1.0], [tip, 1.5, 0.0, 0.0, 0.0], [foot, 0.0, length, 1.0, 1.0],
				[foot, 0.0, length, 1.0, 1.0], [tip, 1.5, 0.0, 0.0, 0.0], [tip, 1.5, length, 1.0, 0.0]]:
			st.set_uv(Vector2(v[3], v[4]))
			st.add_vertex(Vector3(v[0], v[1], v[2]))
	var strip := MeshInstance3D.new()
	strip.mesh = st.commit()
	var mat := _material(strip, WALL)
	mat.set_shader_parameter("along", length * 1.1)
	mat.set_shader_parameter("drawn", 0.0)
	_put(parent, strip, from)
	strip.look_at(to, Vector3.UP, true)
	var t := strip.create_tween()
	t.tween_method(func(v: float) -> void: mat.set_shader_parameter("drawn", v), 0.0, 1.0, run)
	t.parallel().tween_method(func(v: float) -> void: mat.set_shader_parameter("t", v), 0.0, 0.15, run)
	t.tween_method(func(v: float) -> void: mat.set_shader_parameter("t", v), 0.15, 1.0, seconds)
	t.tween_callback(strip.queue_free)


## Bright embers flung up and out that fall back down.
static func embers(parent: Node, at: Vector3, amount: int, speed: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 1.1
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 70.0
	p.gravity = Vector3(0, -11, 0)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.particle_flag_align_y = true
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	var streak := BoxMesh.new()
	streak.size = Vector3(0.05, 0.3, 0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(2.2, 1.1, 0.35)
	streak.material = mat
	p.mesh = streak
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## A flash of firelight.
static func flash(parent: Node, at: Vector3, reach: float, energy: float, seconds: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = energy
	light.omni_range = reach
	parent.add_child(light)
	light.global_position = at
	var t := light.create_tween()
	t.tween_property(light, "light_energy", 0.0, seconds)
	t.tween_callback(light.queue_free)


## The shockwave ring racing along the ground.
static func shock(parent: Node, at: Vector3, radius: float, seconds: float) -> void:
	var ring := _flat(radius)
	var mat := _material(ring, preload("res://shaders/shockwave.gdshader"))
	_put(parent, ring, at + Vector3(0, 0.15, 0))
	ring.global_basis = ground_tilt(at)
	var t := ring.create_tween()
	t.tween_method(func(v: float) -> void: mat.set_shader_parameter("t", v), 0.0, 1.0, seconds)
	t.tween_callback(ring.queue_free)


## Burnt ground whose cracks glow and cool, fading away after `seconds`.
static func scorch(parent: Node, at: Vector3, radius: float, seconds: float) -> void:
	var mark := _flat(radius)
	var mat := _material(mark, MARK)
	mat.set_shader_parameter("mode", 1)
	mat.set_shader_parameter("seed", randf() * 20.0)
	_put(parent, mark, at + Vector3(0, 0.05, 0))
	mark.global_basis = ground_tilt(at)
	var t := mark.create_tween()
	t.tween_method(func(v: float) -> void: mat.set_shader_parameter("t", v), 0.0, 1.0, seconds)
	t.tween_callback(mark.queue_free)


## The meteor's burning rune on the ground. Set its "t" (0..1) as the star comes down; free it when it lands.
static func rune(parent: Node, at: Vector3, radius: float) -> MeshInstance3D:
	var ring := _flat(radius)
	_material(ring, MARK)
	_put(parent, ring, at + Vector3(0, 0.08, 0))
	ring.global_basis = ground_tilt(at)
	return ring


## Lies flat on the land's slope (level where there is no land: caves, dungeons, the lab).
static func ground_tilt(at: Vector3) -> Basis:
	if Carcass.shape == null or absf(Carcass.shape.height_at(at.x, at.z) - at.y) > 1.5:
		return Basis.IDENTITY
	var s := Carcass.shape
	var e := 1.5
	var n := Vector3(s.height_at(at.x - e, at.z) - s.height_at(at.x + e, at.z), 2.0 * e,
		s.height_at(at.x, at.z - e) - s.height_at(at.x, at.z + e)).normalized()
	return Basis(Quaternion(Vector3.UP, n))


static func _flat(radius: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	node.mesh = plane
	return node


static func _material(node: MeshInstance3D, shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mat


static func _put(parent: Node, node: Node3D, at: Vector3) -> void:
	parent.add_child(node)
	node.global_position = at
