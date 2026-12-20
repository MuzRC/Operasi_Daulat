extends Node

# Autoload Pengurus Audio & Haptics — Operasi Daulat (Fasa 1B Stub)
# Membina bus audio SFX, Music & Radio secara dinamik supaya slider Tetapan terus berfungsi.
# Kesan bunyi prosedural senjata/tapak kaki/radio akan ditambah pada Fasa 5.

const BUS_MASTER: String = "Master"
const BUS_SFX: String = "SFX"
const BUS_MUSIC: String = "Music"
const BUS_RADIO: String = "Radio"

func _ready() -> void:
	_ensure_bus(BUS_SFX, BUS_MASTER)
	_ensure_bus(BUS_MUSIC, BUS_MASTER)
	_ensure_bus(BUS_RADIO, BUS_MASTER)
	apply_volumes()

func _ensure_bus(bus_name: String, send_to: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	var idx: int = AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send_to)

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

func play_ui_click() -> void:
	# Placeholder Fasa 1B: getaran ringan untuk maklum balas sentuhan (audio ditambah di Fasa 5)
	trigger_haptic(14)
