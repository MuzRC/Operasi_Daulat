package com.muzrc.operasidaulat;

import android.app.DownloadManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.database.Cursor;
import android.os.Environment;
import android.util.Log;

import java.io.File;

/**
 * Receiver statik bagi DownloadManager supaya walaupun app ditutup atau skrin off
 * ketika muat turun siap, notifikasi pasang terus muncul (1 ketik untuk pasang).
 */
public class DownloadCompleteReceiver extends BroadcastReceiver {

    @Override
    public void onReceive(Context context, Intent intent) {
        if (context == null || intent == null) {
            return;
        }
        if (!DownloadManager.ACTION_DOWNLOAD_COMPLETE.equals(intent.getAction())) {
            return;
        }
        long completedId = intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1L);
        SharedPreferences prefs = OperasiDaulatUpdaterPlugin.getPrefs(context);
        long activeId = prefs.getLong(OperasiDaulatUpdaterPlugin.KEY_DOWNLOAD_ID, -1L);
        if (completedId == -1L || completedId != activeId) {
            return;
        }

        DownloadManager dm = (DownloadManager) context.getSystemService(Context.DOWNLOAD_SERVICE);
        if (dm == null) {
            return;
        }
        Cursor cursor = null;
        try {
            DownloadManager.Query q = new DownloadManager.Query();
            q.setFilterById(completedId);
            cursor = dm.query(q);
            if (cursor == null || !cursor.moveToFirst()) {
                return;
            }
            int statusIdx = cursor.getColumnIndex(DownloadManager.COLUMN_STATUS);
            int status = (statusIdx >= 0) ? cursor.getInt(statusIdx) : -1;
            if (status != DownloadManager.STATUS_SUCCESSFUL) {
                return;
            }

            String kind = prefs.getString(OperasiDaulatUpdaterPlugin.KEY_DOWNLOAD_KIND, "apk");
            String fileName = prefs.getString(OperasiDaulatUpdaterPlugin.KEY_FILE_NAME, "");
            long expectedSize = prefs.getLong(OperasiDaulatUpdaterPlugin.KEY_EXPECTED_SIZE, 0L);

            File dir = context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS);
            if (dir == null || fileName == null || fileName.isEmpty()) {
                return;
            }
            File localFile = new File(dir, fileName);
            if (!localFile.exists() || localFile.length() <= 0L) {
                return;
            }
            if (expectedSize > 0L && localFile.length() != expectedSize) {
                return;
            }
            if ("apk".equals(kind) && !OperasiDaulatUpdaterPlugin.verifyApkFile(context, localFile)) {
                return;
            }

            prefs.edit()
                    .remove(OperasiDaulatUpdaterPlugin.KEY_DOWNLOAD_ID)
                    .putString(OperasiDaulatUpdaterPlugin.KEY_PENDING_INSTALL_PATH, localFile.getAbsolutePath())
                    .putString(OperasiDaulatUpdaterPlugin.KEY_PENDING_INSTALL_KIND, kind)
                    .putLong(OperasiDaulatUpdaterPlugin.KEY_PENDING_INSTALL_EXPECTED, expectedSize)
                    .apply();

            OperasiDaulatUpdaterPlugin.postInstallReadyNotification(context, localFile.getAbsolutePath(), kind);
        } catch (Exception e) {
            Log.e(OperasiDaulatUpdaterPlugin.TAG, "Ralat DownloadCompleteReceiver", e);
        } finally {
            if (cursor != null) {
                cursor.close();
            }
        }
    }
}
