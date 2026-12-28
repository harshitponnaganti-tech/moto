extends Node3D

const TRACK_RADIUS_X := 54.0
const TRACK_RADIUS_Z := 34.0
const SEGMENTS := 120

var bike: Node3D
var camera: Camera3D
var speed := 0.0
var steering := 0.0
var throttle_held := false
var brake_held := false
var left_held := false
var right_held := false
var speed_label: Label
var status_label: Label

func _ready() -> void:
	_build_environment()
	_build_track()
	_build_bike()
	_build_camera()
	_build_hud()

func _process(delta: float) -> void:
	var throttle := throttle_held or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var braking := brake_held or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var left := left_held or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := right_held or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	if throttle:
		speed = move_toward(speed, 48.0, 19.0 * delta)
	elif braking:
		speed = move_toward(speed, 0.0, 34.0 * delta)
	else:
		speed = move_toward(speed, 0.0, 3.5 * delta)
	steering = float(right) - float(left)
	var steer_factor := clamp(speed / 12.0, 0.18, 1.0)
	bike.rotate_y(-steering * 1.05 * steer_factor * delta)
	bike.global_position += -bike.global_transform.basis.z * speed * delta
	bike.rotation.z = lerp(bike.rotation.z, -steering * 0.12 * steer_factor, delta * 4.0)
	var target := bike.global_position + bike.global_transform.basis.z * 8.5 + Vector3.UP * 4.2
	camera.global_position = camera.global_position.lerp(target, delta * 3.5)
	camera.look_at(bike.global_position + Vector3.UP * 1.0, Vector3.UP)
	speed_label.text = "%03d  KM/H" % int(speed * 3.6)
	status_label.text = "PRACTICE CIRCUIT  •  %s" % ("BRAKING" if braking else "ACCELERATING" if throttle else "COASTING")

func _build_environment() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.48, 0.62, 0.74)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.86)
	env.ambient_light_energy = 0.8
	env_node.environment = env
	add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(190, 150)
	ground.mesh = ground_mesh
	ground.position.y = -0.35
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.12, 0.22, 0.15)
	grass.roughness = 1.0
	ground.material_override = grass
	add_child(ground)

func _build_track() -> void:
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.075, 0.085, 0.10)
	road_mat.roughness = 0.92
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.88, 0.88, 0.82)
	for i in range(SEGMENTS):
		var angle := TAU * float(i) / float(SEGMENTS)
		var next_angle := TAU * float(i + 1) / float(SEGMENTS)
		var p := Vector3(cos(angle) * TRACK_RADIUS_X, 0.0, sin(angle) * TRACK_RADIUS_Z)
		var q := Vector3(cos(next_angle) * TRACK_RADIUS_X, 0.0, sin(next_angle) * TRACK_RADIUS_Z)
		var midpoint := (p + q) * 0.5
		var segment := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(10.5, 0.28, p.distance_to(q) + 0.35)
		segment.mesh = mesh
		segment.position = midpoint
		segment.position.y = -0.08
		segment.rotation.y = atan2(-(q.x - p.x), -(q.z - p.z))
		segment.material_override = road_mat
		add_child(segment)
		if i % 4 == 0:
			var stripe := MeshInstance3D.new()
			var stripe_mesh := BoxMesh.new()
			stripe_mesh.size = Vector3(0.16, 0.018, 1.25)
			stripe.mesh = stripe_mesh
			stripe.position = midpoint + Vector3.UP * 0.075
			stripe.rotation.y = segment.rotation.y
			stripe.material_override = line_mat
			add_child(stripe)
	# Simple pit-side markers make the circuit readable on mobile.
	for i in range(24):
		var a := TAU * float(i) / 24.0
		var marker := MeshInstance3D.new()
		var marker_mesh := BoxMesh.new()
		marker_mesh.size = Vector3(0.35, 0.8, 0.35)
		marker.mesh = marker_mesh
		marker.position = Vector3(cos(a) * 63.0, 0.25, sin(a) * 43.0)
		var marker_mat := StandardMaterial3D.new()
		marker_mat.albedo_color = Color(0.95, 0.34, 0.08) if i % 2 == 0 else Color(0.9, 0.9, 0.88)
		marker.material_override = marker_mat
		add_child(marker)

func _build_bike() -> void:
	bike = Node3D.new()
	bike.position = Vector3(0, 0.1, -TRACK_RADIUS_Z)
	add_child(bike)
	var paint := _mat(Color(0.78, 0.035, 0.025), 0.72, 0.22)
	var dark := _mat(Color(0.018, 0.022, 0.03), 0.25, 0.42)
	var metal := _mat(Color(0.52, 0.58, 0.65), 0.9, 0.2)
	_add_bike_box(Vector3(0, 0.92, 0), Vector3(0.28, 0.25, 1.65), metal)
	_add_bike_sphere(Vector3(0, 1.18, -0.32), Vector3(0.42, 0.38, 0.75), paint)
	_add_bike_sphere(Vector3(0, 1.42, 0.2), Vector3(0.34, 0.27, 0.5), paint)
	_add_bike_box(Vector3(0, 1.48, 0.73), Vector3(0.42, 0.12, 0.45), dark)
	for z in [-1.12, 1.12]:
		var wheel := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.43
		wm.bottom_radius = 0.43
		wm.height = 0.2
		wheel.mesh = wm
		wheel.rotation.z = PI / 2.0
		wheel.position = Vector3(0, 0.48, z)
		wheel.material_override = dark
		bike.add_child(wheel)
		var hub := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.14
		hm.bottom_radius = 0.14
		hm.height = 0.22
		hub.mesh = hm
		hub.rotation.z = PI / 2.0
		hub.position = Vector3(0, 0.48, z)
		hub.material_override = metal
		bike.add_child(hub)
	for side in [-1.0, 1.0]:
		_add_bike_box(Vector3(side * 0.19, 0.9, -0.92), Vector3(0.08, 0.85, 0.08), metal)
		_add_bike_box(Vector3(side * 0.35, 1.04, -0.36), Vector3(0.08, 0.22, 0.62), dark)
	var lamp := _add_bike_sphere(Vector3(0, 1.23, -1.02), Vector3(0.18, 0.1, 0.07), _mat(Color(0.82, 0.92, 1.0), 0.1, 0.15))
	lamp.name = "Headlamp"

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 4.5, -TRACK_RADIUS_Z + 9.0)
	camera.fov = 72.0
	add_child(camera)
	camera.look_at(bike.global_position + Vector3.UP, Vector3.UP)
	camera.current = true

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var back := Button.new()
	back.text = "GARAGE"
	back.position = Vector2(20, 20)
	back.custom_minimum_size = Vector2(116, 52)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	root.add_child(back)
	speed_label = Label.new()
	speed_label.position = Vector2(20, 88)
	speed_label.add_theme_font_size_override("font_size", 30)
	speed_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	root.add_child(speed_label)
	status_label = Label.new()
	status_label.position = Vector2(22, 132)
	status_label.add_theme_font_size_override("font_size", 14)
	root.add_child(status_label)
	_add_hold_button(root, "LEFT", Vector2(22, -112), "left")
	_add_hold_button(root, "RIGHT", Vector2(150, -112), "right")
	_add_hold_button(root, "BRAKE", Vector2(-280, -112), "brake")
	_add_hold_button(root, "THROTTLE", Vector2(-145, -112), "throttle")

func _add_hold_button(parent: Control, caption: String, offset: Vector2, action: String) -> void:
	var b := Button.new()
	b.text = caption
	b.size = Vector2(118, 76)
	b.anchor_left = 0.0 if offset.x >= 0 else 1.0
	b.anchor_right = 0.0 if offset.x >= 0 else 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.position = offset
	b.add_theme_font_size_override("font_size", 16)
	b.button_down.connect(func(): _set_control(action, true))
	b.button_up.connect(func(): _set_control(action, false))
	parent.add_child(b)

func _set_control(action: String, pressed: bool) -> void:
	match action:
		"left": left_held = pressed
		"right": right_held = pressed
		"brake": brake_held = pressed
		"throttle": throttle_held = pressed

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m

func _add_bike_box(pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	bike.add_child(instance)

func _add_bike_sphere(pos: Vector3, scale_value: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 20
	mesh.rings = 12
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.scale = scale_value
	instance.material_override = material
	bike.add_child(instance)
	return instance
