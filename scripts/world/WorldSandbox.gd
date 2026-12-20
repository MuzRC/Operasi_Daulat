extends Node3D

# Arena Ujian Dunia Modular — Operasi Daulat (Fasa 4A)
# Menguji MapBuilder (jeti, pos kawalan, kontena, gudang, menara, pokok),
# DestructibleProp (tong meletup berantai & kotak kayu pecah),
# GateBarrier (buka/tutup Laluan A & B), WeatherController (12 preset cuaca + hujan + kilat),
# serta PlayerController + 6 senjata & alat balingan Fasa 3B.

var _map_builder: RefCounted
var _weather: Node3D
var _player: CharacterBody3D
var _hud: Control

var _gates: Dictionary = {}
var _props: Array[Node3D] = []
var _dummies: Array[Node3D] = []
var _night_lights: Array[Light3D] = []

func _ready() -> void:
	_map_builder = (load("res://scripts/world/MapBuilder.gd") as GDScript).new() as RefCounted
	var cfg: Dictionary = _map_builder.call("get_test_arena_config") as Dictionary
	var built: Dictionary = _map_builder.call("build_arena_from_config", cfg) as Dictionary

	add_child(built["root"] as Node3D)
	_gates = built["gates"] as Dictionary
	_props = built["props"] as Array[Node3D]
	_night_lights = built["night_lights"] as Array[Light3D]

	_spawn_weather(str(built.get("weather_id", "morning_fog")))
	_spawn_targets(built["target_spawns"] as Array[Dictionary])
	_spawn_player_and_hud(built["spawn_pos"] as Vector3, float(built.get("spawn_yaw", 0.0)))

	if OS.get_name() != "Android" and OS.get_name() != "iOS":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_Y:
				_on_cycle_weather()
			elif ke.keycode == KEY_T:
				_on_toggle_time()
			elif ke.keycode == KEY_O:
				_on_toggle_gate("gate_a")
			elif ke.keycode == KEY_P:
				_on_toggle_gate("gate_b")

func _spawn_weather(initial_weather: String) -> void:
	var w_script: GDScript = load("res://scripts/world/WeatherController.gd") as GDScript
	_weather = w_script.new() as Node3D
	add_child(_weather)
	_weather.call("register_night_lights", _night_lights)
	_weather.call("apply_weather", initial_weather)

func _spawn_targets(specs: Array[Dictionary]) -> void:
	var dummy_script: GDScript = load("res://scripts/fps/TargetDummy.gd") as GDScript
	_dummies.clear()
	for sp: Dictionary in specs:
		var d: Node3D = dummy_script.new() as Node3D
		d.position = sp["pos"] as Vector3
		d.call("configure_target", float(sp["hp"]), bool(sp["strafe"]), float(sp["range"]), float(sp["speed"]), float(sp["phase"]), str(sp["lbl"]))
		add_child(d)
		_dummies.append(d)

func _spawn_player_and_hud(spawn_pos: Vector3, spawn_yaw: float) -> void:
	var player_script: GDScript = load("res://scripts/fps/PlayerController.gd") as GDScript
	_player = player_script.new() as CharacterBody3D
	_player.add_to_group("player_body")
	_player.set("sandbox_mode", true)
	add_child(_player)
	_player.call("set_spawn_transform", spawn_pos, spawn_yaw)
	_player.connect("nvg_changed", _on_nvg_changed)
	_weather.call("set_follow_target", _player)

	var hud_layer: CanvasLayer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)

	var hud_script: GDScript = load("res://scripts/fps/TouchHUD.gd") as GDScript
	_hud = hud_script.new() as Control
	hud_layer.add_child(_hud)
	_hud.call("bind_player", _player)
	_hud.call("set_sandbox_mode", true)
	_hud.call("set_world_sandbox_mode", true)
	_hud.connect("restart_requested", _on_restart_requested)
	_hud.connect("toggle_time_requested", _on_toggle_time)
	_hud.connect("cycle_weather_requested", _on_cycle_weather)
	_hud.connect("toggle_gate_requested", _on_toggle_gate)
	_hud.connect("return_menu_requested", _on_return_menu)

	_sync_hud_world_labels()

func _sync_hud_world_labels() -> void:
	if _hud == null or _weather == null:
		return
	var wid: String = str(_weather.call("get_current_weather"))
	var wlabel: String = str(_weather.call("get_weather_label", wid))
	var is_dark: bool = bool(_weather.call("is_dark_weather"))
	var ga_open: bool = _gates.has("gate_a") and bool((_gates["gate_a"] as Node3D).call("is_open"))
	var gb_open: bool = _gates.has("gate_b") and bool((_gates["gate_b"] as Node3D).call("is_open"))
	_hud.call("set_night_state", is_dark)
	_hud.call("set_world_status", wlabel, ga_open, gb_open)

func _on_nvg_changed(active: bool) -> void:
	if _weather != null:
		_weather.call("set_nvg_override", active)

func _on_toggle_time() -> void:
	if _weather == null:
		return
	var is_dark: bool = bool(_weather.call("is_dark_weather"))
	_weather.call("apply_weather", "morning_fog" if is_dark else "night_rain")
	_sync_hud_world_labels()

func _on_cycle_weather() -> void:
	if _weather == null:
		return
	_weather.call("cycle_weather")
	_sync_hud_world_labels()

func _on_toggle_gate(gate_id: String) -> void:
	if _gates.has(gate_id):
		(_gates[gate_id] as Node3D).call("toggle_gate")
		_sync_hud_world_labels()

func _on_restart_requested() -> void:
	for child: Node in get_children():
		if child.is_in_group("active_throwable") or child.is_in_group("smoke_cloud") or child.name.begins_with("Throwable"):
			child.queue_free()
	_player.call("respawn")
	if _hud != null:
		_hud.call("reset_score")
	for d: Node3D in _dummies:
		d.call("_reset_state")
	for p: Node3D in _props:
		p.call("reset_prop")
	if _gates.has("gate_a"):
		(_gates["gate_a"] as Node3D).call("set_open", false, true)
	if _gates.has("gate_b"):
		(_gates["gate_b"] as Node3D).call("set_open", false, true)
	_sync_hud_world_labels()

func _on_return_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
