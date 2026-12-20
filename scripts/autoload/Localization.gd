extends Node

# Autoload Dwi-Bahasa (BM Malaysia / English) — Operasi Daulat (Fasa 1B)

signal language_changed(lang_code: String)

var _current_lang: String = "ms"

const STRINGS_MS: Dictionary = {
	# Umum & Navigasi
	"app_subtitle": "UNIT ALPHA // FPS TAKTIKAL",
	"btn_close": "TUTUP",
	"btn_cancel": "BATAL",
	"btn_confirm": "SAHKAN",
	"btn_back": "KEMBALI",
	"btn_save": "SIMPAN",
	"btn_reset": "TETAP SEMULA",
	"btn_quit": "KELUAR",
	"btn_open_link": "BUKA PAUTAN",
	"btn_retry": "CUBA LAGI",
	# Menu Utama
	"menu_play": "MULAKAN MISI",
	"menu_armory": "ARMORY & UPGRADE",
	"menu_last_stand": "MOD LAST STAND",
	"menu_settings": "TETAPAN",
	"menu_check_update": "SEMAK KEMAS KINI",
	"menu_quit": "KELUAR",
	"menu_diag": "INFO PERANTI & DIAGNOSTIK",
	"menu_card_title": "RINGKASAN BINAAN",
	"menu_card_body": "• Kempen: %d Zon × %d Misi (%d rangka misi)\n• Pecahan: %d Cerita + %d Kontrak / Zon\n• Senjata Berdaftar: %d jenis (Armory Fasa 5)\n• Enjin: Godot 4.6 (%s)\n• Dwi-Bahasa: Aktif (BM / EN)\n• Auto-Update Native: Dijadual di Fasa 2",
	"menu_footer": "Fasa 1B aktif • Tetapan penuh, simpanan, dwi-bahasa, database & semakan version.json atas talian sedia diuji.",
	# Modal Menu Utama
	"modal_play_title": "KEMPEN — OPERASI DAULAT",
	"modal_play_body": "Rangka data %d Zon × %d Misi (%d Cerita + %d Kontrak unik) sudah disediakan dalam MissionDatabase.\n\n• Fasa 3A–3B: Kawalan FPS, sentuhan & senjata low-poly berdetil\n• Fasa 4A–4B: MapBuilder modular, 5 jenis AI & CampaignManager\n• Fasa 6A: Zon 1 (Pesisir & Jeti — 7 misi handcrafted pertama)",
	"modal_armory_title": "ARMORY & UPGRADE SENJATA",
	"modal_armory_body": "Rangka data %d senjata (Mula: Pistol Taktikal + Assault Rifle; Buka Kunci: SMG, Shotgun, DMR, Battle Rifle) serta slot naik taraf sudah didaftarkan.\n\nPaparan 3D berpusing & kedai upgrade dijadualkan pada Fasa 5.",
	"modal_last_stand_title": "MOD LAST STAND",
	"modal_last_stand_body": "Mod bertahan gelombang musuh berasingan untuk menguji senjata tahap maksimum dijadualkan pada Fasa 8B selepas Zon 10 & bos akhir Komander Daris.",
	"modal_diag_title": "INFO PERANTI & DIAGNOSTIK",
	"modal_quit_title": "KELUAR DARI PERMAINAN?",
	"modal_quit_body": "Tekan KELUAR untuk menutup Operasi Daulat.",
	# Kemas Kini (UpdateChecker)
	"upd_checking_title": "MENYEMAK KEMAS KINI...",
	"upd_checking_body": "Menghubungi GitHub untuk membaca version.json terkini bagi Operasi Daulat. Sila tunggu sebentar...",
	"upd_up_to_date_title": "VERSI SUDAH TERKINI",
	"upd_up_to_date_body": "Peranti anda sudah menggunakan versi terkini (v%s, Build %d).\n\nNota: %s\n\nStatus Auto-Install (Arahan #8): Modul muat turun skrin off & auto-install anti-freeze dijadualkan pada Fasa 2.",
	"upd_available_apk_title": "KEMAS KINI APK BAHARU (v%s)",
	"upd_available_apk_body": "Versi semasa: v%s (Build %d)\nVersi baharu: v%s (Build %d)\nSaiz fail: %s\nTarikh: %s\n\nNota Kemas Kini:\n%s\n\nNota Penting: Muat turun latar belakang walau skrin off & auto-install anti-freeze akan diaktifkan melalui plugin Android native pada Fasa 2. Buat masa ini, anda boleh tekan BUKA PAUTAN untuk muat turun melalui pelayar.",
	"upd_available_pck_title": "PATCH KECIL .PCK TERSEDIA (v%s)",
	"upd_available_pck_body": "Versi APK semasa: v%s\nPatch baharu: #%d (%s)\nTarikh: %s\n\nNota Kemas Kini:\n%s\n\nNota Penting: Pemuat patch .pck automatik dalam app dijadualkan pada Fasa 2. Anda boleh buka pautan fail untuk rujukan.",
	"upd_available_win_title": "BINAAN WINDOWS BETA BAHARU (win-v%s)",
	"upd_available_win_body": "Versi baharu Windows: win-v%s (Build %d)\nSaiz fail: %s\nTarikh: %s\n\nNota Kemas Kini:\n%s\n\nTekan BUKA PAUTAN untuk memuat turun fail .exe beta.",
	"upd_no_release_title": "BELUM ADA KELUARAN AWAM",
	"upd_no_release_body": "Fail version.json berjaya dibaca (v%s, Build %d), tetapi tiada fail APK atau patch diterbitkan di GitHub Releases lagi.\n\nStatus Auto-Install (Arahan #8): Plugin native dijadualkan pada Fasa 2.",
	"upd_error_title": "GAGAL SEMAK KEMAS KINI",
	"upd_error_body": "Tidak dapat membaca version.json daripada GitHub.\nSebab: %s\n\nPastikan sambungan internet aktif dan cuba lagi.",
	# Skrin Tetapan
	"set_title": "TETAPAN OPERASI DAULAT",
	"set_tab_controls": "KAWALAN",
	"set_tab_graphics": "GRAFIK",
	"set_tab_audio": "AUDIO",
	"set_tab_display": "PAPARAN",
	"set_saved_toast": "Tetapan berjaya disimpan.",
	"set_reset_btn": "TETAP SEMULA TETAPAN",
	"set_reset_data_btn": "PADAM REKOD MISI",
	"set_reset_confirm_title": "TETAP SEMULA TETAPAN?",
	"set_reset_confirm_body": "Semua pilihan kawalan, grafik, audio & paparan akan dikembalikan ke nilai asal. Progres misi tidak dipadam.",
	"set_reset_data_title": "PADAM REKOD MISI & ARMORY?",
	"set_reset_data_body": "Semua kredit, XP, senjata yang dibuka dan rekod misi akan dipadam. Tetapan peranti kekal.",
	"set_done_reset": "Tetapan dikembalikan ke asal.",
	"set_done_reset_data": "Rekod misi & armory telah dipadam.",
	# Kawalan
	"opt_sens_x": "Sensitiviti Paksi X (Kiri/Kanan)",
	"opt_sens_y": "Sensitiviti Paksi Y (Atas/Bawah)",
	"opt_ads_sens": "Pendarab Sensitiviti Bidik (ADS)",
	"opt_invert_y": "Songsang Paksi Y (Invert Y)",
	"opt_touch_scale": "Saiz Butang Sentuh",
	"opt_touch_opacity": "Ketelusan Butang Sentuh",
	"opt_auto_aim": "Bantuan Bidik (Auto-Aim)",
	"opt_auto_aim_off": "Mati",
	"opt_auto_aim_low": "Rendah",
	"opt_auto_aim_high": "Tinggi",
	"opt_auto_fire": "Tembak Automatik (Auto-Fire)",
	"opt_gyro_aim": "Bidik Giroskop (Gyro Aim)",
	"opt_gyro_sens": "Sensitiviti Giroskop",
	"opt_ads_mode": "Mod Bidik (ADS)",
	"opt_mode_hold": "Tahan (Hold)",
	"opt_mode_toggle": "Suis (Toggle)",
	"opt_sprint_mode": "Mod Lari (Sprint)",
	"opt_left_handed": "Susun Atur Kidal (Cermin HUD)",
	# Grafik
	"opt_quality": "Kualiti Grafik",
	"opt_qual_low": "Rendah (Lancar)",
	"opt_qual_med": "Sederhana",
	"opt_qual_high": "Tinggi (Berdetil)",
	"opt_fps_limit": "Had FPS Maksimum",
	"opt_shadows": "Bayang-Bayang (Shadows)",
	"opt_fov": "Sudut Pandang (FOV)",
	"opt_render_scale": "Skala Render 3D",
	"opt_particles": "Kesan Partikel & Debu",
	# Audio
	"opt_vol_master": "Bunyi Utama (Master)",
	"opt_vol_sfx": "Kesan Bunyi (SFX / Senjata)",
	"opt_vol_music": "Muzik Latar",
	"opt_vol_radio": "Suara & Radio Misi",
	"opt_haptics": "Getaran Sentuhan (Haptics)",
	# Paparan & Permainan
	"opt_language": "Bahasa Antaramuka",
	"opt_lang_ms": "Bahasa Melayu",
	"opt_lang_en": "English",
	"opt_show_fps": "Papar Meter FPS",
	"opt_crosshair_style": "Gaya Crosshair",
	"opt_xhair_classic": "Klasik (+)",
	"opt_xhair_dot": "Titik (•)",
	"opt_xhair_tactical": "Taktikal (Kurungan)",
	"opt_crosshair_size": "Saiz Crosshair",
	"opt_crosshair_color": "Warna Crosshair",
	"opt_col_white": "Putih",
	"opt_col_green": "Hijau",
	"opt_col_gold": "Emas",
	"opt_col_red": "Merah",
	"opt_hit_marker": "Tanda Kena (Hit Marker)",
	"opt_damage_numbers": "Papar Nombor Kerosakan",
	"opt_xhair_preview": "PRATONTON CROSSHAIR",
	"opt_note_save": "Perubahan disimpan secara automatik ke peranti.",
	"opt_on": "AKTIF",
	"opt_off": "MATI"
}

const STRINGS_EN: Dictionary = {
	# Common & Navigation
	"app_subtitle": "ALPHA UNIT // TACTICAL FPS",
	"btn_close": "CLOSE",
	"btn_cancel": "CANCEL",
	"btn_confirm": "CONFIRM",
	"btn_back": "BACK",
	"btn_save": "SAVE",
	"btn_reset": "RESET",
	"btn_quit": "QUIT",
	"btn_open_link": "OPEN LINK",
	"btn_retry": "RETRY",
	# Main Menu
	"menu_play": "START MISSION",
	"menu_armory": "ARMORY & UPGRADE",
	"menu_last_stand": "LAST STAND MODE",
	"menu_settings": "SETTINGS",
	"menu_check_update": "CHECK UPDATE",
	"menu_quit": "QUIT",
	"menu_diag": "DEVICE INFO & DIAGNOSTICS",
	"menu_card_title": "BUILD SUMMARY",
	"menu_card_body": "• Campaign: %d Zones × %d Missions (%d mission slots)\n• Split: %d Story + %d Contracts / Zone\n• Registered Weapons: %d types (Armory Phase 5)\n• Engine: Godot 4.6 (%s)\n• Bilingual UI: Active (BM / EN)\n• Native Auto-Update: Scheduled in Phase 2",
	"menu_footer": "Phase 1B active • Full settings, save system, bilingual UI, weapon/mission DB & online version.json checker ready.",
	# Main Menu Modals
	"modal_play_title": "CAMPAIGN — OPERASI DAULAT",
	"modal_play_body": "The %d-Zone × %d-Mission data schema (%d Story + %d unique Contracts) is registered in MissionDatabase.\n\n• Phase 3A–3B: FPS controls, touch HUD & detailed low-poly weapons\n• Phase 4A–4B: Modular MapBuilder, 5 AI roles & CampaignManager\n• Phase 6A: Zone 1 (Coastal Pier — first 7 handcrafted missions)",
	"modal_armory_title": "ARMORY & WEAPON UPGRADE",
	"modal_armory_body": "The %d-weapon data schema (Starter: Tactical Pistol + Assault Rifle; Unlock: SMG, Shotgun, DMR, Battle Rifle) and upgrade slots are ready.\n\nRotating 3D showcase & upgrade shop scheduled for Phase 5.",
	"modal_last_stand_title": "LAST STAND MODE",
	"modal_last_stand_body": "Standalone wave survival mode to test max-upgraded weapons, scheduled for Phase 8B after Zone 10 & final boss Commander Daris.",
	"modal_diag_title": "DEVICE INFO & DIAGNOSTICS",
	"modal_quit_title": "QUIT GAME?",
	"modal_quit_body": "Tap QUIT to close Operasi Daulat.",
	# Updates (UpdateChecker)
	"upd_checking_title": "CHECKING FOR UPDATES...",
	"upd_checking_body": "Contacting GitHub to read the latest version.json for Operasi Daulat. Please wait...",
	"upd_up_to_date_title": "UP TO DATE",
	"upd_up_to_date_body": "Your device is already on the latest version (v%s, Build %d).\n\nNotes: %s\n\nAuto-Install Status (Rule #8): Screen-off download & anti-freeze auto-install native module is scheduled for Phase 2.",
	"upd_available_apk_title": "NEW APK UPDATE (v%s)",
	"upd_available_apk_body": "Current version: v%s (Build %d)\nLatest version: v%s (Build %d)\nFile size: %s\nDate: %s\n\nRelease Notes:\n%s\n\nNote: Continuous screen-off background download & anti-freeze auto-install will be enabled via the native Android plugin in Phase 2. For now, tap OPEN LINK to download via browser.",
	"upd_available_pck_title": "SMALL .PCK PATCH AVAILABLE (v%s)",
	"upd_available_pck_body": "Current APK: v%s\nNew patch: #%d (%s)\nDate: %s\n\nRelease Notes:\n%s\n\nNote: In-app .pck patch loader is scheduled for Phase 2. You can open the file link for reference.",
	"upd_available_win_title": "NEW WINDOWS BETA (win-v%s)",
	"upd_available_win_body": "Latest Windows build: win-v%s (Build %d)\nFile size: %s\nDate: %s\n\nRelease Notes:\n%s\n\nTap OPEN LINK to download the beta .exe.",
	"upd_no_release_title": "NO PUBLIC RELEASE YET",
	"upd_no_release_body": "Successfully read version.json (v%s, Build %d), but no APK or patch release has been published on GitHub yet.\n\nAuto-Install Status (Rule #8): Native plugin scheduled for Phase 2.",
	"upd_error_title": "UPDATE CHECK FAILED",
	"upd_error_body": "Could not read version.json from GitHub.\nReason: %s\n\nPlease check your internet connection and retry.",
	# Settings Screen
	"set_title": "OPERASI DAULAT SETTINGS",
	"set_tab_controls": "CONTROLS",
	"set_tab_graphics": "GRAPHICS",
	"set_tab_audio": "AUDIO",
	"set_tab_display": "DISPLAY",
	"set_saved_toast": "Settings saved.",
	"set_reset_btn": "RESET SETTINGS",
	"set_reset_data_btn": "CLEAR MISSION DATA",
	"set_reset_confirm_title": "RESET ALL SETTINGS?",
	"set_reset_confirm_body": "All control, graphics, audio & display options will return to defaults. Mission progress is kept.",
	"set_reset_data_title": "CLEAR MISSION & ARMORY DATA?",
	"set_reset_data_body": "All credits, XP, unlocked weapons and mission records will be cleared. Device settings remain.",
	"set_done_reset": "Settings reset to defaults.",
	"set_done_reset_data": "Mission & armory data cleared.",
	# Controls
	"opt_sens_x": "X-Axis Sensitivity (Left/Right)",
	"opt_sens_y": "Y-Axis Sensitivity (Up/Down)",
	"opt_ads_sens": "ADS Sensitivity Multiplier",
	"opt_invert_y": "Invert Y-Axis",
	"opt_touch_scale": "Touch Button Size",
	"opt_touch_opacity": "Touch Button Opacity",
	"opt_auto_aim": "Auto-Aim Assist",
	"opt_auto_aim_off": "Off",
	"opt_auto_aim_low": "Low",
	"opt_auto_aim_high": "High",
	"opt_auto_fire": "Auto-Fire",
	"opt_gyro_aim": "Gyro Aim",
	"opt_gyro_sens": "Gyro Sensitivity",
	"opt_ads_mode": "ADS Mode",
	"opt_mode_hold": "Hold",
	"opt_mode_toggle": "Toggle",
	"opt_sprint_mode": "Sprint Mode",
	"opt_left_handed": "Left-Handed HUD (Mirror)",
	# Graphics
	"opt_quality": "Graphics Quality",
	"opt_qual_low": "Low (Smooth)",
	"opt_qual_med": "Medium",
	"opt_qual_high": "High (Detailed)",
	"opt_fps_limit": "Max FPS Cap",
	"opt_shadows": "Shadows",
	"opt_fov": "Field of View (FOV)",
	"opt_render_scale": "3D Render Scale",
	"opt_particles": "Particles & Dust FX",
	# Audio
	"opt_vol_master": "Master Volume",
	"opt_vol_sfx": "Sound Effects (SFX)",
	"opt_vol_music": "Background Music",
	"opt_vol_radio": "Voice & Mission Radio",
	"opt_haptics": "Touch Vibration (Haptics)",
	# Display & Gameplay
	"opt_language": "Interface Language",
	"opt_lang_ms": "Bahasa Melayu",
	"opt_lang_en": "English",
	"opt_show_fps": "Show FPS Meter",
	"opt_crosshair_style": "Crosshair Style",
	"opt_xhair_classic": "Classic (+)",
	"opt_xhair_dot": "Dot (•)",
	"opt_xhair_tactical": "Tactical (Brackets)",
	"opt_crosshair_size": "Crosshair Size",
	"opt_crosshair_color": "Crosshair Color",
	"opt_col_white": "White",
	"opt_col_green": "Green",
	"opt_col_gold": "Gold",
	"opt_col_red": "Red",
	"opt_hit_marker": "Hit Marker",
	"opt_damage_numbers": "Show Damage Numbers",
	"opt_xhair_preview": "CROSSHAIR PREVIEW",
	"opt_note_save": "Changes save automatically to device storage.",
	"opt_on": "ON",
	"opt_off": "OFF"
}

func get_language() -> String:
	return _current_lang

func set_language(lang_code: String) -> void:
	var clean_lang: String = lang_code.strip_edges().to_lower()
	if clean_lang != "ms" and clean_lang != "en":
		clean_lang = GameConfig.DEFAULT_LANGUAGE
	if clean_lang == _current_lang:
		return
	_current_lang = clean_lang
	language_changed.emit(_current_lang)

func t(key: String, fallback: String = "") -> String:
	var table: Dictionary = STRINGS_EN if _current_lang == "en" else STRINGS_MS
	if table.has(key):
		return str(table[key])
	if STRINGS_MS.has(key):
		return str(STRINGS_MS[key])
	if not fallback.is_empty():
		return fallback
	return key
