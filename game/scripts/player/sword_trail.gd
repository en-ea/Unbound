class_name SwordTrail
extends MeshInstance3D
## The bright arc a blade leaves in the air: remembers where the blade was for the last moments of a swing and
## draws a smooth fading ribbon through it. White-gold for light hits, ember for a heavy blow.

const KEEP := 0.17          # seconds of swing the ribbon shows
const SMOOTH := 4           # curve steps between two frames

var fighter: Node
var visual: CharacterVisual

var _mesh := ImmediateMesh.new()
var _points: Array = []     # [age, base, tip], newest last
var _reach := {}            # sword model -> how long its blade is


func _ready() -> void:
	top_level = true
	add_to_group("warmup")
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	material_override = mat


## Drawn once behind the loading cover (core/warmup.gd).
func warm(at: Vector3) -> void:
	for i in 3:
		_points.append([0.0, at + Vector3(i, 0, -2), at + Vector3(i, 1, -2)])


func unwarm() -> void:
	_points.clear()


func _process(delta: float) -> void:
	global_transform = Transform3D.IDENTITY
	for p: Array in _points:
		p[0] += delta
	while not _points.is_empty() and _points[0][0] > KEEP:
		_points.pop_front()
	var sword := visual.shown_sword()
	if fighter.swinging() and sword != null:
		var g := sword.global_transform
		var length := _length(sword)
		_points.append([0.0, g * Vector3(0, length * 0.38, 0), g * Vector3(0, length * 1.04, 0)])
	_mesh.clear_surfaces()
	if _points.size() < 3:
		return
	var tint := Color(1.0, 0.5, 0.18) if fighter.swinging_heavy() else Color(1.0, 0.93, 0.74)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _points.size()
	for i in n - 1:
		var a: Array = _points[maxi(i - 1, 0)]
		var b: Array = _points[i]
		var c: Array = _points[i + 1]
		var d: Array = _points[mini(i + 2, n - 1)]
		for k in SMOOTH + (1 if i == n - 2 else 0):
			var t := float(k) / SMOOTH
			var life := clampf(1.0 - lerpf(b[0], c[0], t) / KEEP, 0.0, 1.0)
			var tip: Vector3 = (b[2] as Vector3).cubic_interpolate(c[2], a[2], d[2], t)
			var base: Vector3 = (b[1] as Vector3).cubic_interpolate(c[1], a[1], d[1], t)
			_mesh.surface_set_color(Color(tint, life * life * 0.85))
			_mesh.surface_add_vertex(tip)
			_mesh.surface_set_color(Color(tint, 0.0))
			_mesh.surface_add_vertex(base.lerp(tip, 0.3 * (1.0 - life)))
	_mesh.surface_end()


func _length(sword: Node3D) -> float:
	var id := sword.get_instance_id()
	if not _reach.has(id):
		var top := 0.6
		for mi: MeshInstance3D in sword.find_children("*", "MeshInstance3D", true, false):
			var box := (sword.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
			top = maxf(top, box.end.y)
		_reach[id] = top
	return _reach[id]
