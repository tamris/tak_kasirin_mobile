# Laporan Audit Keamanan & Kesiapan Production — TakKasirin Mobile (Flutter)

- **Tanggal Audit**: 31 Desember 2026
- **Project**: `tak_kasirin_mobile` (`com.takkasirin.pos`, v1.0.0+1)
- **Cakupan**: Pemetaan Arsitektur `lib/`, Storage & Auth, Networking & Update, 7 Controller Bisnis Utama, Config Production Android/iOS, Performa/Memory Leak, Kebersihan Sesi, Signing, Deep Link, & Dependency.
- **Status Static Analysis & Test**:
  - `flutter analyze --no-pub`: **No issues found (0 error, 0 warning)**
  - `flutter test`: **25/25 passed**
  - `git ls-files` (file sensitif): **0 file sensitif ter-track** (`.jks`, `key.properties`, `.env`, dll. aman)

---

## Ringkasan Rencana Perbaikan Berdasarkan Prioritas

### 🔴 CRITICAL (Wajib Diperbaiki Sebelum Rilis Skala Luas)

| No | Area | File & Baris | Temuan | Rencana Perbaikan | Dampak Perbaikan |
|---|---|---|---|---|---|
| C1 **[FIXED]** | Penyimpanan Kredensial | `lib/app/data/services/storage_service.dart` (`saveToken`, `saveActivePin`, `hashPin`) | `auth_token` (Bearer Sanctum) dan `active_cashier_pin` (PIN 6 digit kasir) disimpan dalam bentuk **plaintext** di `SharedPreferences`. Selain itu, `cashier_pin_hashes` memakai SHA-256 dengan salt statis hardcoded (`tak_kasirin_pos_salt_$pin`) yang mudah di-brute-force jika file lokal diakses. | Migrasi penyimpanan `auth_token`, `active_cashier_pin`, dan hash PIN ke **`flutter_secure_storage`** (Android Keystore / iOS Keychain) dengan salt unik per perangkat/user (atau PBKDF2/Argon2 untuk verifikasi PIN offline). | Melindungi token sesi & PIN kasir dari pencurian data melalui akses root/backup perangkat tanpa mengubah alur login kasir. |

---

### 🟠 HIGH (Sangat Disarankan Sebelum Rilis Production)

| No | Area | File & Baris | Temuan | Rencana Perbaikan | Dampak Perbaikan |
|---|---|---|---|---|---|
| H1 **[FIXED]** | Validasi URL Update APK | `lib/app/data/services/app_update_service.dart` (L187–197) | `_openDownloadUrl(downloadUrl)` meneruskan URL dari API langsung ke `MethodChannel('com.takkasirin.pos/permissions')` (`openUrl`) tanpa validasi skema `https://` maupun whitelist domain resmi. | Validasi `Uri.tryParse(url)`, wajibkan `scheme == 'https'` dan `host` dalam whitelist resmi (`takkasirin.appslab.ai.id`, `github.com`, `objects.githubusercontent.com`). | Mencegah serangan *open redirect* atau unduhan APK palsu jika terjadi kompromi respons API/MITM. |
| H2 **[FIXED]** | Hardening Build Release | `android/app/build.gradle.kts` (L47–55) | `buildTypes.release` belum mengaktifkan `isMinifyEnabled = true` dan `isShrinkResources = true` (R8/ProGuard). | Aktifkan R8/ProGuard di `buildTypes.release`, tambahkan `proguard-rules.pro`, dan bangun APK rilis dengan `--obfuscate --split-debug-info=build/app/outputs/symbols`. | Memperkecil ukuran APK dan mempersulit *reverse engineering* terhadap logika bisnis & endpoint API. |
| H3 **[FIXED]** | Memory Leak Controller | `lib/app/modules/shift/controllers/cash_flow_controller.dart` (L28–29) | `amountController` dan `notesController` (`TextEditingController`) tidak pernah di-`dispose()` karena tidak ada `onClose()`. | Tambahkan override `onClose()` untuk memanggil `amountController.dispose()` dan `notesController.dispose()`. | Mencegah kebocoran memori saat kasir sering membuka-tutup dialog Arus Kas. |
| H4 **[FIXED]** | Kebersihan Sesi Logout | `lib/app/modules/auth/controllers/auth_controller.dart` (L243–253) & `online_order_polling_service.dart` | Saat `logout()`, `OnlineOrderPollingService` (permanent `GetxService`) tidak dihentikan (`stopPolling()`), dan `clearAuth()` memakai default `keepActiveShift: true`. | Panggil `Get.find<OnlineOrderPollingService>().stopPolling()` saat logout dan pastikan state shift/sesi kasir sebelumnya tidak terbawa ke kasir berikutnya. | Menghentikan request background yang tidak perlu setelah logout dan mencegah kebocoran konteks shift antar kasir. |

---

### 🟡 MEDIUM (Disarankan untuk Stabilitas & Kebersihan Production)

| No | Area | File & Baris | Temuan | Rencana Perbaikan | Dampak Perbaikan |
|---|---|---|---|---|---|
| M1 **[FIXED]** | Android Manifest Hardening | `android/app/src/main/AndroidManifest.xml` (L10–13) | `android:allowBackup="false"` dan `android:usesCleartextTraffic="false"` belum dideklarasikan secara eksplisit. | Tambahkan `android:allowBackup="false"` dan `android:usesCleartextTraffic="false"` pada tag `<application>`. | Mencegah ekstraksi `SharedPreferences` melalui ADB/Cloud Backup dan memblokir trafik HTTP cleartext. |
| M2 **[FIXED]** | Memory Leak Dialog | `pin_login_view.dart` (L414–415), `shift_dialogs.dart`, `online_order_card.dart` | `TextEditingController` dibuat lokal di dalam method `Get.dialog(...)` tanpa di-`dispose()` saat dialog ditutup. | Panggil `.dispose()` pada `.whenComplete()` setelah `Get.dialog(...)` atau gunakan `StatefulWidget` dialog. | Menghilangkan memory leak bertahap selama shift panjang (8–12 jam). |
| M3 **[FIXED]** | Sanitasi Error Mentah | `transactions_controller.dart` (L913) & `open_bills_controller.dart` (L386) | Masih ada 2 titik yang mengirim `e.toString()` langsung ke `AppSnackbar.danger(...)`. | Ganti dengan `ApiProvider.getErrorMessage(e)` atau pesan ramah pengguna. | Menjaga konsistensi UX agar kasir tidak pernah melihat pesan exception teknis mentah. |
| M4 **[FIXED]** | Validasi Input Slug & URL | `pin_login_view.dart` (L540–560) & `settings_controller.dart` (L196–207) | Input `tenantSlug` belum divalidasi dengan regex (`^[a-z0-9-]+$`) dan `saveBaseUrl()` belum memvalidasi skema `https://`. | Tambahkan validasi regex slug outlet dan validasi `Uri.tryParse` + `https` untuk URL server. | Mencegah header `X-Tenant-Slug` tidak valid atau salah konfigurasi URL non-HTTPS. |
| M5 **[FIXED]** | Unpinned Dependency | `pubspec.yaml` (L65) | `material_ui: any` tidak di-pin ke versi spesifik. | Hapus jika tidak dipakai di `lib/`, atau pin ke versi spesifik (misal `^1.13.0`). | Mencegah breaking change tak terduga dan mengurangi risiko supply-chain saat `pub upgrade`. |

---

### 🟢 LOW (Optimasi & Best Practice Tambahan)

| No | Area | File & Baris | Temuan | Rencana Perbaikan | Dampak Perbaikan |
|---|---|---|---|---|---|
| L1 **[FIXED]** | Least Privilege Permission | `android/app/src/main/AndroidManifest.xml` (L7–8) | Izin `READ_MEDIA_AUDIO` & `READ_EXTERNAL_STORAGE` masih ada meski fitur custom sound di-hide. | Cabut izin tersebut jika fitur custom sound tidak dipakai di rilis production. | Mengurangi izin yang diminta ke pengguna dan mempermudah review Play Store. |
| L2 **[FIXED]** | Efisiensi Polling & Sync | `pos_controller.dart` (L80) & `online_order_polling_service.dart` (L61) | Bootstrap sync tiap 30 detik & polling order tiap 5 detik (komentar 12 detik). | Naikkan interval bootstrap ke 60–120 detik dan polling order ke 12–15 detik (atau nonaktifkan jika fitur Online Order mati). | Menghemat baterai perangkat kasir dan menekan beban server SaaS saat banyak outlet aktif bersamaan. |
| L3 **[FIXED]** | Git Hygiene `.env` | `.gitignore` | Root `.gitignore` belum mencantumkan `.env` / `.env.*`. | Tambahkan `.env` dan `.env.*` ke root `.gitignore`. | Mencegah kebocoran credential jika suatu saat project menggunakan `.env`. |
| L4 **[FIXED]** | Kesiapan iOS & Proteksi Layar | `ios/Runner/Info.plist`, `pin_login_view.dart` | Belum ada `NSBluetoothAlwaysUsageDescription` untuk iOS; layar PIN belum pakai `FLAG_SECURE`. | Tambahkan deskripsi Bluetooth sebelum rilis iOS; pertimbangkan `FLAG_SECURE` di layar PIN jika dibutuhkan. | Kesiapan submit App Store dan perlindungan tambahan terhadap screenshot di layar PIN. |

---

## Ringkasan Kondisi yang Sudah Aman
- **Zero WebView**: Tidak ada package WebView di `pubspec.yaml`.
- **Zero Deep Link**: Tidak ada intent-filter Deep Link/App Link yang berisiko parameter injection.
- **Zero Console Leak**: Tidak ada `print()` / `debugPrint()` sensitif pada 7 controller bisnis utama.
- **Signing & Keystore Aman**: `takkasirin-release.jks` dan `key.properties` ter-ignore penuh oleh Git.
- **Offline-First & Multi-Tenant**: Isolasi tenant via Sanctum + `X-Tenant-Slug`, auto-clear cache saat ganti outlet, dan disk cache permanen untuk logo struk thermal sudah berjalan baik.
