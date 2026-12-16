# Implementation Roadmap — DompetKu

Roadmap diurutkan berdasarkan ketergantungan teknis. Jangan membangun fitur keuangan sebelum fondasi database terenkripsi terbukti berjalan pada Android emulator dan perangkat fisik.

## Prinsip Delivery

- Satu fase diselesaikan dan diverifikasi sebelum fase berikutnya.
- Setiap fase menghasilkan kode yang bisa dijalankan.
- Buat unit/widget/integration tests bersama fitur, bukan setelah semua fitur selesai.
- Jangan gunakan dummy persistence untuk menggantikan database final di fase akhir.
- Setiap perubahan schema wajib punya migration dan test.
- Semua pekerjaan harus dicatat dalam `IMPLEMENTATION_STATUS.md`.

## Phase 0 — Repository and Toolchain Audit

### Tasks
- Periksa repository saat ini; jangan menimpa file tanpa membaca.
- Jalankan `flutter doctor -v`.
- Catat Flutter, Dart, Android SDK, Gradle, Java, emulator, dan versi dependency.
- Buat skeleton Flutter app Android.
- Buat folder docs dan commit baseline.
- Konfigurasikan lints, formatter, dan test runner.

### Gate
- `flutter analyze` bersih.
- `flutter test` berjalan.
- App menampilkan shell kosong pada emulator.

## Phase 1 — Design System and Navigation

### Tasks
- Implement Material 3 light/dark theme dari DESIGN.md.
- Implement typography, spacing, semantic colors, reusable buttons, fields, cards, empty/error states.
- Implement bottom navigation: Beranda, Transaksi, Tabungan, Laporan.
- Setup go_router dan route guard sementara.
- Buat screen shell untuk semua fitur.

### Gate
- Semua screen dapat dinavigasi.
- Widget test untuk navigation dan theme.
- Tampilan diuji pada 360 dp dan 393 dp.

## Phase 2 — Encrypted Persistence Foundation (Critical Gate)

### Tasks
- Integrasikan Drift dan SQLite3MultipleCiphers melalui build hook yang sesuai versi.
- Buat `DatabaseKeyManager` memakai CSPRNG dan secure storage.
- Implement encrypted database opener.
- Pilih cipher authenticated secara eksplisit; cek runtime cipher availability.
- Pastikan PRAGMA key dilakukan sebelum query/schema access.
- Implement DB close/reopen lifecycle.
- Aktifkan foreign keys dan schema versioning.
- Atur Android backup exclusion untuk database/secure storage.
- Buat database test: create, write, close, reopen, wrong key, file ciphertext, migration.

### Gate — wajib lulus sebelum Phase 3
- Database benar-benar terenkripsi pada debug dan release build.
- Build tidak fallback ke SQLite plaintext.
- Key tidak berada di file biasa atau source code.
- Wrong key ditolak.
- Data persisten setelah force close/reopen.

## Phase 3 — App Lock and Onboarding

### Tasks
- Welcome/onboarding.
- Saldo awal wallet singleton.
- Buat PIN, konfirmasi, Argon2id PIN verifier.
- Integrasikan local_auth biometric.
- PIN fallback dan cooldown bertingkat.
- Auto-lock lifecycle.
- Privacy overlay pada recent-apps; FLAG_SECURE sesuai kebijakan layar.
- Setup status keamanan dan recovery UX.

### Gate
- Tidak bisa masuk layar sensitif sebelum unlock.
- Biometrik dan fallback PIN diuji pada emulator/perangkat.
- App lock tidak memblokir worker backup yang memang menggunakan secure storage tanpa biometric gate.

## Phase 4 — Core Ledger: Income and Expense

### Tasks
- Buat schema wallet, category, transaction.
- Seed kategori default.
- Repository + DAO + use cases.
- Tambah pemasukan dan pengeluaran.
- Daftar transaksi, detail, edit, hapus.
- Filter tanggal/jenis/kategori dan pencarian catatan.
- Saldo berasal dari query ledger.
- Implement adjustment-in/out untuk koreksi saldo.

### Gate
- Acceptance test PRD bagian transaksi lulus.
- Semua mutasi lokal bekerja offline.
- Tidak ada floating-point nominal.

## Phase 5 — Savings Goals

### Tasks
- Schema savings_goal dan savings_transaction.
- Daftar target, buat/edit/archive target.
- Detail target dan progress.
- Setor dan tarik.
- Validasi available balance/goal balance.
- Atomic transaction untuk deposit/withdrawal.
- Pastikan transfer tidak dihitung sebagai income/expense.

### Gate
- Invariant `managed_total = available_balance + savings_balance` tetap benar setelah semua skenario.
- Saldo tidak dapat negatif lewat alur UI.
- Test konkurensi transaksi/tabungan lulus.

## Phase 6 — Budgets and Reports

### Tasks
- Schema budget unique per category/month/year.
- Budget editor.
- Budget progress dan thresholds.
- Dashboard queries.
- Monthly summary, category breakdown, date-range report.
- Chart UI.
- Export CSV jika waktunya sesuai P1.

### Gate
- Budget menghitung expense saja.
- Transfer tabungan tidak mengubah spending.
- Edit/delete transaction memperbarui laporan.
- Query menggunakan index dan paging.

## Phase 7 — Backup Encryption and Local Restore

### Tasks
- Definisikan backup format version 1.
- Serializer logical snapshot dan validator.
- Password backup setup dan confirmation.
- Argon2id KDF dan AES-256-GCM envelope.
- File export/import terenkripsi lokal.
- Staging DB restore dengan key baru.
- Integrity checks dan preview sebelum replace.
- Backup format fixture/version migration tests.

### Gate
- Roundtrip export/import berhasil.
- Wrong password/tampered file ditolak.
- Restore failure tidak merusak DB aktif.

## Phase 8 — Google Drive and Background Auto Backup

### Tasks
- Setup Google Cloud project, OAuth consent, Android SHA-1/SHA-256, Drive API.
- Integrasikan Google Sign-In dan scope drive.appdata saja.
- Implement Drive AppData service: list, create, update, download, delete/retention.
- WorkManager one-time unique task setelah data berubah.
- Periodic 24h backup fallback dengan network constraint.
- Retry/backoff, status states, auth-required handling.
- Snapshot lock agar backup tidak berjalan saat restore/migration.
- Integrasi status backup UI.

### Gate
- Backup upload berhasil pada akun Google test.
- Restore dari Drive berhasil pada clean install/perangkat kedua.
- Worker yang tertunda tidak menghapus backup terakhir.
- Status sukses hanya setelah server mengonfirmasi.
- Auth-required muncul jika token perlu interaksi.

## Phase 9 — Hardening, QA, and Release

### Tasks
- Threat-model review.
- Test privacy/log redaction.
- Test app backup exclusion dan restore Android Auto Backup.
- Test release R8/ProGuard/native assets.
- Test berbagai ABI dan minimum supported Android.
- Test low storage, no network, server rate limit, process kill, device reboot, force-stop behavior.
- Accessibility audit.
- Crash handling (tanpa data finansial).
- App icon, package id, versioning, privacy policy, store listing.
- Build signed APK/AAB.

### Gate — MVP release
- Semua acceptance P0 PRD lulus.
- Tidak ada defect blocker/data-loss.
- Backup/restore teruji lintas instalasi.
- Security checklist ditandatangani.

## Definition of Done per Task

1. Kode mengikuti arsitektur dan konvensi repository.
2. `dart format` dijalankan.
3. `flutter analyze` bersih atau warning dijelaskan.
4. Unit/widget/integration test yang relevan ditambahkan.
5. Tidak ada secret atau data keuangan dalam log.
6. State loading/empty/error/success tersedia.
7. Dokumentasi atau status implementasi diperbarui.
8. Fitur diuji di emulator Android; fitur enkripsi/backup juga diuji build release/perangkat fisik.

## Perintah Verifikasi Standar

```bash
flutter doctor -v
flutter pub get
dart format .
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter test integration_test
flutter run -d <android-device-id>
flutter build apk --release
flutter build appbundle --release
```

Jalankan hanya perintah build_runner jika project memakai code generation. Ganti `<android-device-id>` dengan ID emulator/perangkat yang terdeteksi dari `flutter devices`.
