extends Node

# Autoload Rangka Data Senjata & Naik Taraf — Operasi Daulat (Fasa 1B)
# Model 3D low-poly berlapis dibina pada Fasa 3B; skrin Armory 3D dibina pada Fasa 5.

const UPGRADE_STATS: Array[String] = [
	"damage",
	"fire_rate",
	"mag_size",
	"recoil_control",
	"reload_speed"
]

const ATTACHMENT_SLOTS: Array[String] = [
	"optic",
	"muzzle",
	"underbarrel",
	"magazine"
]

const WEAPONS: Array[Dictionary] = [
	{
		"id": "pistol_m9",
		"name_ms": "M9-X Taktikal",
		"name_en": "M9-X Tactical",
		"category": "sidearm",
		"unlock_zone": 0,
		"cost": 0,
		"starter": true,
		"damage": 24,
		"fire_rate": 5.5,
		"mag_size": 15,
		"reserve_max": 90,
		"reload_time": 1.45,
		"recoil": 0.8,
		"range": 48.0,
		"auto": false,
		"max_upgrade_tier": 5
	},
	{
		"id": "ar_daulat",
		"name_ms": "AR-16 Daulat",
		"name_en": "AR-16 Daulat",
		"category": "assault_rifle",
		"unlock_zone": 0,
		"cost": 0,
		"starter": true,
		"damage": 30,
		"fire_rate": 9.2,
		"mag_size": 30,
		"reserve_max": 180,
		"reload_time": 2.1,
		"recoil": 1.35,
		"range": 95.0,
		"auto": true,
		"max_upgrade_tier": 5
	},
	{
		"id": "smg_cqb",
		"name_ms": "Vektor CQB-9",
		"name_en": "Vector CQB-9",
		"category": "smg",
		"unlock_zone": 1,
		"cost": 1200,
		"starter": false,
		"damage": 21,
		"fire_rate": 13.5,
		"mag_size": 36,
		"reserve_max": 216,
		"reload_time": 1.75,
		"recoil": 1.0,
		"range": 52.0,
		"auto": true,
		"max_upgrade_tier": 5
	},
	{
		"id": "shotgun_breach",
		"name_ms": "Pemecah SG-12",
		"name_en": "Breacher SG-12",
		"category": "shotgun",
		"unlock_zone": 2,
		"cost": 1800,
		"starter": false,
		"damage": 18,
		"pellets": 7,
		"fire_rate": 1.45,
		"mag_size": 8,
		"reserve_max": 48,
		"reload_time": 2.6,
		"recoil": 2.8,
		"range": 26.0,
		"auto": false,
		"max_upgrade_tier": 5
	},
	{
		"id": "dmr_marksman",
		"name_ms": "Penembak DMR-76",
		"name_en": "Marksman DMR-76",
		"category": "dmr",
		"unlock_zone": 4,
		"cost": 2600,
		"starter": false,
		"damage": 68,
		"fire_rate": 2.6,
		"mag_size": 12,
		"reserve_max": 72,
		"reload_time": 2.35,
		"recoil": 2.1,
		"range": 170.0,
		"auto": false,
		"max_upgrade_tier": 5
	},
	{
		"id": "br_heavy",
		"name_ms": "Tempur BR-308",
		"name_en": "Vanguard BR-308",
		"category": "battle_rifle",
		"unlock_zone": 7,
		"cost": 3600,
		"starter": false,
		"damage": 46,
		"fire_rate": 6.4,
		"mag_size": 24,
		"reserve_max": 144,
		"reload_time": 2.45,
		"recoil": 1.9,
		"range": 125.0,
		"auto": true,
		"max_upgrade_tier": 5
	}
]

func get_weapon_count() -> int:
	return WEAPONS.size()

func get_weapon_by_id(weapon_id: String) -> Dictionary:
	for w: Dictionary in WEAPONS:
		if str(w.get("id", "")) == weapon_id:
			return w
	return {}

func get_all_weapons() -> Array[Dictionary]:
	return WEAPONS
