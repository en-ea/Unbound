class_name GrassField
extends MultiMeshInstance3D
## Thick grass wherever you look: one patch of tufts that follows the view (shaders/grass.gdshader puts each
## on the ground). One draw call. Buildings and clearings are stamped into a cover map so none grows through
## a floor. Settings > Lush grass turns it off.

const TILE := 44.0
const PER_SIDE := 98            # tufts along one side of the patch
const BLADES := 5
const RES := 256                # cover map: one pixel a metre
const AHEAD := 9.0              # the patch sits this far in front of you

var player: Node3D
var terrain: Node
var plaza := Vector3.ZERO       # a paved circle (x, z, radius), kept bare

var _mat := ShaderMaterial.new()
var _buildings := -1
var _tick := 0.0


func build(shape: WorldShape) -> void:
	add_to_group("grass_field")
	_mat.shader = preload("res://shaders/grass.gdshader")
	for p: String in ["cloud_noise", "path_points", "path_count", "pond_center", "pond_radius", "water_y", "shade_map"]:
		_mat.set_shader_parameter(p, terrain.material.get_shader_parameter(p))
	_mat.set_shader_parameter("height_map", terrain.height_map)
	_mat.set_shader_parameter("ground_map", terrain.ground_map)
	_mat.set_shader_parameter("world_half", WorldShape.HALF_SIZE)
	_mat.set_shader_parameter("tile", TILE)
	_mat.set_shader_parameter("max_height", 7.6 if WorldShape.region == "highlands" else 1000.0)
	_mat.set_shader_parameter("only_oasis", 1.0 if shape.coast else 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tuft(rng)
	mm.instance_count = PER_SIDE * PER_SIDE
	var cell := TILE / PER_SIDE
	for i in mm.instance_count:
		var at := Vector3((i % PER_SIDE + rng.randf()) * cell, 0.0, (i / PER_SIDE + rng.randf()) * cell)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.2)), at))
	multimesh = mm
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 80, 400))


## One tuft: a few broad blades leaning out. UV.y is 0 at the foot, 1 at the tip.
func _tuft(rng: RandomNumberGenerator) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for b in BLADES:
		var a := TAU * b / BLADES + rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP) * rng.randf_range(0.03, 0.045)
		var foot := out * rng.randf_range(0.03, 0.17)
		var top := foot + out * rng.randf_range(0.05, 0.17) + Vector3.UP * rng.randf_range(0.24, 0.42)
		verts.append_array([foot - side, foot + side, top])
		normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _process(delta: float) -> void:
	var at := player.global_position
	visible = Settings.lush_grass and at.y > -20.0 and absf(at.x) < 130.0 and absf(at.z) < 130.0      # not in rooms, caves or the lab
	if not visible:
		return
	_mat.set_shader_parameter("center", Vector2(at.x, at.z) - Vector2(sin(Controls.cam_yaw), cos(Controls.cam_yaw)) * AHEAD)
	_mat.set_shader_parameter("walker", at)
	_mat.set_shader_parameter("cloud_strength", terrain.material.get_shader_parameter("cloud_strength"))
	_tick -= delta
	if _tick <= 0.0:                       # a building went up (or came down): keep the grass out of it
		_tick = 2.0
		var n := get_tree().get_nodes_in_group("map_building").size()
		if n != _buildings:
			_buildings = n
			_stamp()


func _stamp() -> void:
	var data := PackedByteArray()
	data.resize(RES * RES)
	data.fill(255)
	for c: Vector3 in WorldShape.clearings:           # lived-in ground: cropped short
		_circle(data, c, c.z, 120)
	if plaza.z > 0.0:
		_circle(data, plaza, plaza.z, 0)
	for b: Node in get_tree().get_nodes_in_group("map_building"):
		if not b is Node3D:
			continue
		var size: Vector2 = b.get_meta("map_size", Vector2(2.0, 2.0))
		var half := size * 0.5 + Vector2(0.7, 0.9)
		var at := (b as Node3D).global_position
		var yaw := (b as Node3D).global_rotation.y
		var r := half.length()
		for z in range(int(at.z - r), int(at.z + r) + 2):
			for x in range(int(at.x - r), int(at.x + r) + 2):
				var d := Vector2(x + 0.5 - at.x, z + 0.5 - at.z).rotated(yaw)
				if absf(d.x) < half.x and absf(d.y) < half.y:
					_put(data, x, z, 0)
	_mat.set_shader_parameter("cover_map", ImageTexture.create_from_image(Image.create_from_data(RES, RES, false, Image.FORMAT_L8, data)))


func _circle(data: PackedByteArray, c: Vector3, r: float, value: int) -> void:
	for z in range(int(c.y - r) - 1, int(c.y + r) + 2):
		for x in range(int(c.x - r) - 1, int(c.x + r) + 2):
			if Vector2(x + 0.5 - c.x, z + 0.5 - c.y).length() < r:
				_put(data, x, z, value)


func _put(data: PackedByteArray, x: int, z: int, value: int) -> void:
	x += RES / 2
	z += RES / 2
	if x >= 0 and z >= 0 and x < RES and z < RES:
		data[z * RES + x] = mini(data[z * RES + x], value)
