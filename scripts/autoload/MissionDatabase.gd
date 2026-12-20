extends Node

# Autoload Rangka Data Kempen — Operasi Daulat (Fasa 1B)
# Struktur: 10 Zon Utama x 7 Misi Handcrafted = 70 Misi (4 Cerita Wajib + 3 Kontrak Unik / Zon)
# Tiada had masa / countdown 72 jam. Kandungan peta & skrip misi diisi pada Fasa 6A–8B.

const ZONES: Array[Dictionary] = [
	{"id": 1, "act": 1, "biome": "coastal_pier", "name_ms": "Pesisir & Jeti", "name_en": "Coastal Pier", "weather": ["night_rain", "fog_dawn"]},
	{"id": 2, "act": 1, "biome": "border_village", "name_ms": "Kampung Sempadan", "name_en": "Border Village", "weather": ["morning_fog", "dusk"]},
	{"id": 3, "act": 1, "biome": "logistics_bridge", "name_ms": "Jambatan Logistik", "name_en": "Logistics Bridge", "weather": ["overcast", "noon_clear"]},
	{"id": 4, "act": 2, "biome": "highland_jungle", "name_ms": "Hutan Bukitan", "name_en": "Highland Jungle", "weather": ["morning_fog", "heavy_rain"]},
	{"id": 5, "act": 2, "biome": "relay_station", "name_ms": "Stesen Pemancar", "name_en": "Relay Station", "weather": ["dusk", "night_clear"]},
	{"id": 6, "act": 2, "biome": "power_plant", "name_ms": "Loji Kuasa", "name_en": "Power Plant", "weather": ["noon_clear", "overcast"]},
	{"id": 7, "act": 2, "biome": "hostage_compound", "name_ms": "Kem Tebusan", "name_en": "Hostage Compound", "weather": ["night_clear", "fog_dawn"]},
	{"id": 8, "act": 3, "biome": "concrete_citadel", "name_ms": "Kubu Konkrit", "name_en": "Concrete Citadel", "weather": ["dawn_clear", "overcast"]},
	{"id": 9, "act": 3, "biome": "bunker_tunnels", "name_ms": "Terowong Bunker", "name_en": "Bunker Tunnels", "weather": ["interior_dark", "emergency_red"]},
	{"id": 10, "act": 3, "biome": "satellite_spire", "name_ms": "Menara Satelit", "name_en": "Satellite Spire", "weather": ["storm_dusk"], "final_boss": "Komander Daris"}
]

const STORY_TEMPLATES: Array[Dictionary] = [
	{"slot": 1, "role": "infiltration", "label_ms": "Penyusupan", "label_en": "Infiltration"},
	{"slot": 2, "role": "assault", "label_ms": "Serbuan Terbuka", "label_en": "Open Assault"},
	{"slot": 3, "role": "twist_op", "label_ms": "Operasi & Kejutan", "label_en": "Tactical Twist Op"},
	{"slot": 4, "role": "zone_climax", "label_ms": "Klimaks Zon", "label_en": "Zone Climax"}
]

const CONTRACT_TEMPLATES: Array[Dictionary] = [
	{"slot": 5, "role": "overwatch", "label_ms": "Kontrak A — Sniper Overwatch", "label_en": "Contract A — Sniper Overwatch"},
	{"slot": 6, "role": "stealth_sabotage", "label_ms": "Kontrak B — Sabotaj Senyap", "label_en": "Contract B — Stealth Sabotage"},
	{"slot": 7, "role": "cqb_blueprint", "label_ms": "Kontrak C — Serbuan CQB", "label_en": "Contract C — CQB Breach"}
]

var _mission_slots: Array[Dictionary] = []

func _ready() -> void:
	_build_schema_slots()

func _build_schema_slots() -> void:
	_mission_slots.clear()
	for z: Dictionary in ZONES:
		var zone_id: int = int(z.get("id", 0))
		var act_num: int = int(z.get("act", 1))
		for st: Dictionary in STORY_TEMPLATES:
			var slot_num: int = int(st.get("slot", 1))
			_mission_slots.append({
				"id": "z%02d_s%d" % [zone_id, slot_num],
				"zone_id": zone_id,
				"act": act_num,
				"type": "story",
				"slot": slot_num,
				"role": str(st.get("role", "")),
				"label_ms": str(st.get("label_ms", "")),
				"label_en": str(st.get("label_en", "")),
				"implemented": false
			})
		for ct: Dictionary in CONTRACT_TEMPLATES:
			var slot_num: int = int(ct.get("slot", 5))
			_mission_slots.append({
				"id": "z%02d_c%d" % [zone_id, slot_num - 4],
				"zone_id": zone_id,
				"act": act_num,
				"type": "contract",
				"slot": slot_num,
				"role": str(ct.get("role", "")),
				"label_ms": str(ct.get("label_ms", "")),
				"label_en": str(ct.get("label_en", "")),
				"implemented": false
			})

func get_zones() -> Array[Dictionary]:
	return ZONES

func get_missions_for_zone(zone_id: int) -> Array[Dictionary]:
	var out_list: Array[Dictionary] = []
	for m: Dictionary in _mission_slots:
		if int(m.get("zone_id", -1)) == zone_id:
			out_list.append(m)
	return out_list

func get_mission_counts() -> Dictionary:
	var story_n: int = 0
	var contract_n: int = 0
	var built_n: int = 0
	for m: Dictionary in _mission_slots:
		if str(m.get("type", "")) == "story":
			story_n += 1
		else:
			contract_n += 1
		if bool(m.get("implemented", false)):
			built_n += 1
	return {
		"zones": ZONES.size(),
		"story": story_n,
		"contract": contract_n,
		"total": _mission_slots.size(),
		"implemented": built_n
	}
