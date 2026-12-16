# Implementation Status — DompetKu

## Fase aktif

**Phase 12 - Audit warna tema gelap: kartu saldo, tint tabungan/danger, tooltip grafik, dan elemen aksen kini mengikuti `colorScheme` sehingga teks tetap terbaca di light & dark.** App icon diganti dengan logo DompetKu. `flutter analyze` bersih, `flutter test` 38 tests lulus, `dart format` lulus, build APK debug/release sukses.

## Phase 0 — Repository and Toolchain Audit

- (unchanged: sudah lulus dari sesi sebelumnya)

## Phase 1 — Design System and Navigation

- (unchanged: sudah lulus dari sesi sebelumnya; tokens telah diperbarui sesuai desain FigCraft)

## Phase 2 — Encrypted Persistence Foundation

- (unchanged: sudah lulus dari sesi sebelumnya)

## Phase 3 — App Lock and Onboarding

### Fixed this session

- `AppLockController` menyimpan status `locked` (true = terkunci). Sebelumnya hasil verifikasi PIN/biometrik (`true` = sukses) disimpan langsung sebagai status kunci, sehingga PIN benar justru tetap terkunci dan tombol biometrik tanpa sensor justru membuka aplikasi.
- Sekarang: `state = !ok` untuk PIN dan biometrik; unlock hanya terjadi bila verifikasi sukses.
- Tombol "Gunakan biometrik" disembunyikan bila perangkat tidak punya/mengaktifkan biometrik (`isBiometricAvailable`) dan opsi belum diaktifkan (`isBiometricEnabled`).
- `MainActivity` sekarang `FlutterFragmentActivity` (wajib untuk `local_auth`); ditambah izin `USE_BIOMETRIC` dan `USE_FINGERPRINT` di `AndroidManifest.xml`.
- Pengaturan punya toggle "Buka dengan sidik jari" yang memverifikasi sidik jari dulu lalu menyimpan preferensi ke secure storage; menonaktifkan menghapusnya.
- Test baru `test/core/app_lock_controller_test.dart` mencakup PIN benar, PIN salah, dan biometrik gagal/sukses.

- (sisanya unchanged: sudah lulus dari sesi sebelumnya)

## Phase 4 — Core Ledger

### Completed

- Drift ledger repository implements wallet initialization, category validation, transaction add/update/delete, balance query, expense-only monthly budget aggregation, dan `spendingByCategory` untuk laporan.
- Aggregate SQL uses correct Drift table names and half-open month boundaries.
- Repository tests cover ledger balance, budget aggregation, dan pengeluaran per kategori.
- Beranda (`HomeScreen`) sesuai FigCraft dan terhubung ke ledger: saldo tersedia, pemasukan/pengeluaran bulan ini, ringkasan tabungan, transaksi terakhir, toggle tampil/sembunyikan saldo, empty state, FAB.
- `homeSummaryProvider` membaca ledger lewat stream; total dihitung ulang saat transaksi berubah.
- Form Tambah Transaksi (`AddTransactionScreen`) dengan segmented Pengeluaran/Pemasukan, nominal (format ribuan otomatis), kategori, tanggal, catatan, validasi, dan simpan.
- Route `/transactions/new?type=EXPENSE|INCOME`.
- Tab Transaksi: daftar transaksi nyata dikelompokkan per tanggal, filter Semua/Pemasukan/Pengeluaran, pencarian catatan/kategori, hapus dengan konfirmasi lewat ikon hapus di tiap item (long-press juga), FAB catat.
- Tab Laporan: pilihan periode Bulan ini/Bulan lalu, arus kas (pemasukan, pengeluaran, selisih), dan breakdown pengeluaran per kategori dari ledger.
- Semua input nominal (transaksi, target tabungan, setor/tarik) memakai `RupiahInputFormatter` sehingga ribuan otomatis (`2.000.000`).
- Tema dipilih disimpan ke secure storage dan dimuat saat aplikasi start; tidak lagi kembali ke tema Sistem.

### Remaining

- Edit transaksi belum ada (hapus sudah).
- Filter per kategori belum ada; baru jenis + kata kunci + periode laporan.
- Kartu anggaran (budget) di Beranda belum ada; tabel `Budgets` sudah tersedia tetapi belum ada UI/repository limit.

## Phase 5 — Tabungan

### Completed

- `SavingsRepository` (Drift): watch goals, watch transactions, find goal, goal balance, total balance, create/update/archive goal, deposit/withdraw dengan validasi saldo.
- Setoran hanya diterima bila saldo tersedia cukup; penarikan hanya bila saldo target cukup; arsip hanya bila saldo target nol.
- `savings_screen.dart`: total seluruh tabungan, daftar target dengan progress dan persentase, empty state, tombol `+ Target Baru`.
- `goal_form_dialog.dart`: buat/ubah target (nama, nominal, tanggal opsional) dengan validasi.
- `savings_detail_screen.dart`: progress besar, riwayat setoran/penarikan, tombol Setor/Tarik, dialog nominal menampilkan saldo tersedia/target sebelum konfirmasi, tombol hapus target dengan konfirmasi.
- `SavingsRepository.deleteGoal`: hapus target beserta riwayatnya; saldo tabungan otomatis kembali ke saldo tersedia.
- Route `/savings/goal/:id`.
- FAB Beranda action sheet kini berisi Pengeluaran, Pemasukan, dan Setoran Tabungan (menuju tab Tabungan).
- Provider: `savingsRepositoryProvider`, `savingsOverviewProvider`, `savingsGoalProvider`, `savingsTransactionsProvider`, `availableBalanceProvider`.
- `FakeSavingsRepository` in-memory untuk widget test; widget test alur buat target → detail → setor lulus.

### Remaining

- Arsip target belum ada tombol di UI (repository sudah mendukung).
- Edit target dari layar detail belum ditambahkan.
- Riwayat setoran/penarikan belum bisa difilter per periode.

## Verification this session

- `flutter doctor -v`: passed; Flutter 3.50.2, Dart 3.14.2, Android API 36 toolchain; emulator `emulator-5554` detected.
- `flutter analyze`: passed, no issues.
- `flutter test`: 38 tests lulus (termasuk fail-closed lock config + invariant delete transaksi).
- `flutter build apk --release`: sukses, signed dengan keystore release (bukan debug key).
- `dart format` pada file yang diubah: lulus.
- `flutter build apk --debug`: berhasil (produksi ~202 MB).
- Tema tampilan disimpan di secure storage dan dimuat ulang saat aplikasi start; tidak kembali ke tema Sistem secara paksa.

## Files changed this session

- `lib/core/utils/date_utils.dart` — format tanggal Indonesia tanpa `initializeDateFormatting`.
- `lib/core/theme/app_colors.dart` — token FigCraft (primary, tint, savings) + helper `mutedSurface`.
- `lib/core/theme/app_theme.dart` — primary/secondary container disesuaikan token baru.
- `lib/core/router/app_router.dart` — route `/transactions/new`, `/savings/goal/:id`, import screen baru.
- `lib/core/errors/domain_errors.dart` — `InsufficientSavingsBalance`, `SavingsGoalUnavailable`, `SavingsGoalHasBalance`.
- `lib/features/home/presentation/home_screen.dart` — dashboard + action sheet Setoran Tabungan.
- `lib/features/home/presentation/home_providers.dart` — `homeSummaryProvider`.
- `lib/features/transactions/presentation/add_transaction_screen.dart` — form tambah transaksi.
- `lib/features/savings/data/savings_repository.dart` — repository tabungan.
- `lib/features/savings/savings_providers.dart` — provider tabungan.
- `lib/features/savings/presentation/savings_screen.dart` — overview tabungan.
- `lib/features/savings/presentation/goal_form_dialog.dart` — dialog target.
- `lib/features/savings/presentation/savings_detail_screen.dart` — detail target + setor/tarik + riwayat.
- `lib/features/ledger/ledger_providers.dart` — `availableBalanceProvider`.
- `lib/core/security/app_lock_controller.dart` — logika invert PIN/biometrik, unlock hanya sukses.
- `lib/core/security/app_lock_service.dart` — `isBiometricAvailable`, `isBiometricEnabled`, `enableBiometric`, `disableBiometric`.
- `lib/core/security/unlock_gate.dart` — tombol biometrik hanya jika diaktifkan dan tersedia.
- `lib/core/theme/theme_mode_controller.dart` — persist tema ke secure storage, load saat start.
- `lib/main.dart` — baca tema tersimpan sebelum `runApp` dan override provider awal.
- `lib/features/transactions/presentation/transactions_screen.dart` — tombol hapus per item, filter, cari, FAB.
- `lib/features/transactions/presentation/transactions_providers.dart` — `transactionsProvider`, `categoryNamesProvider`, `reportSummaryProvider` per periode.
- `lib/features/reports/presentation/reports_screen.dart` — periode Bulan ini/Bulan lalu + ringkasan + breakdown kategori.
- `lib/features/settings/presentation/settings_screen.dart` — tema, biometrik, ubah PIN, informasi backup/tentang.
- `lib/features/home/presentation/home_screen.dart` — ringkasan tabungan di dashboard.
- `test/core/unlock_gate_test.dart` — test keypad PIN: benar membuka, salah menampilkan error, backspace.
- `lib/core/security/unlock_gate.dart` — layar PIN baru: logo, 6 titik, keypad, sidik jari, backspace, Lupa PIN; auto-lock hanya jika diaktifkan; fail-closed saat config lock tidak terbaca.
- `test/core/unlock_gate_test.dart` — test fail-closed config error.
- `lib/core/security/app_lock_service.dart` — `isAutoLockEnabled` dan `setAutoLockEnabled`; default nonaktif.
- `lib/core/security/app_lock_controller.dart` — `autoLockEnabledProvider`.
- `lib/features/settings/presentation/settings_screen.dart` — toggle "Kunci otomatis".
- `lib/features/home/presentation/weekly_spending_chart.dart` — grafik pengeluaran 7 hari (CustomPainter, tooltip, filter periode).
- `lib/features/home/presentation/home_providers.dart` — `weeklySpendingProvider` + `DailySpend`/`WeeklySpending`.
- `lib/core/utils/date_utils.dart` — `shortDay` untuk label grafik.
- `test/core/app_lock_controller_test.dart` — test PIN benar, PIN salah, biometrik gagal/sukses.
- `test/core/money_test.dart` — test formatter dan parser Rupiah.
- `test/fakes/fake_savings_repository.dart` — repository tabungan palsu.
- `test/app_shell_test.dart` — widget test shell + alur tabungan + laporan periode.
- `test/widget_test.dart` — uji render dashboard.
- `test/home_summary_test.dart` — uji ringkasan beranda.
- `test/savings_repository_test.dart` — uji setor/tarik/arsip target.

## Known issues

- Edit transaksi belum ada; hapus sudah tersedia dari daftar.
- Kartu anggaran di Beranda dan laporan grafik donat/bar belum ada; Beranda sudah punya grafik garis 7 hari, laporan masih progress bar kategori.
- Toggle saldo belum menyimpan preferensi.
- Backup & Restore hanya placeholder (belum ada integrasi Google Drive).
- Belum ada arsip/edit target tabungan dari UI.
- Tidak ada repository Git.
- Distribusi APK: GitHub Release v1.0.0 → https://github.com/FallinVanjava/DompetKu/releases/download/v1.0.0/app-release.apk (59 MB, signed, sha256 3174ce74...26fcdad).

## Next tasks

1. Edit transaksi + detail transaksi.
2. Anggaran bulanan + budget pill status.
3. Laporan analytics dengan chart dan perbandingan periode.
4. Backup & Restore dan ekspor CSV.
5. Auto-lock timeout dan ubah PIN dari onboarding ulang.
6. Jalankan emulator dan verifikasi visual.
7. Opsional: inisialisasi repo Git.
