extends Node

# Autoload asas — Operasi Daulat (Fasa 1B)
# Menyimpan pemalar projek, struktur kempen 10 Zon x 7 Misi, serta maklumat peranti & versi.

const APP_NAME: String = "OPERASI DAULAT"
const PHASE_TAG: String = "FASA 1B"
const REPO_SLUG: String = "MuzRC/Operasi_Daulat"
const VERSION_JSON_URL: String = "https://raw.githubusercontent.com/MuzRC/Operasi_Daulat/main/version.json"

# Bahasa yang disokong (dwi-bahasa aktif mulai Fasa 1B)
const DEFAULT_LANGUAGE: String = "ms"
const SUPPORTED_LANGUAGES: Array[String] = ["ms", "en"]

# Struktur Kempen (tanpa had masa 72 jam): 10 Zon x 7 Misi = 70 Misi + Mod Last Stand
const TOTAL_ZONES: int = 10
const STORY_MISSIONS_PER_ZONE: int = 4
const CONTRACT_MISSIONS_PER_ZONE: int = 3
const MISSIONS_PER_ZONE: int = STORY_MISSIONS_PER_ZONE + CONTRACT_MISSIONS_PER_ZONE
const TOTAL_HANDCRAFTED_MISSIONS: int = TOTAL_ZONES * MISSIONS_PER_ZONE

# Rekod status pelaksanaan modul utama untuk paparan diagnostik
const MODULE_STATUS: Dictionary = {
	"ci_cd": "Aktif (Fasa 1A)",
	"settings_save": "Aktif (Fasa 1B)",
	"bilingual": "Aktif BM/EN (Fasa 1B)",
	"version_checker": "Aktif Semakan Atas Talian (Fasa 1B)",
	"updater_native": "Dirancang (Fasa 2 — DownloadManager + Auto-Install)",
	"fps_engine": "Dirancang (Fasa 3A & 3B)",
	"world_ai": "Dirancang (Fasa 4A & 4B)",
	"armory_audio": "Dirancang (Fasa 5)",
	"campaign_zones": "Rangka Data Siap (Fasa 1B) / Peta & Misi (Fasa 6A–8B)",
	"last_stand": "Dirancang (Fasa 8B)"
}

func get_app_version() -> String:
	var ver_variant: Variant = ProjectSettings.get_setting("application/config/version", "1.0.0")
	return str(ver_variant)

func get_local_version_code() -> int:
	# Selari formula CI/CD build-apk.yml: MAJOR=1, MINOR=TOTAL/100, PATCH=TOTAL%100
	var ver_str: String = get_app_version().strip_edges()
	if ver_str.begins_with("v"):
		ver_str = ver_str.substr(1)
	var parts: PackedStringArray = ver_str.split(".")
	if parts.size() >= 3:
		var maj: int = int(parts[0])
		var min_v: int = int(parts[1])
		var pat: int = int(parts[2])
		if maj == 1:
			var derived: int = (min_v * 100) + pat
			if derived > 0:
				return derived
	# Sandaran baca res://version.json jika format versi berubah
	if FileAccess.file_exists("res://version.json"):
		var f: FileAccess = FileAccess.open("res://version.json", FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				var d: Dictionary = parsed as Dictionary
				return int(d.get("apkVersionCode", d.get("versionCode", 0)))
	return 0

func get_renderer_name() -> String:
	var renderer_variant: Variant = ProjectSettings.get_setting("rendering/renderer/rendering_method", "gl_compatibility")
	return str(renderer_variant)

func get_runtime_summary() -> String:
	var os_name: String = OS.get_name()
	var model_name: String = OS.get_model_name()
	if model_name.is_empty():
		model_name = "Tidak dinyatakan"
	var screen_sz: Vector2i = DisplayServer.screen_get_size()
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	var weapon_count: int = WeaponDatabase.get_weapon_count()
	var mission_counts: Dictionary = MissionDatabase.get_mission_counts()
	var patch_ver: int = SaveManager.get_installed_patch_version()
	return (
		"Versi App       : v%s (Build %d | %s)\n" % [get_app_version(), get_local_version_code(), PHASE_TAG]
		+ "Patch Tempatan  : %d\n" % patch_ver
		+ "Repositori      : %s\n" % REPO_SLUG
		+ "Sistem Operasi  : %s\n" % os_name
		+ "Model Peranti   : %s\n" % model_name
		+ "Skrin Fizikal   : %d x %d px\n" % [screen_sz.x, screen_sz.y]
		+ "Viewport Semasa : %d x %d px\n" % [int(vp_sz.x), int(vp_sz.y)]
		+ "Renderer        : %s\n" % get_renderer_name()
		+ "Rangka Senjata  : %d jenis (Armory Fasa 5)\n" % weapon_count
		+ "Rangka Kempen   : %d Zon x %d Misi (%d Cerita + %d Kontrak)" % [
			int(mission_counts.get("zones", TOTAL_ZONES)),
			MISSIONS_PER_ZONE,
			int(mission_counts.get("story", 0)),
			int(mission_counts.get("contract", 0))
		]
	)
