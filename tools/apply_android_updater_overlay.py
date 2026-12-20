#!/usr/bin/env python3
"""
Skrip CI/CD Fasa 2 + Hotfix .gdignore — Operasi Daulat
Menyuntik plugin Android native (DownloadManager, FileProvider, BroadcastReceiver,
REQUEST_INSTALL_PACKAGES & POST_NOTIFICATIONS) ke dalam android/build/ yang baru
diekstrak daripada android_source.zip Godot 4.6, serta memastikan penanda .gdignore
dan pembersihan fail *.import tersesat dalam folder res/.
"""
import os
import re
import shutil
import sys
import xml.etree.ElementTree as ET


def find_first(candidates):
    for c in candidates:
        if os.path.exists(c):
            return c
    return None


def ensure_gdignore(dirs):
    """Cipta fail .gdignore kosong supaya Godot tidak mengimbas folder Android build."""
    for target_dir in dirs:
        if os.path.isdir(target_dir):
            ignore_path = os.path.join(target_dir, ".gdignore")
            if not os.path.exists(ignore_path):
                with open(ignore_path, "w", encoding="utf-8", newline="\n") as f:
                    f.write("")
                print(f"[Overlay] Dicipta penanda .gdignore: {ignore_path}")
            else:
                print(f"[Overlay] Penanda .gdignore sudah wujud: {ignore_path}")


def clean_stray_imports(res_dirs):
    """Buang fail *.import tersesat dalam folder res/ supaya resource merger Gradle tidak gagal."""
    seen = set()
    removed = 0
    for rdir in res_dirs:
        norm = os.path.normpath(rdir)
        if not os.path.isdir(norm) or norm in seen:
            continue
        seen.add(norm)
        for root_walk, _dirs, files_walk in os.walk(norm):
            for fname in files_walk:
                if fname.endswith(".import"):
                    fpath = os.path.join(root_walk, fname)
                    os.remove(fpath)
                    removed += 1
                    print(f"[Overlay] Dibuang fail import tersesat: {fpath}")
    if removed > 0:
        print(f"[Overlay] Jumlah fail *.import dibuang daripada res/: {removed}")
    else:
        print("[Overlay] Tiada fail *.import tersesat dalam folder res/.")


def main():
    repo_root = os.getcwd()
    android_dir = os.path.join(repo_root, "android")
    build_dir = os.path.join(repo_root, "android", "build")
    overlay_dir = os.path.join(repo_root, "android_updater_overlay")

    if not os.path.isdir(build_dir):
        raise SystemExit(f"ERROR: Direktori {build_dir} tidak wujud. Pastikan android_source.zip telah diekstrak.")
    if not os.path.isdir(overlay_dir):
        raise SystemExit(f"ERROR: Direktori {overlay_dir} tidak wujud.")

    # 0. Pastikan android/.gdignore & android/build/.gdignore wujud sebelum sebarang import Godot
    ensure_gdignore([android_dir, build_dir])

    # 1. Kesan susun atur src/ vs src/main/java/
    manifest_path = find_first([
        os.path.join(build_dir, "AndroidManifest.xml"),
        os.path.join(build_dir, "src", "main", "AndroidManifest.xml"),
    ])
    if not manifest_path:
        raise SystemExit("ERROR: AndroidManifest.xml tidak ditemui dalam android/build/.")

    use_main_java = os.path.isdir(os.path.join(build_dir, "src", "main", "java"))
    if os.path.isdir(os.path.join(build_dir, "src", "com", "godot", "game")):
        java_root = os.path.join(build_dir, "src")
        res_root = os.path.join(build_dir, "res")
    elif use_main_java:
        java_root = os.path.join(build_dir, "src", "main", "java")
        res_root = os.path.join(build_dir, "src", "main", "res")
    else:
        java_root = os.path.join(build_dir, "src")
        res_root = os.path.join(build_dir, "res")

    print(f"[Overlay] Manifest : {manifest_path}")
    print(f"[Overlay] Java root: {java_root}")
    print(f"[Overlay] Res root : {res_root}")

    # 1b. Bersihkan sebarang fail *.import yang mungkin tersesat dalam folder res/
    clean_stray_imports([
        res_root,
        os.path.join(build_dir, "res"),
        os.path.join(build_dir, "src", "main", "res"),
    ])

    # 2. Salin fail Java plugin & BroadcastReceiver
    src_java_dir = os.path.join(overlay_dir, "java", "com", "muzrc", "operasidaulat")
    dst_java_dir = os.path.join(java_root, "com", "muzrc", "operasidaulat")
    os.makedirs(dst_java_dir, exist_ok=True)
    for fname in os.listdir(src_java_dir):
        if fname.endswith(".java"):
            shutil.copy2(os.path.join(src_java_dir, fname), os.path.join(dst_java_dir, fname))
            print(f"[Overlay] Disalin Java: {fname} -> {dst_java_dir}")

    # 3. Salin fail XML FileProvider
    src_xml = os.path.join(overlay_dir, "res", "xml", "od_file_paths.xml")
    dst_xml_dir = os.path.join(res_root, "xml")
    os.makedirs(dst_xml_dir, exist_ok=True)
    shutil.copy2(src_xml, os.path.join(dst_xml_dir, "od_file_paths.xml"))
    print(f"[Overlay] Disalin XML : od_file_paths.xml -> {dst_xml_dir}")

    # 4. Patch AndroidManifest.xml (idempotent + semak kesahihan XML)
    with open(manifest_path, "r", encoding="utf-8") as f:
        manifest_text = f.read()

    permissions = [
        "android.permission.INTERNET",
        "android.permission.ACCESS_NETWORK_STATE",
        "android.permission.REQUEST_INSTALL_PACKAGES",
        "android.permission.POST_NOTIFICATIONS",
        "android.permission.WAKE_LOCK",
    ]
    perm_insert_lines = []
    for p in permissions:
        if f'android:name="{p}"' not in manifest_text:
            perm_insert_lines.append(f'    <uses-permission android:name="{p}" />')

    if perm_insert_lines:
        block = "\n".join(perm_insert_lines) + "\n"
        m_app = re.search(r"<application\b", manifest_text)
        if not m_app:
            raise SystemExit("ERROR: Tag <application> tidak ditemui dalam AndroidManifest.xml.")
        manifest_text = manifest_text[:m_app.start()] + block + manifest_text[m_app.start():]
        print(f"[Overlay] Ditambah {len(perm_insert_lines)} permission ke AndroidManifest.xml.")

    app_inject_parts = []
    if 'org.godotengine.plugin.v2.OperasiDaulatUpdater' not in manifest_text:
        app_inject_parts.append(
            '        <meta-data\n'
            '            android:name="org.godotengine.plugin.v2.OperasiDaulatUpdater"\n'
            '            android:value="com.muzrc.operasidaulat.OperasiDaulatUpdaterPlugin" />'
        )
    # Jika manifest tempatan lama masih guna androidx.core.content.FileProvider untuk odupdater, tukar ke subkelas unik
    if '.odupdater.fileprovider' in manifest_text and 'com.muzrc.operasidaulat.OdUpdaterFileProvider' not in manifest_text:
        manifest_text, replaced_n = re.subn(
            r'(<provider\b[^>]*?)android:name="androidx\.core\.content\.FileProvider"([^>]*?android:authorities="\$\{applicationId\}\.odupdater\.fileprovider")',
            r'\1android:name="com.muzrc.operasidaulat.OdUpdaterFileProvider"\2',
            manifest_text,
            flags=re.S,
        )
        if replaced_n > 0:
            print(f"[Overlay] Ditukar {replaced_n} blok FileProvider lama ke OdUpdaterFileProvider.")

    if 'com.muzrc.operasidaulat.OdUpdaterFileProvider' not in manifest_text:
        app_inject_parts.append(
            '        <provider\n'
            '            android:name="com.muzrc.operasidaulat.OdUpdaterFileProvider"\n'
            '            android:authorities="${applicationId}.odupdater.fileprovider"\n'
            '            android:exported="false"\n'
            '            android:grantUriPermissions="true">\n'
            '            <meta-data\n'
            '                android:name="android.support.FILE_PROVIDER_PATHS"\n'
            '                android:resource="@xml/od_file_paths" />\n'
            '        </provider>'
        )
    if 'com.muzrc.operasidaulat.DownloadCompleteReceiver' not in manifest_text:
        app_inject_parts.append(
            '        <receiver\n'
            '            android:name="com.muzrc.operasidaulat.DownloadCompleteReceiver"\n'
            '            android:enabled="true"\n'
            '            android:exported="true">\n'
            '            <intent-filter>\n'
            '                <action android:name="android.intent.action.DOWNLOAD_COMPLETE" />\n'
            '            </intent-filter>\n'
            '        </receiver>'
        )

    if app_inject_parts:
        end_app_idx = manifest_text.rfind("</application>")
        if end_app_idx == -1:
            raise SystemExit("ERROR: Tag penutup </application> tidak ditemui dalam AndroidManifest.xml.")
        inject_block = "\n" + "\n".join(app_inject_parts) + "\n    "
        manifest_text = manifest_text[:end_app_idx] + inject_block + manifest_text[end_app_idx:]
        print(f"[Overlay] Disuntik {len(app_inject_parts)} komponen ke dalam <application>.")

    # Uji kesahihan XML hasil patch
    try:
        ET.fromstring(manifest_text)
    except ET.ParseError as e:
        raise SystemExit(f"ERROR: AndroidManifest.xml menjadi tidak sah selepas patch: {e}")

    with open(manifest_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(manifest_text)

    # 5. Tulis local.properties supaya Gradle jumpa Android SDK
    android_home = os.environ.get("ANDROID_HOME", "") or os.environ.get("ANDROID_SDK_ROOT", "")
    if android_home:
        lp_path = os.path.join(build_dir, "local.properties")
        with open(lp_path, "w", encoding="utf-8", newline="\n") as f:
            f.write(f"sdk.dir={android_home}\n")
        print(f"[Overlay] local.properties ditulis: sdk.dir={android_home}")

    # 6. Log ringkas config.gradle / build.gradle untuk semakan log CI
    for gf in ("config.gradle", "build.gradle"):
        gp = os.path.join(build_dir, gf)
        if os.path.exists(gp):
            with open(gp, "r", encoding="utf-8", errors="replace") as f:
                lines = f.read().splitlines()
            print(f"[Overlay] Ringkasan {gf}:")
            for ln in lines:
                s = ln.strip()
                if any(k in s for k in ("compileSdk", "targetSdk", "minSdk", "buildTools", "javaVersion", "sourceCompatibility", "androidx.core", "godot-lib")):
                    print(f"   {s}")

    # 7. Pastikan gradlew boleh laksana
    gradlew = os.path.join(build_dir, "gradlew")
    if os.path.exists(gradlew):
        os.chmod(gradlew, 0o755)

    print("[Overlay] Selesai tanpa ralat!")


if __name__ == "__main__":
    main()
