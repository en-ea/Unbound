class_name VillageSquare
extends Node3D
## The heart of the meadow village: flagstones round the green (terrain.gdshader draws them), market stalls, a well,
## lanterns with pools of light at night, strings of flags, low fences, flower beds, and smoke from the chimneys.
## Everything keeps clear of the doors, the path and the spots the villagers use (npcs.gd, studio/village/sites.gd).

const PLAZA := Vector3(-0.6, 17.8, 8.2)         # x, z, radius
const TREASURE := preload("res://scripts/world/treasure.gd")
const PROP := "res://assets/props/%s.glb"
## model, spot, the point it faces, size of its collider
const THINGS := [
	["stall_berry", Vector2(8.3, 18.8), Vector2(-1.0, 18.0), Vector3(3.2, 2.0, 1.7)],
	["stall_sky", Vector2(-2.6, 10.6), Vector2(-1.8, 18.0), Vector3(3.2, 2.0, 1.7)],
	["stall_honey", Vector2(-9.2, 23.0), Vector2(-1.0, 18.5), Vector3(3.2, 2.0, 1.7)],
	["village_well", Vector2(4.3, 24.7), Vector2(-1.0, 18.0), Vector3(2.0, 2.0, 2.0)],
	["bench", Vector2(8.0, 22.4), Vector2(0.0, 20.0), Vector3(1.6, 1.0, 0.5)],
	["flower_bed", Vector2(0.6, 10.9), Vector2(0.6, 18.0), Vector3(1.8, 0.8, 0.8)],
	["flower_bed", Vector2(8.0, 10.8), Vector2(-1.0, 18.0), Vector3(1.8, 0.8, 0.8)],
	["flower_bed", Vector2(-3.2, 26.2), Vector2(-1.0, 18.0), Vector3(1.8, 0.8, 0.8)],
]
const LAMPS := [Vector2(4.8, 20.9), Vector2(-6.3, 21.8), Vector2(-7.8, 13.6), Vector2(5.9, 10.9), Vector2(1.6, 10.0), Vector2(-9.6, 19.6)]
const FENCES := [[Vector2(-1.1, 28.4), Vector2(-0.3, 32.3)], [Vector2(5.6, 31.0), Vector2(5.4, 34.8)], [Vector2(2.3, 8.4), Vector2(4.0, 5.0)]]
const FLAGS := [[1, 5], [2, 4], [4, 3], [2, 5]]           # strings of flags between lamps
const FLAG_COLORS := [Color(0.85, 0.24, 0.24), Color(0.98, 0.76, 0.26), Color(0.27, 0.53, 0.8), Color(0.97, 0.93, 0.82), Color(0.36, 0.62, 0.36)]
## Chimney tops, in each house's own space (make_buildings.py: x, height, -y).
const CHIMNEYS := {"house_cottage": Vector3(1.2, 6.2, -0.7), "house_cabin": Vector3(2.55, 4.8, -0.4), "house_round": Vector3(1.35, 5.9, -0.72),
	"house_loaf": Vector3(1.4, 5.0, -0.5), "house_lodge": Vector3(1.2, 5.3, -1.0)}

var day_night: Node

var _pools: ShaderMaterial
var _smokes: Array[CPUParticles3D] = []
var _t := 0.0


func build(shape: WorldShape) -> void:
	for t: Array in THINGS:
		var at: Vector2 = t[1]
		var to: Vector2 = t[2] - at
		_prop(t[0], _on(shape, at), atan2(to.x, to.y), t[3])
	_pools = ShaderMaterial.new()
	_pools.shader = preload("res://shaders/light_pool.gdshader")
	var tops: Array[Vector3] = []
	for at: Vector2 in LAMPS:
		var ground := _on(shape, at)
		_prop("village_lantern", ground, atan2(PLAZA.x - at.x, PLAZA.y - at.y), Vector3(0.5, 2.8, 0.5))
		tops.append(ground + Vector3(0, 2.95, 0))
		_pool(ground, 7.0)
	for i in 5:
		var d: Vector2 = preload("res://scripts/world/village.gd").door_of(i)
		_pool(_on(shape, d), 4.5)
	for f: Array in FENCES:
		var a: Vector2 = f[0]
		var b: Vector2 = f[1]
		var n := roundi(a.distance_to(b) / 2.0)
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			_prop("fence", _on(shape, p), atan2(b.x - a.x, b.y - a.y) + PI * 0.5, Vector3(2.0, 1.0, 0.2))
	for s: Array in FLAGS:
		_bunting(tops[s[0]], tops[s[1]])
	for house: Node in get_tree().get_nodes_in_group("map_building"):
		var spot: Variant = CHIMNEYS.get(house.scene_file_path.get_file().get_basename())
		if spot != null:
			_smoke((house as Node3D).to_global(spot))



func _process(delta: float) -> void:
	_t += delta
	for s in _smokes:                       # (the loading warm-up switches every particle off once)
		if not s.emitting:
			s.emitting = true
	_pools.set_shader_parameter("strength", day_night.night * (0.94 + 0.06 * sin(_t * 7.0) * sin(_t * 3.1)))


func _on(shape: WorldShape, at: Vector2) -> Vector3:
	return Vector3(at.x, shape.height_at(at.x, at.y), at.y)


func _prop(model: String, at: Vector3, yaw: float, size: Vector3) -> void:
	var m := TREASURE._solid((load(PROP % model) as PackedScene).instantiate())
	add_child(m)
	m.position = at
	m.rotation.y = yaw
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.position = Vector3(0, size.y * 0.5, 0)
	body.add_child(col)
	m.add_child(body)


## Warm light lying on the ground at night: a soft glow drawn on, not a real light (those cost the phone too much).
func _pool(at: Vector3, across: float) -> void:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * across
	mi.mesh = plane
	mi.material_override = _pools
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = at + Vector3(0, 0.07, 0)


## A sagging string of little flags between two lamps.
func _bunting(a: Vector3, b: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(int(a.distance_to(b) / 0.42), 4)
	var along := (b - a).normalized()
	var last := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3(0, 4.0 * t * (1.0 - t) * a.distance_to(b) * 0.055, 0)
		st.set_color(Color(0.3, 0.22, 0.16))
		for v: Vector3 in [last, p, p - Vector3(0, 0.025, 0), last, p - Vector3(0, 0.025, 0), last - Vector3(0, 0.025, 0)]:
			st.add_vertex(v)
		st.set_color(FLAG_COLORS[i % FLAG_COLORS.size()])
		var mid := (last + p) * 0.5
		var out := along.cross(Vector3.UP) * (0.05 if i % 2 else -0.05)
		for v: Vector3 in [mid - along * 0.15, mid + along * 0.15, mid - Vector3(0, 0.36, 0) + out]:
			st.add_vertex(v)
		last = p
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Chunky puffs of smoke that swell and lean with the wind.
func _smoke(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 9
	p.lifetime = 4.5
	p.preprocess = 4.5
	p.local_coords = false
	p.direction = Vector3(0.35, 1.0, 0.2)
	p.spread = 8.0
	p.gravity = Vector3(0.12, 0.05, 0.07)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.75
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.1
	var grow := Curve.new()
	grow.max_value = 2.0
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.9))
	p.scale_amount_curve = grow
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.93, 0.92, 0.94, 0.0))
	ramp.set_color(1, Color(0.98, 0.98, 1.0, 0.0))
	ramp.add_point(0.12, Color(0.93, 0.92, 0.94, 0.75))
	ramp.add_point(0.5, Color(0.96, 0.96, 0.98, 0.5))
	p.color_ramp = ramp
	var ball := SphereMesh.new()
	ball.radius = 0.24
	ball.height = 0.44
	ball.radial_segments = 6
	ball.rings = 3
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	ball.material = mat
	p.mesh = ball
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = at
	_smokes.append(p)
