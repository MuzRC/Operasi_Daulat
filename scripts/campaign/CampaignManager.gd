extends Node

# Pengurus Kempen & Alur Misi — Operasi Daulat (Fasa 4B)
# Menyokong 7 jenis objektif (+ eliminate_vip), kejadian mengejut (mid-mission twist),
# barisan dialog radio bermasa, status stealth/penggera, checkpoint & pengiraan ganjaran.

signal objective_updated(obj_text: String, progress_01: float, enemies_left: int, stealth_intact: bool)
signal radio_message_shown(sender: String, text_msg: String)
signal radio_cleared
signal twist_triggered(twist_kind: String, payload: Dictionary)
signal checkpoint_saved(step_idx: int, spawn_pos: Vector3)
signal mission_completed(summary: Dictionary)
signal mission_failed(reason_key: String)

var _mission_id: String = ""
var _steps: Array[Dictionary] = []
var _current_step_idx: int = -1
var _step_kills: int = 0
var _total_kills: int = 0
var _total_headshots: int = 0
var _enemies_alive: int = 0
var _stealth_intact: bool = true
var _alarm_triggered: bool = false
var _mission_active: bool = false
var _mission_elapsed: float = 0.0
var _wave_timer: float = 0.0
var _obj_progress: float = 0.0
var _is_sandbox_run: bool = true
var _training_reward_ratio: float = 0.0
var _bonus_credits: int = 0
var _bonus_xp: int = 0
var _stealth_bonus_extra: int = 0

# Rekod Checkpoint
var _checkpoint_step_idx: int = 0
var _checkpoint_spawn: Vector3 = Vector3(0.0, 0.15, 22.0)
var _checkpoint_hp: float = 100.0
var _checkpoint_armor: float = 50.0

# Giliran Radio
var _radio_queue: Array[Dictionary] = []
var _radio_timer: float = 0.0

func _process(delta: float) -> void:
	if _radio_timer > 0.0:
		_radio_timer -= delta
		if _radio_timer <= 0.0:
			_advance_radio()
	elif not _radio_queue.is_empty():
		_advance_radio()

	if not _mission_active:
		return
	_mission_elapsed += delta
	var step: Dictionary = get_current_step()
	if str(step.get("kind", "")) == "defend_wave":
		var dur: float = maxf(1.0, float(step.get("duration", 20.0)))
		_wave_timer += delta
		_obj_progress = clampf(_wave_timer / dur, 0.0, 1.0)
		_emit_objective_state()
		if _wave_timer >= dur:
			complete_current_step()

func set_mission_bonuses(b_credits: int, b_xp: int, b_stealth: int) -> void:
	_bonus_credits = maxi(0, b_credits)
	_bonus_xp = maxi(0, b_xp)
	_stealth_bonus_extra = maxi(0, b_stealth)

func start_mission(mission_id: String, steps: Array[Dictionary], initial_spawn: Vector3, sandbox_run: bool = false, training_reward_ratio: float = 0.0) -> void:
	_mission_id = mission_id
	_steps = steps.duplicate(true)
	_current_step_idx = -1
	_step_kills = 0
	_total_kills = 0
	_total_headshots = 0
	_enemies_alive = 0
	_stealth_intact = true
	_alarm_triggered = false
	_mission_elapsed = 0.0
	_wave_timer = 0.0
	_obj_progress = 0.0
	_mission_active = true
	_is_sandbox_run = sandbox_run
	_training_reward_ratio = clampf(training_reward_ratio, 0.0, 1.0)
	_radio_queue.clear()
	_radio_timer = 0.0
	_checkpoint_step_idx = 0
	_checkpoint_spawn = initial_spawn
	_checkpoint_hp = 100.0
	_checkpoint_armor = 50.0
	_advance_step()

func jump_to_checkpoint() -> Dictionary:
	_mission_active = true
	_step_kills = 0
	_wave_timer = 0.0
	_obj_progress = 0.0
	_current_step_idx = clampi(_checkpoint_step_idx, 0, maxi(0, _steps.size() - 1))
	_emit_objective_state()
	return {
		"step_idx": _current_step_idx,
		"spawn_pos": _checkpoint_spawn,
		"hp": _checkpoint_hp,
		"armor": _checkpoint_armor
	}

func get_current_step() -> Dictionary:
	if _current_step_idx < 0 or _current_step_idx >= _steps.size():
		return {}
	return _steps[_current_step_idx]

func get_current_step_index() -> int:
	return _current_step_idx

func is_mission_active() -> bool:
	return _mission_active

func is_stealth_intact() -> bool:
	return _stealth_intact

func set_enemies_alive(count: int) -> void:
	_enemies_alive = maxi(0, count)
	_emit_objective_state()

func register_enemy_kill(is_headshot: bool, is_vip: bool = false) -> void:
	if not _mission_active:
		return
	_total_kills += 1
	_step_kills += 1
	if is_headshot:
		_total_headshots += 1
	_enemies_alive = maxi(0, _enemies_alive - 1)
	var step: Dictionary = get_current_step()
	var kind: String = str(step.get("kind", ""))
	if kind == "eliminate_all" or kind == "sniper_overwatch":
		var req: int = maxi(1, int(step.get("required_kills", 1)))
		_obj_progress = clampf(float(_step_kills) / float(req), 0.0, 1.0)
		_emit_objective_state()
		if _step_kills >= req:
			complete_current_step()
	elif kind == "eliminate_vip" and is_vip:
		_obj_progress = 1.0
		_emit_objective_state()
		complete_current_step()
	else:
		_emit_objective_state()

func register_alarm_triggered() -> void:
	if _alarm_triggered:
		return
	_alarm_triggered = true
	_stealth_intact = false
	queue_radio("UNIT ALPHA", Localization.t("radio_alarm_blown"), 3.6)
	_emit_objective_state()

func register_objective_progress(obj_id: String, prog_01: float) -> void:
	var step: Dictionary = get_current_step()
	if str(step.get("target_obj_id", "")) == obj_id:
		_obj_progress = clampf(prog_01, 0.0, 1.0)
		_emit_objective_state()

func register_objective_completed(obj_id: String) -> void:
	if not _mission_active:
		return
	var step: Dictionary = get_current_step()
	if str(step.get("target_obj_id", "")) == obj_id:
		_obj_progress = 1.0
		complete_current_step()

func save_checkpoint_here(spawn_pos: Vector3, hp_val: float, armor_val: float) -> void:
	_checkpoint_step_idx = maxi(0, _current_step_idx)
	_checkpoint_spawn = spawn_pos
	_checkpoint_hp = hp_val
	_checkpoint_armor = armor_val
	checkpoint_saved.emit(_checkpoint_step_idx, spawn_pos)

func complete_current_step() -> void:
	var finished_step: Dictionary = get_current_step()
	var twist_var: Variant = finished_step.get("on_complete_twist", {})
	if twist_var is Dictionary and not (twist_var as Dictionary).is_empty():
		var tw: Dictionary = twist_var as Dictionary
		twist_triggered.emit(str(tw.get("kind", "")), tw)
	_advance_step()

func _advance_step() -> void:
	_current_step_idx += 1
	_step_kills = 0
	_wave_timer = 0.0
	_obj_progress = 0.0
	if _current_step_idx >= _steps.size():
		_finish_mission_success()
		return
	var step: Dictionary = _steps[_current_step_idx]
	var radio_key: String = str(step.get("radio_key", ""))
	var sender_txt: String = str(step.get("radio_sender", "HQ"))
	if not radio_key.is_empty():
		queue_radio(sender_txt, Localization.t(radio_key), float(step.get("radio_dur", 4.5)))
	var enter_tw_var: Variant = step.get("on_enter_twist", {})
	if enter_tw_var is Dictionary and not (enter_tw_var as Dictionary).is_empty():
		var etw: Dictionary = enter_tw_var as Dictionary
		twist_triggered.emit(str(etw.get("kind", "")), etw)
	elif enter_tw_var is Array:
		for item_v: Variant in (enter_tw_var as Array):
			if item_v is Dictionary and not (item_v as Dictionary).is_empty():
				var it_d: Dictionary = item_v as Dictionary
				twist_triggered.emit(str(it_d.get("kind", "")), it_d)
	_emit_objective_state()

func trigger_mission_failed(reason_key: String = "fail_kia") -> void:
	if not _mission_active:
		return
	_mission_active = false
	AudioManager.play_mission_failed()
	mission_failed.emit(reason_key)

func queue_radio(sender: String, msg: String, duration: float = 4.2) -> void:
	_radio_queue.append({"sender": sender, "msg": msg, "dur": maxf(2.0, duration)})
	if _radio_timer <= 0.0:
		_advance_radio()

func _advance_radio() -> void:
	if _radio_queue.is_empty():
		_radio_timer = 0.0
		radio_cleared.emit()
		return
	var entry: Dictionary = _radio_queue.pop_front() as Dictionary
	_radio_timer = float(entry["dur"])
	AudioManager.play_radio_chirp()
	radio_message_shown.emit(str(entry["sender"]), str(entry["msg"]))

func _finish_mission_success() -> void:
	_mission_active = false
	var base_credits: int = 350
	var kill_bonus: int = _total_kills * 35
	var hs_bonus: int = _total_headshots * 25
	var stealth_bonus: int = (200 + _stealth_bonus_extra) if _stealth_intact else 0
	var total_credits: int = base_credits + _bonus_credits + kill_bonus + hs_bonus + stealth_bonus
	var total_xp: int = 220 + _bonus_xp + _total_kills * 20

	if not _is_sandbox_run and not _mission_id.is_empty():
		SaveManager.add_credits(total_credits)
		SaveManager.add_xp(total_xp)
	elif _training_reward_ratio > 0.0:
		total_credits = int(round(float(total_credits) * _training_reward_ratio))
		total_xp = int(round(float(total_xp) * _training_reward_ratio))
		SaveManager.add_credits(total_credits)
		SaveManager.add_xp(total_xp)
	AudioManager.play_mission_victory()

	var summary: Dictionary = {
		"mission_id": _mission_id,
		"kills": _total_kills,
		"headshots": _total_headshots,
		"elapsed_sec": int(round(_mission_elapsed)),
		"stealth_intact": _stealth_intact,
		"credits": total_credits,
		"xp": total_xp
	}
	mission_completed.emit(summary)

func _emit_objective_state() -> void:
	var step: Dictionary = get_current_step()
	if step.is_empty():
		return
	var lbl_key: String = str(step.get("label_key", "obj_eliminate"))
	var txt: String = Localization.t(lbl_key)
	if str(step.get("kind", "")) == "eliminate_all" or str(step.get("kind", "")) == "sniper_overwatch":
		var req: int = int(step.get("required_kills", 1))
		txt = "%s (%d/%d)" % [txt, _step_kills, req]
	objective_updated.emit(txt, _obj_progress, _enemies_alive, _stealth_intact)
