"""Menyesuaikan file Gradle hasil `flutter create` untuk Dompet Saku.

Dijalankan oleh GitHub Actions setelah `flutter create`. Langkahnya:
1. Menambahkan plugin Google Services (membaca google-services.json).
2. Mengganti package menjadi com.dompetsaku.app.
3. Menandatangani APK rilis dengan keystore dari GitHub Secrets.
4. Menambahkan pustaka Firebase dan WorkManager untuk kode Kotlin.
"""
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ANDROID = ROOT / "android"
APP = ANDROID / "app" / "build.gradle.kts"
SETTINGS = ANDROID / "settings.gradle.kts"
PKG = "com.dompetsaku.app"


def gagal(msg: str) -> None:
    print(f"::error::{msg}")
    sys.exit(1)


def patch_settings() -> None:
    if not SETTINGS.exists():
        gagal("android/settings.gradle.kts tidak ditemukan")
    s = SETTINGS.read_text()
    if "com.google.gms.google-services" in s:
        return
    m = re.search(r'^(\s*)id\("com\.android\.application"\)[^\n]*\n', s, re.M)
    if not m:
        gagal("Baris plugin com.android.application tidak ditemukan di settings.gradle.kts")
    indent = m.group(1)
    baris = f'{indent}id("com.google.gms.google-services") version "4.4.2" apply false\n'
    s = s[: m.end()] + baris + s[m.end():]
    SETTINGS.write_text(s)
    print("settings.gradle.kts: plugin google-services ditambahkan")


SIGNING = '''
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

'''

HEADER = "import java.io.FileInputStream\nimport java.util.Properties\n\n"

LOAD_PROPS = '''
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
'''

DEPS = '''
dependencies {
    implementation(platform("com.google.firebase:firebase-bom:34.0.0"))
    implementation("com.google.firebase:firebase-auth")
    implementation("com.google.firebase:firebase-firestore")
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.work:work-runtime-ktx:2.10.1")
}
'''


def patch_app() -> None:
    if not APP.exists():
        gagal("android/app/build.gradle.kts tidak ditemukan")
    s = APP.read_text()

    # 1. Plugin google-services
    if "com.google.gms.google-services" not in s:
        s, n = re.subn(r'(id\("com\.android\.application"\)\n)',
                       r'\1    id("com.google.gms.google-services")\n', s, count=1)
        if n == 0:
            gagal("Blok plugins di app/build.gradle.kts tidak sesuai dugaan")

    # 2. Package
    s, n1 = re.subn(r'namespace\s*=\s*"[^"]*"', f'namespace = "{PKG}"', s)
    s, n2 = re.subn(r'applicationId\s*=\s*"[^"]*"', f'applicationId = "{PKG}"', s)
    if n1 == 0 or n2 == 0:
        gagal("namespace/applicationId tidak ditemukan")

    # 3. minSdk minimal 23 (syarat Firebase Auth)
    s, n = re.subn(r'minSdk\s*=\s*[^\n]+', 'minSdk = maxOf(23, flutter.minSdkVersion)', s, count=1)
    if n == 0:
        gagal("minSdk tidak ditemukan")

    # 4. Tanda tangan rilis (pola resmi dokumentasi Flutter)
    if "import java.util.Properties" not in s:
        s = HEADER + s
    if "val keystoreProperties" not in s:
        m = re.search(r"^plugins\s*\{.*?^\}\n", s, re.S | re.M)
        if not m:
            gagal("Blok plugins tidak ditemukan")
        s = s[: m.end()] + LOAD_PROPS + s[m.end():]
    if 'create("release")' not in s:
        i = s.find("    buildTypes {")
        if i < 0:
            gagal("Blok buildTypes tidak ditemukan")
        s = s[:i] + SIGNING.lstrip("\n") + s[i:]
    s, n = re.subn(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
                   'signingConfig = signingConfigs.getByName("release")\n'
                   '            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")', s)
    if n == 0:
        gagal("signingConfig debug pada buildTypes release tidak ditemukan")

    # 5. Dependensi untuk kode Kotlin
    if "firebase-bom" not in s:
        s = s.rstrip() + "\n" + DEPS

    APP.write_text(s)
    print("app/build.gradle.kts sudah disesuaikan:")
    print(s)


def bersihkan_activity_bawaan() -> None:
    # flutter create membuat MainActivity di package dompet_saku. Kita pakai milik sendiri.
    bawaan = ANDROID / "app" / "src" / "main" / "kotlin" / "com" / "dompetsaku" / "dompet_saku"
    if bawaan.exists():
        shutil.rmtree(bawaan)
        print("MainActivity bawaan dihapus")


def patch_web() -> None:
    idx = ROOT / "web" / "index.html"
    if idx.exists():
        h = idx.read_text()
        h = re.sub(r"<title>.*?</title>", "<title>Dompet Saku</title>", h, flags=re.S)
        h = re.sub(r'<meta name="description" content="[^"]*">',
                   '<meta name="description" content="Catat uang masuk dan keluar, atur target harian, dan pantau tabungan.">', h)
        h = re.sub(r'<meta name="apple-mobile-web-app-title" content="[^"]*">',
                   '<meta name="apple-mobile-web-app-title" content="Dompet Saku">', h)
        if 'name="theme-color"' not in h:
            h = h.replace("</head>", '  <meta name="theme-color" content="#1B2430">\n</head>')
        idx.write_text(h)
    man = ROOT / "web" / "manifest.json"
    if man.exists():
        import json
        m = json.loads(man.read_text())
        m.update({
            "name": "Dompet Saku",
            "short_name": "Dompet Saku",
            "description": "Pencatat uang masuk dan keluar.",
            "background_color": "#F3F0E8",
            "theme_color": "#1B2430",
        })
        man.write_text(json.dumps(m, indent=2))
    print("web: judul dan manifest disesuaikan")


if __name__ == "__main__":
    patch_settings()
    patch_app()
    bersihkan_activity_bawaan()
    patch_web()
