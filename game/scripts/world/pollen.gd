extends CPUParticles3D
## Bright specks of pollen drifting on the wind by day (the fireflies take over at night).

var day_night: Node
var follow: Node3D


func _ready() -> void:
	amount = 26
	lifetime = 7.0
	preprocess = 7.0
	local_coords = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(13.0, 1.6, 11.0)
	direction = Vector3(0.86, 0.15, 0.5)
	spread = 25.0
	gravity = Vector3.ZERO
	initial_velocity_min = 0.3
	initial_velocity_max = 0.9
	scale_amount_min = 0.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.3, Color(1, 1, 1, 0.8))
	ramp.add_point(0.7, Color(1, 1, 1, 0.8))
	color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.05
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.5, 1.4, 1.0)
	quad.material = mat
	mesh = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	var outside: bool = not day_night.indoors and not day_night.cave
	visible = outside
	emitting = outside and day_night.night < 0.1
	global_position = follow.global_position + Vector3(0, 1.8, 0)
