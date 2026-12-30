extends Node3D
## リングリム・サーキット（試作）。コース、カート、UIを実行時に生成する。

const WIDTH := 18.0
const SCALE := 1.3
const CHECKPOINTS := 5
const POINTS: Array[Vector2] = [
	Vector2(0, 0), Vector2(0, -120), Vector2(50, -190), Vector2(140, -190),
	Vector2(190, -120), Vector2(150, -50), Vector2(200, 30), Vector2(170, 110),
	Vector2(80, 140), Vector2(10, 100),
]

var curve := Curve3D.new()
var length := 0.0
var label := Label.new()
var manager := RaceManager.new()
var kart := KartController.new()
var progress := RaceProgress.new()

func _ready() -> void:
	_setup_input()
	_build_curve()
	_build_environment()
	_build_road()
	_build_checkpoints()
	_build_ice(0.25, 0.33)
	_build_kart()
	_start()

func _process(_delta: float) -> void:
	if manager.state == RaceManager.State.RACING:
		label.text = "LAP %d/%d   %.1f s" % [progress.current_lap, RaceRules.TOTAL_LAPS, manager.elapsed_time]

func _setup_input() -> void:
	var keys := {"accelerate": KEY_UP, "brake": KEY_DOWN, "steer_left": KEY_LEFT,
		"steer_right": KEY_RIGHT, "drift": KEY_SPACE}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = keys[action]
		InputMap.action_add_event(action, event)

func _build_curve() -> void:
	var n := POINTS.size()
	for i in n + 1:
		var p := POINTS[i % n]
		var t := (POINTS[(i + 1) % n] - POINTS[(i - 1 + n) % n]) * SCALE / 6.0
		var handle := Vector3(t.x, 0, t.y)
		curve.add_point(Vector3(p.x, 0, p.y) * SCALE, -handle, handle)
	length = curve.get_baked_length()

# コース上の距離 d にある位置と向き（-Z が進行方向）
func _frame(d: float) -> Transform3D:
	var a := curve.sample_baked(fposmod(d, length))
	var b := curve.sample_baked(fposmod(d + 1.0, length))
	return Transform3D(Basis.looking_at(b - a), a)

func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _box(parent: Node, size: Vector3, color: Color, pos := Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material(color)
	node.position = pos
	parent.add_child(node)

func _shape(parent: Node, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var node := CollisionShape3D.new()
	node.shape = box
	parent.add_child(node)

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.08)
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

func _ribbon(from: float, to: float, width: float, y: float, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var steps := int(ceil((to - from) / 3.0))
	for i in steps + 1:
		var f := _frame(lerpf(from, to, float(i) / steps))
		for side in [-0.5, 0.5]:
			st.add_vertex(f.origin + f.basis.x * width * side + Vector3.UP * y)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = _material(color)
	add_child(node)

func _build_road() -> void:
	_ribbon(0.0, length, WIDTH, 0.0, Color(0.25, 0.25, 0.32))
	_ribbon(-1.0, 1.0, WIDTH, 0.05, Color.WHITE)
	var count := int(length / 4.0)
	var step := length / count
	for side in [-1.0, 1.0]:
		for i in count:
			var f := _frame(i * step)
			var g := _frame((i + 1) * step)
			var a := f.origin + f.basis.x * side * (WIDTH * 0.5 + 0.5)
			var b := g.origin + g.basis.x * side * (WIDTH * 0.5 + 0.5)
			var wall := StaticBody3D.new()
			wall.transform = Transform3D(Basis.looking_at(b - a), (a + b) * 0.5 + Vector3.UP)
			var size := Vector3(1.0, 2.0, a.distance_to(b) + 0.5)
			_shape(wall, size)
			_box(wall, size, Color.ORANGE if i % 2 == 0 else Color.PURPLE)
			add_child(wall)

func _build_checkpoints() -> void:
	for i in CHECKPOINTS:
		var cp := RaceCheckpoint.new()
		cp.checkpoint_index = i
		# 最後の番号（4）がゴールライン
		cp.transform = _frame(length * (i + 1) / CHECKPOINTS)
		_shape(cp, Vector3(WIDTH + 2.0, 6.0, 2.0))
		add_child(cp)

func _build_ice(from: float, to: float) -> void:
	_ribbon(length * from, length * to, WIDTH, 0.03, Color(0.6, 0.85, 1.0))
	var d := length * from
	var ice: Array[Area3D] = []
	while d < length * to:
		var area := Area3D.new()
		area.transform = _frame(d)
		_shape(area, Vector3(WIDTH, 4.0, 6.0))
		add_child(area)
		ice.append(area)
		d += 5.0
	var normal_grip := kart.lateral_grip
	var update := func(_body: Node3D) -> void:
		var on_ice := ice.any(func(a: Area3D) -> bool: return a.overlaps_body(kart))
		kart.lateral_grip = 2.0 if on_ice else normal_grip
	for area in ice:
		area.body_entered.connect(update)
		area.body_exited.connect(update)

func _build_kart() -> void:
	kart.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	kart.transform = _frame(8.0).translated(Vector3.UP * 0.8)
	_shape(kart, Vector3(1.8, 1.0, 2.6))
	_box(kart, Vector3(1.8, 0.7, 2.6), Color.RED)
	_box(kart, Vector3(1.0, 0.6, 0.8), Color.YELLOW, Vector3(0, 0.6, 0.4))
	progress.checkpoint_count = CHECKPOINTS
	kart.add_child(progress)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 5, 10)
	camera.rotation_degrees.x = -18
	camera.far = 2000.0
	kart.add_child(camera)
	add_child(kart)
	kart.set_physics_process(false)

func _start() -> void:
	var ui := CanvasLayer.new()
	label.position = Vector2(24, 24)
	label.add_theme_font_size_override("font_size", 36)
	ui.add_child(label)
	add_child(ui)
	add_child(manager)
	manager.countdown_changed.connect(func(s: int) -> void: label.text = str(s))
	manager.race_started.connect(func() -> void: kart.set_physics_process(true))
	manager.race_finished.connect(func(_results: Array) -> void:
		kart.set_physics_process(false)
		label.text = "FINISH!  %.1f s" % manager.elapsed_time)
	manager.register_racer(kart)
	manager.start_race()
