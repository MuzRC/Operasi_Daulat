extends Node

# Autoload Pengurus Kemas Kini Penuh — Operasi Daulat (Fasa 2)
# - Menyemak version.json atas talian (cache-busting, timeout 12s).
# - Di Android APK (dengan plugin native OperasiDaulatUpdater):
#     * Muat turun terus melalui Android DownloadManager walaupun skrin off.
#     * Pemantauan kemajuan latar belakang tanpa freeze UI.
#     * Pengesahan saiz & integriti APK sebelum auto-install.
#     * Semakan izin REQUEST_INSTALL_PACKAGES & sambung automatik dalam onMainResume().
# - Untuk patch .pck: menyalin secara atomik ke user://patches/ & daftar user://active_patch.json.
# - Sandaran HTTPRequest untuk PC/Editor atau jika plugin native belum ada.

signal check_started
signal check_finished(result: Dictionary)
signal download_progress(info: Dictionary)
signal download_state_changed(info: Dictionary)

const NATIVE_SINGLETON_NAME: String = "OperasiDaulatUpdater"

var _http_check: HTTPRequest
var _http_dl: HTTPRequest
var _native_updater: Object = null
var _is_checking: bool = false
var _is_downloading: bool = false
var _http_dl_active: bool = false
var _dl_poll_timer: float = 0.0

var _last_check_result: Dictionary = {}
var _active_kind: String = ""
var _active_target_ver: String = ""
var _active_target_code: int = 0
var _active_download_url: String = ""
var _active_expected_size: int = 0
var _active_pck_tmp_path: String = ""
var _pending_apk_path: String = ""
var _pending_apk_size: int = 0

func _ready() -> void:
	_http_check = HTTPRequest.new()
	_http_check.timeout = 12.0
	add_child(_http_check)
	_http_check.request_completed.connect(_on_check_request_completed)

	_http_dl = HTTPRequest.new()
	_http_dl.timeout = 180.0
	add_child(_http_dl)
	_http_dl.request_completed.connect(_on_http_dl_completed)

	if Engine.has_singleton(NATIVE_SINGLETON_NAME):
		_native_updater = Engine.get_singleton(NATIVE_SINGLETON_NAME)
		if _native_updater != null and _native_updater.has_signal("updater_event"):
			_native_updater.connect("updater_event", _on_native_updater_event)
		_sync_native_snapshot()

func _process(delta: float) -> void:
	if _http_dl_active:
		_dl_poll_timer += delta
		if _dl_poll_timer >= 0.25:
			_dl_poll_timer = 0.0
			var downloaded: int = _http_dl.get_downloaded_bytes()
			var total: int = _http_dl.get_body_size()
			if total <= 0 and _active_expected_size > 0:
				total = _active_expected_size
			var pct: int = 0
			if total > 0:
				pct = clampi(int((float(downloaded) / float(total)) * 100.0), 0, 100)
			download_progress.emit({
				"kind": _active_kind,
				"bytes_downloaded": downloaded,
				"bytes_total": total,
				"percent": pct,
				"phase": "running"
			})

func is_native_updater_active() -> bool:
	return _native_updater != null

func is_checking() -> bool:
	return _is_checking

func is_downloading() -> bool:
	return _is_downloading

func get_last_check_result() -> Dictionary:
	return _last_check_result

func get_auto_install_enabled() -> bool:
	return SaveManager.get_setting_bool("auto_install_update", true)

func set_auto_install_enabled(enabled: bool) -> void:
	SaveManager.set_setting("auto_install_update", enabled, true)
	if _native_updater != null:
		_native_updater.call("setAutoInstallEnabled", enabled)

func has_install_permission() -> bool:
	if _native_updater != null:
		return bool(_native_updater.call("hasInstallPermission"))
	return true

func open_install_permission_settings() -> void:
	if _native_updater != null:
		_native_updater.call("openInstallPermissionSettings")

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
	var err: Error = _http_check.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_is_checking = false
		var res_err: Dictionary = {
			"status": "error",
			"error_message": "HTTPRequest error code %d" % int(err),
			"download_url": ""
		}
		_last_check_result = res_err
		check_finished.emit(res_err)
		return false
	return true

func start_update_download(update_info: Dictionary) -> bool:
	if _is_downloading:
		return false
	var status: String = str(update_info.get("status", ""))
	var url: String = str(update_info.get("download_url", "")).strip_edges()
	if url.is_empty():
		download_state_changed.emit({
			"state": "error",
			"message": "URL muat turun kosong",
			"download_url": ""
		})
		return false

	var kind: String = "pck" if status == "pck_available" else "apk"
	var rem_ver: String = str(update_info.get("remote_ver", "1.0.0"))
	var rem_code: int = int(update_info.get("remote_code", 0))
	var expected_sz: int = int(update_info.get("raw_size", 0))

	_active_kind = kind
	_active_target_ver = rem_ver
	_active_target_code = rem_code
	_active_download_url = url
	_active_expected_size = expected_sz

	var file_name: String = (
		"OperasiDaulat-patch-%d.pck" % rem_code
		if kind == "pck"
		else "OperasiDaulat-v%s.apk" % rem_ver.replace(" ", "_")
	)
	var title_txt: String = (
		"Operasi Daulat Patch v%s" % rem_ver
		if kind == "pck"
		else "Operasi Daulat v%s" % rem_ver
	)

	if _native_updater != null and (kind == "apk" or kind == "pck"):
		var started: bool = bool(_native_updater.call(
			"startDownload",
			url,
			file_name,
			str(expected_sz),
			title_txt,
			kind,
			get_auto_install_enabled()
		))
		if started:
			_is_downloading = true
			download_state_changed.emit({
				"state": "downloading",
				"kind": kind,
				"native": true
			})
		return started

	# Sandaran HTTPRequest untuk patch .pck pada desktop/editor (APK dibuka melalui pelayar)
	if kind == "pck":
		return _start_http_pck_download(url, rem_code)

	OS.shell_open(url)
	return true

func _start_http_pck_download(url: String, patch_code: int) -> bool:
	var patches_dir: String = "user://patches"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(patches_dir))
	_active_pck_tmp_path = "%s/patch_v%d.pck.tmp" % [patches_dir, patch_code]
	_http_dl.download_file = _active_pck_tmp_path
	var err: Error = _http_dl.request(url, PackedStringArray(["Cache-Control: no-cache"]), HTTPClient.METHOD_GET)
	if err != OK:
		download_state_changed.emit({
			"state": "error",
			"message": "HTTPRequest download error %d" % int(err),
			"download_url": url
		})
		return false
	_is_downloading = true
	_http_dl_active = true
	_dl_poll_timer = 0.0
	download_state_changed.emit({
		"state": "downloading",
		"kind": "pck",
		"native": false
	})
	return true

func cancel_download() -> void:
	if _native_updater != null and _is_downloading:
		_native_updater.call("cancelDownload")
	if _http_dl_active:
		_http_dl.cancel_request()
		_http_dl_active = false
		_is_downloading = false
		if not _active_pck_tmp_path.is_empty() and FileAccess.file_exists(_active_pck_tmp_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_active_pck_tmp_path))
		download_state_changed.emit({"state": "cancelled"})

func trigger_install_pending() -> void:
	if _native_updater != null:
		_native_updater.call("triggerPendingInstall")

func _sync_native_snapshot() -> void:
	if _native_updater == null:
		return
	var raw_snap: String = str(_native_updater.call("getStatusSnapshot"))
	var parsed: Variant = JSON.parse_string(raw_snap)
	if not (parsed is Dictionary):
		return
	var snap: Dictionary = parsed as Dictionary
	var st: String = str(snap.get("state", "idle"))
	var kind: String = str(snap.get("kind", "apk"))
	_active_kind = kind
	if st == "downloading":
		_is_downloading = true
		download_state_changed.emit({"state": "downloading", "kind": kind, "native": true})
	elif st == "ready":
		_is_downloading = false
		var f_path: String = str(snap.get("file_path", ""))
		var f_sz: int = int(snap.get("bytes_total", 0))
		if kind == "apk":
			_pending_apk_path = f_path
			_pending_apk_size = f_sz
			if bool(snap.get("has_install_permission", true)):
				download_state_changed.emit({
					"state": "ready_apk",
					"file_path": f_path,
					"size_text": format_bytes(f_sz)
				})
			else:
				download_state_changed.emit({
					"state": "install_permission_needed",
					"file_path": f_path,
					"size_text": format_bytes(f_sz)
				})

func _on_native_updater_event(json_payload: String) -> void:
	var parsed: Variant = JSON.parse_string(json_payload)
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed as Dictionary
	var ev: String = str(data.get("event", ""))
	if ev == "download_progress":
		_is_downloading = true
		download_progress.emit(data)
	elif ev == "download_completed":
		_is_downloading = false
		var kind: String = str(data.get("kind", _active_kind))
		var f_path: String = str(data.get("file_path", ""))
		var f_sz: int = int(data.get("bytes_total", 0))
		if kind == "pck":
			var dest_rel: String = "patches/patch_v%d.pck" % maxi(1, _active_target_code)
			_native_updater.call("copyPckToInternalAsync", f_path, dest_rel, str(_active_target_code))
		else:
			_pending_apk_path = f_path
			_pending_apk_size = f_sz
			download_state_changed.emit({
				"state": "ready_apk",
				"file_path": f_path,
				"size_text": format_bytes(f_sz)
			})
	elif ev == "ready_to_install":
		_is_downloading = false
		var r_path: String = str(data.get("file_path", ""))
		var r_sz: int = int(data.get("bytes_total", 0))
		_pending_apk_path = r_path
		_pending_apk_size = r_sz
		download_state_changed.emit({
			"state": "ready_apk",
			"file_path": r_path,
			"size_text": format_bytes(r_sz)
		})
	elif ev == "install_permission_needed":
		_is_downloading = false
		var p_path: String = str(data.get("file_path", ""))
		var p_sz: int = int(data.get("bytes_total", 0))
		_pending_apk_path = p_path
		_pending_apk_size = p_sz
		download_state_changed.emit({
			"state": "install_permission_needed",
			"file_path": p_path,
			"size_text": format_bytes(p_sz)
		})
	elif ev == "installer_launched":
		_is_downloading = false
		download_state_changed.emit({
			"state": "installer_launched",
			"file_path": str(data.get("file_path", _pending_apk_path))
		})
	elif ev == "pck_installed":
		_is_downloading = false
		var pck_ver: int = int(str(data.get("patch_version", str(_active_target_code))))
		var user_path: String = str(data.get("user_path", ""))
		var pck_sz: int = int(data.get("size", 0))
		SaveManager.save_active_patch_meta(pck_ver, user_path)
		download_state_changed.emit({
			"state": "pck_installed",
			"patch_version": pck_ver,
			"size_text": format_bytes(pck_sz)
		})
	elif ev == "download_cancelled":
		_is_downloading = false
		download_state_changed.emit({"state": "cancelled"})
	elif ev == "download_failed":
		_is_downloading = false
		download_state_changed.emit({
			"state": "error",
			"code": str(data.get("code", "unknown")),
			"message": str(data.get("message", "Ralat tidak diketahui")),
			"download_url": _active_download_url
		})

func _on_http_dl_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_http_dl_active = false
	_is_downloading = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if not _active_pck_tmp_path.is_empty() and FileAccess.file_exists(_active_pck_tmp_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_active_pck_tmp_path))
		download_state_changed.emit({
			"state": "error",
			"message": "HTTP %d (result %d)" % [response_code, result],
			"download_url": _active_download_url
		})
		return

	var final_path: String = "user://patches/patch_v%d.pck" % _active_target_code
	var abs_tmp: String = ProjectSettings.globalize_path(_active_pck_tmp_path)
	var abs_final: String = ProjectSettings.globalize_path(final_path)
	var f_check: FileAccess = FileAccess.open(_active_pck_tmp_path, FileAccess.READ)
	if f_check == null or f_check.get_length() <= 100:
		if f_check != null:
			f_check.close()
		DirAccess.remove_absolute(abs_tmp)
		download_state_changed.emit({
			"state": "error",
			"message": "Fail patch .pck tidak lengkap atau kosong",
			"download_url": _active_download_url
		})
		return
	var pck_len: int = f_check.get_length()
	f_check.close()

	if FileAccess.file_exists(final_path):
		DirAccess.remove_absolute(abs_final)
	var ren_err: Error = DirAccess.rename_absolute(abs_tmp, abs_final)
	if ren_err != OK:
		download_state_changed.emit({
			"state": "error",
			"message": "Gagal menyimpan fail patch .pck",
			"download_url": _active_download_url
		})
		return

	SaveManager.save_active_patch_meta(_active_target_code, final_path)
	download_state_changed.emit({
		"state": "pck_installed",
		"patch_version": _active_target_code,
		"size_text": format_bytes(pck_len)
	})

func _on_check_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_is_checking = false
	if result != HTTPRequest.RESULT_SUCCESS:
		var e1: Dictionary = {
			"status": "error",
			"error_message": "Ralat sambungan (HTTPRequest result %d)" % result,
			"download_url": ""
		}
		_last_check_result = e1
		check_finished.emit(e1)
		return

	if response_code != 200:
		var e2: Dictionary = {
			"status": "error",
			"error_message": "HTTP %d" % response_code,
			"download_url": ""
		}
		_last_check_result = e2
		check_finished.emit(e2)
		return

	var raw_text: String = body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		var e3: Dictionary = {
			"status": "error",
			"error_message": "Format version.json tidak sah",
			"download_url": ""
		}
		_last_check_result = e3
		check_finished.emit(e3)
		return

	var data: Dictionary = parsed as Dictionary
	var evaluated: Dictionary = _evaluate_payload(data)
	_last_check_result = evaluated
	check_finished.emit(evaluated)

func _evaluate_payload(data: Dictionary) -> Dictionary:
	var local_ver: String = GameConfig.get_app_version()
	var local_code: int = GameConfig.get_local_version_code()
	var local_patch: int = maxi(GameConfig.get_mounted_patch_version(), SaveManager.get_installed_patch_version())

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

	if OS.get_name() == "Windows" and remote_win_code > 0 and not remote_win_url.is_empty():
		return {
			"status": "windows_available",
			"remote_ver": remote_win_ver,
			"remote_code": remote_win_code,
			"raw_size": remote_win_size,
			"size_text": format_bytes(remote_win_size),
			"updated_at": str(data.get("windowsUpdatedAt", updated_at)),
			"notes": remote_win_notes if not remote_win_notes.is_empty() else notes,
			"download_url": remote_win_url,
			"local_ver": local_ver,
			"local_code": local_code
		}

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

	if remote_apk_code > local_code and not remote_apk_url.is_empty():
		return {
			"status": "apk_available",
			"remote_ver": remote_apk_ver,
			"remote_code": remote_apk_code,
			"raw_size": remote_apk_size,
			"size_text": format_bytes(remote_apk_size),
			"updated_at": updated_at,
			"notes": notes,
			"download_url": remote_apk_url,
			"local_ver": local_ver,
			"local_code": local_code
		}

	var effective_patch_base: int = maxi(local_code, local_patch)
	if remote_patch_ver > effective_patch_base and not remote_pck_url.is_empty():
		return {
			"status": "pck_available",
			"remote_ver": str(data.get("latestVersion", remote_apk_ver)),
			"remote_code": remote_patch_ver,
			"raw_size": remote_pck_size,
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
