extends Node3D

# Arena Ujian FPS / Lapang Sasar — Operasi Daulat (Fasa 3A)
# Menyediakan ujian penuh untuk pergerakan, lari, tunduk (semak siling), lompat,
# ADS, giroskop, auto-aim, auto-fire, lampu suluh, NVG & pertukaran siang/malam.

var _world_env: WorldEnvironment
var _env_res: Environment
var _sun: DirectionalLight3D
var _player: CharacterBody3D
var _hud: Control
var _is_night: bool = false
var _nvg_active: bool = false
var _dummies: Array[Node3D] = []

func _ready() -> void:
	_setup_environment()
	_build_range_geometry()
	_spawn_targets()
	_spawn_player_and_hud()
	_apply_lighting_state()
	if OS.get_name() != "Android" and OS.get_name() != "iOS":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_T:
			_on_toggle_time()

func _setup_environment() -> void:
	_world_env = WorldEnvironment.new()
	_env_res = Environment.new()
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	_env_res.sky = sky
	sky.sky_material = sky_mat
	_env_res.background_mode = Environment.BG_SKY
	_env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env_res.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env_res.fog_enabled = true
	_env_res.fog_density = 0.008
	_world_env.environment = _env_res
	add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	var qual: int = SaveManager.get_setting_int("graphics_quality", 1)
	var shadows_ok: bool = SaveManager.get_setting_bool("shadows_enabled", true) and qual > 0
	_sun.shadow_enabled = shadows_ok
	add_child(_sun)

func _apply_lighting_state() -> void:
	var sky_mat: ProceduralSkyMaterial = (_env_res.sky.sky_material as ProceduralSkyMaterial)
	if _nvg_active:
		_env_res.ambient_light_color = Color(0.45, 0.92, 0.52, 1.0)
		_env_res.ambient_light_energy = 1.65
		_env_res.fog_light_color = Color(0.18, 0.45, 0.24, 1.0)
		_env_res.fog_density = 0.007
		_sun.light_color = Color(0.65, 1.0, 0.72, 1.0)
		_sun.light_energy = 0.95
		sky_mat.sky_top_color = Color(0.08, 0.26, 0.12, 1.0)
		sky_mat.sky_horizon_color = Color(0.16, 0.44, 0.22, 1.0)
	elif _is_night:
		_env_res.ambient_light_color = Color(0.12, 0.16, 0.24, 1.0)
		_env_res.ambient_light_energy = 0.22
		_env_res.fog_light_color = Color(0.05, 0.07, 0.11, 1.0)
		_env_res.fog_density = 0.015
		_sun.light_color = Color(0.42, 0.55, 0.80, 1.0)
		_sun.light_energy = 0.20
		sky_mat.sky_top_color = Color(0.03, 0.05, 0.10, 1.0)
		sky_mat.sky_horizon_color = Color(0.08, 0.12, 0.20, 1.0)
	else:
		_env_res.ambient_light_color = Color(0.76, 0.82, 0.80, 1.0)
		_env_res.ambient_light_energy = 0.70
		_env_res.fog_light_color = Color(0.68, 0.76, 0.74, 1.0)
		_env_res.fog_density = 0.006
		_sun.light_color = Color(1.0, 0.95, 0.84, 1.0)
		_sun.light_energy = 1.45
		sky_mat.sky_top_color = Color(0.28, 0.50, 0.70, 1.0)
		sky_mat.sky_horizon_color = Color(0.68, 0.78, 0.80, 1.0)

func _build_range_geometry() -> void:
	var mat_floor: StandardMaterial3D = _make_mat(Color(0.26, 0.29, 0.27, 1.0), 0.92, 0.04)
	var mat_lane: StandardMaterial3D = _make_mat(Color(0.86, 0.72, 0.28, 1.0), 0.65, 0.05)
	var mat_wall: StandardMaterial3D = _make_mat(Color(0.36, 0.39, 0.37, 1.0), 0.88, 0.05)
	var mat_sandbag: StandardMaterial3D = _make_mat(Color(0.56, 0.49, 0.34, 1.0), 0.95, 0.02)
	var mat_bunker: StandardMaterial3D = _make_mat(Color(0.18, 0.21, 0.20, 1.0), 0.92, 0.08)
	var mat_metal: StandardMaterial3D = _make_mat(Color(0.20, 0.24, 0.26, 1.0), 0.52, 0.55)
	var mat_crate: StandardMaterial3D = _make_mat(Color(0.34, 0.40, 0.26, 1.0), 0.85, 0.05)

	# Lantai konkrit utama
	_add_box(Vector3(46.0, 0.6, 78.0), Vector3(0.0, -0.3, -24.0), mat_floor)

	# Dinding perimeter
	_add_box(Vector3(46.0, 5.2, 1.0), Vector3(0.0, 2.6, -63.0), mat_wall)
	_add_box(Vector3(46.0, 4.0, 1.0), Vector3(0.0, 2.0, 15.0), mat_wall)
	_add_box(Vector3(1.0, 4.5, 78.0), Vector3(-23.0, 2.25, -24.0), mat_wall)
	_add_box(Vector3(1.0, 4.5, 78.0), Vector3(23.0, 2.25, -24.0), mat_wall)

	# Garisan jarak lapang sasar (10m, 20m, 35m, 50m dari spawn z=8)
	for dist_m: float in [10.0, 20.0, 35.0, 50.0]:
		var line_z: float = 8.0 - dist_m
		_add_box(Vector3(24.0, 0.03, 0.22), Vector3(0.0, 0.015, line_z), mat_lane, false)

	# Kubu guni pasir / penghalang rendah (uji crouch & ADS)
	_add_box(Vector3(3.4, 1.10, 0.85), Vector3(-3.2, 0.55, 2.5), mat_sandbag)
	_add_box(Vector3(3.4, 1.10, 0.85), Vector3(3.2, 0.55, 2.5), mat_sandbag)
	_add_box(Vector3(2.8, 1.15, 0.8), Vector3(4.5, 0.575, -10.5), mat_sandbag)
	_add_box(Vector3(2.6, 2.4, 0.9), Vector3(-6.0, 1.2, -16.0), mat_wall)

	# Kanopi rendah (uji siling — pemain tidak boleh bangun berdiri bawah kanopi)
	_add_box(Vector3(5.6, 0.25, 4.6), Vector3(0.0, 1.56, 1.0), mat_metal)
	for sx: float in [-2.6, 2.6]:
		for sz: float in [-1.1, 3.1]:
			_add_box(Vector3(0.22, 1.56, 0.22), Vector3(sx, 0.78, sz), mat_metal)

	# Bunker gelap kiri (uji Lampu Suluh & NVG walaupun waktu siang!)
	_add_box(Vector3(9.0, 0.35, 13.0), Vector3(-16.0, 3.6, -12.0), mat_bunker)
	_add_box(Vector3(0.5, 3.6, 13.0), Vector3(-20.2, 1.8, -12.0), mat_bunker)
	_add_box(Vector3(9.0, 3.6, 0.5), Vector3(-16.0, 1.8, -18.2), mat_bunker)
	# Dinding depan bunker dengan pintu masuk 3.2m
	_add_box(Vector3(3.0, 3.6, 0.5), Vector3(-18.8, 1.8, -5.8), mat_bunker)
	_add_box(Vector3(2.8, 3.6, 0.5), Vector3(-13.1, 1.8, -5.8), mat_bunker)
	_add_box(Vector3(3.2, 1.0, 0.5), Vector3(-15.9, 3.1, -5.8), mat_bunker)
	_add_box(Vector3(1.1, 1.0, 1.1), Vector3(-18.5, 0.5, -13.0), mat_crate)
	_add_box(Vector3(0.95, 0.95, 0.95), Vector3(-18.5, 1.48, -13.0), mat_crate)

	# Platform tinggi kanan + tanjakan (uji lompat & tembak dari tempat tinggi)
	_add_box(Vector3(7.5, 1.6, 8.5), Vector3(16.0, 0.8, -6.0), mat_wall)
	var ramp: MeshInstance3D = _add_box(Vector3(3.8, 0.35, 6.2), Vector3(16.0, 0.64, 1.15), mat_metal)
	ramp.rotation_degrees.x = 15.0
	# Betulkan collision tanjakan agar selari condong
	var ramp_sb: StaticBody3D = ramp.get_child(0) as StaticBody3D
	if ramp_sb != null:
		ramp_sb.rotation_degrees = Vector3.ZERO

	# Menara pemerhati belakang (estetika taktikal low-poly)
	for tx: float in [-16.0, 16.0]:
		_add_box(Vector3(3.8, 6.2, 3.8), Vector3(tx, 3.1, -58.0), mat_bunker)
		_add_box(Vector3(4.6, 0.4, 4.6), Vector3(tx, 6.4, -58.0), mat_metal)

	# Peti bekalan di sekitar kawasan mula
	_add_box(Vector3(1.2, 0.85, 0.85), Vector3(-7.0, 0.425, 9.5), mat_crate)
	_add_box(Vector3(1.2, 0.85, 0.85), Vector3(-7.0, 1.28, 9.5), mat_crate)
	_add_box(Vector3(1.2, 0.85, 0.85), Vector3(7.5, 0.425, 9.0), mat_crate)

func _add_box(sz: Vector3, pos: Vector3, mat: Material, with_collision: bool = true) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)

	if with_collision:
		var sb: StaticBody3D = StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs: CollisionShape3D = CollisionShape3D.new()
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = sz
		cs.shape = shape
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _make_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _spawn_targets() -> void:
	var dummy_script: GDScript = load("res://scripts/fps/TargetDummy.gd") as GDScript
	var specs: Array[Dictionary] = [
		{"pos": Vector3(-3.2, 0.0, -2.0), "hp": 100.0, "strafe": false, "range": 0.0, "speed": 0.0, "phase": 0.0, "lbl": "10m Statik"},
		{"pos": Vector3(3.0, 0.0, -2.0), "hp": 100.0, "strafe": true, "range": 2.4, "speed": 1.6, "phase": 0.0, "lbl": "10m Gerak"},
		{"pos": Vector3(-5.0, 0.0, -12.0), "hp": 120.0, "strafe": false, "range": 0.0, "speed": 0.0, "phase": 0.0, "lbl": "20m Kiri"},
		{"pos": Vector3(4.5, 0.0, -12.0), "hp": 120.0, "strafe": false, "range": 0.0, "speed": 0.0, "phase": 0.0, "lbl": "20m Lindung"},
		{"pos": Vector3(0.0, 0.0, -27.0), "hp": 140.0, "strafe": true, "range": 4.2, "speed": 1.35, "phase": 1.2, "lbl": "35m Gerak"},
		{"pos": Vector3(2.0, 0.0, -42.0), "hp": 150.0, "strafe": false, "range": 0.0, "speed": 0.0, "phase": 0.0, "lbl": "50m Jauh"},
		{"pos": Vector3(-16.0, 0.0, -15.5), "hp": 100.0, "strafe": false, "range": 0.0, "speed": 0.0, "phase": 0.0, "lbl": "Bunker Gelap"},
		{"pos": Vector3(14.5, 1.6, -7.5), "hp": 110.0, "strafe": false, "range": 0.0, "speed": 0.0, "phase": 0.0, "lbl": "Platform Tinggi"}
	]
	_dummies.clear()
	for sp: Dictionary in specs:
		var d: Node3D = dummy_script.new() as Node3D
		d.position = sp["pos"] as Vector3
		d.call("configure_target", float(sp["hp"]), bool(sp["strafe"]), float(sp["range"]), float(sp["speed"]), float(sp["phase"]), str(sp["lbl"]))
		add_child(d)
		_dummies.append(d)

func _spawn_player_and_hud() -> void:
	var player_script: GDScript = load("res://scripts/fps/PlayerController.gd") as GDScript
	_player = player_script.new() as CharacterBody3D
	add_child(_player)
	_player.set("sandbox_mode", true)
	_player.call("set_spawn_transform", Vector3(0.0, 0.05, 8.0), 0.0)
	_player.connect("nvg_changed", _on_nvg_changed)

	var hud_layer: CanvasLayer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)

	var hud_script: GDScript = load("res://scripts/fps/TouchHUD.gd") as GDScript
	_hud = hud_script.new() as Control
	hud_layer.add_child(_hud)
	_hud.call("bind_player", _player)
	_hud.call("set_sandbox_mode", true)
	_hud.connect("restart_requested", _on_restart_requested)
	_hud.connect("toggle_time_requested", _on_toggle_time)
	_hud.connect("return_menu_requested", _on_return_menu)
	_hud.call("set_night_state", _is_night)

func _on_nvg_changed(active: bool) -> void:
	_nvg_active = active
	_apply_lighting_state()

func _on_toggle_time() -> void:
	_is_night = not _is_night
	_apply_lighting_state()
	if _hud != null:
		_hud.call("set_night_state", _is_night)

func _on_restart_requested() -> void:
	for child: Node in get_children():
		if child.is_in_group("active_throwable") or child.is_in_group("smoke_cloud") or child.name.begins_with("Throwable"):
			child.queue_free()
	_player.call("respawn")
	if _hud != null:
		_hud.call("reset_score")
	for d: Node3D in _dummies:
		d.call("_reset_state")

func _on_return_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
