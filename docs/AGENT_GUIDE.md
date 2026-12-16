# Coding Agent Guide — DompetKu

Dokumen ini adalah instruksi kerja untuk coding agent yang akan membangun DompetKu. Baca seluruh dokumen proyek sebelum mengubah kode.

## 1. Sumber Kebenaran

Urutan prioritas keputusan:

1. `PRD.md` — perilaku produk dan acceptance criteria.
2. `TECHNICAL_ARCHITECTURE.md` — arsitektur dan batas teknologi.
3. `DATABASE_SCHEMA.md` — kontrak data dan perhitungan.
4. `DESIGN.md` — UI/UX dan design tokens.
5. `IMPLEMENTATION_ROADMAP.md` — urutan pengerjaan.
6. File implementasi yang telah ada — pola lokal yang harus dipertahankan jika tidak bertentangan dengan dokumen.

Jangan menciptakan scope baru atau mengubah keputusan penting tanpa mencatat alasan dan dampaknya.

## 2. Prosedur Awal Wajib

Sebelum menulis kode:

1. Baca seluruh isi folder `docs/`.
2. Periksa struktur seluruh repository dan status Git.
3. Identifikasi apakah project sudah ada atau masih kosong.
4. Jalankan `flutter doctor -v` dan `flutter devices`.
5. Periksa `pubspec.yaml`, Android Gradle Plugin, Kotlin, manifest, min/target SDK, dan file build.
6. Identifikasi package yang sudah dipakai; jangan menambahkan dependency duplikat.
7. Buat `IMPLEMENTATION_STATUS.md` yang berisi fase aktif, pekerjaan selesai, pekerjaan berikutnya, test, blocker, dan keputusan.
8. Buat rencana task kecil untuk fase aktif sebelum implementasi.

Jangan menimpa project atau menghapus file yang sudah ada tanpa audit.

## 3. Cara Mengerjakan

- Kerjakan satu fase roadmap dalam satu waktu.
- Selesaikan gate fase sebelum lanjut.
- Jangan membuat seluruh aplikasi sekaligus dalam satu perubahan besar.
- Bangun vertical slice yang dapat dijalankan untuk tiap fitur.
- Setelah setiap bagian, jalankan format, analyze, test, dan run pada emulator.
- Jika test gagal, perbaiki penyebabnya; jangan menghapus test atau menurunkan assertion agar lulus.
- Perbarui `IMPLEMENTATION_STATUS.md` setiap menyelesaikan task.
- Jika dependency API berubah, baca changelog/dokumentasi versi yang benar sebelum memakai contoh kode.

## 4. Aturan Arsitektur dan Kode

- Feature-first folder, layer presentation/domain/data.
- Widget tidak boleh mengakses DAO, file, secure storage, atau API secara langsung.
- Semua database access melalui repository/DAO.
- Semua business rule saldo/tabungan/budget berada pada use case/domain service, bukan widget.
- Gunakan immutable state/model.
- Hindari singleton global yang tidak dikelola dependency injection.
- Repository interface dan implementation dipisah.
- Jangan menaruh logic finansial di query UI yang tersebar.
- Semua nominal integer Rupiah.
- Semua ID record stabil dan unik.
- Tanggal transaksi local date `YYYY-MM-DD`; audit timestamps UTC.
- Gunakan transaction database untuk operasi multi-record.
- Gunakan schema migration dan test untuk setiap perubahan.

## 5. Aturan Keamanan Wajib

- Jangan pernah hard-code database key, backup key, PIN, token Google, client secret, atau password.
- Jangan menggunakan PIN enam digit sebagai database encryption key.
- Kunci database lokal harus random, disimpan melalui secure storage/Android Keystore, dan tidak ikut backup cloud.
- Verifikasi cipher SQLite3MultipleCiphers tersedia sebelum membuka DB. Tidak boleh diam-diam fallback ke SQLite plaintext.
- Gunakan cipher authenticated baseline ChaCha20-Poly1305 dan dokumentasikan konfigurasi/build version yang benar-benar digunakan.
- Jangan dump DB plaintext ke cache/log/storage publik.
- Backup cloud harus didekripsi/enkripsi hanya di client; upload ciphertext saja.
- Backup memakai password pemulihan independen dari PIN aplikasi. Password/derived key tidak boleh dikirim ke Google Drive.
- Gunakan Argon2id dan AES-256-GCM dengan nonce/salt baru sesuai spesifikasi.
- Jangan memaksa biometric prompt pada storage key yang harus diakses WorkManager background.
- `local_auth` merupakan app lock, bukan satu-satunya enkripsi data.
- Jangan log isi transaksi, nominal, catatan, PIN, token, encryption key, atau file backup plaintext.
- Matikan Android Auto Backup untuk file sensitif; jangan menyalin Keystore-bound material ke device baru.
- Jangan meminta Google Drive full scope; cukup `drive.appdata`.
- Jangan menganggap background work berjalan tepat waktu.
- Jangan menyatakan backup sukses sebelum upload server dikonfirmasi.

## 6. Aturan Bisnis Wajib

- Saldo tersedia dihitung dari ledger, bukan counter yang bebas diedit.
- Setoran tabungan mengurangi available balance dan menambah savings balance.
- Penarikan tabungan menambah available balance dan mengurangi savings balance.
- Transfer tabungan bukan expense/income.
- Saldo target tidak boleh negatif.
- Available balance tidak boleh negatif melalui flow setoran; jika transaksi expense di masa lalu diedit menjadi kondisi saldo negatif, tampilkan keadaan saldo negatif/inkonsistensi yang bisa ditinjau; jangan menghapus histori diam-diam.
- Budget menghitung EXPENSE saja.
- Archived categories/goals tetap ada untuk menjaga histori.
- Restore mengganti snapshot lokal di MVP; tidak merge.

## 7. UI/UX Wajib

- Ikuti `DESIGN.md`.
- Gunakan Material 3 dan design tokens.
- Utamakan nominal dan pencatatan cepat.
- Setiap screen memiliki loading, empty, success, dan error states yang sesuai.
- Gunakan numeric keyboard untuk nominal.
- Jangan tampilkan placeholder data dummy sebagai data aktual.
- Sediakan hide balance.
- Semua destructive action memerlukan konfirmasi.
- Gunakan label/semantics dan touch target 48 dp.
- Uji tampilan pada emulator 360 dp dan 393 dp.

## 8. Instruksi Khusus Backup

Implementasikan backup dalam langkah terpisah:

1. Serializer dan format version.
2. Enkripsi/dekripsi lokal.
3. File export/import manual.
4. Staging restore dan atomic replace.
5. Google Drive integration.
6. WorkManager scheduling.

Jangan menguji Google Drive sebelum roundtrip lokal berhasil. Jangan meng-upload raw SQLite DB yang masih terikat ke device key. Gunakan logical snapshot yang bisa dimigrasikan.

Backup file minimal mempunyai header yang memuat:
- magic identifier;
- format version;
- KDF identifier dan parameter;
- salt;
- cipher identifier;
- nonce;
- authenticated tag/data;
- encrypted payload length.

Validasi file size, format, version, semua ID unik, nominal positif, foreign key, dan invariants saldo sebelum restore.

## 9. Instruksi Khusus Google Drive

- Gunakan App Data Folder (`appDataFolder`) dan scope `drive.appdata`.
- Beritahu pengguna bahwa folder ini tersembunyi dalam UI Drive.
- Implement retention dua backup: latest dan previous.
- Upload backup baru dan verifikasi sebelum menghapus versi lama.
- Worker harus unik/idempotent, retryable, dan memiliki network constraint.
- Jika silent token tidak tersedia, return AUTH_REQUIRED; jangan mencoba membuka UI Google Sign-In dari worker.
- Tampilkan last successful backup dan error status di halaman Backup.
- Sediakan manual encrypted export karena App Data Folder bisa dihapus/revoked.

## 10. Testing Wajib

Minimal test sebelum setiap fase dinyatakan selesai:

- Unit tests use case dan kalkulasi.
- Database/repository tests.
- Widget tests untuk screen utama.
- Integration tests untuk onboarding, transaction flow, savings, app lock, backup/restore.
- Encryption tests: wrong key, tampered backup, ciphertext file check, reopen persistence.
- Migration tests dengan fixture versi lama.
- Backup test pada clean install/perangkat Android kedua.

## 11. Perintah Harian

```bash
flutter doctor -v
flutter devices
flutter pub get
dart format .
flutter analyze
flutter test
flutter run -d <android-device-id>
```

Untuk code generation bila dipakai:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Untuk verifikasi release:

```bash
flutter build apk --release
flutter build appbundle --release
```

## 12. Format Laporan Setiap Sesi

Setiap sesi pengerjaan harus memperbarui `IMPLEMENTATION_STATUS.md` dengan:

```text
Phase:
Completed:
Files changed:
Tests added/updated:
Commands run:
Results:
Known issues:
Next tasks:
Decisions needed:
```

Di akhir sesi, jelaskan perubahan nyata dan hasil test. Jangan klaim fitur berhasil jika belum dijalankan pada emulator/perangkat atau belum diuji sesuai kebutuhan.

## 13. Larangan

- Jangan menghasilkan UI statis sebagai pengganti fitur yang diminta.
- Jangan membuat data transaksi palsu di database produksi.
- Jangan mengganti database terenkripsi dengan SQLite standar demi mempercepat demo.
- Jangan menunda semua pengujian sampai fase akhir.
- Jangan menyimpan secret dalam `.env` yang ikut commit.
- Jangan menambahkan Firebase/backend/cloud database tanpa perubahan keputusan produk yang disetujui.
- Jangan membuat sync dua arah; MVP hanya backup snapshot satu arah.
- Jangan menghapus backup lama sebelum backup baru berhasil diverifikasi.
- Jangan melakukan restore langsung ke DB aktif sebelum validasi selesai.
