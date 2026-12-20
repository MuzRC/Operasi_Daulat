extends Node3D

# Mod Bertahan (Last Stand) — Operasi Daulat (Fasa 8B)
# Mod ulangan berasingan untuk menguji senjata tahap maksimum menentang gelombang
# musuh yang semakin sukar, lengkap dengan ganjaran Kredit/XP & rekod gelombang terbaik.

const BIOME_CYCLE: Array[String] = [
	"satellite_spire",
	"concrete_citadel",
	"power_plant",
	"logistics_bridge",
	"coastal_pier"
]

const WEATHER_CYCLE: Array[String] = [
	"morning_fog",
	"overcast",
	"dusk",
	"night_rain",
	"storm_dusk",
	"emergency_red"
]

var _map_builder: RefCounted
var _enemy_script: GDScript
var _weather: Node3D
var _player: CharacterBody3D
var _hud: Control

var _gates: Dictionary = {}
var _props: Array[Node3D] = []
var _enemies: Array[Node3D] = []
var _night_lights: Array[Light3D] = []
var _laser_lockers: Dictionary = {}

var _wave_num: int = 0
var _wave_active: bool = false
var _wave_kills_total: int = 0
var _total_kills: int = 0
var _total_headshots: int = 0
var _credits_earned: int = 0
var _xp_earned: int = 0
var _spawn_queue: Array[Dictionary] = []
var _spawn_timer: float = 0.0
var _breather_timer: float = 0.0
var _radio_clear_timer: float = 0.0
var _is_game_over: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_map_builder = (load("res://scripts/world/MapBuilder.gd") as GDScript).new() as RefCounted
	_enemy_script = load("res://scripts/ai/EnemyAI.gd") as GDScript

	var arena_cfg: Dictionary = {
		"biome": "satellite_spire",
		"weather": "morning_fog",
		"spawn_pos": Vector3(0.0, 0.15, 19.5),
		"spawn_yaw": 0.0
	}
	var built: Dictionary = _map_builder.call("build_arena_from_config", arena_cfg) as Dictionary
	add_child(built["root"] as Node3D)
	_gates = built["gates"] as Dictionary
	_props = built["props"] as Array[Node3D]
	_night_lights = built["night_lights"] as Array[Light3D]

	_spawn_weather("morning_fog")
	_spawn_player_and_hud(arena_cfg["spawn_pos"] as Vector3, 0.0)
	_start_fresh_run()

	if OS.get_name() != "Android" and OS.get_name() != "iOS":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _spawn_weather(initial_weather: String) -> void:
	var w_script: GDScript = load("res://scripts/world/WeatherController.gd") as GDScript
	_weather = w_script.new() as Node3D
	add_child(_weather)
	_weather.call("register_night_lights", _night_lights)
	_weather.call("apply_weather", initial_weather)

func _spawn_player_and_hud(spawn_pos: Vector3, spawn_yaw: float) -> void:
	var p_script: GDScript = load("res://scripts/fps/PlayerController.gd") as GDScript
	_player = p_script.new() as CharacterBody3D
	_player.set("sandbox_mode", false)
	add_child(_player)
	_player.call("set_spawn_transform", spawn_pos, spawn_yaw)
	_player.connect("nvg_changed", _on_nvg_changed)
	_player.connect("gunshot_fired", _on_player_gunshot)
	_player.connect("player_died", _on_player_died)
	_weather.call("set_follow_target", _player)

	var hud_layer: CanvasLayer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)

	var h_script: GDScript = load("res://scripts/fps/TouchHUD.gd") as GDScript
	_hud = h_script.new() as Control
	hud_layer.add_child(_hud)
	_hud.call("bind_player", _player)
	_hud.call("set_mission_mode", true)
	_hud.connect("restart_requested", _start_fresh_run)
	_hud.connect("checkpoint_requested", _start_fresh_run)
	_hud.connect("toggle_time_requested", _on_toggle_time)
	_hud.connect("return_menu_requested", _on_return_main_menu)

func _start_fresh_run() -> void:
	_clear_runtime_entities()
	_is_game_over = false
	_wave_num = 0
	_wave_active = false
	_wave_kills_total = 0
	_total_kills = 0
	_total_headshots = 0
	_credits_earned = 0
	_xp_earned = 0
	_spawn_queue.clear()
	_spawn_timer = 0.0
	_breather_timer = 0.0
	_radio_clear_timer = 0.0
	_laser_lockers.clear()

	_hud.call("set_laser_warning", false)
	_hud.call("hide_result_overlay")
	_hud.call("reset_score")
	_player.call("respawn")
	_player.call("heal_and_refill", 0.0, 25.0, 1.0)
	_player.call("set_paused", false)

	for p: Node3D in _props:
		p.call("reset_prop")
	for gk: String in ["gate_a", "gate_b"]:
		if _gates.has(gk):
			(_gates[gk] as Node3D).call("set_open", true, true)

	_weather.call("apply_weather", "morning_fog")
	_hud.call("set_night_state", false)
	_begin_next_wave()

func _begin_next_wave() -> void:
	_wave_num += 1
	_wave_active = true
	_wave_kills_total = 0
	_spawn_queue.clear()

	# Tukar cuaca dramatik setiap 2 gelombang & segarkan tong/kotak setiap 3 gelombang
	var w_idx: int = mini(WEATHER_CYCLE.size() - 1, int((_wave_num - 1) / 2))
	var target_w: String = WEATHER_CYCLE[w_idx]
	if _wave_num == 1 or (_wave_num % 2 == 1):
		_weather.call("apply_weather", target_w)
		_hud.call("set_night_state", bool(_weather.call("is_dark_weather")))
	if _wave_num > 1 and (_wave_num % 3 == 1):
		for p: Node3D in _props:
			p.call("reset_prop")

	# Susun komposisi musuh mengikut tahap gelombang
	var total_count: int = mini(14, 3 + _wave_num)
	var spawn_points: Array[Vector3] = [
		Vector3(-5.8, 0.0, -34.0),
		Vector3(5.8, 0.0, -34.0),
		Vector3(-6.2, 0.0, -14.5),
		Vector3(6.2, 0.0, -14.5),
		Vector3(-5.2, 0.0, 2.5),
		Vector3(5.2, 0.0, 2.5)
	]
	var has_boss: bool = (_wave_num % 3 == 0)
	if has_boss:
		_spawn_queue.append({"role": "heavy", "pos": Vector3(0.0, 0.1, -38.5), "vip": true})
	for i: int in range(total_count):
		var role_name: String = "guard"
		if _wave_num >= 4 and (i % 5 == 4):
			role_name = "heavy"
		elif _wave_num >= 3 and (i % 4 == 3):
			role_name = "radio_op"
		elif _wave_num >= 2 and (i % 3 == 2):
			role_name = "sniper"
		elif i % 2 == 1:
			role_name = "rusher"
		var pt: Vector3 = spawn_points[i % spawn_points.size()]
		if role_name == "sniper":
			pt = Vector3(-21.0, 4.2, -24.5)
		_spawn_queue.append({"role": role_name, "pos": pt, "vip": false})

	_spawn_timer = 0.2
	var wave_msg: String = Localization.t("ls_radio_boss_wave") % _wave_num if has_boss else Localization.t("ls_radio_wave") % _wave_num
	_show_radio("HQ", wave_msg, 4.0)
	_sync_hud()

func _process(delta: float) -> void:
	if _radio_clear_timer > 0.0:
		_radio_clear_timer -= delta
		if _radio_clear_timer <= 0.0:
			_hud.call("clear_radio_message")

	if _is_game_over:
		return

	if _wave_active:
		if not _spawn_queue.is_empty() and _count_alive_enemies() < 6:
			_spawn_timer -= delta
			if _spawn_timer <= 0.0:
				_spawn_timer = maxf(0.85, 1.85 - float(_wave_num) * 0.08)
				var next_e: Dictionary = _spawn_queue.pop_front() as Dictionary
				_spawn_enemy(str(next_e["role"]), next_e["pos"] as Vector3, bool(next_e["vip"]))
				_sync_hud()
		elif _spawn_queue.is_empty() and _count_alive_enemies() == 0:
			_complete_wave()
	else:
		_breather_timer -= delta
		_hud.call("set_objective_status", Localization.t("ls_breather_fmt") % [int(ceil(maxf(0.0, _breather_timer))), _wave_num + 1], clampf(1.0 - (_breather_timer / 5.0), 0.0, 1.0), 0, false)
		if _breather_timer <= 0.0:
			_begin_next_wave()

func _complete_wave() -> void:
	_wave_active = false
	_breather_timer = 5.0
	var w_credits: int = 180 + _wave_num * 65
	var w_xp: int = 110 + _wave_num * 30
	_credits_earned += w_credits
	_xp_earned += w_xp
	SaveManager.add_credits(w_credits)
	SaveManager.add_xp(w_xp)
	SaveManager.update_last_stand_best_wave(_wave_num)
	_player.call("heal_and_refill", 35.0, 25.0, 0.45)
	AudioManager.play_objective_done()
	_show_radio("HQ", Localization.t("ls_radio_cleared") % [_wave_num, w_credits], 4.2)

func _spawn_enemy(role: String, pos: Vector3, vip_flag: bool) -> void:
	var en: Node3D = _enemy_script.new() as Node3D
	var jitter: Vector3 = Vector3(_rng.randf_range(-0.9, 0.9), 0.0, _rng.randf_range(-0.9, 0.9)) if role != "sniper" else Vector3.ZERO
	en.position = pos + jitter
	en.call("configure_enemy", role, [], true, vip_flag)
	add_child(en)
	en.connect("enemy_defeated", _on_enemy_defeated)
	en.connect("reinforcement_requested", _on_reinforcement_requested)
	en.connect("laser_lock_state", _on_laser_lock_state)
	_enemies.append(en)

func _on_enemy_defeated(en_node: Node3D, _role: String, _vip: bool, _wpos: Vector3) -> void:
	_laser_lockers.erase(en_node.get_instance_id())
	_hud.call("set_laser_warning", _laser_lockers.size() > 0)
	var was_hs: bool = bool(en_node.call("was_killed_by_headshot"))
	_total_kills += 1
	_wave_kills_total += 1
	if was_hs:
		_total_headshots += 1
	_sync_hud()

func _on_reinforcement_requested(_caller: Node3D, spawn_near: Vector3) -> void:
	if _count_alive_enemies() >= 8 or _spawn_queue.size() >= 6:
		return
	_show_radio("HQ", Localization.t("radio_backup_incoming"), 3.2)
	_spawn_queue.append({"role": "rusher", "pos": Vector3(clampf(spawn_near.x, -22.0, 22.0), 0.0, clampf(spawn_near.z - 2.0, -40.0, 12.0)), "vip": false})

func _on_laser_lock_state(en_node: Node3D, is_locking: bool) -> void:
	var eid: int = en_node.get_instance_id()
	if is_locking:
		_laser_lockers[eid] = true
	else:
		_laser_lockers.erase(eid)
	_hud.call("set_laser_warning", _laser_lockers.size() > 0)

func _on_player_gunshot(world_pos: Vector3, sound_radius: float, _is_suppressed: bool) -> void:
	for en: Node3D in _enemies:
		if is_instance_valid(en) and bool(en.call("is_target_alive")):
			en.call("on_sound_heard", world_pos, sound_radius)

func _on_player_died() -> void:
	if _is_game_over:
		return
	_is_game_over = true
	_wave_active = false
	_laser_lockers.clear()
	_hud.call("set_laser_warning", false)
	var cleared_waves: int = maxi(0, _wave_num - 1)
	var is_record: bool = SaveManager.update_last_stand_best_wave(cleared_waves)
	var best_wave: int = SaveManager.get_last_stand_best_wave()
	AudioManager.play_mission_failed()
	_player.call("set_paused", true)
	_hud.call("show_last_stand_over", {
		"wave": _wave_num,
		"cleared": cleared_waves,
		"best_wave": best_wave,
		"is_record": is_record,
		"kills": _total_kills,
		"headshots": _total_headshots,
		"credits": _credits_earned,
		"xp": _xp_earned
	})

func _count_alive_enemies() -> int:
	var c: int = 0
	for en: Node3D in _enemies:
		if is_instance_valid(en) and bool(en.call("is_target_alive")):
			c += 1
	return c

func _clear_runtime_entities() -> void:
	for child: Node in get_children():
		if child.is_in_group("active_throwable") or child.is_in_group("smoke_cloud") or child.name.begins_with("Throwable"):
			child.queue_free()
	for en: Node3D in _enemies:
		if is_instance_valid(en):
			en.queue_free()
	_enemies.clear()

func _sync_hud() -> void:
	var left_total: int = _count_alive_enemies() + _spawn_queue.size()
	var total_wave: int = maxi(1, _wave_kills_total + left_total)
	var prog: float = clampf(float(_wave_kills_total) / float(total_wave), 0.0, 1.0)
	_hud.call("set_objective_status", Localization.t("ls_wave_obj_fmt") % [_wave_num, left_total], prog, left_total, false)

func _show_radio(sender: String, msg: String, dur: float) -> void:
	AudioManager.play_radio_chirp()
	_hud.call("show_radio_message", sender, msg)
	_radio_clear_timer = dur

func _on_nvg_changed(active: bool) -> void:
	if _weather != null:
		_weather.call("set_nvg_override", active)

func _on_toggle_time() -> void:
	if _weather == null:
		return
	var is_d: bool = bool(_weather.call("is_dark_weather"))
	_weather.call("apply_weather", "morning_fog" if is_d else "night_rain")
	_hud.call("set_night_state", not is_d)

func _on_return_main_menu() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
