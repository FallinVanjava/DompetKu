# Design System & UX Specification
## DompetKu — Modern Minimal Finance App

Versi: 1.0 | Tanggal: 5 Desember 2026 | Target: Android phones

## 1. Arah Visual

**Modern, tenang, ringan, dan terpercaya.** Aplikasi keuangan harus terasa mudah dipahami, bukan seperti terminal keuangan atau aplikasi trading. Gunakan permukaan terang, ruang kosong cukup, tipografi kuat untuk nominal, dan aksen hijau yang terukur.

### Karakter desain

- Minimalis dan tidak ramai.
- Fokus utama pada nominal dan tindakan pencatatan.
- Kartu digunakan seperlunya, bukan setiap elemen dibungkus card.
- Ikon kategori sederhana dan mudah dibedakan.
- Angka memakai tabular numerals agar mudah dibandingkan.
- Animasi singkat, halus, dan tidak memperlambat input.
- Mode terang sebagai default; mode gelap tersedia.

## 2. Color Tokens

### Light theme

| Token | Hex | Kegunaan |
|---|---|---|
| Primary | `#24785B` | CTA, navigasi terpilih, progress |
| Primary Dark | `#185840` | pressed/strong accent |
| Background | `#F6F8F6` | latar halaman |
| Surface | `#FFFFFF` | input dan panel |
| Surface Muted | `#EEF2EF` | panel sekunder |
| Text Primary | `#18231D` | teks utama |
| Text Secondary | `#68756D` | label dan metadata |
| Border | `#E1E7E2` | divider/border |
| Success | `#23865D` | status positif |
| Warning | `#C58A2B` | budget mendekati batas |
| Danger | `#C54D4D` | error/over budget |
| Savings Accent | `#4F8EBA` | aksen target tabungan |

### Dark theme

| Token | Hex | Kegunaan |
|---|---|---|
| Primary | `#67B995` | aksen utama |
| Background | `#101713` | latar halaman |
| Surface | `#19221C` | panel |
| Surface Muted | `#222D25` | panel sekunder |
| Text Primary | `#F0F5F1` | teks utama |
| Text Secondary | `#A5B2A8` | metadata |
| Border | `#303D34` | garis pemisah |

Gunakan semantic color token, bukan hard-code warna di setiap widget. Status tidak boleh bergantung pada warna saja; sertakan label/icon.

## 3. Typography

- Font: gunakan `Roboto`/font sistem Android untuk performa dan konsistensi Material 3.
- Display nominal: 28–32sp, weight 700, tabular figures.
- Page title: 24sp, weight 700.
- Section title: 16–18sp, weight 600.
- Body: 14–16sp.
- Caption/helper: 12sp minimum, kecuali metadata dekoratif.
- Gunakan format Rupiah `Rp1.250.000`; jangan memotong digit penting.

## 4. Spacing, Shape, and Components

- Base spacing: kelipatan 4 dp; page horizontal padding 20 dp.
- Card radius: 20 dp; input/button radius 14–16 dp.
- Button height: 52–56 dp.
- Text field height: minimal 52 dp.
- Icon button touch area: minimal 48 dp.
- Elevation rendah; gunakan border/background contrast ketimbang shadow tebal.
- Bottom navigation sederhana dengan label.
- Floating Action Button untuk tambah transaksi.

Komponen reusable:
- `MoneyAmountText`
- `BalanceSummaryCard`
- `TransactionListTile`
- `CategoryIconBadge`
- `BudgetProgressIndicator`
- `SavingsGoalCard`
- `DateRangeSelector`
- `EmptyState`
- `ErrorState`
- `BackupStatusTile`
- `PinPad`
- `ConfirmActionSheet`

## 5. Navigasi

Bottom navigation 4 item:
1. Beranda
2. Transaksi
3. Tabungan
4. Laporan

Pengaturan tersedia melalui ikon gear/avatar di AppBar. FAB di Beranda/Transaksi membuka action sheet: Pengeluaran, Pemasukan, Setoran Tabungan.

## 6. Screen Specifications

### 6.1 Onboarding

Urutan:
1. Welcome + manfaat inti.
2. Nama panggilan (opsional).
3. Input saldo awal.
4. Buat dan konfirmasi PIN.
5. Tawaran biometrik jika tersedia.
6. Tawaran mengaktifkan backup Drive (bisa dilewati).
7. Dashboard.

Jangan menampilkan permintaan Google sign-in sebagai syarat masuk aplikasi.

### 6.2 App Lock

- Latar sederhana dan bersih.
- Logo/nama DompetKu.
- Input PIN numerik dengan indikator digit.
- Tombol gunakan biometrik bila diaktifkan.
- Tampilkan error generik untuk PIN salah.
- Cooldown ditampilkan dengan hitung mundur.
- Jangan menampilkan data dashboard di belakang layar sebelum unlock berhasil.

### 6.3 Dashboard

Urutan konten:
1. Header sapaan dan tombol pengaturan.
2. Saldo tersedia sebagai informasi paling menonjol.
3. Baris ringkas: pemasukan bulan ini dan pengeluaran bulan ini.
4. Ringkasan target tabungan aktif.
5. Budget kategori yang paling mendekati batas.
6. Grafik pengeluaran 7 hari (opsional P1).
7. Transaksi terakhir.

Nominal utama memiliki opsi hide/show. Hindari terlalu banyak panel dengan ukuran setara.

### 6.4 Transaksi

- Header berisi judul dan filter.
- Filter periode, jenis, kategori.
- Daftar dikelompokkan per tanggal dengan subtotal harian opsional.
- Item menampilkan ikon kategori, nama/keterangan, tanggal, dan nominal.
- Pemasukan dan pengeluaran dibedakan dengan tanda/label, bukan warna saja.
- Tap item membuka detail dan aksi edit/hapus.

### 6.5 Form tambah/edit transaksi

- Pilihan jenis Pemasukan/Pengeluaran di bagian atas.
- Nominal besar dengan numeric keypad.
- Grid/list kategori yang ringkas.
- Tanggal default hari ini.
- Catatan opsional.
- CTA simpan sticky di bawah.
- Validasi nominal > 0 dan kategori sesuai jenis.
- Setelah sukses, tampilkan snackbar dan kembali ke layar sebelumnya.

### 6.6 Tabungan

- Summary total tabungan.
- Daftar goal berupa card ringkas dengan nama, saldo terkumpul, target, progress, tanggal target.
- CTA buat target.
- Detail target berisi progress besar, riwayat, tombol Setor dan Tarik.
- Setoran/penarikan selalu menampilkan saldo tersedia/saldo goal sebelum konfirmasi.

### 6.7 Anggaran

- Pilih bulan.
- Ringkasan total budget vs pengeluaran aktual.
- Daftar kategori dengan progress bar.
- Status normal/hampir/over-budget.
- Tambah/edit limit kategori.
- Jelaskan bahwa setoran tabungan tidak dihitung sebagai expense.

### 6.8 Laporan

- Periode: bulan ini, bulan lalu, custom.
- Summary pemasukan/pengeluaran.
- Bar/donut chart dengan legenda yang mudah dibaca.
- Breakdown kategori.
- Perbandingan periode jika tersedia.
- Hindari chart tanpa label atau hanya mengandalkan warna.

### 6.9 Pengaturan dan keamanan

Kelompok:
- Preferensi: tema, format tanggal, sembunyikan saldo.
- Keamanan: ubah PIN, biometrik, auto-lock.
- Backup: akun Google, status terakhir, backup sekarang, aktif/nonaktif, ekspor manual, restore.
- Data: ekspor CSV, hapus semua data.
- Tentang: versi aplikasi, kebijakan privasi, lisensi.

### 6.10 Backup and Restore UI

Tampilkan status yang jelas:
- Aktif / tidak aktif.
- Akun Google yang dihubungkan (identifier minimum yang dibutuhkan).
- Waktu backup sukses terakhir.
- Status pending/running/failed/auth required.
- Tombol Backup sekarang.
- Tombol Ekspor file terenkripsi.
- Tombol Restore.
- Penjelasan bahwa Drive App Data tidak terlihat seperti file biasa di Google Drive.
- Pengingat bahwa pengguna harus menyimpan password pemulihan backup.

## 7. Interaction Principles

- Transaksi baru maksimal 3–4 input inti sebelum simpan.
- Gunakan numeric keyboard untuk nominal.
- Jangan tampilkan toast sukses sebelum database commit.
- Untuk tindakan destruktif, gunakan confirmation sheet.
- Hapus transaksi menjelaskan efek pada saldo dan laporan.
- Kesalahan backup tidak boleh menghalangi pencatatan transaksi.
- Loading state hanya pada operasi yang benar-benar berlangsung.
- Empty state mengajak pengguna melakukan tindakan pertama.

## 8. Accessibility and Responsive Layout

- Ikuti Material accessibility semantics.
- Minimal 48 dp touch target.
- Kontras warna minimum WCAG AA sebagai target.
- Support font scaling.
- Jangan pakai warna sebagai satu-satunya pembeda pemasukan/pengeluaran/status.
- Uji perangkat 360 dp lebar, 393 dp, dan layar besar.
- Gunakan scroll yang tidak menyebabkan FAB menutupi tombol terakhir.

## 9. Sample Content and Formatting

Contoh:
- Saldo tersedia: `Rp2.450.000`
- Pengeluaran: `−Rp75.000`
- Pemasukan: `+Rp500.000`
- Progress tabungan: `Rp4.500.000 dari Rp8.000.000`
- Budget: `Rp800.000 / Rp1.000.000`

Semua angka pada prototype harus ditandai sebagai data dummy dan tidak boleh digunakan sebagai default data keuangan pengguna.
