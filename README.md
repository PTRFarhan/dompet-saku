# Dompet Saku

Pencatat uang masuk dan keluar untuk Android dan website, dengan satu akun Firebase.

* **Android (APK):** catat manual, dan catat otomatis dari notifikasi e-wallet atau bank (DANA, ShopeePay, SeaBank, GoPay, OVO, BCA, BRI, Mandiri, BNI, dan lainnya).
* **Website:** catat manual, lihat riwayat, atur target. Data sama dengan aplikasi.
* **Target harian:** notifikasi saat pengeluaran mulai mepet, lewat target (boros), atau terlalu sedikit pada pukul 20.00 (irit).
* **Target pemasukan bulanan** dan **target tabungan** dengan progres.
* **Login:** email dan password, atau akun Google.

## Alamat

* Website: `https://ptrfarhan.github.io/dompet-saku/`
* APK terbaru: `https://ptrfarhan.github.io/dompet-saku/dompet-saku.apk`, atau menu **Releases** di repo ini.

## Publish sekali klik (Windows)

1. Ekstrak zip, lalu klik dua kali **PUBLISH.bat**.
2. Skrip memasang Git dan GitHub CLI jika belum ada, lalu membuka browser untuk login GitHub (bisa memilih akun).
3. Skrip membuat repo, mengisi GitHub Secrets dari folder `_rahasia`, mengaktifkan GitHub Pages, mengunggah kode, lalu menunggu build selesai.
4. Untuk update berikutnya, cukup jalankan PUBLISH.bat lagi.

Folder `_rahasia` berisi keystore dan konfigurasi Firebase. Folder ini tidak ikut diunggah ke GitHub. Simpan cadangannya baik-baik.

## Cara kerja build

Setiap ada perubahan di branch `main`, GitHub Actions (`.github/workflows/build.yml`) akan:

1. Melengkapi proyek Flutter (`flutter create`) lalu menyesuaikan Gradle (`tool/patch_android.py`).
2. Membuat APK rilis yang ditandatangani keystore dari GitHub Secrets.
3. Membuat website lalu menerbitkannya ke GitHub Pages.
4. Membuat rilis GitHub berisi APK.

Build juga bisa dijalankan manual dari tab **Actions → Build APK dan Website → Run workflow**.

## GitHub Secrets yang dibutuhkan

Isi di **Settings → Secrets and variables → Actions → New repository secret**:

| Nama | Isi |
| --- | --- |
| `KEYSTORE_BASE64` | Isi file `release.jks.base64.txt` |
| `KEYSTORE_PASSWORD` | Password keystore |
| `GOOGLE_SERVICES_JSON` | Isi lengkap file `google-services.json` |
| `FIREBASE_WEB_API_KEY` | Nilai `apiKey` dari config web Firebase |

Kunci dan konfigurasi tidak disimpan di repo supaya aman walaupun repo bersifat publik.

## Struktur data Firestore

```
users/{uid}                    profil dan pengaturan target
users/{uid}/transactions/{id}  transaksi (type, amount, category, wallet, note, date, source)
users/{uid}/goals/{id}         target tabungan (name, target, saved, deadline)
```

Aturan keamanan ada di `firestore.rules`: setiap akun hanya bisa membaca dan menulis datanya sendiri.

## Catatan pemasangan APK

1. Izinkan pemasangan dari sumber tidak dikenal saat diminta.
2. Buka aplikasi, masuk, lalu di tab **Akun** ketuk **Aktifkan** akses notifikasi.
3. Jika tombol Dompet Saku di pengaturan akses notifikasi tidak bisa diaktifkan (Android 13 ke atas), buka **Info aplikasi → titik tiga → Izinkan setelan terbatas**, lalu ulangi langkah 2.
