# Technical Architecture
## DompetKu — Flutter Android

- Versi dokumen: 1.0
- Tanggal verifikasi referensi: 5 Desember 2026
- Platform target: Android MVP

## 1. Ringkasan Arsitektur

DompetKu menggunakan pendekatan feature-first dengan pemisahan UI/presentation dan data layer sebagaimana pola arsitektur Flutter (View, ViewModel, Repository, Service). Domain/use-case layer dipakai untuk aturan keuangan yang dipakai lintas fitur atau memerlukan transaksi atomik. Flutter merekomendasikan separation of concerns, repository pattern, ViewModel, dependency injection, unidirectional data flow, dan test untuk setiap layer.

### Diagram konteks

```mermaid
flowchart TB
    UI[Flutter UI - Material 3] --> VM[ViewModels / Riverpod Notifiers]
    VM --> UC[Domain Use Cases]
    UC --> REPO[Repositories]
    REPO --> DB[Drift Database]
    DB --> ENC[SQLite3MultipleCiphers]
    ENC --> FS[Private App Storage]
    REPO --> KS[Secure Storage / Android Keystore]
    REPO --> PREF[Preferences]
    REPO --> BACKUP[Backup Orchestrator]
    BACKUP --> CRYPTO[Backup Crypto Service]
    BACKUP --> WM[WorkManager]
    BACKUP --> DRIVE[Google Drive API - appDataFolder]
```

## 2. Stack Final

| Area | Pilihan | Catatan |
|---|---|---|
| SDK | Flutter stable + Dart stable | Kunci versi toolchain di README/CI |
| UI | Material 3 | Theme extension untuk design tokens |
| State management | flutter_riverpod | Provider/notifier per feature, dependency injection |
| Navigation | go_router | Typed route bila generator dipakai |
| Local DB | drift + sqlite3 | Relational, reactive, migration, transactions |
| DB encryption | SQLite3MultipleCiphers via sqlite3 build hook | Gunakan cipher authenticated dan verifikasi runtime |
| Key storage | flutter_secure_storage | Android default RSA-OAEP + AES-GCM wrapping; review opsi saat integrasi |
| App lock | local_auth + PIN verifier | Biometric prompt dan PIN fallback aplikasi |
| Backup crypto | cryptography | AES-GCM dan Argon2id; benchmark memori/waktu di device |
| Background | workmanager | Android WorkManager wrapper |
| Drive auth | google_sign_in | Request only drive.appdata scope |
| Drive REST | googleapis/googleapis_auth atau REST client berbasis http | Jangan minta scope Drive luas |
| Serialization | json_serializable / freezed (opsional) | Versioned backup DTO |
| Date/locale | intl | id_ID, Rupiah, local date |
| IDs | uuid | ID stabil untuk transaksi dan goals |
| Charts | fl_chart atau package chart setara | Pilih setelah design prototype |
| Tests | flutter_test, integration_test, mocktail | Unit, widget, integration |

Baseline package yang dicek pada tanggal dokumen: `drift 2.35.4`, `flutter_secure_storage 11.2.0`, `local_auth 3.0.2`, `workmanager 0.10.10`, `google_sign_in 7.2.0`, `cryptography 2.9.0`. Jangan pin secara buta; periksa kompatibilitas dan changelog, lalu simpan lockfile.

## 3. Prinsip Arsitektur

1. UI tidak mengakses database, secure storage, atau Google API secara langsung.
2. ViewModel/Notifier hanya mengorkestrasi state tampilan dan memanggil use case/repository.
3. Repository menjadi sumber data utama untuk tiap domain.
4. Semua perubahan ledger keuangan terjadi melalui use case dan transaksi database.
5. Nominal uang menggunakan integer Rupiah.
6. Offline-first: transaksi lokal tidak pernah menunggu backup/network.
7. Backup adalah snapshot satu arah; bukan sync conflict resolution.
8. Semua data sensitif dienkripsi sebelum disimpan atau dikirim.
9. Tidak ada secret, OAuth token, PIN, atau key di source control.
10. Semua dependency penting di-wrap lewat interface agar mudah diuji/diganti.

## 4. Struktur Layer

### Presentation

- Screens dan reusable widgets.
- Riverpod Notifiers/ViewModels.
- Form validation ringan dan UI state.
- Navigasi hanya lewat go_router.
- Tidak memuat SQL atau aturan hitung saldo.

### Domain

- Entitas dan enum bisnis.
- Use cases: `CreateExpense`, `UpdateTransaction`, `CreateSavingsGoal`, `DepositSavings`, `WithdrawSavings`, `SetMonthlyBudget`, `GetDashboardSummary`, `RunBackup`, `RestoreBackup`.
- Interface repository.
- Money calculator/budget calculator.

### Data

- Drift tables/DAO.
- Repository implementations.
- Data mappers dan query models.
- File/backup serialization.
- Google Drive service adapter.
- Secure storage adapter.

### Core

- Encryption and key management.
- Database open/close lifecycle.
- WorkManager task registration.
- Error types and logging redaction.
- Theme tokens, formatters, validators.

## 5. Database Encryption

### 5.1 Rekomendasi implementasi

Untuk Drift versi modern, gunakan native database dengan SQLite3MultipleCiphers. Aktifkan build hook berikut di root `pubspec.yaml`:

```yaml
hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

Gunakan konfigurasi cipher secara eksplisit sebelum query apa pun dijalankan. Baseline cipher yang disarankan adalah ChaCha20-Poly1305 (`chacha20`) dari SQLite3MultipleCiphers karena default proyek ini menyediakan autentikasi integritas halaman. Coding agent harus memeriksa dokumentasi versi dependency yang benar, mengecek `PRAGMA cipher` saat startup, dan menolak membuka database jika build tidak benar-benar memiliki dukungan cipher.

Jangan gunakan mode AES-CBC tanpa autentikasi untuk database baru. Jangan menggunakan database SQLite standar sebagai fallback diam-diam.

### 5.2 Kunci database

- Generate key acak dengan CSPRNG 256-bit.
- Key tidak berasal dari PIN pengguna.
- Simpan key melalui `flutter_secure_storage` menggunakan implementasi Android Keystore.
- Gunakan konfigurasi secure storage yang sesuai untuk background worker; hindari biometric-required storage untuk database key jika worker harus membuka DB tanpa interaksi.
- Kunci disimpan hanya lokal dan tidak pernah ikut backup cloud.
- Pada restore ke perangkat baru, buat key database baru dan import data yang telah didekripsi.
- Jangan simpan key di SharedPreferences, file JSON, database, log, atau konstanta source code.

### 5.3 Lifecycle

- Startup: cek secure-storage key; jika belum ada dan database belum ada, buat key baru.
- Jika database ada tetapi key tidak ada, tampilkan kondisi pemulihan yang jelas; jangan buat key baru lalu menganggap database kosong.
- Open database hanya setelah app lock selesai untuk UI foreground.
- Saat lock, hentikan akses UI, clear sensitive state, tutup DB connection jika lifecycle memungkinkan.
- WorkManager boleh membuka DB untuk backup melalui secure storage key yang tidak memerlukan biometric prompt; data tetap terenkripsi di disk.
- Keystore loss/device reset harus ditangani sebagai kehilangan akses key lokal, bukan sebagai database kosong.

### 5.4 Database hardening

- Aktifkan foreign keys.
- Gunakan WAL hanya setelah verifikasi interaksi backup dan enkripsi. Database snapshot harus konsisten; jangan menyalin hanya file `.db` saat WAL masih mengandung data.
- Sediakan `PRAGMA integrity_check` untuk diagnostik sebelum backup/restore tertentu.
- Temporary database juga harus disimpan di direktori privat dan dihapus aman setelah proses.
- Jangan dump database plaintext ke temporary file untuk backup.

## 6. App Lock: PIN + Biometrik

- PIN minimal 6 digit, dikonfirmasi dua kali saat onboarding.
- Simpan verifier dengan Argon2id + salt unik. Jangan simpan PIN asli.
- Terapkan cooldown bertingkat setelah percobaan gagal; cooldown tidak boleh bergantung hanya pada state UI sementara.
- Biometrik menggunakan `local_auth`; cek ketersediaan dan tangani error/lockout.
- PIN aplikasi adalah fallback ketika biometrik tidak tersedia/gagal, selain mekanisme kredensial perangkat bila konfigurasi plugin menggunakannya.
- Pengguna harus bisa menonaktifkan biometrik setelah autentikasi PIN berhasil.
- Auto-lock default satu menit setelah tidak aktif; configurable: immediately, 1m, 5m, 15m.
- App lock adalah kontrol akses antarmuka. Enkripsi database tetap wajib karena PIN/biometrik UI bukan pengganti enkripsi at-rest.
- Untuk versi MVP, PIN tidak dipakai untuk mengenkripsi kunci DB atau backup. Pemisahan ini mencegah PIN pendek menjadi root key kriptografi.

## 7. Backup Cloud — Google Drive

### 7.1 Pilihan provider

Google Drive App Data Folder dengan OAuth scope `https://www.googleapis.com/auth/drive.appdata`. Folder ini hidden dan hanya dapat diakses oleh aplikasi pemilik melalui API. Google menyatakan folder App Data dapat dihapus jika pengguna menghapus data aplikasi dari Drive atau menghapus folder app data secara manual. Karena itu fitur ekspor manual tetap wajib.

### 7.2 Identitas dan otorisasi

- Aplikasi tidak mempunyai akun DompetKu.
- Google Sign-In hanya dipakai mengotorisasi lokasi backup.
- Minta hanya `drive.appdata`; jangan minta `drive` full access.
- Pengguna dapat memakai aplikasi lokal tanpa sign-in Google.
- Jangan meminta email/profile scope jika tidak dibutuhkan.
- Access token tidak boleh ditulis ke DB atau log.
- Jika silent authorization tidak tersedia ketika worker berjalan, set status `AUTH_REQUIRED`; minta pengguna login ulang pada foreground.

### 7.3 Format snapshot

Jangan mengupload raw database aktif yang masih menggunakan key perangkat. Buat logical snapshot versioned dari record domain. Format internal:

```json
{
  "format": "dompetku-backup",
  "formatVersion": 1,
  "schemaVersion": 1,
  "createdAtUtc": "2026-12-05T10:00:00Z",
  "appVersion": "1.0.0",
  "payload": {
    "wallet": {},
    "categories": [],
    "transactions": [],
    "savingsGoals": [],
    "savingsTransactions": [],
    "budgets": []
  }
}
```

Contoh di atas merupakan bentuk plaintext sebelum kompresi dan enkripsi; file yang diupload wajib terenkripsi. Jangan memasukkan PIN, local DB key, Keystore alias secrets, OAuth token, atau biometric settings ke payload.

### 7.4 Enkripsi backup

- Password backup berbeda dari PIN aplikasi.
- Sarankan passphrase panjang yang tidak digunakan pada layanan lain; pengguna harus mengonfirmasi dan menyimpannya sendiri.
- Derive 256-bit key dengan Argon2id, salt random minimal 16 byte, parameter minimal yang mengikuti OWASP (misalnya 19 MiB, 2 iterasi, parallelism 1) dan benchmark pada perangkat target.
- Encrypt dengan AES-256-GCM, nonce random 96-bit dan tag autentikasi.
- Version header harus menyimpan versi format, KDF, parameter KDF, salt, algoritma cipher, nonce, dan versi schema; header menjadi associated authenticated data bila implementasi mendukung.
- Simpan password backup pada secure storage lokal agar backup otomatis dapat berjalan; jangan pernah mengunggah password atau derived key.
- Proses restore pada perangkat baru meminta password backup untuk mengulang derivasi kunci.
- Jika pengguna mengganti password backup, buat snapshot terenkripsi baru dengan salt dan nonce baru.
- Jika salah password atau file termodifikasi, gagal secara tertutup dan jangan menyentuh database aktif.

### 7.5 Scheduling

- Ketika transaksi/budget/goal berubah, tandai `backupPending=true` dan enqueue unique one-time work (replace/coalesce policy yang aman).
- Saat app foreground dan jaringan tersedia, backup boleh berjalan setelah debounce singkat.
- Periodic backup fallback: sekali per 24 jam dengan network-connected constraint.
- Retry error jaringan/server dengan exponential backoff.
- Android dapat menunda waktu eksekusi; jangan menjanjikan backup tepat pada jam tertentu.
- Hindari upload saat database sedang restore/migrasi.
- Hanya satu backup worker berjalan dalam satu waktu.
- Status upload dianggap sukses hanya setelah Drive mengonfirmasi upload/update.

### 7.6 File retention

- Pertahankan satu snapshot terbaru dan satu sebelumnya.
- Upload snapshot baru dulu; hapus snapshot paling lama setelah snapshot baru diverifikasi.
- Jika upload gagal, backup yang lama tetap ada.
- Gunakan metadata backup id, checksum ciphertext, file id, tanggal, ukuran, schemaVersion.

### 7.7 Batasan AppDataFolder

Backup AppDataFolder tersembunyi di UI Drive, jadi pengguna tidak dapat mengunduhnya langsung melalui Drive UI. Pengguna harus restore dari aplikasi. Folder ini dapat dihapus dari pengaturan aplikasi/data Google Drive. Fitur ekspor manual `.dompetku-backup` ke penyimpanan pilihan pengguna adalah jalur tambahan yang wajib tersedia.

## 8. Restore Strategy

1. Authenticate Google Drive.
2. List backup metadata dari `appDataFolder`.
3. Pilih versi snapshot.
4. Download ciphertext ke cache privat.
5. Validasi header/size/checksum format.
6. Minta password backup.
7. Derive key dengan Argon2id.
8. Decrypt AES-GCM; autentikasi harus valid.
9. Parse JSON/zip dengan batas ukuran dan validasi tipe.
10. Validasi schema, referensi, nominal, ID unik, dan business invariants.
11. Buat database staging terenkripsi menggunakan device key baru.
12. Import record secara transaction.
13. Jalankan integrity check dan hitung ulang saldo.
14. Tampilkan preview kepada pengguna.
15. Setelah konfirmasi, close active DB dan atomically switch database file.
16. Reopen DB, verify, update local backup state.
17. Jika ada error, buang staging file dan pertahankan DB aktif.

Restore tidak merge data pada MVP. UI harus menjelaskan bahwa restore mengganti data lokal saat ini.

## 9. Background Work

- Gunakan `workmanager` plugin sebagai wrapper Android WorkManager.
- Callback background harus entry-point yang tidak dihapus tree-shaker.
- Inisialisasi Flutter binding/plugin sesuai panduan plugin.
- Worker hanya melakukan orchestration dan tidak berisi aturan perhitungan UI.
- Gunakan unique work name/tag.
- Gunakan network constraint; pilihan default MVP: network connected. Pengguna dapat memilih Wi-Fi only pada iterasi berikutnya.
- Periodic interval 24 jam; OS boleh menunda.
- Worker harus idempotent dan mampu melanjutkan dari status `PENDING`.
- Jangan jalankan worker saat ada restore/migration lock.
- Log hanya task id, durasi, status, dan error code yang telah disanitasi.

## 10. Domain Logic dan Repositories

Repository interfaces:

- `WalletRepository`
- `TransactionRepository`
- `CategoryRepository`
- `SavingsRepository`
- `BudgetRepository`
- `ReportRepository`
- `SecurityRepository`
- `BackupRepository`

Use cases wajib:

- `InitializeWallet`
- `CreateTransaction`
- `UpdateTransaction`
- `DeleteTransaction`
- `CreateSavingsGoal`
- `DepositToSavingsGoal`
- `WithdrawFromSavingsGoal`
- `CreateOrUpdateMonthlyBudget`
- `GetDashboardSummary`
- `GetMonthlyReport`
- `ScheduleBackup`
- `RunBackupNow`
- `RestoreBackup`

Semua nominal memakai `int` (Dart integer) dan disimpan sebagai `INTEGER` SQLite. Cek overflow saat agregasi.

## 11. Error Handling

Jenis error domain yang disarankan:

- `InsufficientAvailableBalance`
- `InsufficientSavingsBalance`
- `InvalidAmount`
- `DatabaseKeyUnavailable`
- `DatabaseCipherUnavailable`
- `DatabaseCorrupted`
- `BackupPasswordInvalid`
- `BackupIntegrityFailure`
- `BackupVersionUnsupported`
- `DriveAuthorizationRequired`
- `DriveRateLimited`
- `BackupNetworkUnavailable`
- `RestoreValidationFailure`

Error yang ditampilkan ke user harus aman, tidak menyertakan stack, key, token, atau path internal sensitif.

## 12. Testing Architecture

### Unit test

- kalkulasi saldo;
- kalkulasi budget;
- setoran/penarikan dan validasi saldo;
- serialisasi backup;
- KDF/encryption roundtrip;
- PIN verifier dan cooldown;
- retry policy backup.

### Repository/database test

- CRUD, foreign key, index;
- atomic transaction;
- migrasi schema;
- reopen database dengan key yang sama;
- gagal membuka DB dengan key salah;
- cek file tidak berisi SQLite plaintext header;
- query ringkasan dan laporan.

### Widget test

- onboarding;
- PIN unlock;
- form transaksi;
- form tabungan;
- budget editor;
- backup status/error state.

### Integration test

- offline transaction flow;
- app restart persistence;
- app lock;
- backup/restore lokal;
- Google Drive OAuth sandbox account;
- background WorkManager on Android emulator/device;
- restore ke clean install/perangkat kedua.

## 13. Android Build and Platform Setup

- `MainActivity`/FlutterActivity sesuai plugin yang digunakan. `local_auth` Android setup dapat meminta `FlutterFragmentActivity`; ikuti versi plugin terkunci.
- Tambahkan permission biometrik yang diwajibkan plugin.
- `android:allowBackup="false"` atau data extraction rules yang mengecualikan database dan secure-storage shared preferences; jangan mengandalkan Android Auto Backup untuk data DompetKu.
- Pastikan backup Google Drive AppData tetap bekerja terpisah dari Android Auto Backup.
- Jangan meminta permission storage luas; gunakan Storage Access Framework / file picker untuk ekspor/impor pengguna.
- Target/compile SDK mengikuti versi Flutter stable dan requirement Google Play saat rilis; jangan menulis angka SDK statis tanpa memeriksa toolchain saat build.
- Uji R8/ProGuard, ABI, dan native asset SQLite3MultipleCiphers pada release build.

## 14. Referensi Teknis

- Flutter app architecture: https://docs.flutter.dev/app-architecture/guide
- Flutter architecture recommendations: https://docs.flutter.dev/app-architecture/recommendations
- Drift encrypted database: https://drift.simonbinder.eu/platforms/encryption/
- SQLite3MultipleCiphers: https://utelle.github.io/SQLite3MultipleCiphers/
- flutter_secure_storage: https://pub.dev/packages/flutter_secure_storage
- local_auth: https://pub.dev/packages/local_auth
- Workmanager: https://pub.dev/packages/workmanager
- Android WorkManager periodic work: https://developer.android.com/develop/background-work/background-tasks/persistent/getting-started/define-work
- Google Drive App Data Folder: https://developers.google.com/workspace/drive/api/guides/appdata
- Google OAuth scopes: https://developers.google.com/identity/protocols/oauth2/scopes
- Argon2id/OWASP guidance: https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html
- Dart cryptography: https://pub.dev/packages/cryptography
