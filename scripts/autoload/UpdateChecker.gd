extends Node

# Autoload Penyemak Kemas Kini Atas Talian — Operasi Daulat (Fasa 1B)
# Membaca version.json daripada GitHub (cache-busting + timeout 12s + elak tindihan).
# Nota Arahan #8: Modul muat turun APK berterusan walau skrin off (DownloadManager)
# & auto-install anti-freeze (FileProvider + REQUEST_INSTALL_PACKAGES) dirancang pada Fasa 2.

signal check_started
signal check_finished(result: Dictionary)

var _http: HTTPRequest
var _is_checking: bool = false

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)

func is_checking() -> bool:
	return _is_checking

func check_for_updates() -> bool:
	if _is_checking:
		return false
	_is_checking = true
	check_started.emit()
	var url: String = "%s?t=%d" % [GameConfig.VERSION_JSON_URL, int(Time.get_unix_time_from_system())]
	var headers: PackedStringArray = PackedStringArray([
		"Accept: application/json",
		"Cache-Control: no-cache"
	])
	var err: Error = _http.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_is_checking = false
		check_finished.emit({
			"status": "error",
			"error_message": "HTTPRequest error code %d" % int(err),
			"download_url": ""
		})
		return false
	return true

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_is_checking = false
	if result != HTTPRequest.RESULT_SUCCESS:
		check_finished.emit({
			"status": "error",
			"error_message": "Ralat sambungan (HTTPRequest result %d)" % result,
			"download_url": ""
		})
		return

	if response_code != 200:
		check_finished.emit({
			"status": "error",
			"error_message": "HTTP %d" % response_code,
			"download_url": ""
		})
		return

	var raw_text: String = body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		check_finished.emit({
			"status": "error",
			"error_message": "Format version.json tidak sah",
			"download_url": ""
		})
		return

	var data: Dictionary = parsed as Dictionary
	var evaluated: Dictionary = _evaluate_payload(data)
	check_finished.emit(evaluated)

func _evaluate_payload(data: Dictionary) -> Dictionary:
	var local_ver: String = GameConfig.get_app_version()
	var local_code: int = GameConfig.get_local_version_code()
	var local_patch: int = SaveManager.get_installed_patch_version()

	var remote_apk_code: int = int(data.get("apkVersionCode", data.get("versionCode", 0)))
	var remote_apk_ver: String = str(data.get("apkVersionName", data.get("versionName", "1.0.0")))
	var remote_apk_url: String = str(data.get("apkUrl", data.get("downloadUrl", ""))).strip_edges()
	var remote_apk_size: int = int(data.get("size", 0))

	var remote_patch_ver: int = int(data.get("patchVersion", 0))
	var remote_pck_url: String = str(data.get("pckUrl", "")).strip_edges()
	var remote_pck_size: int = int(data.get("pckSize", 0))

	var remote_win_code: int = int(data.get("windowsVersionCode", 0))
	var remote_win_ver: String = str(data.get("windowsVersion", "")).strip_edges()
	var remote_win_url: String = str(data.get("windowsUrl", "")).strip_edges()
	var remote_win_size: int = int(data.get("windowsSize", 0))
	var remote_win_notes: String = str(data.get("windowsReleaseNotes", ""))

	var notes: String = str(data.get("releaseNotes", "-")).strip_edges()
	var updated_at: String = str(data.get("updatedAt", "-")).strip_edges()

	# Semakan khusus Windows beta jika berjalan atas PC
	if OS.get_name() == "Windows" and remote_win_code > 0 and not remote_win_url.is_empty():
		return {
			"status": "windows_available",
			"remote_ver": remote_win_ver,
			"remote_code": remote_win_code,
			"size_text": format_bytes(remote_win_size),
			"updated_at": str(data.get("windowsUpdatedAt", updated_at)),
			"notes": remote_win_notes if not remote_win_notes.is_empty() else notes,
			"download_url": remote_win_url,
			"local_ver": local_ver,
			"local_code": local_code
		}

	# Tiada fail keluaran diterbitkan lagi (repositori baru diinisialisasi)
	if remote_apk_code <= 0 and remote_apk_url.is_empty() and remote_pck_url.is_empty():
		return {
			"status": "no_release",
			"remote_ver": remote_apk_ver,
			"remote_code": remote_apk_code,
			"notes": notes,
			"updated_at": updated_at,
			"download_url": "",
			"local_ver": local_ver,
			"local_code": local_code
		}

	# Keutamaan 1: Kemas kini Full APK baharu
	if remote_apk_code > local_code and not remote_apk_url.is_empty():
		return {
			"status": "apk_available",
			"remote_ver": remote_apk_ver,
			"remote_code": remote_apk_code,
			"size_text": format_bytes(remote_apk_size),
			"updated_at": updated_at,
			"notes": notes,
			"download_url": remote_apk_url,
			"local_ver": local_ver,
			"local_code": local_code
		}

	# Keutamaan 2: Kemas kini ringan .pck patch
	var effective_patch_base: int = maxi(local_code, local_patch)
	if remote_patch_ver > effective_patch_base and not remote_pck_url.is_empty():
		return {
			"status": "pck_available",
			"remote_ver": str(data.get("latestVersion", remote_apk_ver)),
			"remote_code": remote_patch_ver,
			"size_text": format_bytes(remote_pck_size),
			"updated_at": updated_at,
			"notes": notes,
			"download_url": remote_pck_url,
			"local_ver": local_ver,
			"local_code": local_code
		}

	return {
		"status": "up_to_date",
		"remote_ver": remote_apk_ver,
		"remote_code": remote_apk_code,
		"notes": notes,
		"updated_at": updated_at,
		"download_url": "",
		"local_ver": local_ver,
		"local_code": local_code
	}

func format_bytes(size_bytes: int) -> String:
	if size_bytes <= 0:
		return "-"
	if size_bytes < 1024:
		return "%d B" % size_bytes
	if size_bytes < 1048576:
		return "%.1f KB" % (float(size_bytes) / 1024.0)
	return "%.2f MB" % (float(size_bytes) / 1048576.0)
