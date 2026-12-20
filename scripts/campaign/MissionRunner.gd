extends Node3D

# Pelaksana Misi Kempen Generik — Operasi Daulat (Fasa 6A)
# Menjalankan sebarang misi daripada MissionDatabase (Zon 1..10):
# bina peta ikut biome, cuaca, pintu laluan, musuh 5 peranan, objektif interaktif,
# iringan tebusan (hostage escort), gelombang tahan (defend_wave), twist blackout & checkpoint.

var _map_builder: RefCounted
var _enemy_script: GDScript
var _obj_script: GDScript
var _weather: Node3D
var _campaign: Node
var _player: CharacterBody3D
var _hud: Control

var _mission_id: String = ""
var _mission_data: Dictionary = {}
var _gates: Dictionary = {}
var _props: Array[Node3D] = []
var _enemies: Array[Node3D] = []
var _objectives: Dictionary = {}
var _night_lights: Array[Light3D] = []
var _laser_lockers: Dictionary = {}
var _near_obj_id: String = ""
var _backup_spawn_count: int = 0

# Gelombang tahan (defend_wave)
var _hold_wave_active: bool = false
var _hold_wave_timer: float = 0.0
var _hold_wave_interval: float = 7.0
var _hold_wave_spawns: Array[Dictionary] = []
var _hold_wave_count: int = 0

# Iringan tebusan
var _escort_hostage: Node3D = null

func _ready() -> void:
	_mission_id = MissionDatabase.selected_mission_id
	_mission_data = MissionDatabase.get_mission_payload(_mission_id)
	if _mission_data.is_empty():
		_mission_id = "z01_s1"
		MissionDatabase.selected_mission_id = _mission_id
		_mission_data = MissionDatabase.get_mission_payload(_mission_id)
	if _mission_data.is_empty():
		get_tree().change_scene_to_file("res://scenes/campaign_select.tscn")
		return

	_map_builder = (load("res://scripts/world/MapBuilder.gd") as GDScript).new() as RefCounted
	_enemy_script = load("res://scripts/ai/EnemyAI.gd") as GDScript
	_obj_script = load("res://scripts/world/ObjectivePoint.gd") as GDScript

	var arena_cfg: Dictionary = {
		"biome": str(_mission_data.get("biome", "coastal_pier")),
		"weather": str(_mission_data.get("weather", "morning_fog")),
		"spawn_pos": _mission_data.get("spawn_pos", Vector3(0.0, 0.15, 22.0)),
		"spawn_yaw": float(_mission_data.get("spawn_yaw", 0.0))
	}
	var built: Dictionary = _map_builder.call("build_arena_from_config", arena_cfg) as Dictionary
	add_child(built["root"] as Node3D)
	_gates = built["gates"] as Dictionary
	_props = built["props"] as Array[Node3D]
	_night_lights = built["night_lights"] as Array[Light3D]

	_spawn_weather(str(_mission_data.get("weather", "morning_fog")))
	_spawn_objective_points()
	_spawn_player_and_hud(arena_cfg["spawn_pos"] as Vector3, float(arena_cfg["spawn_yaw"]))
	_setup_campaign()
	_begin_fresh_mission()

	if OS.get_name() != "Android" and OS.get_name() != "iOS":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _process(delta: float) -> void:
	_update_objective_proximity(delta)
	_update_escort_hostage(delta)
	_update_hold_waves(delta)

func _spawn_weather(initial_weather: String) -> void:
	var w_script: GDScript = load("res://scripts/world/WeatherController.gd") as GDScript
	_weather = w_script.new() as Node3D
	add_child(_weather)
	_weather.call("register_night_lights", _night_lights)
	_weather.call("apply_weather", initial_weather)

func _spawn_objective_points() -> void:
	_objectives.clear()
	var obj_var: Variant = _mission_data.get("objectives", [])
	if not (obj_var is Array):
		return
	for item_var: Variant in (obj_var as Array):
		if not (item_var is Dictionary):
			continue
		var od: Dictionary = item_var as Dictionary
		var oid: String = str(od.get("id", "obj_1"))
		var op: Node3D = _obj_script.new() as Node3D
		op.position = od.get("pos", Vector3.ZERO) as Vector3
		op.call("configure_point", oid, str(od.get("kind", "intel")), float(od.get("radius", 3.8)), float(od.get("duration", 2.4)), false)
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
	_hud.connect("next_mission_requested", _on_next_mission)
	_hud.connect("return_menu_requested", _on_return_campaign_select)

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
	_hold_wave_active = false
	_hold_wave_timer = 0.0
	_hold_wave_count = 0
	_escort_hostage = null
	_laser_lockers.clear()
	_hud.call("set_laser_warning", false)
	_hud.call("hide_result_overlay")
	_hud.call("reset_score")

	var sp_pos: Vector3 = _mission_data.get("spawn_pos", Vector3(0.0, 0.15, 22.0)) as Vector3
	var sp_yaw: float = float(_mission_data.get("spawn_yaw", 0.0))
	_player.call("set_spawn_transform", sp_pos, sp_yaw)
	_player.call("respawn")
	_player.call("set_paused", false)

	# Bonus bekalan / armor khusus kontrak
	var armor_b: float = float(_mission_data.get("armor_boost", 0.0))
	if armor_b > 0.0:
		_player.call("heal_and_refill", 0.0, armor_b, 0.0)
	var ammo_b: float = float(_mission_data.get("ammo_boost", 0.0))
	if ammo_b > 1.0:
		_player.call("heal_and_refill", 0.0, 0.0, 0.75)

	for p: Node3D in _props:
		p.call("reset_prop")

	var gate_cfg_var: Variant = _mission_data.get("gates", {})
	var gate_cfg: Dictionary = gate_cfg_var as Dictionary if gate_cfg_var is Dictionary else {}
	for gk: String in ["gate_a", "gate_b"]:
		if _gates.has(gk):
			(_gates[gk] as Node3D).call("set_open", bool(gate_cfg.get(gk, false)), true)

	var obj_var: Variant = _mission_data.get("objectives", [])
	if obj_var is Array:
		for item_var: Variant in (obj_var as Array):
			if item_var is Dictionary:
				var od: Dictionary = item_var as Dictionary
				var oid: String = str(od.get("id", ""))
				if _objectives.has(oid):
					var op: Node3D = _objectives[oid] as Node3D
					op.position = od.get("pos", Vector3.ZERO) as Vector3
					op.call("reset_point", false)

	var init_w: String = str(_mission_data.get("weather", "morning_fog"))
	_weather.call("apply_weather", init_w)
	_hud.call("set_night_state", bool(_weather.call("is_dark_weather")))

	var init_enemies_var: Variant = _mission_data.get("initial_enemies", [])
	if init_enemies_var is Array:
		_spawn_enemy_list(init_enemies_var as Array)

	var steps_arr: Array[Dictionary] = []
	var raw_steps_var: Variant = _mission_data.get("steps", [])
	if raw_steps_var is Array:
		for st_v: Variant in (raw_steps_var as Array):
			if st_v is Dictionary:
				steps_arr.append((st_v as Dictionary).duplicate(true))

	_campaign.call("set_mission_bonuses", int(_mission_data.get("bonus_credits", 0)), int(_mission_data.get("bonus_xp", 0)), int(_mission_data.get("stealth_bonus_extra", 0)))
	_campaign.call("start_mission", _mission_id, steps_arr, sp_pos, false, 0.0)
	_sync_enemy_count()

func _resume_from_checkpoint() -> void:
	_hud.call("hide_result_overlay")
	_laser_lockers.clear()
	_hud.call("set_laser_warning", false)
	var cp: Dictionary = _campaign.call("jump_to_checkpoint") as Dictionary
	var step_i: int = int(cp.get("step_idx", 0))
	_player.call("respawn")
	_player.global_position = cp.get("spawn_pos", _mission_data.get("spawn_pos", Vector3(0.0, 0.15, 22.0))) as Vector3
	_player.call("set_vitals_direct", float(cp.get("hp", 100.0)), float(cp.get("armor", 50.0)))
	_player.call("set_paused", false)

	_clear_enemies_only()
	_hold_wave_active = false
	var steps_var: Variant = _mission_data.get("steps", [])
	if step_i == 0:
		var init_e: Variant = _mission_data.get("initial_enemies", [])
		if init_e is Array:
			_spawn_enemy_list(init_e as Array)
	elif steps_var is Array and step_i < (steps_var as Array).size():
		# Pulihkan status pintu & cuaca daripada langkah-langkah terdahulu
		for prev_i: int in range(step_i):
			var p_step: Dictionary = (steps_var as Array)[prev_i] as Dictionary
			var ptw_v: Variant = p_step.get("on_enter_twist", [])
			var ptw_list: Array = ptw_v as Array if ptw_v is Array else ([ptw_v] if ptw_v is Dictionary and not (ptw_v as Dictionary).is_empty() else [])
			for pt_item: Variant in ptw_list:
				if pt_item is Dictionary:
					var ptd: Dictionary = pt_item as Dictionary
					var pkind: String = str(ptd.get("kind", ""))
					if pkind == "open_gate" or pkind == "close_gate" or pkind == "weather_shift":
						_on_twist_triggered(pkind, ptd)
		var cur_step: Dictionary = (steps_var as Array)[step_i] as Dictionary
		var oid: String = str(cur_step.get("target_obj_id", ""))
		if not oid.is_empty() and _objectives.has(oid):
			(_objectives[oid] as Node3D).call("reset_point", true)
		# Re-trigger non-checkpoint twists of current step safely
		var tw_var: Variant = cur_step.get("on_enter_twist", [])
		var tw_list: Array = tw_var as Array if tw_var is Array else ([tw_var] if tw_var is Dictionary and not (tw_var as Dictionary).is_empty() else [])
		for t_item: Variant in tw_list:
			if t_item is Dictionary:
				var td: Dictionary = t_item as Dictionary
				if str(td.get("kind", "")) != "save_cp":
					_on_twist_triggered(str(td.get("kind", "")), td)
	_sync_enemy_count()

func _spawn_enemy_list(list_raw: Array) -> void:
	for ev: Variant in list_raw:
		if not (ev is Dictionary):
			continue
		var ed: Dictionary = ev as Dictionary
		var wp_arr: Array[Vector3] = []
		var wp_var: Variant = ed.get("waypoints", [])
		if wp_var is Array:
			for pv: Variant in (wp_var as Array):
				if pv is Vector3:
					wp_arr.append(pv as Vector3)
		_spawn_enemy(
			str(ed.get("role", "guard")),
			ed.get("pos", Vector3.ZERO) as Vector3,
			wp_arr,
			bool(ed.get("alert", false)),
			bool(ed.get("vip", false))
		)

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

func _update_escort_hostage(delta: float) -> void:
	if _escort_hostage == null or not is_instance_valid(_escort_hostage):
		return
	if not bool(_escort_hostage.get("follow_player")):
		return
	var back_dir: Vector3 = _player.global_transform.basis.z
	back_dir.y = 0.0
	var target_p: Vector3 = _player.global_position + back_dir.normalized() * 1.9
	target_p.y = maxf(0.0, _player.global_position.y)
	_escort_hostage.global_position = _escort_hostage.global_position.lerp(target_p, minf(1.0, delta * 3.8))

func _update_hold_waves(delta: float) -> void:
	if not _hold_wave_active or not bool(_campaign.call("is_mission_active")):
		return
	_hold_wave_timer -= delta
	if _hold_wave_timer <= 0.0 and _hold_wave_count < 3:
		_hold_wave_timer = _hold_wave_interval
		_hold_wave_count += 1
		for sd: Dictionary in _hold_wave_spawns:
			_spawn_enemy(str(sd.get("role", "rusher")), sd.get("pos", Vector3(0.0, 0.0, 12.0)) as Vector3, [], true)
		_sync_enemy_count()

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
		var p_lbl: String = Localization.t("btn_interact_c4") if kind_o == "sabotage" else (Localization.t("btn_interact_hack") if kind_o == "intel" else (Localization.t("btn_interact_rescue") if kind_o == "hostage" else (Localization.t("btn_interact_hold") if kind_o == "hold_zone" else Localization.t("btn_interact_extract"))))
		_hud.call("set_interact_prompt", true, p_lbl, prog)
		if kind_o != "hold_zone":
			op.call("advance_interaction", delta)
	else:
		_near_obj_id = ""
		_hud.call("set_interact_prompt", false, "", 0.0)

func _on_interact_pressed() -> void:
	if _near_obj_id.is_empty() or not _objectives.has(_near_obj_id):
		return
	var op: Node3D = _objectives[_near_obj_id] as Node3D
	if str(op.get("obj_kind")) != "hold_zone":
		op.call("advance_interaction", 0.9)

func _on_obj_progress(oid: String, prog_01: float) -> void:
	_campaign.call("register_objective_progress", oid, prog_01)

func _on_obj_completed(oid: String, okind: String, _world_pos: Vector3) -> void:
	if okind == "sabotage":
		_player.call("add_screen_shake", 0.85)
		AudioManager.trigger_haptic(90)
	elif okind == "hostage" and _objectives.has(oid):
		_escort_hostage = _objectives[oid] as Node3D
	_campaign.call("register_objective_completed", oid)
	_player.call("heal_and_refill", 20.0, 15.0, 0.25)
	_sync_enemy_count()

func _on_twist_triggered(twist_kind: String, payload: Dictionary) -> void:
	if twist_kind == "open_gate":
		var gid: String = str(payload.get("gate_id", "gate_a"))
		if _gates.has(gid):
			(_gates[gid] as Node3D).call("set_open", true, false)
	elif twist_kind == "close_gate":
		var cgid: String = str(payload.get("gate_id", "gate_a"))
		if _gates.has(cgid):
			(_gates[cgid] as Node3D).call("set_open", false, false)
	elif twist_kind == "activate_obj":
		var oid: String = str(payload.get("obj_id", ""))
		if _objectives.has(oid):
			(_objectives[oid] as Node3D).call("set_active_state", true)
	elif twist_kind == "weather_shift":
		var wid: String = str(payload.get("weather_id", "emergency_red"))
		_weather.call("apply_weather", wid)
		_hud.call("set_night_state", bool(_weather.call("is_dark_weather")))
		var sh: float = float(payload.get("shake", 0.0))
		if sh > 0.0:
			_player.call("add_screen_shake", sh)
	elif twist_kind == "save_cp":
		var cp_pos: Vector3 = payload.get("pos", _player.global_position) as Vector3
		_campaign.call("save_checkpoint_here", cp_pos, float(_player.get("current_hp")), float(_player.get("current_armor")))
	elif twist_kind == "spawn_wave":
		var e_var: Variant = payload.get("enemies", [])
		if e_var is Array:
			_spawn_enemy_list(e_var as Array)
		_sync_enemy_count()
	elif twist_kind == "start_hold_waves":
		_hold_wave_active = true
		_hold_wave_interval = maxf(4.0, float(payload.get("interval", 7.0)))
		_hold_wave_timer = 2.5
		_hold_wave_count = 0
		_hold_wave_spawns.clear()
		var sp_var: Variant = payload.get("spawns", [])
		if sp_var is Array:
			for s: Variant in (sp_var as Array):
				if s is Dictionary:
					_hold_wave_spawns.append((s as Dictionary).duplicate(true))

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
	_hold_wave_active = false
	_campaign.call("trigger_mission_failed", "fail_kia")

func _on_objective_updated(obj_text: String, progress_01: float, enemies_left: int, stealth_intact: bool) -> void:
	_hud.call("set_objective_status", obj_text, progress_01, enemies_left, stealth_intact)

func _on_radio_shown(sender: String, text_msg: String) -> void:
	_hud.call("show_radio_message", sender, text_msg)

func _on_radio_cleared() -> void:
	_hud.call("clear_radio_message")

func _on_mission_completed(summary: Dictionary) -> void:
	_hold_wave_active = false
	_laser_lockers.clear()
	_hud.call("set_laser_warning", false)
	SaveManager.mark_mission_completed(_mission_id, summary)
	var unlock_z: int = int(_mission_data.get("unlocks_zone", 0))
	if unlock_z > 0:
		SaveManager.unlock_up_to_zone(unlock_z)
	if bool(_mission_data.get("campaign_finale", false)):
		_campaign.call("queue_radio", "HQ", Localization.t("z10_finale_radio"), 5.5)
	var next_id: String = MissionDatabase.get_next_playable_mission_id(_mission_id)
	_hud.call("set_has_next_mission", not next_id.is_empty())
	_player.call("set_paused", true)
	_hud.call("show_result_overlay", true, summary)

func _on_mission_failed(_reason_key: String) -> void:
	_hold_wave_active = false
	_laser_lockers.clear()
	_hud.call("set_laser_warning", false)
	_player.call("set_paused", true)
	_hud.call("show_result_overlay", false, {})

func _on_next_mission() -> void:
	var next_id: String = MissionDatabase.get_next_playable_mission_id(_mission_id)
	if not next_id.is_empty():
		MissionDatabase.selected_mission_id = next_id
		get_tree().change_scene_to_file("res://scenes/mission_runner.tscn")
	else:
		_on_return_campaign_select()

func _on_nvg_changed(active: bool) -> void:
	if _weather != null:
		_weather.call("set_nvg_override", active)

func _on_toggle_time() -> void:
	if _weather == null:
		return
	var is_d: bool = bool(_weather.call("is_dark_weather"))
	_weather.call("apply_weather", "morning_fog" if is_d else "night_rain")
	_hud.call("set_night_state", not is_d)

func _on_return_campaign_select() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/campaign_select.tscn")
