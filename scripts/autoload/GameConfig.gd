extends Node

# Autoload asas — Operasi Daulat (Fasa 2)
# Menyimpan pemalar projek, struktur kempen 10 Zon x 7 Misi, pemuatan awal .pck patch,
# serta maklumat peranti & versi.

const APP_NAME: String = "OPERASI DAULAT"
const PHASE_TAG: String = "V1.0 FINAL (8B)"
const REPO_SLUG: String = "MuzRC/Operasi_Daulat"
const VERSION_JSON_URL: String = "https://raw.githubusercontent.com/MuzRC/Operasi_Daulat/main/version.json"
const ACTIVE_PATCH_META_PATH: String = "user://active_patch.json"

# Bahasa yang disokong (dwi-bahasa aktif)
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
	"ci_cd": "Aktif + Gradle Android Overlay (Fasa 2)",
	"settings_save": "Aktif (Fasa 1B)",
	"bilingual": "Aktif BM/EN (Fasa 1B)",
	"updater_native": "Aktif — DownloadManager skrin off, FileProvider & Auto-Install (Fasa 2)",
	"pck_loader": "Aktif — Pemuat Patch .pck + Pembersihan Auto (Fasa 2)",
	"fps_engine": "Lengkap — PlayerController, TouchHUD, 6 Senjata Low-Poly, Aksesori & Alat Taktikal (Fasa 3B)",
	"world_ai": "Lengkap — MapBuilder, 12 Cuaca, 5 Peranan AI Musuh & CampaignManager (Fasa 4B)",
	"armory_audio": "Aktif — Armory 3D, Upgrade/Aksesori, Audio Prosedural & VFX Gunfeel (Fasa 5)",
	"campaign_zones": "LENGKAP — 10 Zon x 7 Misi (70 Misi Handcrafted, 10 Peta Biome Berbeza)",
	"last_stand": "Aktif — Gelombang Bertahan & Rekod Terbaik (Fasa 8B)"
}

var _mounted_patch_version: int = 0
var _mounted_patch_path: String = ""

func _enter_tree() -> void:
	_mount_pending_pck_patch()

func get_mounted_patch_version() -> int:
	return _mounted_patch_version

func get_mounted_patch_path() -> String:
	return _mounted_patch_path

func _mount_pending_pck_patch() -> void:
	if not FileAccess.file_exists(ACTIVE_PATCH_META_PATH):
		return
	var f: FileAccess = FileAccess.open(ACTIVE_PATCH_META_PATH, FileAccess.READ)
	if f == null:
		return
	var raw_text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		_clear_patch_meta_and_file("")
		return
	var meta: Dictionary = parsed as Dictionary
	var patch_ver: int = int(meta.get("patch_version", 0))
	var base_apk_code: int = int(meta.get("base_apk_code", 0))
	var patch_path: String = str(meta.get("path", "")).strip_edges()
	var local_apk_code: int = get_local_version_code()

	# Keselamatan: jika APK baharu sudah dipasang, buang patch lama supaya skrip baharu tidak tertindih
	if patch_ver <= local_apk_code or base_apk_code < local_apk_code:
		_clear_patch_meta_and_file(patch_path)
		return

	if patch_path.is_empty() or not FileAccess.file_exists(patch_path):
		_clear_patch_meta_and_file(patch_path)
		return

	var check_f: FileAccess = FileAccess.open(patch_path, FileAccess.READ)
	if check_f == null or check_f.get_length() <= 100:
		if check_f != null:
			check_f.close()
		_clear_patch_meta_and_file(patch_path)
		return
	check_f.close()

	var ok: bool = ProjectSettings.load_resource_pack(patch_path, true)
	if ok:
		_mounted_patch_version = patch_ver
		_mounted_patch_path = patch_path
	else:
		# Elak gelung ralat jika fail .pck rosak
		_clear_patch_meta_and_file(patch_path)

func _clear_patch_meta_and_file(patch_path: String) -> void:
	if not patch_path.is_empty() and FileAccess.file_exists(patch_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(patch_path))
	if FileAccess.file_exists(ACTIVE_PATCH_META_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ACTIVE_PATCH_META_PATH))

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
	var patch_ver: int = maxi(_mounted_patch_version, SaveManager.get_installed_patch_version())
	var updater_mode: String = "Native Android (DownloadManager)" if UpdateChecker.is_native_updater_active() else "Mod HTTP / Pelayar (Bukan Android Native)"
	return (
		"Versi App       : v%s (Build %d | %s)\n" % [get_app_version(), get_local_version_code(), PHASE_TAG]
		+ "Patch Dipasang  : %d\n" % patch_ver
		+ "Enjin KemasKini : %s\n" % updater_mode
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
