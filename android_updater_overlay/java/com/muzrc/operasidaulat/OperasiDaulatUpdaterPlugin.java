package com.muzrc.operasidaulat;

import android.Manifest;
import android.app.Activity;
import android.app.DownloadManager;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Notification;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.database.Cursor;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.os.Handler;
import android.os.HandlerThread;
import android.provider.Settings;
import android.util.Log;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONException;
import org.json.JSONObject;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.util.HashSet;
import java.util.Set;

/**
 * Plugin Android Native v2 untuk Operasi Daulat (Fasa 2).
 * Menyokong:
 * - Muat turun APK / .pck berterusan melalui sistem DownloadManager (kekal jalan walau skrin off).
 * - Pemantauan kemajuan pada HandlerThread berasingan (elak lag / ANR / freeze di thread utama).
 * - Semakan integriti APK (saiz & getPackageArchiveInfo) sebelum pemasang Android dibuka.
 * - Semakan izin REQUEST_INSTALL_PACKAGES (Android 8+) & sambung auto-install dalam onMainResume().
 * - Pemindahan fail .pck secara atomik ke storan dalaman aplikasi (user://patches/).
 */
public class OperasiDaulatUpdaterPlugin extends GodotPlugin {

    static final String TAG = "ODUpdater";
    static final String PLUGIN_NAME = "OperasiDaulatUpdater";
    static final String PREFS_NAME = "operasi_daulat_updater_prefs";
    static final String KEY_DOWNLOAD_ID = "active_download_id";
    static final String KEY_DOWNLOAD_KIND = "active_download_kind";
    static final String KEY_FILE_NAME = "active_file_name";
    static final String KEY_EXPECTED_SIZE = "active_expected_size";
    static final String KEY_AUTO_INSTALL = "active_auto_install";
    static final String KEY_PENDING_INSTALL_PATH = "pending_install_path";
    static final String KEY_PENDING_INSTALL_KIND = "pending_install_kind";
    static final String KEY_PENDING_INSTALL_EXPECTED = "pending_install_expected";
    static final String KEY_LAST_ERROR = "last_error";

    static final String NOTIF_CHANNEL_ID = "od_update_channel";
    static final int NOTIF_COMPLETE_ID = 9401;
    static final int REQ_POST_NOTIF = 9402;
    private static final long POLL_INTERVAL_MS = 600L;
    private static final long LAUNCH_DEBOUNCE_MS = 2500L;
    private static final long MIN_VALID_APK_BYTES = 1048576L; // 1 MB

    private HandlerThread _workerThread;
    private Handler _workerHandler;
    private boolean _receiverRegistered = false;
    private boolean _pollingActive = false;
    private long _lastLaunchMs = 0L;
    private volatile boolean _handlingCompletion = false;

    private final Runnable _pollRunnable = new Runnable() {
        @Override
        public void run() {
            if (!_pollingActive) {
                return;
            }
            pollDownloadStatusInternal();
            if (_pollingActive && _workerHandler != null) {
                _workerHandler.postDelayed(this, POLL_INTERVAL_MS);
            }
        }
    };

    private final BroadcastReceiver _downloadReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (intent == null || !DownloadManager.ACTION_DOWNLOAD_COMPLETE.equals(intent.getAction())) {
                return;
            }
            long completedId = intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1L);
            SharedPreferences prefs = getPrefs(context);
            long activeId = prefs.getLong(KEY_DOWNLOAD_ID, -1L);
            if (completedId != -1L && completedId == activeId) {
                scheduleImmediatePoll();
            }
        }
    };

    public OperasiDaulatUpdaterPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return PLUGIN_NAME;
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("updater_event", String.class));
        return signals;
    }

    @Override
    public void onMainResume() {
        super.onMainResume();
        ensureWorker();
        registerReceiverSafe();
        ensureChannel(getContextSafe());

        Context ctx = getContextSafe();
        if (ctx == null) {
            return;
        }
        SharedPreferences prefs = getPrefs(ctx);
        long activeId = prefs.getLong(KEY_DOWNLOAD_ID, -1L);
        if (activeId != -1L) {
            startPolling();
            scheduleImmediatePoll();
            return;
        }

        // Jika pengguna baru kembali daripada skrin tetapan izin atau skrin padam selepas muat turun selesai
        String pendingPath = prefs.getString(KEY_PENDING_INSTALL_PATH, "");
        String pendingKind = prefs.getString(KEY_PENDING_INSTALL_KIND, "apk");
        long pendingExpected = prefs.getLong(KEY_PENDING_INSTALL_EXPECTED, 0L);
        if (pendingPath != null && !pendingPath.isEmpty() && "apk".equals(pendingKind)) {
            File apkFile = new File(pendingPath);
            if (!apkFile.exists()) {
                clearPendingInstall(prefs);
                return;
            }
            if (canRequestPackageInstalls()) {
                boolean autoFlag = prefs.getBoolean(KEY_AUTO_INSTALL, true);
                if (autoFlag) {
                    launchApkInstallerAsync(pendingPath, pendingExpected, false);
                } else {
                    emitJson("ready_to_install", makeReadyJson("apk", pendingPath, apkFile.length()));
                }
            } else {
                emitJson("install_permission_needed", makeReadyJson("apk", pendingPath, apkFile.length()));
            }
        }
    }

    @Override
    public void onMainDestroy() {
        stopPolling();
        unregisterReceiverSafe();
        if (_workerThread != null) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.JELLY_BEAN_MR2) {
                _workerThread.quitSafely();
            } else {
                _workerThread.quit();
            }
            _workerThread = null;
            _workerHandler = null;
        }
        super.onMainDestroy();
    }

    @UsedByGodot
    public boolean isAvailable() {
        return true;
    }

    @UsedByGodot
    public boolean hasInstallPermission() {
        return canRequestPackageInstalls();
    }

    @UsedByGodot
    public void openInstallPermissionSettings() {
        final Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return;
        }
        activity.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                try {
                    Intent intent = new Intent(
                            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.parse("package:" + activity.getPackageName())
                    );
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                    activity.startActivity(intent);
                } catch (Exception e) {
                    Log.e(TAG, "Gagal membuka tetapan izin pemasangan APK", e);
                    emitError("permission_open_failed", e.getMessage());
                }
            }
        });
    }

    @UsedByGodot
    public void requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT < 33) {
            return;
        }
        final Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        try {
            if (activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                activity.runOnUiThread(new Runnable() {
                    @Override
                    public void run() {
                        try {
                            activity.requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, REQ_POST_NOTIF);
                        } catch (Exception e) {
                            Log.w(TAG, "Permintaan izin notifikasi diabaikan", e);
                        }
                    }
                });
            }
        } catch (Exception e) {
            Log.w(TAG, "Semakan izin notifikasi gagal", e);
        }
    }

    @UsedByGodot
    public String getStatusSnapshot() {
        Context ctx = getContextSafe();
        JSONObject obj = new JSONObject();
        try {
            if (ctx == null) {
                obj.put("state", "idle");
                return obj.toString();
            }
            SharedPreferences prefs = getPrefs(ctx);
            long activeId = prefs.getLong(KEY_DOWNLOAD_ID, -1L);
            String kind = prefs.getString(KEY_DOWNLOAD_KIND, "apk");
            String fileName = prefs.getString(KEY_FILE_NAME, "");
            String pendingPath = prefs.getString(KEY_PENDING_INSTALL_PATH, "");
            String pendingKind = prefs.getString(KEY_PENDING_INSTALL_KIND, "apk");
            boolean autoInstall = prefs.getBoolean(KEY_AUTO_INSTALL, true);

            obj.put("has_install_permission", canRequestPackageInstalls());
            obj.put("auto_install", autoInstall);
            obj.put("kind", kind);
            obj.put("file_name", fileName);
            obj.put("last_error", prefs.getString(KEY_LAST_ERROR, ""));

            if (activeId != -1L) {
                obj.put("state", "downloading");
                obj.put("download_id", activeId);
                ensureWorker();
                startPolling();
                scheduleImmediatePoll();
            } else if (pendingPath != null && !pendingPath.isEmpty()) {
                File f = new File(pendingPath);
                if (f.exists() && f.length() > 0L) {
                    obj.put("state", "ready");
                    obj.put("file_path", pendingPath);
                    obj.put("kind", pendingKind);
                    obj.put("bytes_total", f.length());
                } else {
                    clearPendingInstall(prefs);
                    obj.put("state", "idle");
                }
            } else {
                obj.put("state", "idle");
            }
        } catch (JSONException e) {
            Log.e(TAG, "Ralat JSON snapshot", e);
        }
        return obj.toString();
    }

    @UsedByGodot
    public void setAutoInstallEnabled(boolean enabled) {
        Context ctx = getContextSafe();
        if (ctx == null) {
            return;
        }
        getPrefs(ctx).edit().putBoolean(KEY_AUTO_INSTALL, enabled).apply();
    }

    @UsedByGodot
    public boolean startDownload(String url, String fileName, String expectedSizeStr, String title, String kind, boolean autoInstall) {
        Context ctx = getContextSafe();
        if (ctx == null || url == null || url.trim().isEmpty()) {
            emitError("invalid_url", "URL muat turun kosong");
            return false;
        }
        ensureWorker();
        registerReceiverSafe();
        ensureChannel(ctx);
        requestNotificationPermissionIfNeeded();

        final String safeKind = ("pck".equals(kind)) ? "pck" : "apk";
        final String safeName = sanitizeFileName(fileName, safeKind);
        long parsedSize = 0L;
        try {
            if (expectedSizeStr != null && !expectedSizeStr.trim().isEmpty()) {
                parsedSize = Long.parseLong(expectedSizeStr.trim());
            }
        } catch (NumberFormatException ignored) {
            parsedSize = 0L;
        }
        final long expectedSize = Math.max(0L, parsedSize);

        // Bersihkan muat turun lama & fail separa dahulu
        cancelDownloadInternal(ctx, false);
        File targetDir = ctx.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS);
        if (targetDir == null) {
            emitError("storage_unavailable", "Storan aplikasi tidak tersedia");
            return false;
        }
        if (!targetDir.exists()) {
            targetDir.mkdirs();
        }
        File targetFile = new File(targetDir, safeName);
        if (targetFile.exists()) {
            try {
                targetFile.delete();
            } catch (Exception ignored) {
            }
        }

        DownloadManager dm = (DownloadManager) ctx.getSystemService(Context.DOWNLOAD_SERVICE);
        if (dm == null) {
            emitError("dm_unavailable", "Sistem DownloadManager tidak tersedia");
            return false;
        }

        try {
            DownloadManager.Request req = new DownloadManager.Request(Uri.parse(url.trim()));
            req.setTitle((title == null || title.trim().isEmpty()) ? "Operasi Daulat Update" : title.trim());
            req.setDescription(safeKind.equals("pck") ? "Memuat turun patch kecil (.pck)..." : "Memuat turun APK Operasi Daulat...");
            req.setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED);
            req.setAllowedNetworkTypes(DownloadManager.Request.NETWORK_WIFI | DownloadManager.Request.NETWORK_MOBILE);
            req.setAllowedOverMetered(true);
            req.setAllowedOverRoaming(false);
            if ("apk".equals(safeKind)) {
                req.setMimeType("application/vnd.android.package-archive");
            } else {
                req.setMimeType("application/octet-stream");
            }
            req.setDestinationInExternalFilesDir(ctx, Environment.DIRECTORY_DOWNLOADS, safeName);

            long downloadId = dm.enqueue(req);
            SharedPreferences prefs = getPrefs(ctx);
            prefs.edit()
                    .putLong(KEY_DOWNLOAD_ID, downloadId)
                    .putString(KEY_DOWNLOAD_KIND, safeKind)
                    .putString(KEY_FILE_NAME, safeName)
                    .putLong(KEY_EXPECTED_SIZE, expectedSize)
                    .putBoolean(KEY_AUTO_INSTALL, autoInstall)
                    .putString(KEY_LAST_ERROR, "")
                    .remove(KEY_PENDING_INSTALL_PATH)
                    .remove(KEY_PENDING_INSTALL_KIND)
                    .remove(KEY_PENDING_INSTALL_EXPECTED)
                    .apply();

            _handlingCompletion = false;
            startPolling();
            emitProgress(safeKind, 0L, expectedSize, 0, "queued");
            Log.i(TAG, "Muat turun dimulakan: id=" + downloadId + ", kind=" + safeKind + ", file=" + safeName);
            return true;
        } catch (Exception e) {
            Log.e(TAG, "Gagal memulakan DownloadManager", e);
            emitError("enqueue_failed", e.getMessage());
            return false;
        }
    }

    @UsedByGodot
    public void cancelDownload() {
        Context ctx = getContextSafe();
        if (ctx != null) {
            cancelDownloadInternal(ctx, true);
        }
    }

    @UsedByGodot
    public void triggerPendingInstall() {
        Context ctx = getContextSafe();
        if (ctx == null) {
            emitError("no_context", "Konteks aplikasi tidak tersedia");
            return;
        }
        SharedPreferences prefs = getPrefs(ctx);
        String pendingPath = prefs.getString(KEY_PENDING_INSTALL_PATH, "");
        String pendingKind = prefs.getString(KEY_PENDING_INSTALL_KIND, "apk");
        long expectedSize = prefs.getLong(KEY_PENDING_INSTALL_EXPECTED, 0L);

        if (pendingPath == null || pendingPath.isEmpty()) {
            emitError("no_pending_file", "Tiada fail kemas kini yang sedia dipasang");
            return;
        }
        if ("apk".equals(pendingKind)) {
            if (!canRequestPackageInstalls()) {
                File f = new File(pendingPath);
                emitJson("install_permission_needed", makeReadyJson("apk", pendingPath, f.exists() ? f.length() : 0L));
                return;
            }
            launchApkInstallerAsync(pendingPath, expectedSize, true);
        } else {
            emitJson("ready_to_install", makeReadyJson("pck", pendingPath, new File(pendingPath).length()));
        }
    }

    @UsedByGodot
    public void clearPendingFile() {
        Context ctx = getContextSafe();
        if (ctx == null) {
            return;
        }
        SharedPreferences prefs = getPrefs(ctx);
        String pendingPath = prefs.getString(KEY_PENDING_INSTALL_PATH, "");
        if (pendingPath != null && !pendingPath.isEmpty()) {
            try {
                File f = new File(pendingPath);
                if (f.exists()) {
                    f.delete();
                }
            } catch (Exception ignored) {
            }
        }
        clearPendingInstall(prefs);
    }

    @UsedByGodot
    public void copyPckToInternalAsync(final String srcPath, final String destRelPath, final String patchVersionStr) {
        ensureWorker();
        if (_workerHandler == null) {
            emitError("worker_unavailable", "Thread latar belakang tidak tersedia");
            return;
        }
        _workerHandler.post(new Runnable() {
            @Override
            public void run() {
                Context ctx = getContextSafe();
                if (ctx == null) {
                    emitError("no_context", "Konteks aplikasi tidak tersedia");
                    return;
                }
                File src = new File(srcPath);
                if (!src.exists() || src.length() <= 100L) {
                    emitError("pck_missing", "Fail patch .pck tiada atau rosak");
                    return;
                }
                String cleanRel = (destRelPath == null) ? "patches/patch.pck" : destRelPath.replaceAll("^/+", "");
                File dst = new File(ctx.getFilesDir(), cleanRel);
                File parent = dst.getParentFile();
                if (parent != null && !parent.exists()) {
                    parent.mkdirs();
                }
                File tmp = new File(dst.getAbsolutePath() + ".tmp");
                FileInputStream in = null;
                FileOutputStream out = null;
                try {
                    in = new FileInputStream(src);
                    out = new FileOutputStream(tmp);
                    byte[] buf = new byte[16384];
                    int read;
                    while ((read = in.read(buf)) != -1) {
                        out.write(buf, 0, read);
                    }
                    out.getFD().sync();
                    out.close();
                    out = null;
                    in.close();
                    in = null;

                    if (dst.exists()) {
                        dst.delete();
                    }
                    if (!tmp.renameTo(dst)) {
                        throw new IOException("Gagal menamakan semula fail patch .pck");
                    }
                    // Padam salinan luaran selepas disalin dengan selamat
                    try {
                        src.delete();
                    } catch (Exception ignored) {
                    }
                    clearPendingInstall(getPrefs(ctx));

                    JSONObject obj = new JSONObject();
                    obj.put("patch_version", patchVersionStr);
                    obj.put("user_path", "user://" + cleanRel);
                    obj.put("size", dst.length());
                    emitJson("pck_installed", obj);
                } catch (Exception e) {
                    Log.e(TAG, "Gagal menyalin patch .pck", e);
                    if (tmp.exists()) {
                        tmp.delete();
                    }
                    emitError("pck_copy_failed", e.getMessage());
                } finally {
                    if (in != null) {
                        try {
                            in.close();
                        } catch (IOException ignored) {
                        }
                    }
                    if (out != null) {
                        try {
                            out.close();
                        } catch (IOException ignored) {
                        }
                    }
                }
            }
        });
    }

    private void cancelDownloadInternal(Context ctx, boolean emitCancelEvent) {
        stopPolling();
        SharedPreferences prefs = getPrefs(ctx);
        long activeId = prefs.getLong(KEY_DOWNLOAD_ID, -1L);
        String fileName = prefs.getString(KEY_FILE_NAME, "");
        if (activeId != -1L) {
            try {
                DownloadManager dm = (DownloadManager) ctx.getSystemService(Context.DOWNLOAD_SERVICE);
                if (dm != null) {
                    dm.remove(activeId);
                }
            } catch (Exception e) {
                Log.w(TAG, "Gagal membatalkan downloadId=" + activeId, e);
            }
        }
        if (fileName != null && !fileName.isEmpty()) {
            File targetDir = ctx.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS);
            if (targetDir != null) {
                File f = new File(targetDir, fileName);
                if (f.exists()) {
                    try {
                        f.delete();
                    } catch (Exception ignored) {
                    }
                }
            }
        }
        prefs.edit().remove(KEY_DOWNLOAD_ID).apply();
        _handlingCompletion = false;
        if (emitCancelEvent) {
            emitJson("download_cancelled", new JSONObject());
        }
    }

    private void pollDownloadStatusInternal() {
        Context ctx = getContextSafe();
        if (ctx == null) {
            stopPolling();
            return;
        }
        SharedPreferences prefs = getPrefs(ctx);
        long activeId = prefs.getLong(KEY_DOWNLOAD_ID, -1L);
        if (activeId == -1L) {
            stopPolling();
            return;
        }
        String kind = prefs.getString(KEY_DOWNLOAD_KIND, "apk");
        String fileName = prefs.getString(KEY_FILE_NAME, "");
        long expectedSize = prefs.getLong(KEY_EXPECTED_SIZE, 0L);
        boolean autoInstall = prefs.getBoolean(KEY_AUTO_INSTALL, true);

        DownloadManager dm = (DownloadManager) ctx.getSystemService(Context.DOWNLOAD_SERVICE);
        if (dm == null) {
            stopPolling();
            emitError("dm_unavailable", "DownloadManager tidak tersedia");
            return;
        }

        Cursor cursor = null;
        try {
            DownloadManager.Query q = new DownloadManager.Query();
            q.setFilterById(activeId);
            cursor = dm.query(q);
            if (cursor == null || !cursor.moveToFirst()) {
                stopPolling();
                prefs.edit().remove(KEY_DOWNLOAD_ID).apply();
                emitError("download_removed", "Muat turun dibatalkan atau hilang daripada sistem");
                return;
            }

            int statusIdx = cursor.getColumnIndex(DownloadManager.COLUMN_STATUS);
            int dlIdx = cursor.getColumnIndex(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR);
            int totalIdx = cursor.getColumnIndex(DownloadManager.COLUMN_TOTAL_SIZE_BYTES);
            int reasonIdx = cursor.getColumnIndex(DownloadManager.COLUMN_REASON);

            int status = (statusIdx >= 0) ? cursor.getInt(statusIdx) : DownloadManager.STATUS_PENDING;
            long downloaded = (dlIdx >= 0) ? Math.max(0L, cursor.getLong(dlIdx)) : 0L;
            long total = (totalIdx >= 0) ? cursor.getLong(totalIdx) : -1L;
            int reason = (reasonIdx >= 0) ? cursor.getInt(reasonIdx) : 0;

            if (total <= 0L && expectedSize > 0L) {
                total = expectedSize;
            }
            int pct = 0;
            if (total > 0L) {
                pct = (int) Math.min(100L, Math.max(0L, (downloaded * 100L) / total));
            }

            if (status == DownloadManager.STATUS_PENDING) {
                emitProgress(kind, downloaded, total, pct, "pending");
            } else if (status == DownloadManager.STATUS_PAUSED) {
                emitProgress(kind, downloaded, total, pct, "paused_" + reason);
            } else if (status == DownloadManager.STATUS_RUNNING) {
                emitProgress(kind, downloaded, total, pct, "running");
            } else if (status == DownloadManager.STATUS_SUCCESSFUL) {
                if (_handlingCompletion) {
                    return;
                }
                _handlingCompletion = true;
                stopPolling();
                File targetDir = ctx.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS);
                File localFile = (targetDir != null) ? new File(targetDir, fileName) : null;
                prefs.edit().remove(KEY_DOWNLOAD_ID).apply();

                if (localFile == null || !localFile.exists() || localFile.length() <= 0L) {
                    _handlingCompletion = false;
                    emitError("file_missing", "Fail yang dimuat turun tidak dijumpai");
                    return;
                }
                if (expectedSize > 0L && localFile.length() != expectedSize) {
                    _handlingCompletion = false;
                    try {
                        localFile.delete();
                    } catch (Exception ignored) {
                    }
                    emitError("size_mismatch", "Saiz fail tidak sepadan (" + localFile.length() + " / " + expectedSize + ")");
                    return;
                }

                // Rekod sebagai fail sedia dipasang
                prefs.edit()
                        .putString(KEY_PENDING_INSTALL_PATH, localFile.getAbsolutePath())
                        .putString(KEY_PENDING_INSTALL_KIND, kind)
                        .putLong(KEY_PENDING_INSTALL_EXPECTED, expectedSize)
                        .apply();

                emitProgress(kind, localFile.length(), localFile.length(), 100, "verifying");
                if ("apk".equals(kind)) {
                    boolean validApk = verifyApkFile(ctx, localFile);
                    if (!validApk) {
                        clearPendingInstall(prefs);
                        try {
                            localFile.delete();
                        } catch (Exception ignored) {
                        }
                        _handlingCompletion = false;
                        emitError("invalid_apk", "Fail APK gagal disahkan atau pakej tidak sepadan");
                        return;
                    }
                    _handlingCompletion = false;
                    if (autoInstall && canRequestPackageInstalls()) {
                        emitJson("download_completed", makeReadyJson("apk", localFile.getAbsolutePath(), localFile.length()));
                        launchApkInstallerAsync(localFile.getAbsolutePath(), expectedSize, false);
                    } else if (!canRequestPackageInstalls()) {
                        emitJson("install_permission_needed", makeReadyJson("apk", localFile.getAbsolutePath(), localFile.length()));
                    } else {
                        emitJson("ready_to_install", makeReadyJson("apk", localFile.getAbsolutePath(), localFile.length()));
                    }
                } else {
                    _handlingCompletion = false;
                    emitJson("download_completed", makeReadyJson("pck", localFile.getAbsolutePath(), localFile.length()));
                }
            } else if (status == DownloadManager.STATUS_FAILED) {
                stopPolling();
                prefs.edit().remove(KEY_DOWNLOAD_ID).putString(KEY_LAST_ERROR, "reason_" + reason).apply();
                _handlingCompletion = false;
                emitError("download_failed", mapDownloadReason(reason));
            }
        } catch (Exception e) {
            Log.e(TAG, "Ralat ketika menyemak status DownloadManager", e);
        } finally {
            if (cursor != null) {
                cursor.close();
            }
        }
    }

    private void launchApkInstallerAsync(final String apkPath, final long expectedSize, final boolean forceManual) {
        long now = System.currentTimeMillis();
        if (!forceManual && (now - _lastLaunchMs) < LAUNCH_DEBOUNCE_MS) {
            return;
        }
        _lastLaunchMs = now;

        ensureWorker();
        if (_workerHandler == null) {
            emitError("worker_unavailable", "Thread latar belakang tidak tersedia");
            return;
        }
        _workerHandler.post(new Runnable() {
            @Override
            public void run() {
                final Context ctx = getContextSafe();
                final Activity activity = getActivity();
                if (ctx == null || activity == null) {
                    emitError("no_activity", "Aktiviti tidak tersedia untuk membuka pemasang");
                    return;
                }
                final File apkFile = new File(apkPath);
                if (!apkFile.exists() || apkFile.length() < MIN_VALID_APK_BYTES) {
                    emitError("apk_invalid_size", "Fail APK tiada atau terlalu kecil");
                    return;
                }
                if (expectedSize > 0L && apkFile.length() != expectedSize) {
                    emitError("size_mismatch", "Saiz APK tidak lengkap");
                    return;
                }
                if (!verifyApkFile(ctx, apkFile)) {
                    emitError("invalid_apk", "Fail APK rosak atau pakej tidak sepadan");
                    return;
                }
                if (!canRequestPackageInstalls()) {
                    emitJson("install_permission_needed", makeReadyJson("apk", apkPath, apkFile.length()));
                    return;
                }

                // Panggil pemasang Android pada UI thread dengan flag selamat anti-freeze
                activity.runOnUiThread(new Runnable() {
                    @Override
                    public void run() {
                        try {
                            String authority = ctx.getPackageName() + ".odupdater.fileprovider";
                            Uri apkUri = getFileProviderUri(ctx, authority, apkFile);
                            if (apkUri == null) {
                                emitError("fileprovider_failed", "Gagal menjana URI FileProvider");
                                return;
                            }
                            Intent installIntent = new Intent(Intent.ACTION_VIEW);
                            installIntent.setDataAndType(apkUri, "application/vnd.android.package-archive");
                            installIntent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                            installIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                            installIntent.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP);
                            installIntent.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP);
                            activity.startActivity(installIntent);

                            JSONObject obj = new JSONObject();
                            obj.put("file_path", apkPath);
                            obj.put("size", apkFile.length());
                            emitJson("installer_launched", obj);
                        } catch (Exception e) {
                            Log.e(TAG, "Gagal membuka pemasang APK", e);
                            emitError("install_launch_failed", e.getMessage());
                        }
                    }
                });
            }
        });
    }

    static Uri getFileProviderUri(Context ctx, String authority, File file) {
        try {
            return androidx.core.content.FileProvider.getUriForFile(ctx, authority, file);
        } catch (Exception e) {
            Log.e(TAG, "FileProvider error: " + authority, e);
            return null;
        }
    }

    static boolean verifyApkFile(Context ctx, File apkFile) {
        if (apkFile == null || !apkFile.exists() || apkFile.length() < MIN_VALID_APK_BYTES) {
            return false;
        }
        try {
            PackageManager pm = ctx.getPackageManager();
            PackageInfo info = pm.getPackageArchiveInfo(apkFile.getAbsolutePath(), 0);
            if (info == null || info.packageName == null) {
                return false;
            }
            return info.packageName.equals(ctx.getPackageName());
        } catch (Exception e) {
            Log.e(TAG, "Ralat pengesahan APK", e);
            return false;
        }
    }

    static void ensureChannel(Context ctx) {
        if (ctx == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return;
        }
        NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) {
            return;
        }
        NotificationChannel existing = nm.getNotificationChannel(NOTIF_CHANNEL_ID);
        if (existing != null) {
            return;
        }
        NotificationChannel ch = new NotificationChannel(
                NOTIF_CHANNEL_ID,
                "Kemas Kini Operasi Daulat",
                NotificationManager.IMPORTANCE_HIGH
        );
        ch.setDescription("Status muat turun dan pemasangan kemas kini aplikasi");
        nm.createNotificationChannel(ch);
    }

    static void postInstallReadyNotification(Context ctx, String filePath, String kind) {
        if (ctx == null) {
            return;
        }
        ensureChannel(ctx);
        NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) {
            return;
        }
        Intent tapIntent;
        if ("apk".equals(kind)) {
            File apkFile = new File(filePath);
            String authority = ctx.getPackageName() + ".odupdater.fileprovider";
            Uri uri = getFileProviderUri(ctx, authority, apkFile);
            if (uri != null) {
                tapIntent = new Intent(Intent.ACTION_VIEW);
                tapIntent.setDataAndType(uri, "application/vnd.android.package-archive");
                tapIntent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK);
            } else {
                tapIntent = ctx.getPackageManager().getLaunchIntentForPackage(ctx.getPackageName());
            }
        } else {
            tapIntent = ctx.getPackageManager().getLaunchIntentForPackage(ctx.getPackageName());
        }
        if (tapIntent == null) {
            return;
        }
        int piFlags = PendingIntent.FLAG_UPDATE_CURRENT;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            piFlags |= PendingIntent.FLAG_IMMUTABLE;
        }
        PendingIntent pi = PendingIntent.getActivity(ctx, NOTIF_COMPLETE_ID, tapIntent, piFlags);

        Notification.Builder builder;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder = new Notification.Builder(ctx, NOTIF_CHANNEL_ID);
        } else {
            builder = new Notification.Builder(ctx);
            builder.setPriority(Notification.PRIORITY_HIGH);
        }
        String textBody = "apk".equals(kind)
                ? "Muat turun selesai. Ketik untuk pasang APK Operasi Daulat."
                : "Patch .pck siap dimuat turun. Ketik untuk buka game & pasang.";

        builder.setSmallIcon(android.R.drawable.stat_sys_download_done)
                .setContentTitle("Kemas Kini Sedia Dipasang")
                .setContentText(textBody)
                .setAutoCancel(true)
                .setContentIntent(pi);

        try {
            nm.notify(NOTIF_COMPLETE_ID, builder.build());
        } catch (SecurityException e) {
            Log.w(TAG, "Izin notifikasi tidak diberikan", e);
        }
    }

    static SharedPreferences getPrefs(Context ctx) {
        return ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
    }

    static void clearPendingInstall(SharedPreferences prefs) {
        prefs.edit()
                .remove(KEY_PENDING_INSTALL_PATH)
                .remove(KEY_PENDING_INSTALL_KIND)
                .remove(KEY_PENDING_INSTALL_EXPECTED)
                .apply();
    }

    private boolean canRequestPackageInstalls() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return true;
        }
        Context ctx = getContextSafe();
        if (ctx == null) {
            return false;
        }
        try {
            return ctx.getPackageManager().canRequestPackageInstalls();
        } catch (Exception e) {
            return false;
        }
    }

    private Context getContextSafe() {
        Activity activity = getActivity();
        if (activity != null) {
            return activity.getApplicationContext();
        }
        return null;
    }

    private void ensureWorker() {
        if (_workerThread == null) {
            _workerThread = new HandlerThread("ODUpdaterWorker");
            _workerThread.start();
            _workerHandler = new Handler(_workerThread.getLooper());
        }
    }

    private void startPolling() {
        ensureWorker();
        if (_pollingActive || _workerHandler == null) {
            return;
        }
        _pollingActive = true;
        _workerHandler.post(_pollRunnable);
    }

    private void stopPolling() {
        _pollingActive = false;
        if (_workerHandler != null) {
            _workerHandler.removeCallbacks(_pollRunnable);
        }
    }

    private void scheduleImmediatePoll() {
        ensureWorker();
        if (_workerHandler != null) {
            _workerHandler.post(new Runnable() {
                @Override
                public void run() {
                    pollDownloadStatusInternal();
                }
            });
        }
    }

    private void registerReceiverSafe() {
        if (_receiverRegistered) {
            return;
        }
        Context ctx = getContextSafe();
        if (ctx == null) {
            return;
        }
        try {
            IntentFilter filter = new IntentFilter(DownloadManager.ACTION_DOWNLOAD_COMPLETE);
            if (Build.VERSION.SDK_INT >= 33) {
                ctx.registerReceiver(_downloadReceiver, filter, Context.RECEIVER_EXPORTED);
            } else {
                ctx.registerReceiver(_downloadReceiver, filter);
            }
            _receiverRegistered = true;
        } catch (Exception e) {
            Log.w(TAG, "Gagal daftar receiver DownloadManager", e);
        }
    }

    private void unregisterReceiverSafe() {
        if (!_receiverRegistered) {
            return;
        }
        Context ctx = getContextSafe();
        if (ctx == null) {
            return;
        }
        try {
            ctx.unregisterReceiver(_downloadReceiver);
        } catch (Exception ignored) {
        }
        _receiverRegistered = false;
    }

    private String sanitizeFileName(String raw, String kind) {
        String ext = "pck".equals(kind) ? ".pck" : ".apk";
        String base = (raw == null || raw.trim().isEmpty()) ? ("OperasiDaulat-update" + ext) : raw.trim();
        base = base.replaceAll("[^A-Za-z0-9._-]", "_");
        if (!base.toLowerCase().endsWith(ext)) {
            base = base + ext;
        }
        return base;
    }

    private String mapDownloadReason(int reason) {
        switch (reason) {
            case DownloadManager.ERROR_CANNOT_RESUME:
                return "Muat turun tidak dapat disambung semula";
            case DownloadManager.ERROR_DEVICE_NOT_FOUND:
                return "Storan luaran tidak dijumpai";
            case DownloadManager.ERROR_FILE_ALREADY_EXISTS:
                return "Fail destinasi sudah wujud";
            case DownloadManager.ERROR_FILE_ERROR:
                return "Ralat menulis fail ke storan";
            case DownloadManager.ERROR_HTTP_DATA_ERROR:
                return "Data HTTP terputus";
            case DownloadManager.ERROR_INSUFFICIENT_SPACE:
                return "Ruang storan telefon tidak mencukupi";
            case DownloadManager.ERROR_TOO_MANY_REDIRECTS:
                return "Terlalu banyak lencongan pelayan";
            case DownloadManager.ERROR_UNHANDLED_HTTP_CODE:
                return "Kod ralat HTTP tidak dikenali";
            default:
                return "Muat turun gagal (kod " + reason + ")";
        }
    }

    private JSONObject makeReadyJson(String kind, String path, long size) {
        JSONObject obj = new JSONObject();
        try {
            obj.put("kind", kind);
            obj.put("file_path", path);
            obj.put("bytes_total", size);
            obj.put("has_install_permission", canRequestPackageInstalls());
        } catch (JSONException ignored) {
        }
        return obj;
    }

    private void emitProgress(String kind, long downloaded, long total, int percent, String phase) {
        JSONObject obj = new JSONObject();
        try {
            obj.put("kind", kind);
            obj.put("bytes_downloaded", downloaded);
            obj.put("bytes_total", total);
            obj.put("percent", percent);
            obj.put("phase", phase);
        } catch (JSONException ignored) {
        }
        emitJson("download_progress", obj);
    }

    private void emitError(String code, String message) {
        JSONObject obj = new JSONObject();
        try {
            obj.put("code", (code == null) ? "unknown" : code);
            obj.put("message", (message == null || message.trim().isEmpty()) ? "Ralat tidak diketahui" : message);
        } catch (JSONException ignored) {
        }
        emitJson("download_failed", obj);
    }

    private void emitJson(String eventType, JSONObject payload) {
        try {
            payload.put("event", eventType);
            emitSignal("updater_event", payload.toString());
        } catch (Exception e) {
            Log.w(TAG, "Gagal hantar signal ke Godot: " + eventType, e);
        }
    }
}
