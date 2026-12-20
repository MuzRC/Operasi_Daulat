extends Node

# Autoload asas Fasa 1A — Operasi Daulat
# Menyimpan pemalar projek, struktur kempen 10 Zon x 7 Misi, serta maklumat peranti.

const APP_NAME: String = "OPERASI DAULAT"
const APP_SUBTITLE: String = "UNIT ALPHA // FPS TAKTIKAL"
const PHASE_TAG: String = "FASA 1A"
const REPO_SLUG: String = "MuzRC/Operasi_Daulat"
const VERSION_JSON_URL: String = "https://raw.githubusercontent.com/MuzRC/Operasi_Daulat/main/version.json"

# Bahasa asas (dwi-bahasa BM / EN penuh dirancang pada Fasa 1B)
const DEFAULT_LANGUAGE: String = "ms"
const SUPPORTED_LANGUAGES: Array[String] = ["ms", "en"]

# Struktur Kempen (tanpa had masa 72 jam): 10 Zon x 7 Misi = 70 Misi + Mod Last Stand
const TOTAL_ZONES: int = 10
const STORY_MISSIONS_PER_ZONE: int = 4
const CONTRACT_MISSIONS_PER_ZONE: int = 3
const MISSIONS_PER_ZONE: int = STORY_MISSIONS_PER_ZONE + CONTRACT_MISSIONS_PER_ZONE
const TOTAL_HANDCRAFTED_MISSIONS: int = TOTAL_ZONES * MISSIONS_PER_ZONE

# Rekod status pelaksanaan modul utama untuk paparan diagnostik Fasa 1A
const MODULE_STATUS: Dictionary = {
	"ci_cd": "Aktif (Fasa 1A)",
	"settings_save": "Dirancang (Fasa 1B)",
	"updater_native": "Dirancang (Fasa 2 — DownloadManager + Auto-Install)",
	"fps_engine": "Dirancang (Fasa 3A & 3B)",
	"world_ai": "Dirancang (Fasa 4A & 4B)",
	"armory_audio": "Dirancang (Fasa 5)",
	"campaign_zones": "Dirancang (Fasa 6A – 8B)",
	"last_stand": "Dirancang (Fasa 8B)"
}

func get_app_version() -> String:
	var ver_variant: Variant = ProjectSettings.get_setting("application/config/version", "1.0.0")
	return str(ver_variant)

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
	return (
		"Versi App       : v%s (%s)\n" % [get_app_version(), PHASE_TAG]
		+ "Repositori      : %s\n" % REPO_SLUG
		+ "Sistem Operasi  : %s\n" % os_name
		+ "Model Peranti   : %s\n" % model_name
		+ "Skrin Fizikal   : %d x %d px\n" % [screen_sz.x, screen_sz.y]
		+ "Viewport Semasa : %d x %d px\n" % [int(vp_sz.x), int(vp_sz.y)]
		+ "Renderer        : %s\n" % get_renderer_name()
		+ "Pelan Kempen    : %d Zon x %d Misi (%d Cerita + %d Kontrak)" % [
			TOTAL_ZONES,
			MISSIONS_PER_ZONE,
			TOTAL_ZONES * STORY_MISSIONS_PER_ZONE,
			TOTAL_ZONES * CONTRACT_MISSIONS_PER_ZONE
		]
	)
