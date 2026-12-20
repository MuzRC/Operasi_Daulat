extends Node

# Autoload Rangka Data Senjata & Naik Taraf — Operasi Daulat (Fasa 1B)
# Model 3D low-poly berlapis aktif (Fasa 3B); formula naik taraf & Armory 3D aktif (Fasa 5).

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

const UPGRADE_TIER_COSTS: Array[int] = [250, 450, 750, 1150, 1650]

const ATTACHMENT_COSTS: Dictionary = {
	"optic": {"iron": 0, "red_dot": 320, "holo": 480, "scope_4x": 760},
	"muzzle": {"none": 0, "suppressor": 520, "compensator": 420},
	"underbarrel": {"none": 0, "vertical_grip": 360, "angled_grip": 380, "laser": 460},
	"magazine": {"standard": 0, "extended": 440}
}

func get_upgrade_cost(weapon_id: String, stat_name: String, current_tier: int) -> int:
	var def: Dictionary = get_weapon_by_id(weapon_id)
	var max_t: int = int(def.get("max_upgrade_tier", 5))
	if current_tier >= max_t or current_tier < 0:
		return 0
	var base_cost: int = UPGRADE_TIER_COSTS[mini(current_tier, UPGRADE_TIER_COSTS.size() - 1)]
	var cat: String = str(def.get("category", "assault_rifle"))
	var mult: float = 0.85 if cat == "sidearm" else (1.25 if (cat == "dmr" or cat == "battle_rifle") else 1.0)
	if stat_name == "damage":
		mult *= 1.15
	return int(round(float(base_cost) * mult))

func get_attachment_cost(slot_name: String, att_id: String) -> int:
	if not ATTACHMENT_COSTS.has(slot_name):
		return 0
	var slot_map: Dictionary = ATTACHMENT_COSTS[slot_name] as Dictionary
	return int(slot_map.get(att_id, 0))

func compute_effective_stats(weapon_id: String, upgrades: Dictionary) -> Dictionary:
	var def: Dictionary = get_weapon_by_id(weapon_id)
	if def.is_empty():
		return {}
	var t_dmg: int = clampi(int(upgrades.get("damage", 0)), 0, 5)
	var t_rof: int = clampi(int(upgrades.get("fire_rate", 0)), 0, 5)
	var t_mag: int = clampi(int(upgrades.get("mag_size", 0)), 0, 5)
	var t_rec: int = clampi(int(upgrades.get("recoil_control", 0)), 0, 5)
	var t_rel: int = clampi(int(upgrades.get("reload_speed", 0)), 0, 5)

	var base_dmg: float = float(def.get("damage", 24.0))
	var base_rof: float = float(def.get("fire_rate", 6.0))
	var base_mag: int = int(def.get("mag_size", 20))
	var base_rec: float = float(def.get("recoil", 1.2))
	var base_rel: float = float(def.get("reload_time", 2.0))
	var base_res: int = int(def.get("reserve_max", 120))

	return {
		"damage": base_dmg * (1.0 + float(t_dmg) * 0.10),
		"fire_rate": base_rof * (1.0 + float(t_rof) * 0.06),
		"mag_size": base_mag + int(round(float(base_mag) * float(t_mag) * 0.10)),
		"recoil": maxf(0.28, base_rec * (1.0 - float(t_rec) * 0.09)),
		"reload_time": maxf(0.65, base_rel * (1.0 - float(t_rel) * 0.08)),
		"reserve_max": base_res + t_mag * base_mag
	}
