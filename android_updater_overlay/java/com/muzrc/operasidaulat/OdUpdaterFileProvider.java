package com.muzrc.operasidaulat;

import androidx.core.content.FileProvider;

/**
 * Subkelas FileProvider berasingan untuk Operasi Daulat Updater
 * supaya tidak bercanggah dengan androidx.core.content.FileProvider bawaan Godot
 * semasa proses Android Manifest Merger.
 */
public class OdUpdaterFileProvider extends FileProvider {
    public OdUpdaterFileProvider() {
        super();
    }
}
