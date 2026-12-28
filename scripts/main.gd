extends Node3D

const BIKE_NAMES := ["APEX R", "VORTEX 1000", "PHANTOM RR"]
const BIKE_STATS := [
	{"power": "215 HP", "class": "HYPERSPORT"},
	{"power": "205 HP", "class": "SUPERSPORT"},
	{"power": "198 HP", "class": "TRACK"},
]
const BIKE_COLORS := [Color(0.82, 0.08, 0.07), Color(0.05, 0.28, 0.72), Color(0.78, 0.72, 0.12)]

var selected_bike := 0
var bike_root: Node3D
var camera: Camera3D
var ui_layer: CanvasLayer
var status_label: Label
var garage_panel: PanelContainer
var menu_panel: PanelContainer
var drag_start := Vector2.ZERO
var camera_angle := 0.0

func _ready() -> void:
	_build_world()
	_build_ui()
	_show_menu()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.02, 0.038)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.34, 0.39, 0.5)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)

	camera = Camera3D.new()
	camera.position = Vector3(0, 3.3, 8.8)
	camera.look_at(Vector3(0, 1.0, 0))
	camera.current = true
	add_child(camera)

	_add_light(Vector3(0, 6, 2), 1800.0, Color(0.72, 0.82, 1.0), 9.0)
	_add_light(Vector3(-5, 4, -2), 1300.0, Color(0.25, 0.48, 1.0), 8.0)
	_add_light(Vector3(5, 4, -1), 1500.0, Color(1.0, 0.55, 0.22), 8.0)

	var floor := _make_box(Vector3(0, -0.16, 0), Vector3(24, 0.3, 24), Color(0.055, 0.068, 0.09), 0.18, 0.72)
	add_child(floor)
	var platform := _make_cylinder(Vector3(0, 0.02, 0), 2.8, 0.12, Color(0.12, 0.15, 0.2), 0.7)
	add_child(platform)

	for x in [-8.0, 8.0]:
		var wall := _make_box(Vector3(x, 3.0, -5.5), Vector3(0.35, 6.0, 15.0), Color(0.025, 0.035, 0.055), 0.25, 0.55)
		add_child(wall)
	for z in [-5.0, -1.0]:
		var strip := _make_box(Vector3(0, 5.7, z), Vector3(15.5, 0.08, 0.08), Color(0.1, 0.42, 0.85), 0.25, 0.3)
		add_child(strip)

	_create_bike()

func _add_light(pos: Vector3, energy: float, tint: Color, range_value: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_energy = energy / 1000.0
	light.light_color = tint
	light.omni_range = range_value
	light.shadow_enabled = true
	add_child(light)

func _material(color: Color, metallic := 0.25, roughness := 0.38) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat

func _make_box(pos: Vector3, size: Vector3, color: Color, metallic := 0.0, roughness := 0.5) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = _material(color, metallic, roughness)
	return instance

func _make_cylinder(pos: Vector3, radius: float, height: float, color: Color, metallic := 0.3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = _material(color, metallic, 0.32)
	return instance

func _make_wheel(parent: Node3D, pos: Vector3) -> void:
	var wheel := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.48
	mesh.bottom_radius = 0.48
	mesh.height = 0.18
	wheel.mesh = mesh
	wheel.rotation_degrees.z = 90
	wheel.position = pos
	wheel.material_override = _material(Color(0.018, 0.02, 0.025), 0.1, 0.85)
	parent.add_child(wheel)
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.17
	hub_mesh.bottom_radius = 0.17
	hub_mesh.height = 0.2
	hub.mesh = hub_mesh
	hub.rotation_degrees.z = 90
	hub.position = pos
	hub.material_override = _material(Color(0.48, 0.53, 0.62), 0.85, 0.2)
	parent.add_child(hub)

func _create_bike() -> void:
	if is_instance_valid(bike_root):
		bike_root.queue_free()
	bike_root = Node3D.new()
	bike_root.position = Vector3(0, 0.22, 0)
	add_child(bike_root)
	var paint := _material(BIKE_COLORS[selected_bike], 0.72, 0.23)
	var dark := _material(Color(0.025, 0.03, 0.04), 0.35, 0.32)
	var metal := _material(Color(0.42, 0.48, 0.55), 0.88, 0.2)

	_make_wheel(bike_root, Vector3(0, 0.5, -1.25))
	_make_wheel(bike_root, Vector3(0, 0.5, 1.25))
	_add_bike_box(Vector3(0, 0.98, -0.25), Vector3(0.48, 0.42, 1.45), paint)
	_add_bike_box(Vector3(0, 1.12, 0.62), Vector3(0.62, 0.36, 0.8), paint)
	_add_bike_box(Vector3(0, 1.28, -0.78), Vector3(0.54, 0.34, 0.58), paint)
	_add_bike_box(Vector3(0, 1.42, 0.08), Vector3(0.42, 0.2, 0.72), dark)
	_add_bike_box(Vector3(0, 1.48, -1.0), Vector3(0.32, 0.1, 0.22), Color(1.0, 0.88, 0.62), 0.2, 0.15)
	_add_bike_box(Vector3(0, 0.85, 0.18), Vector3(0.72, 0.32, 0.58), metal)
	_add_bike_box(Vector3(0, 1.68, -0.2), Vector3(0.08, 0.08, 1.3), metal)
	_add_bike_box(Vector3(0, 1.58, -0.82), Vector3(0.75, 0.08, 0.08), dark)
	_add_bike_box(Vector3(0, 1.56, 0.8), Vector3(0.65, 0.1, 0.3), dark)
	# Twin exhausts and side details.
	for side in [-1.0, 1.0]:
		_add_bike_box(Vector3(side * 0.28, 0.78, 0.85), Vector3(0.12, 0.13, 0.85), metal)
		_add_bike_box(Vector3(side * 0.29, 1.0, -0.1), Vector3(0.08, 0.42, 0.85), dark)

func _add_bike_box(pos: Vector3, size: Vector3, mat_or_color, metallic := 0.3, roughness := 0.3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	if mat_or_color is Material:
		part.material_override = mat_or_color
	else:
		part.material_override = _material(mat_or_color, metallic, roughness)
	bike_root.add_child(part)

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(root)

	var top := HBoxContainer.new()
	top.position = Vector2(34, 24)
	top.size = Vector2(650, 58)
	root.add_child(top)
	var brand := Label.new()
	brand.text = "SUPERBIKE  /  LEGENDS"
	brand.add_theme_font_size_override("font_size", 25)
	brand.add_theme_color_override("font_color", Color(0.91, 0.94, 1.0))
	top.add_child(brand)

	status_label = Label.new()
	status_label.text = "GARAGE  •  STAGE 01"
	status_label.position = Vector2(36, 91)
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override("font_color", Color(0.35, 0.72, 1.0))
	root.add_child(status_label)

	garage_panel = PanelContainer.new()
	garage_panel.position = Vector2(34, 440)
	garage_panel.size = Vector2(520, 235)
	root.add_child(garage_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	garage_panel.add_child(vb)
	var name_label := Label.new()
	name_label.name = "BikeName"
	name_label.text = BIKE_NAMES[selected_bike]
	name_label.add_theme_font_size_override("font_size", 28)
	vb.add_child(name_label)
	var spec := Label.new()
	spec.name = "BikeSpec"
	spec.text = "%s   /   %s" % [BIKE_STATS[selected_bike]["class"], BIKE_STATS[selected_bike]["power"]]
	spec.add_theme_font_size_override("font_size", 15)
	spec.add_theme_color_override("font_color", Color(0.45, 0.75, 1.0))
	vb.add_child(spec)
	var row := HBoxContainer.new()
	vb.add_child(row)
	row.add_child(_button("PREVIOUS", _previous_bike))
	row.add_child(_button("NEXT BIKE", _next_bike))
	var actions := HBoxContainer.new()
	vb.add_child(actions)
	actions.add_child(_button("PRACTICE  (COMING NEXT)", _practice_notice))
	actions.add_child(_button("MAIN MENU", _show_menu))

	menu_panel = PanelContainer.new()
	menu_panel.position = Vector2(790, 430)
	menu_panel.size = Vector2(440, 220)
	root.add_child(menu_panel)

func _button(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(145, 48)
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(action)
	return button

func _show_menu() -> void:
	garage_panel.visible = false
	menu_panel.visible = true
	for child in menu_panel.get_children():
		child.queue_free()
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	menu_panel.add_child(content)
	var title := Label.new()
	title.text = "YOUR NEXT RIDE
STARTS HERE."
	title.add_theme_font_size_override("font_size", 27)
	content.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "A new generation of superbike racing."
	subtitle.add_theme_font_size_override("font_size", 14)
	content.add_child(subtitle)
	content.add_child(_button("ENTER GARAGE", _show_garage))
	content.add_child(_button("EXIT", _exit_game))
	status_label.text = "WELCOME  •  SUPERBIKE LEGENDS"

func _show_garage() -> void:
	menu_panel.visible = false
	garage_panel.visible = true
	status_label.text = "GARAGE  •  SELECT YOUR MACHINE"
	_update_bike_labels()

func _update_bike_labels() -> void:
	var name_label: Label = garage_panel.find_child("BikeName", true, false)
	var spec: Label = garage_panel.find_child("BikeSpec", true, false)
	if name_label:
		name_label.text = BIKE_NAMES[selected_bike]
	if spec:
		spec.text = "%s   /   %s" % [BIKE_STATS[selected_bike]["class"], BIKE_STATS[selected_bike]["power"]]
	_create_bike()

func _next_bike() -> void:
	selected_bike = (selected_bike + 1) % BIKE_NAMES.size()
	_update_bike_labels()

func _previous_bike() -> void:
	selected_bike = (selected_bike - 1 + BIKE_NAMES.size()) % BIKE_NAMES.size()
	_update_bike_labels()

func _practice_notice() -> void:
	status_label.text = "PRACTICE MODE IS PLANNED FOR STAGE 04"

func _exit_game() -> void:
	get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		camera_angle -= event.relative.x * 0.003
		camera.position = Vector3(sin(camera_angle) * 8.8, 3.3, cos(camera_angle) * 8.8)
		camera.look_at(Vector3(0, 1.0, 0))
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		camera_angle -= event.relative.x * 0.003
		camera.position = Vector3(sin(camera_angle) * 8.8, 3.3, cos(camera_angle) * 8.8)
		camera.look_at(Vector3(0, 1.0, 0))
