extends Node3D

# Arena Tempur AI & Ujian Kempen — Operasi Daulat (Fasa 4B)
# Menggunakan MapBuilder + WeatherController + GateBarrier + DestructibleProp +
# EnemyAI (semua 5 peranan: guard, rusher, sniper, radio_op, heavy) +
# ObjectivePoint (sabotaj C4, intel, ekstrak) + CampaignManager (twist blackout, radio, checkpoint).

var _map_builder: RefCounted
var _enemy_script: GDScript
var _obj_script: GDScript
var _weather: Node3D
var _campaign: Node
var _player: CharacterBody3D
var _hud: Control

var _gates: Dictionary = {}
var _props: Array[Node3D] = []
var _enemies: Array[Node3D] = []
var _objectives: Dictionary = {}
var _night_lights: Array[Light3D] = []
var _laser_lockers: Dictionary = {}
var _near_obj_id: String = ""
var _interact_held: bool = false
var _backup_spawn_count: int = 0

func _ready() -> void:
	_map_builder = (load("res://scripts/world/MapBuilder.gd") as GDScript).new() as RefCounted
	_enemy_script = load("res://scripts/ai/EnemyAI.gd") as GDScript
	_obj_script = load("res://scripts/world/ObjectivePoint.gd") as GDScript

	var cfg: Dictionary = _map_builder.call("get_test_arena_config") as Dictionary
	var built: Dictionary = _map_builder.call("build_arena_from_config", cfg) as Dictionary
	add_child(built["root"] as Node3D)
	_gates = built["gates"] as Dictionary
	_props = built["props"] as Array[Node3D]
	_night_lights = built["night_lights"] as Array[Light3D]

	_spawn_weather("morning_fog")
	_spawn_objective_points()
	_spawn_player_and_hud(built["spawn_pos"] as Vector3, float(built["spawn_yaw"]))
	_setup_campaign()
	_begin_fresh_mission()

	if OS.get_name() != "Android" and OS.get_name() != "iOS":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _process(delta: float) -> void:
	_update_objective_proximity(delta)

func _spawn_weather(initial_weather: String) -> void:
	var w_script: GDScript = load("res://scripts/world/WeatherController.gd") as GDScript
	_weather = w_script.new() as Node3D
	add_child(_weather)
	_weather.call("register_night_lights", _night_lights)
	_weather.call("apply_weather", initial_weather)

func _spawn_objective_points() -> void:
	_add_obj("obj_sabotage", "sabotage", Vector3(0.0, 0.0, -14.0), 3.6, 2.2)
	_add_obj("obj_intel", "intel", Vector3(0.0, 0.0, -37.5), 3.8, 2.8)
	_add_obj("obj_extract", "extract", Vector3(0.0, 0.0, 22.0), 3.8, 1.0)

func _add_obj(oid: String, okind: String, pos: Vector3, rad: float, dur: float) -> void:
	var op: Node3D = _obj_script.new() as Node3D
	op.position = pos
	op.call("configure_point", oid, okind, rad, dur, false)
	add_child(op)
	op.connect("objective_progress_changed", _on_obj_progress)
	op.connect("objective_completed", _on_obj_completed)
	_objectives[oid] = op

func _spawn_player_and_hud(spawn_pos: Vector3, spawn_yaw: float) -> void:
	var p_script: GDScript = load("res://scripts/fps/PlayerController.gd") as GDScript
	_player = p_script.new() as CharacterBody3D
	_player.set("sandbox_mode", false)
	add_child(_player)
	_player.call("set_spawn_transform", spawn_pos, spawn_yaw)
	_player.connect("nvg_changed", _on_nvg_changed)
	_player.connect("gunshot_fired", _on_player_gunshot)
	_player.connect("player_died", _on_player_died)
	_player.connect("interact_requested", _on_interact_pressed)
	_weather.call("set_follow_target", _player)

	var hud_layer: CanvasLayer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)

	var h_script: GDScript = load("res://scripts/fps/TouchHUD.gd") as GDScript
	_hud = h_script.new() as Control
	hud_layer.add_child(_hud)
	_hud.call("bind_player", _player)
	_hud.call("set_mission_mode", true)
	_hud.connect("restart_requested", _begin_fresh_mission)
	_hud.connect("checkpoint_requested", _resume_from_checkpoint)
	_hud.connect("toggle_time_requested", _on_toggle_time)
	_hud.connect("interact_requested", _on_interact_pressed)
	_hud.connect("return_menu_requested", _on_return_menu)

func _setup_campaign() -> void:
	var c_script: GDScript = load("res://scripts/campaign/CampaignManager.gd") as GDScript
	_campaign = c_script.new() as Node
	add_child(_campaign)
	_campaign.connect("objective_updated", _on_objective_updated)
	_campaign.connect("radio_message_shown", _on_radio_shown)
	_campaign.connect("radio_cleared", _on_radio_cleared)
	_campaign.connect("twist_triggered", _on_twist_triggered)
	_campaign.connect("mission_completed", _on_mission_completed)
	_campaign.connect("mission_failed", _on_mission_failed)

func _begin_fresh_mission() -> void:
	_clear_runtime_entities()
	_backup_spawn_count = 0
	_laser_lockers.clear()
	_hud.call("set_laser_warning", false)
	_hud.call("hide_result_overlay")
	_hud.call("reset_score")
	_player.call("respawn")
	_player.call("set_paused", false)

	for p: Node3D in _props:
		p.call("reset_prop")
	if _gates.has("gate_a"):
		(_gates["gate_a"] as Node3D).call("set_open", false, true)
	if _gates.has("gate_b"):
		(_gates["gate_b"] as Node3D).call("set_open", false, true)
	for ok: Variant in _objectives.keys():
		(_objectives[str(ok)] as Node3D).call("reset_point", false)
	_weather.call("apply_weather", "morning_fog")
	_hud.call("set_night_state", false)

	_spawn_wave_south()

	var steps: Array[Dictionary] = [
		{
			"kind": "eliminate_all",
			"label_key": "obj_cs_step1",
			"required_kills": 3,
			"radio_sender": "HQ",
			"radio_key": "radio_cs_1",
			"radio_dur": 5.0
		},
		{
			"kind": "sabotage_c4",
			"label_key": "obj_cs_step2",
			"target_obj_id": "obj_sabotage",
			"radio_sender": "UNIT ALPHA",
			"radio_key": "radio_cs_2",
			"radio_dur": 4.8,
			"on_enter_twist": {"kind": "open_gate", "gate_id": "gate_a", "spawn_mid": true}
		},
		{
			"kind": "hack_intel",
			"label_key": "obj_cs_step3",
			"target_obj_id": "obj_intel",
			"radio_sender": "HQ",
			"radio_key": "radio_cs_3",
			"radio_dur": 5.0,
			"on_enter_twist": {"kind": "blackout_ambush"}
		},
		{
			"kind": "extract",
			"label_key": "obj_cs_step4",
			"target_obj_id": "obj_extract",
			"radio_sender": "HQ",
			"radio_key": "radio_cs_4",
			"radio_dur": 4.8,
			"on_enter_twist": {"kind": "open_extract"}
		}
	]
	_campaign.call("start_mission", "combat_sandbox_4b", steps, Vector3(0.0, 0.15, 22.0), true, 0.60)
	_sync_enemy_count()

func _resume_from_checkpoint() -> void:
	_hud.call("hide_result_overlay")
	_laser_lockers.clear()
	_hud.call("set_laser_warning", false)
	var cp: Dictionary = _campaign.call("jump_to_checkpoint") as Dictionary
	var step_i: int = int(cp.get("step_idx", 0))
	_player.call("respawn")
	_player.global_position = cp.get("spawn_pos", Vector3(0.0, 0.15, 22.0)) as Vector3
	_player.call("set_vitals_direct", float(cp.get("hp", 100.0)), float(cp.get("armor", 50.0)))
	_player.call("set_paused", false)

	_clear_enemies_only()
	if step_i <= 1:
		if _gates.has("gate_a"):
			(_gates["gate_a"] as Node3D).call("set_open", step_i == 1, true)
		if step_i == 0:
			_spawn_wave_south()
		else:
			_spawn_wave_mid()
			(_objectives["obj_sabotage"] as Node3D).call("reset_point", true)
	elif step_i == 2:
		if _gates.has("gate_a"):
			(_gates["gate_a"] as Node3D).call("set_open", true, true)
		if _gates.has("gate_b"):
			(_gates["gate_b"] as Node3D).call("set_open", true, true)
		_weather.call("apply_weather", "emergency_red")
		_hud.call("set_night_state", true)
		_spawn_wave_north()
		(_objectives["obj_intel"] as Node3D).call("reset_point", true)
	else:
		(_objectives["obj_extract"] as Node3D).call("reset_point", true)
	_sync_enemy_count()

func _spawn_wave_south() -> void:
	var w1: Array[Vector3] = [Vector3(-6.0, 0.0, 14.0), Vector3(-2.0, 0.0, 14.0)]
	_spawn_enemy("guard", Vector3(-5.0, 0.0, 14.0), w1, false)
	_spawn_enemy("rusher", Vector3(5.2, 0.0, 13.5), [], false)
	_spawn_enemy("radio_op", Vector3(1.5, 0.0, 10.6), [], false)

func _spawn_wave_mid() -> void:
	var w_sniper: Array[Vector3] = []
	_spawn_enemy("sniper", Vector3(-22.0, 4.2, -24.0), w_sniper, true)
	_spawn_enemy("guard", Vector3(-5.5, 0.0, -10.5), [], true)
	_spawn_enemy("rusher", Vector3(5.8, 0.0, -12.0), [], true)

func _spawn_wave_north() -> void:
	_spawn_enemy("heavy", Vector3(0.0, 0.0, -34.0), [], true, true)
	_spawn_enemy("radio_op", Vector3(-7.0, 0.0, -39.0), [], true)
	_spawn_enemy("sniper", Vector3(22.0, 4.2, -24.0), [], true)

func _spawn_enemy(role: String, pos: Vector3, waypoints: Array[Vector3], start_alert: bool, vip_flag: bool = false) -> Node3D:
	var en: Node3D = _enemy_script.new() as Node3D
	en.position = pos
	en.call("configure_enemy", role, waypoints, start_alert, vip_flag)
	add_child(en)
	en.connect("enemy_defeated", _on_enemy_defeated)
	en.connect("enemy_alerted", _on_enemy_alerted)
	en.connect("reinforcement_requested", _on_reinforcement_requested)
	en.connect("laser_lock_state", _on_laser_lock_state)
	_enemies.append(en)
	return en

func _clear_runtime_entities() -> void:
	for child: Node in get_children():
		if child.is_in_group("active_throwable") or child.is_in_group("smoke_cloud") or child.name.begins_with("Throwable"):
			child.queue_free()
	_clear_enemies_only()

func _clear_enemies_only() -> void:
	for en: Node3D in _enemies:
		if is_instance_valid(en):
			en.queue_free()
	_enemies.clear()

func _sync_enemy_count() -> void:
	var alive_n: int = 0
	for en: Node3D in _enemies:
		if is_instance_valid(en) and bool(en.call("is_target_alive")):
			alive_n += 1
	_campaign.call("set_enemies_alive", alive_n)

func _update_objective_proximity(delta: float) -> void:
	if not bool(_campaign.call("is_mission_active")):
		_hud.call("set_interact_prompt", false, "", 0.0)
		return
	var step: Dictionary = _campaign.call("get_current_step") as Dictionary
	var target_id: String = str(step.get("target_obj_id", ""))
	if target_id.is_empty() or not _objectives.has(target_id):
		_near_obj_id = ""
		_hud.call("set_interact_prompt", false, "", 0.0)
		return
	var op: Node3D = _objectives[target_id] as Node3D
	if not bool(op.get("is_active")) or bool(op.get("is_completed")):
		_near_obj_id = ""
		_hud.call("set_interact_prompt", false, "", 0.0)
		return
	var d: float = _player.global_position.distance_to(op.global_position)
	var rad: float = float(op.get("interact_radius"))
	if d <= rad:
		_near_obj_id = target_id
		var prog: float = float(op.get("progress"))
		var kind_o: String = str(op.get("obj_kind"))
		var p_lbl: String = Localization.t("btn_interact_c4") if kind_o == "sabotage" else (Localization.t("btn_interact_hack") if kind_o == "intel" else Localization.t("btn_interact_extract"))
		_hud.call("set_interact_prompt", true, p_lbl, prog)
		# Auto-maju jika pemain berada di dalam bulatan zon (mudah di skrin sentuh!)
		op.call("advance_interaction", delta)
		if _interact_held:
			op.call("advance_interaction", delta * 0.85)
	else:
		_near_obj_id = ""
		_interact_held = false
		_hud.call("set_interact_prompt", false, "", 0.0)

func _on_interact_pressed() -> void:
	if _near_obj_id.is_empty() or not _objectives.has(_near_obj_id):
		return
	var op: Node3D = _objectives[_near_obj_id] as Node3D
	op.call("advance_interaction", 0.9)

func _on_obj_progress(oid: String, prog_01: float) -> void:
	_campaign.call("register_objective_progress", oid, prog_01)

func _on_obj_completed(oid: String, okind: String, world_pos: Vector3) -> void:
	if okind == "sabotage":
		_player.call("add_screen_shake", 0.85)
		AudioManager.trigger_haptic(90)
	_campaign.call("register_objective_completed", oid)
	_campaign.call("save_checkpoint_here", _player.global_position, float(_player.get("current_hp")), float(_player.get("current_armor")))
	_player.call("heal_and_refill", 25.0, 20.0, 0.35)
	_sync_enemy_count()
	if okind == "intel":
		_campaign.call("queue_radio", "UNIT ALPHA", Localization.t("radio_intel_ok"), 3.6)

func _on_twist_triggered(twist_kind: String, payload: Dictionary) -> void:
	if twist_kind == "open_gate":
		var gid: String = str(payload.get("gate_id", "gate_a"))
		if _gates.has(gid):
			(_gates[gid] as Node3D).call("set_open", true, false)
		if bool(payload.get("spawn_mid", false)):
			_campaign.call("save_checkpoint_here", Vector3(0.0, 0.15, 11.0), float(_player.get("current_hp")), float(_player.get("current_armor")))
			(_objectives["obj_sabotage"] as Node3D).call("set_active_state", true)
			_spawn_wave_mid()
			_sync_enemy_count()
	elif twist_kind == "blackout_ambush":
		# Kejutan Tengah Misi: Lampu terpadam -> Emergency Red + Pintu B terbuka + Heavy & Sniper muncul!
		_weather.call("apply_weather", "emergency_red")
		_hud.call("set_night_state", true)
		if _gates.has("gate_b"):
			(_gates["gate_b"] as Node3D).call("set_open", true, false)
		(_objectives["obj_intel"] as Node3D).call("set_active_state", true)
		_player.call("add_screen_shake", 0.45)
		_spawn_wave_north()
		_sync_enemy_count()
	elif twist_kind == "open_extract":
		(_objectives["obj_extract"] as Node3D).call("set_active_state", true)
		_spawn_enemy("rusher", Vector3(-6.0, 0.0, -8.0), [], true)
		_sync_enemy_count()

func _on_enemy_defeated(en_node: Node3D, _role: String, vip_flag: bool, _wpos: Vector3) -> void:
	_laser_lockers.erase(en_node.get_instance_id())
	_hud.call("set_laser_warning", _laser_lockers.size() > 0)
	var was_hs: bool = bool(en_node.call("was_killed_by_headshot"))
	_campaign.call("register_enemy_kill", was_hs, vip_flag)

func _on_enemy_alerted(_en_node: Node3D, _alert_pos: Vector3) -> void:
	if bool(_campaign.call("is_stealth_intact")):
		_campaign.call("register_alarm_triggered")

func _on_reinforcement_requested(_caller: Node3D, spawn_near: Vector3) -> void:
	if _backup_spawn_count >= 3:
		return
	_backup_spawn_count += 1
	_campaign.call("queue_radio", "HQ", Localization.t("radio_backup_incoming"), 3.6)
	var sp1: Vector3 = Vector3(clampf(spawn_near.x - 3.5, -26.0, 26.0), 0.0, clampf(spawn_near.z - 2.0, -48.0, 28.0))
	var sp2: Vector3 = Vector3(clampf(spawn_near.x + 3.5, -26.0, 26.0), 0.0, clampf(spawn_near.z - 2.0, -48.0, 28.0))
	_spawn_enemy("guard", sp1, [], true)
	_spawn_enemy("rusher", sp2, [], true)
	_sync_enemy_count()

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
	_campaign.call("trigger_mission_failed", "fail_kia")

func _on_objective_updated(obj_text: String, progress_01: float, enemies_left: int, stealth_intact: bool) -> void:
	_hud.call("set_objective_status", obj_text, progress_01, enemies_left, stealth_intact)

func _on_radio_shown(sender: String, text_msg: String) -> void:
	_hud.call("show_radio_message", sender, text_msg)

func _on_radio_cleared() -> void:
	_hud.call("clear_radio_message")

func _on_mission_completed(summary: Dictionary) -> void:
	_laser_lockers.clear()
	_hud.call("set_laser_warning", false)
	_player.call("set_paused", true)
	_hud.call("show_result_overlay", true, summary)

func _on_mission_failed(_reason_key: String) -> void:
	_laser_lockers.clear()
	_hud.call("set_laser_warning", false)
	_player.call("set_paused", true)
	_hud.call("show_result_overlay", false, {})

func _on_nvg_changed(active: bool) -> void:
	if _weather != null:
		_weather.call("set_nvg_override", active)

func _on_toggle_time() -> void:
	if _weather == null:
		return
	var is_d: bool = bool(_weather.call("is_dark_weather"))
	_weather.call("apply_weather", "morning_fog" if is_d else "night_rain")
	_hud.call("set_night_state", not is_d)

func _on_return_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
