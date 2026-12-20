extends Node

# Autoload Pengurus Audio Prosedural, Muzik Taktikal & Haptics — Operasi Daulat (Fasa 5)
# Menjana bunyi AudioStreamWAV 16-bit mono secara prosedural (cache lazy) tanpa aset luar
# supaya saiz APK kekal kecil dan setiap slider Tetapan (Master/SFX/Music/Radio) berfungsi langsung.

const BUS_MASTER: String = "Master"
const BUS_SFX: String = "SFX"
const BUS_MUSIC: String = "Music"
const BUS_RADIO: String = "Radio"

const SAMPLE_RATE: int = 22050
const SFX_POOL_SIZE: int = 12

var _sfx_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _radio_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _is_headless: bool = false

func _ready() -> void:
	_rng.randomize()
	_is_headless = (DisplayServer.get_name() == "headless")
	_ensure_bus(BUS_SFX, BUS_MASTER)
	_ensure_bus(BUS_MUSIC, BUS_MASTER)
	_ensure_bus(BUS_RADIO, BUS_MASTER)
	_setup_players()
	apply_volumes()

func _ensure_bus(bus_name: String, send_to: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	var idx: int = AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send_to)

func _setup_players() -> void:
	_sfx_pool.clear()
	for _i: int in range(SFX_POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = BUS_SFX
		add_child(p)
		_sfx_pool.append(p)

	_radio_player = AudioStreamPlayer.new()
	_radio_player.bus = BUS_RADIO
	add_child(_radio_player)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = BUS_MUSIC
	add_child(_music_player)

func apply_volumes() -> void:
	_set_bus_linear(BUS_MASTER, SaveManager.get_setting_float("vol_master", 0.85))
	_set_bus_linear(BUS_SFX, SaveManager.get_setting_float("vol_sfx", 0.90))
	_set_bus_linear(BUS_MUSIC, SaveManager.get_setting_float("vol_music", 0.60))
	_set_bus_linear(BUS_RADIO, SaveManager.get_setting_float("vol_radio", 0.85))

func _set_bus_linear(bus_name: String, level: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped: float = clampf(level, 0.0, 1.0)
	var muted: bool = clamped <= 0.005
	AudioServer.set_bus_mute(idx, muted)
	if not muted:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clamped))

func trigger_haptic(duration_ms: int = 22) -> void:
	if not SaveManager.get_setting_bool("haptics_enabled", true):
		return
	if OS.get_name() == "Android":
		Input.vibrate_handheld(duration_ms)

func start_menu_ambient() -> void:
	if _is_headless or _music_player == null:
		return
	if _music_player.playing:
		return
	var stream: AudioStreamWAV = _get_or_build("ambient_tactical")
	if stream != null:
		_music_player.stream = stream
		_music_player.volume_db = -14.0
		_music_player.play()

func stop_ambient() -> void:
	if _music_player != null and _music_player.playing:
		_music_player.stop()

# ==============================================================================
# API BUNYI AWAM (UI, Senjata, Pergerakan, Letupan, Radio & Misi)
# ==============================================================================
func play_ui_click() -> void:
	trigger_haptic(12)
	_play_sfx("ui_click", -8.0, _rng.randf_range(0.96, 1.04))

func play_ui_confirm() -> void:
	trigger_haptic(18)
	_play_sfx("ui_confirm", -6.0, 1.0)

func play_ui_error() -> void:
	trigger_haptic(34)
	_play_sfx("ui_error", -6.0, 1.0)

func play_purchase() -> void:
	trigger_haptic(28)
	_play_sfx("purchase", -4.5, 1.0)

func play_weapon_shot(category: String, suppressed: bool = false, vol_db: float = -2.0) -> void:
	var key: String = "shot_%s%s" % [category, "_sup" if suppressed else ""]
	if not _has_recipe(key):
		key = "shot_assault_rifle%s" % ["_sup" if suppressed else ""]
	_play_sfx(key, vol_db, _rng.randf_range(0.94, 1.06))

func play_distant_shot(category: String, dist_m: float) -> void:
	if dist_m > 75.0:
		return
	var atten_db: float = clampf(-5.0 - (dist_m * 0.28), -26.0, -5.0)
	play_weapon_shot(category, false, atten_db)

func play_empty_click() -> void:
	_play_sfx("empty_click", -7.0, _rng.randf_range(0.95, 1.05))

func play_reload(stage: int = 0) -> void:
	if stage == 1:
		_play_sfx("reload_in", -6.0, 1.0)
	elif stage == 2:
		_play_sfx("reload_bolt", -5.5, 1.0)
	else:
		_play_sfx("reload_out", -6.5, 1.0)

func play_hit_marker(is_headshot: bool, is_kill: bool) -> void:
	if is_kill:
		_play_sfx("hit_kill", -3.0, 1.0)
	elif is_headshot:
		_play_sfx("hit_head", -4.0, 1.0)
	else:
		_play_sfx("hit_body", -7.5, _rng.randf_range(0.96, 1.06))

func play_footstep(is_sprint: bool, is_crouch: bool) -> void:
	var db: float = -19.0 if is_crouch else (-11.0 if is_sprint else -14.5)
	var pitch: float = _rng.randf_range(0.86, 1.12)
	_play_sfx("footstep", db, pitch)

func play_toggle_gear(is_on: bool) -> void:
	_play_sfx("gear_on" if is_on else "gear_off", -6.5, 1.0)

func play_nvg_toggle(is_on: bool) -> void:
	_play_sfx("nvg_on" if is_on else "nvg_off", -6.0, 1.0)

func play_throw() -> void:
	_play_sfx("throw_whoosh", -6.5, _rng.randf_range(0.95, 1.05))

func play_bounce() -> void:
	_play_sfx("grenade_bounce", -8.5, _rng.randf_range(0.92, 1.12))

func play_explosion() -> void:
	_play_sfx("explosion", 0.0, _rng.randf_range(0.90, 1.05))

func play_smoke_hiss() -> void:
	_play_sfx("smoke_hiss", -6.5, _rng.randf_range(0.94, 1.06))

func play_flashbang() -> void:
	_play_sfx("flashbang", -1.5, 1.0)

func play_crate_break() -> void:
	_play_sfx("crate_break", -5.0, _rng.randf_range(0.90, 1.10))

func play_pickup() -> void:
	_play_sfx("pickup", -5.0, 1.0)

func play_radio_chirp() -> void:
	if _is_headless or _radio_player == null:
		return
	var stream: AudioStreamWAV = _get_or_build("radio_chirp")
	if stream != null:
		_radio_player.stream = stream
		_radio_player.volume_db = -5.5
		_radio_player.play()

func play_objective_done() -> void:
	_play_sfx("obj_done", -4.0, 1.0)

func play_mission_victory() -> void:
	_play_sfx("mission_win", -3.0, 1.0)

func play_mission_failed() -> void:
	_play_sfx("mission_fail", -3.5, 1.0)

# ==============================================================================
# POOL PLAYBACK & CACHE WAV PROSEDURAL
# ==============================================================================
func _play_sfx(key: String, vol_db: float, pitch_scale: float) -> void:
	if _is_headless or _sfx_pool.is_empty():
		return
	var stream: AudioStreamWAV = _get_or_build(key)
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _sfx_pool.size()
	player.stream = stream
	player.volume_db = vol_db
	player.pitch_scale = pitch_scale
	player.play()

func _has_recipe(key: String) -> bool:
	return key in [
		"shot_sidearm", "shot_sidearm_sup",
		"shot_assault_rifle", "shot_assault_rifle_sup",
		"shot_smg", "shot_smg_sup",
		"shot_shotgun", "shot_shotgun_sup",
		"shot_dmr", "shot_dmr_sup",
		"shot_battle_rifle", "shot_battle_rifle_sup"
	]

func _get_or_build(key: String) -> AudioStreamWAV:
	if _sfx_cache.has(key):
		return _sfx_cache[key] as AudioStreamWAV
	var wav: AudioStreamWAV = _synthesize(key)
	if wav != null:
		_sfx_cache[key] = wav
	return wav

func _synthesize(key: String) -> AudioStreamWAV:
	if key == "ui_click":
		return _build_tone_sweep(0.045, 920.0, 460.0, 0.35, 0.12)
	elif key == "ui_confirm":
		return _build_dual_tone(0.14, 580.0, 880.0, 0.40)
	elif key == "ui_error":
		return _build_dual_tone(0.18, 220.0, 155.0, 0.45)
	elif key == "purchase":
		return _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5]), 0.06, 0.38)
	elif key == "empty_click":
		return _build_tone_sweep(0.032, 1650.0, 720.0, 0.30, 0.20)
	elif key == "reload_out":
		return _build_noise_burst(0.085, 0.35, 0.42, 320.0, 140.0)
	elif key == "reload_in":
		return _build_tone_sweep(0.09, 280.0, 520.0, 0.38, 0.25)
	elif key == "reload_bolt":
		return _build_dual_tone(0.11, 760.0, 1180.0, 0.36)
	elif key == "hit_body":
		return _build_tone_sweep(0.05, 1380.0, 620.0, 0.32, 0.25)
	elif key == "hit_head":
		return _build_dual_tone(0.12, 1560.0, 2280.0, 0.45)
	elif key == "hit_kill":
		return _build_gunshot(0.15, 320.0, 65.0, 0.45, 0.50, 0.45)
	elif key == "footstep":
		return _build_gunshot(0.08, 125.0, 48.0, 0.35, 0.22, 0.72)
	elif key == "gear_on":
		return _build_tone_sweep(0.055, 1100.0, 1480.0, 0.30, 0.12)
	elif key == "gear_off":
		return _build_tone_sweep(0.055, 1100.0, 680.0, 0.30, 0.12)
	elif key == "nvg_on":
		return _build_tone_sweep(0.28, 420.0, 2400.0, 0.32, 0.05)
	elif key == "nvg_off":
		return _build_tone_sweep(0.18, 1800.0, 320.0, 0.28, 0.05)
	elif key == "throw_whoosh":
		return _build_noise_burst(0.18, 0.42, 0.65, 620.0, 220.0)
	elif key == "grenade_bounce":
		return _build_tone_sweep(0.065, 980.0, 520.0, 0.36, 0.35)
	elif key == "explosion":
		return _build_gunshot(0.75, 130.0, 26.0, 0.92, 0.95, 0.85)
	elif key == "smoke_hiss":
		return _build_noise_burst(0.68, 0.38, 0.92, 180.0, 180.0)
	elif key == "flashbang":
		return _build_flashbang()
	elif key == "crate_break":
		return _build_gunshot(0.22, 240.0, 82.0, 0.65, 0.62, 0.48)
	elif key == "pickup":
		return _build_arpeggio(PackedFloat32Array([660.0, 880.0, 1175.0]), 0.055, 0.36)
	elif key == "radio_chirp":
		return _build_radio_chirp()
	elif key == "obj_done":
		return _build_arpeggio(PackedFloat32Array([587.33, 739.99, 880.0]), 0.08, 0.42)
	elif key == "mission_win":
		return _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5]), 0.11, 0.48)
	elif key == "mission_fail":
		return _build_arpeggio(PackedFloat32Array([311.13, 277.18, 220.0]), 0.16, 0.46)
	elif key == "ambient_tactical":
		return _build_ambient_loop()
	# Tembakan 6 kategori senjata (normal & suppressed)
	elif key == "shot_sidearm":
		return _build_gunshot(0.14, 240.0, 62.0, 0.72, 0.68, 0.42)
	elif key == "shot_sidearm_sup":
		return _build_gunshot(0.09, 190.0, 75.0, 0.40, 0.30, 0.70)
	elif key == "shot_smg":
		return _build_gunshot(0.11, 290.0, 85.0, 0.68, 0.64, 0.38)
	elif key == "shot_smg_sup":
		return _build_gunshot(0.075, 220.0, 95.0, 0.38, 0.28, 0.72)
	elif key == "shot_shotgun":
		return _build_gunshot(0.32, 155.0, 34.0, 0.92, 0.90, 0.62)
	elif key == "shot_shotgun_sup":
		return _build_gunshot(0.20, 130.0, 42.0, 0.56, 0.48, 0.78)
	elif key == "shot_dmr":
		return _build_gunshot(0.28, 190.0, 44.0, 0.90, 0.85, 0.52)
	elif key == "shot_dmr_sup":
		return _build_gunshot(0.15, 165.0, 56.0, 0.48, 0.38, 0.76)
	elif key == "shot_battle_rifle":
		return _build_gunshot(0.24, 175.0, 46.0, 0.88, 0.82, 0.50)
	elif key == "shot_battle_rifle_sup":
		return _build_gunshot(0.14, 155.0, 58.0, 0.46, 0.36, 0.75)
	elif key == "shot_assault_rifle_sup":
		return _build_gunshot(0.11, 180.0, 68.0, 0.42, 0.32, 0.74)
	return _build_gunshot(0.17, 210.0, 52.0, 0.80, 0.74, 0.46)

func _make_wav(samples: PackedByteArray, looped: bool = false) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(samples.size() / 2)
	return wav

func _build_gunshot(dur: float, f_start: float, f_end: float, amp: float, noise_mix: float, lp_amount: float) -> AudioStreamWAV:
	var count: int = maxi(64, int(dur * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	var prev_n: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env_tone: float = pow(1.0 - t, 2.8)
		var env_noise: float = pow(1.0 - t, 2.0)
		var freq: float = lerpf(f_start, f_end, pow(t, 0.45))
		phase += TAU * freq / float(SAMPLE_RATE)
		var tone: float = sin(phase) * env_tone
		var raw_n: float = _rng.randf_range(-1.0, 1.0)
		prev_n = lerpf(raw_n, prev_n, lp_amount)
		var val: float = (tone * (1.0 - noise_mix * 0.45) + prev_n * noise_mix * env_noise) * amp
		# Soft clip supaya rasa tembak padat tanpa pecah bunyi
		var drv: float = val * 1.45
		val = clampf(drv / (1.0 + absf(drv)), -1.0, 1.0)
		data.encode_s16(i * 2, clampi(int(val * 32000.0), -32767, 32767))
	return _make_wav(data)

func _build_tone_sweep(dur: float, f_start: float, f_end: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var count: int = maxi(64, int(dur * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = (1.0 - t) * minf(1.0, t * 18.0)
		var freq: float = lerpf(f_start, f_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var sig: float = (sin(phase) * (1.0 - noise_mix) + _rng.randf_range(-1.0, 1.0) * noise_mix) * env * amp
		data.encode_s16(i * 2, clampi(int(sig * 32000.0), -32767, 32767))
	return _make_wav(data)

func _build_dual_tone(dur: float, f1: float, f2: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(64, int(dur * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var half: int = int(count / 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = f1 if i < half else f2
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.6) * minf(1.0, float(i) / 40.0)
		var sig: float = sin(phase) * env * amp
		data.encode_s16(i * 2, clampi(int(sig * 32000.0), -32767, 32767))
	return _make_wav(data)

func _build_arpeggio(notes: PackedFloat32Array, note_dur: float, amp: float) -> AudioStreamWAV:
	var per_note: int = maxi(64, int(note_dur * float(SAMPLE_RATE)))
	var count: int = per_note * notes.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for n_idx: int in range(notes.size()):
		var freq: float = notes[n_idx]
		for j: int in range(per_note):
			var lt: float = float(j) / float(per_note)
			var env: float = (1.0 - lt * 0.72) * minf(1.0, lt * 16.0)
			phase += TAU * freq / float(SAMPLE_RATE)
			var sig: float = sin(phase) * env * amp
			var idx: int = n_idx * per_note + j
			data.encode_s16(idx * 2, clampi(int(sig * 32000.0), -32767, 32767))
	return _make_wav(data)

func _build_noise_burst(dur: float, amp: float, lp_amount: float, f1: float, f2: float) -> AudioStreamWAV:
	var count: int = maxi(64, int(dur * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var prev_n: float = 0.0
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = sin(t * PI)
		var raw_n: float = _rng.randf_range(-1.0, 1.0)
		prev_n = lerpf(raw_n, prev_n, lp_amount)
		phase += TAU * lerpf(f1, f2, t) / float(SAMPLE_RATE)
		var sig: float = (prev_n * 0.8 + sin(phase) * 0.2) * env * amp
		data.encode_s16(i * 2, clampi(int(sig * 32000.0), -32767, 32767))
	return _make_wav(data)

func _build_flashbang() -> AudioStreamWAV:
	var count: int = int(0.82 * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var bang: float = _rng.randf_range(-1.0, 1.0) * pow(maxf(0.0, 1.0 - t * 4.5), 2.0) * 0.78
		phase += TAU * 2850.0 / float(SAMPLE_RATE)
		# Nada dering lembut sahaja supaya tidak sakit telinga
		var ring: float = sin(phase) * (1.0 - t) * minf(1.0, t * 8.0) * 0.14
		var sig: float = clampf(bang + ring, -1.0, 1.0)
		data.encode_s16(i * 2, clampi(int(sig * 32000.0), -32767, 32767))
	return _make_wav(data)

func _build_radio_chirp() -> AudioStreamWAV:
	var count: int = int(0.16 * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var beep: float = 0.0
		if t < 0.38 or t > 0.56:
			phase += TAU * (1920.0 if t < 0.38 else 1480.0) / float(SAMPLE_RATE)
			beep = sin(phase) * 0.30
		var static_n: float = _rng.randf_range(-1.0, 1.0) * 0.12
		data.encode_s16(i * 2, clampi(int((beep + static_n) * 32000.0), -32767, 32767))
	return _make_wav(data)

func _build_ambient_loop() -> AudioStreamWAV:
	var dur: float = 4.0
	var count: int = int(dur * float(SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in range(count):
		var sec: float = float(i) / float(SAMPLE_RATE)
		# Dron rendah taktikal yang mulus untuk gelung 4 saat
		var w1: float = sin(TAU * 55.0 * sec) * 0.22
		var w2: float = sin(TAU * 82.5 * sec) * 0.10
		var pulse: float = 0.65 + 0.35 * sin(TAU * 0.5 * sec)
		var sig: float = (w1 + w2) * pulse
		data.encode_s16(i * 2, clampi(int(sig * 32000.0), -32767, 32767))
	return _make_wav(data, true)
