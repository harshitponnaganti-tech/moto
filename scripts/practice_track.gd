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
var front_wheel: MeshInstance3D
var rear_wheel: MeshInstance3D
var camera_mode := 0
var bike_heading := 0.0
var race_state := "countdown"
var countdown := 3.0
var race_time := 0.0
var lap_time := 0.0
var best_lap := 0.0
var completed_laps := 0
var gate_armed := false
var previous_bike_position := Vector3.ZERO
var race_label: Label
var lap_label: Label
var ai_racers: Array[Node3D] = []
var ai_angles: Array[float] = [0.7, 2.8]
var ai_speeds: Array[float] = [0.24, 0.205]
var ai_laps: Array[int] = [0, 0]
var ai_last_progress: Array[float] = [0.0, 0.0]
var bike_top_speeds: Array[float] = [58.0, 55.0, 62.0]
var bike_acceleration: Array[float] = [13.5, 15.0, 12.5]
var selected_bike_index := 0
var last_progress := 0.0
var next_checkpoint := 1
var checkpoint_label: Label
var results_panel: PanelContainer
var player_progress := 0.0
var steering_visual: Node3D
var suspension_phase := 0.0
# Independent touch IDs let throttle, brake and steering remain held together.
var hold_button_controls: Dictionary = {}
var active_touch_actions: Dictionary = {}
var mouse_hold_action := ""

func _ready() -> void:
	_build_environment()
	_build_track()
	_build_trackside()
	_load_selected_bike()
	_build_bike()
	_build_ai_racers()
	for i in range(ai_angles.size()):
		ai_last_progress[i] = fposmod(-ai_angles[i], TAU)
	_build_camera()
	_build_hud()
	previous_bike_position = bike.global_position
	last_progress = _track_progress(bike.global_position)

func _process(delta: float) -> void:
	var throttle := throttle_held or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var braking := brake_held or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var left := left_held or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := right_held or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)

	# Arcade-simulation handling: progressive acceleration, engine drag and braking.
	var bike_index := selected_bike_index % bike_top_speeds.size()
	if throttle:
		speed = move_toward(speed, bike_top_speeds[bike_index], bike_acceleration[bike_index] * delta)
	elif braking:
		speed = move_toward(speed, 0.0, 34.0 * delta)
	else:
		speed = move_toward(speed, 0.0, 2.4 * delta)

	steering = float(right) - float(left)
	var speed_ratio: float = clamp(speed / 24.0, 0.0, 1.0)
	var steer_response: float = lerp(0.9, 0.58, speed_ratio)
	bike_heading -= steering * steer_response * delta
	bike.rotation.y = bike_heading
	var lean_target: float = -steering * deg_to_rad(34.0) * speed_ratio
	bike.rotation.z = lerp_angle(bike.rotation.z, lean_target, delta * 5.5)
	bike.position.y = 0.1 + sin(suspension_phase) * 0.012 * speed_ratio

	var travel_distance := speed * delta
	bike.global_position += -bike.global_transform.basis.z * travel_distance
	if is_instance_valid(front_wheel):
		front_wheel.rotate_object_local(Vector3.RIGHT, travel_distance / 0.43)
	if is_instance_valid(rear_wheel):
		rear_wheel.rotate_object_local(Vector3.RIGHT, travel_distance / 0.43)
	if is_instance_valid(steering_visual):
		steering_visual.rotation.y = lerp(steering_visual.rotation.y, -steering * 0.28, delta * 8.0)
		suspension_phase += delta * (5.0 + speed * 0.12)
		steering_visual.position.y = 0.0 + sin(suspension_phase) * 0.018 * clamp(speed / 20.0, 0.0, 1.0)

	# Keep the rider on the circuit's paved oval; steering remains responsive.
	var rx := bike.global_position.x / TRACK_RADIUS_X
	var rz := bike.global_position.z / TRACK_RADIUS_Z
	var oval_distance := sqrt(rx * rx + rz * rz)
	if oval_distance > 1.13:
		var corrected := Vector3(bike.global_position.x / oval_distance * 1.13, bike.global_position.y, bike.global_position.z / oval_distance * 1.13)
		bike.global_position = bike.global_position.lerp(corrected, 0.16)
		speed = min(speed, 12.0)

	_update_ai_racers(delta)
	_update_race(delta)
	previous_bike_position = bike.global_position
	_update_camera(delta)
	speed_label.text = "%03d  KM/H" % int(speed * 3.6)
	status_label.text = "RACE CIRCUIT  •  %s" % ("BRAKING" if braking else "ACCELERATING" if throttle else "COASTING")

func _update_camera(delta: float) -> void:
	var target: Vector3
	if camera_mode == 1:
		target = bike.to_global(Vector3(0, 1.55, -0.28))
		camera.global_position = camera.global_position.lerp(target, delta * 7.0)
		camera.fov = lerp(camera.fov, 78.0, delta * 3.0)
		camera.look_at(bike.to_global(Vector3(0, 1.25, -18.0)), Vector3.UP)
	else:
		target = bike.global_position + bike.global_transform.basis.z * 8.5 + Vector3.UP * 4.2
		camera.global_position = camera.global_position.lerp(target, delta * 3.5)
		camera.fov = lerp(camera.fov, 72.0 + clamp(speed / 58.0, 0.0, 1.0) * 7.0, delta * 2.0)
		camera.look_at(bike.global_position + Vector3.UP * 1.0, Vector3.UP)

func _reset_bike() -> void:
	bike.global_position = Vector3(TRACK_RADIUS_X, 0.1, 0)
	bike_heading = 0.0
	bike.rotation = Vector3.ZERO
	speed = 0.0
	gate_armed = false
	previous_bike_position = bike.global_position
	last_progress = _track_progress(bike.global_position)
	next_checkpoint = 1


func _load_selected_bike() -> void:
	var config := ConfigFile.new()
	if config.load("user://superbike.cfg") == OK:
		selected_bike_index = int(config.get_value("garage", "selected_bike", 0))

func _build_ai_racers() -> void:
	var colors := [Color(0.05, 0.32, 0.9), Color(0.9, 0.62, 0.04)]
	for i in range(2):
		var racer := Node3D.new()
		add_child(racer)
		var body := MeshInstance3D.new()
		var body_mesh := BoxMesh.new()
		body_mesh.size = Vector3(0.72, 0.55, 1.55)
		body.mesh = body_mesh
		body.position.y = 0.95
		var paint := _mat(colors[i], 0.72, 0.22)
		body.material_override = paint
		racer.add_child(body)
		var tank := MeshInstance3D.new()
		var tank_mesh := SphereMesh.new()
		tank_mesh.radius = 0.42
		tank_mesh.height = 0.7
		tank.mesh = tank_mesh
		tank.position = Vector3(0, 1.3, -0.1)
		tank.scale = Vector3(0.8, 0.8, 1.2)
		tank.material_override = paint
		racer.add_child(tank)
		for z in [-0.85, 0.85]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.36
			wheel_mesh.bottom_radius = 0.36
			wheel_mesh.height = 0.18
			wheel.mesh = wheel_mesh
			wheel.rotation.z = PI / 2.0
			wheel.position = Vector3(0, 0.42, z)
			wheel.material_override = _mat(Color(0.015, 0.018, 0.022), 0.1, 0.8)
			racer.add_child(wheel)
		# Use the same detailed imported sportbike for rivals instead of blockout boxes.
		_load_external_ai_bike(racer)
		ai_racers.append(racer)

func _load_external_ai_bike(target: Node3D) -> void:
	var model_path := "res://assets/bikes/export/sport_motorcycle_lod2.glb"
	if not ResourceLoader.exists(model_path):
		return
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("External AI bike GLB could not be loaded; using procedural fallback.")
		return
	var model := packed.instantiate() as Node3D
	if model == null:
		return
	for child in target.get_children():
		if child is MeshInstance3D:
			child.visible = false
	model.name = "ImportedRivalMotorcycle"
	model.scale = Vector3.ONE
	target.add_child(model)

func _update_ai_racers(delta: float) -> void:
	if race_state != "running":
		return
	for i in range(ai_racers.size()):
		ai_angles[i] = fposmod(ai_angles[i] - ai_speeds[i] * delta, TAU)
		var a: float = ai_angles[i]
		var progress := fposmod(-a, TAU)
		if progress < ai_last_progress[i] - PI:
			ai_laps[i] += 1
		ai_last_progress[i] = progress
		var racer := ai_racers[i]
		racer.position = Vector3(cos(a) * 48.0, 0.0, sin(a) * 28.5)
		racer.rotation.y = -a

func _track_progress(pos: Vector3) -> float:
	var angle := atan2(pos.z / TRACK_RADIUS_Z, pos.x / TRACK_RADIUS_X)
	return fposmod(-angle, TAU)

func _update_race(delta: float) -> void:
	if race_state == "countdown":
		countdown -= delta
		race_label.text = "RACE STARTS IN  %d" % int(ceil(max(countdown, 0.0)))
		if countdown <= 0.0:
			race_state = "running"
			race_label.text = "GO!"
			race_time = 0.0
			lap_time = 0.0
	elif race_state == "running":
		race_time += delta
		lap_time += delta
		player_progress = _track_progress(bike.global_position)
		var checkpoint_progress := float(next_checkpoint) * PI / 2.0
		if player_progress + 0.08 >= checkpoint_progress and last_progress < checkpoint_progress:
			checkpoint_label.text = "CHECKPOINT %d / 4" % next_checkpoint
			next_checkpoint += 1
			if next_checkpoint > 4:
				next_checkpoint = 1
				completed_laps += 1
				if best_lap <= 0.0 or lap_time < best_lap:
					best_lap = lap_time
				lap_time = 0.0
				if completed_laps >= 3:
					race_state = "finished"
					race_label.text = "RACE COMPLETE"
					_show_results()
				else:
					race_label.text = "LAP %d COMPLETE" % completed_laps
		last_progress = player_progress
		lap_label.text = "LAP  %d / 3     TIME  %s     BEST  %s" % [min(completed_laps + 1, 3), _format_time(lap_time), _format_time(best_lap)]
	elif race_state == "finished":
		lap_label.text = "FINAL TIME  %s     BEST LAP  %s" % [_format_time(race_time), _format_time(best_lap)]

func _show_results() -> void:
	results_panel.visible = true
	var content := results_panel.get_child(0) as VBoxContainer
	(content.get_child(0) as Label).text = "RACE RESULTS"
	(content.get_child(1) as Label).text = "YOU  •  %s   |   BEST LAP  %s" % [_format_time(race_time), _format_time(best_lap)]
	var player_total := float(completed_laps) * TAU + player_progress
	var position := 1
	var rival_lines := ""
	for i in range(ai_racers.size()):
		var rival_progress := float(ai_laps[i]) * TAU + fposmod(-ai_angles[i], TAU)
		if rival_progress > player_total:
			position += 1
		rival_lines += "AI %02d  •  %d LAPS\n" % [i + 1, ai_laps[i]]
	(content.get_child(2) as Label).text = "FINISH POSITION  •  %d / 3\n%s" % [position, rival_lines]
	var again := content.get_child(3) as Button
	again.pressed.connect(func(): get_tree().reload_current_scene())


func _format_time(value: float) -> String:
	if value <= 0.0:
		return "--:--.---"
	var minutes := int(value / 60.0)
	var seconds := fmod(value, 60.0)
	return "%02d:%06.3f" % [minutes, seconds]

func _toggle_camera() -> void:
	camera_mode = 1 - camera_mode
	status_label.text = "CAMERA  •  %s" % ("FIRST PERSON" if camera_mode == 1 else "CHASE")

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


func _add_steering_box(pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	steering_visual.add_child(instance)

func _build_trackside() -> void:
	var barrier_mat := _mat(Color(0.78, 0.82, 0.86), 0.25, 0.58)
	var dark_mat := _mat(Color(0.035, 0.05, 0.075), 0.35, 0.5)
	var accent_mat := _mat(Color(0.92, 0.22, 0.045), 0.2, 0.48)
	var grandstand_mat := _mat(Color(0.12, 0.16, 0.22), 0.18, 0.72)
	# Outer safety barriers and regularly spaced supports.
	for i in range(48):
		var angle := TAU * float(i) / 48.0
		var point := Vector3(cos(angle) * 65.0, 0.0, sin(angle) * 45.0)
		var barrier := MeshInstance3D.new()
		var barrier_mesh := BoxMesh.new()
		barrier_mesh.size = Vector3(4.8, 0.62, 0.32)
		barrier.mesh = barrier_mesh
		barrier.position = point + Vector3.UP * 0.3
		barrier.rotation.y = atan2(-sin(angle) * 45.0, -cos(angle) * 65.0)
		barrier.material_override = barrier_mat
		add_child(barrier)
		if i % 2 == 0:
			var stripe := MeshInstance3D.new()
			var stripe_mesh := BoxMesh.new()
			stripe_mesh.size = Vector3(1.0, 0.64, 0.035)
			stripe.mesh = stripe_mesh
			stripe.position = point + Vector3(0, 0.31, -0.18)
			stripe.rotation.y = barrier.rotation.y
			stripe.material_override = accent_mat
			add_child(stripe)
	# Paddock-side grandstands, built from shared materials and simple tiers.
	for side in [-1.0, 1.0]:
		var base := Vector3(side * 77.0, 0.0, 0.0)
		var base_mesh := BoxMesh.new()
		base_mesh.size = Vector3(12.0, 1.0, 22.0)
		var base_instance := MeshInstance3D.new()
		base_instance.mesh = base_mesh
		base_instance.position = base + Vector3.UP * 0.5
		base_instance.material_override = dark_mat
		add_child(base_instance)
		for tier in range(4):
			var seat_mesh := BoxMesh.new()
			seat_mesh.size = Vector3(11.0, 0.32, 19.0 - float(tier) * 2.0)
			var seat := MeshInstance3D.new()
			seat.mesh = seat_mesh
			seat.position = base + Vector3(-side * float(tier) * 0.8, 1.15 + float(tier) * 0.62, 0)
			seat.material_override = grandstand_mat
			add_child(seat)
		var roof := MeshInstance3D.new()
		var roof_mesh := BoxMesh.new()
		roof_mesh.size = Vector3(14.0, 0.28, 24.0)
		roof.mesh = roof_mesh
		roof.position = base + Vector3(0, 4.2, 0)
		roof.material_override = dark_mat
		add_child(roof)
	# Tall circuit lights around the far side of the oval.
	for i in range(8):
		var x := -48.0 + float(i) * 13.7
		var pole := MeshInstance3D.new()
		var pole_mesh := CylinderMesh.new()
		pole_mesh.top_radius = 0.11
		pole_mesh.bottom_radius = 0.16
		pole_mesh.height = 8.0
		pole.mesh = pole_mesh
		pole.position = Vector3(x, 4.0, -53.0)
		pole.material_override = barrier_mat
		add_child(pole)
		var lamp := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(1.5, 0.16, 0.38)
		lamp.mesh = lamp_mesh
		lamp.position = Vector3(x, 8.0, -53.0)
		lamp.material_override = _mat(Color(0.72, 0.86, 1.0), 0.1, 0.2)
		add_child(lamp)

func _build_bike() -> void:
	bike = Node3D.new()
	bike.position = Vector3(TRACK_RADIUS_X, 0.1, 0)
	add_child(bike)
	var bike_colors := [Color(0.78, 0.035, 0.025), Color(0.05, 0.28, 0.72), Color(0.78, 0.72, 0.12)]
	var paint := _mat(bike_colors[selected_bike_index % bike_colors.size()], 0.72, 0.22)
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
		if z < 0.0:
			front_wheel = wheel
		else:
			rear_wheel = wheel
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
	# Layered race fairings, aerodynamic winglets and cockpit details.
	for side in [-1.0, 1.0]:
		_add_bike_sphere(Vector3(side * 0.31, 1.12, -0.58), Vector3(0.16, 0.27, 0.46), paint)
		_add_bike_box(Vector3(side * 0.43, 1.0, -0.72), Vector3(0.16, 0.055, 0.42), dark)
		_add_bike_box(Vector3(side * 0.29, 1.28, -0.95), Vector3(0.12, 0.06, 0.34), metal)
		_add_bike_box(Vector3(side * 0.2, 0.7, 0.62), Vector3(0.12, 0.12, 0.56), metal)
		_add_bike_cylinder(Vector3(side * 0.34, 0.9, 0.58), 0.09, 0.68, metal, Vector3(PI / 2.0, 0, 0))
	# Visible brake rotors and calipers on both wheel sides.
	for z in [-1.12, 1.12]:
		for side in [-1.0, 1.0]:
			_add_bike_cylinder(Vector3(side * 0.115, 0.48, z), 0.285, 0.025, metal, Vector3(0, 0, PI / 2.0))
			_add_bike_box(Vector3(side * 0.16, 0.56, z - 0.08), Vector3(0.09, 0.16, 0.18), _mat(Color(0.72, 0.12, 0.035), 0.35, 0.32))
	# Separate cockpit assembly gives the front end visible steering movement.
	steering_visual = Node3D.new()
	steering_visual.position = Vector3(0, 1.62, -0.92)
	bike.add_child(steering_visual)
	_add_steering_box(Vector3(0, 0.0, 0), Vector3(0.72, 0.055, 0.07), metal)
	for side in [-1.0, 1.0]:
		_add_steering_box(Vector3(side * 0.39, -0.015, 0), Vector3(0.2, 0.07, 0.09), dark)
		_add_steering_box(Vector3(side * 0.46, 0.11, 0.04), Vector3(0.08, 0.16, 0.08), metal)
	# Rear suspension spring and compact tail details.
	_add_bike_cylinder(Vector3(0, 0.92, 0.45), 0.075, 0.62, _mat(Color(0.92, 0.52, 0.08), 0.65, 0.28), Vector3(PI / 2.0, 0, 0))
	_add_bike_box(Vector3(0, 1.1, 1.28), Vector3(0.28, 0.06, 0.16), dark)
	_load_external_race_bike()


func _load_external_race_bike() -> void:
	var model_path := "res://assets/bikes/export/sport_motorcycle_lod2.glb"
	if not ResourceLoader.exists(model_path):
		return
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("External race bike GLB could not be loaded; using procedural fallback.")
		return
	for child in bike.get_children():
		if child is MeshInstance3D:
			child.visible = false
	var model := packed.instantiate() as Node3D
	if model == null:
		return
	model.name = "ImportedSportMotorcycle"
	model.scale = Vector3.ONE
	bike.add_child(model)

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
	race_label = Label.new()
	race_label.position = Vector2(0, 24)
	race_label.anchor_left = 0.5
	race_label.anchor_right = 0.5
	race_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	race_label.add_theme_font_size_override("font_size", 26)
	root.add_child(race_label)
	lap_label = Label.new()
	lap_label.position = Vector2(0, 62)
	lap_label.anchor_left = 0.5
	lap_label.anchor_right = 0.5
	lap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lap_label.add_theme_font_size_override("font_size", 15)
	root.add_child(lap_label)
	checkpoint_label = Label.new()
	checkpoint_label.position = Vector2(0, 88)
	checkpoint_label.anchor_left = 0.5
	checkpoint_label.anchor_right = 0.5
	checkpoint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	checkpoint_label.add_theme_font_size_override("font_size", 13)
	root.add_child(checkpoint_label)
	results_panel = PanelContainer.new()
	results_panel.set_anchors_preset(Control.PRESET_CENTER)
	results_panel.position = Vector2(-220, -150)
	results_panel.size = Vector2(440, 300)
	results_panel.visible = false
	root.add_child(results_panel)
	var results_content := VBoxContainer.new()
	results_content.add_theme_constant_override("separation", 16)
	results_panel.add_child(results_content)
	var results_title := Label.new()
	results_title.text = "RACE RESULTS"
	results_title.add_theme_font_size_override("font_size", 28)
	results_content.add_child(results_title)
	var results_summary := Label.new()
	results_content.add_child(results_summary)
	var results_standings := Label.new()
	results_content.add_child(results_standings)
	var race_again := Button.new()
	race_again.text = "RACE AGAIN"
	results_content.add_child(race_again)
	race_again.pressed.connect(func(): get_tree().reload_current_scene())
	_add_hold_button(root, "LEFT", Vector2(22, -112), "left")
	_add_hold_button(root, "RIGHT", Vector2(150, -112), "right")
	_add_hold_button(root, "BRAKE", Vector2(-280, -112), "brake")
	_add_hold_button(root, "THROTTLE", Vector2(-145, -112), "throttle")
	var camera_button := Button.new()
	camera_button.text = "CAMERA"
	camera_button.position = Vector2(-140, 22)
	camera_button.anchor_left = 1.0
	camera_button.anchor_right = 1.0
	camera_button.custom_minimum_size = Vector2(118, 52)
	camera_button.pressed.connect(_toggle_camera)
	root.add_child(camera_button)
	var reset_button := Button.new()
	reset_button.text = "RESET"
	reset_button.position = Vector2(-270, 22)
	reset_button.anchor_left = 1.0
	reset_button.anchor_right = 1.0
	reset_button.custom_minimum_size = Vector2(112, 52)
	reset_button.pressed.connect(_reset_bike)
	root.add_child(reset_button)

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
	# These are visual surfaces only. Input is handled centrally in _input()
	# so several fingers can hold different controls at the same time.
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	hold_button_controls[action] = b

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var touch_action := _get_hold_action_at(event.position)
			if touch_action != "":
				active_touch_actions[event.index] = touch_action
		else:
			active_touch_actions.erase(event.index)
		_refresh_hold_controls()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			mouse_hold_action = _get_hold_action_at(event.position)
		else:
			mouse_hold_action = ""
		_refresh_hold_controls()

func _get_hold_action_at(point: Vector2) -> String:
	for action in hold_button_controls.keys():
		var control := hold_button_controls[action] as Control
		if is_instance_valid(control) and control.get_global_rect().has_point(point):
			return str(action)
	return ""

func _refresh_hold_controls() -> void:
	var held_actions: Array = active_touch_actions.values()
	left_held = held_actions.has("left") or mouse_hold_action == "left"
	right_held = held_actions.has("right") or mouse_hold_action == "right"
	brake_held = held_actions.has("brake") or mouse_hold_action == "brake"
	throttle_held = held_actions.has("throttle") or mouse_hold_action == "throttle"

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		active_touch_actions.clear()
		mouse_hold_action = ""
		_refresh_hold_controls()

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

func _add_bike_cylinder(pos: Vector3, radius: float, height: float, material: Material, rotation_value: Vector3 = Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = rotation_value
	instance.material_override = material
	bike.add_child(instance)
