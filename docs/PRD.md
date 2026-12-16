# Product Requirements Document (PRD)
## DompetKu — Aplikasi Catatan Keuangan Pribadi Android

- Dokumen: PRD
- Versi: 1.0
- Status: Baseline untuk implementasi MVP
- Tanggal: 5 Desember 2026
- Platform: Android

---

## 1. Ringkasan Produk

DompetKu adalah aplikasi Android untuk membantu satu pengguna mengelola uang pribadi melalui pencatatan pemasukan, pengeluaran harian, target tabungan, anggaran bulanan, dan laporan keuangan. Aplikasi dirancang offline-first: pengguna dapat mencatat transaksi tanpa internet. Data utama disimpan dalam database lokal terenkripsi. Backup otomatis dikirim ke Google Drive setelah dienkripsi di perangkat.

DompetKu bukan aplikasi perbankan, bukan layanan investasi, dan tidak terhubung langsung ke rekening bank. Seluruh angka keuangan berasal dari input pengguna.

### 1.1 Visi

Membantu pengguna mengetahui uang yang tersedia, memahami pola pengeluaran, dan mencapai target tabungan tanpa proses pencatatan yang rumit.

### 1.2 Nilai utama

1. **Cepat:** transaksi harian dapat dicatat dengan alur singkat.
2. **Jelas:** saldo tersedia dibedakan dari uang yang sudah dialokasikan untuk tabungan.
3. **Aman:** database lokal terenkripsi, aplikasi terkunci dengan PIN/biometrik, dan backup terenkripsi.
4. **Mandiri:** aplikasi tetap dapat digunakan tanpa koneksi internet.
5. **Terpulihkan:** pengguna mempunyai backup otomatis dan ekspor manual.

## 2. Tujuan, Non-Tujuan, dan Batasan

### 2.1 Tujuan MVP

- Pengguna dapat menetapkan saldo awal satu dompet utama.
- Pengguna dapat mencatat, mengubah, menghapus, mencari, dan memfilter pemasukan/pengeluaran.
- Pengguna dapat membuat target tabungan dan mencatat setoran/penarikan.
- Pengguna dapat menetapkan anggaran bulanan per kategori pengeluaran.
- Pengguna dapat melihat ringkasan saldo dan laporan sederhana.
- Data disimpan di database lokal terenkripsi.
- Aplikasi memiliki PIN dan opsi biometrik.
- Aplikasi dapat membuat backup otomatis terenkripsi ke Google Drive.
- Pengguna dapat memulihkan backup di instalasi/perangkat baru dengan akun Google dan password backup.
- Aplikasi menyediakan ekspor/impor manual sebagai jalur pemulihan tambahan.

### 2.2 Non-tujuan MVP

- Banyak dompet atau pengelolaan rekening bank.
- Sinkronisasi transaksi dua arah antarperangkat.
- Akun pengguna DompetKu, server aplikasi, atau dashboard web.
- Koneksi Open Banking, pembacaan SMS bank, atau scraping notifikasi transaksi.
- Pembayaran, transfer uang sungguhan, investasi, pinjaman, atau rekomendasi finansial.
- Kolaborasi keluarga atau berbagi dompet.
- OCR struk, scan nota, recurring transaction, dan impor mutasi bank.
- Multi-currency. Mata uang MVP adalah IDR.

### 2.3 Asumsi

- Pengguna memiliki perangkat Android dengan pengunci layar perangkat yang aktif.
- Pengguna dapat memakai aplikasi tanpa login Google; akun Google hanya diperlukan untuk backup cloud.
- Pengguna mempunyai akses internet saat backup cloud dilakukan.
- Pengguna membuat dan menyimpan password pemulihan backup secara terpisah dari PIN aplikasi.
- Satu instalasi DompetKu mengelola satu dompet utama.

## 3. Pengguna dan Use Case

### 3.1 Persona utama

Individu yang ingin mengontrol pengeluaran sehari-hari, memisahkan uang yang tersedia dengan uang tabungan, dan memahami pemakaian uang per kategori.

### 3.2 Kebutuhan pengguna

- “Saya ingin mencatat pengeluaran segera setelah membeli sesuatu.”
- “Saya ingin mengetahui sisa uang yang bisa digunakan.”
- “Saya ingin punya target tabungan seperti laptop atau dana darurat.”
- “Saya ingin tahu kategori yang paling banyak menghabiskan uang.”
- “Saya tidak ingin catatan keuangan mudah dibaca orang lain atau hilang saat HP rusak.”

## 4. Platform dan Konfigurasi Final

| Area | Keputusan |
|---|---|
| Platform MVP | Android |
| Framework | Flutter + Dart |
| UI | Material 3, modern minimalis |
| State | Riverpod |
| Navigation | go_router |
| Database | Drift + SQLite3MultipleCiphers |
| Key storage | flutter_secure_storage dengan mekanisme Android Keystore |
| App lock | PIN + local_auth/biometric |
| Backup | Google Drive App Data Folder |
| Background task | WorkManager melalui plugin Flutter |
| Mata uang | IDR / Rupiah |
| Dompet | Satu dompet utama |
| Internet | Opsional untuk fungsi inti; wajib untuk backup cloud |

## 5. Navigasi dan Informasi Arsitektur Produk

Navigasi utama bagian bawah:

1. Beranda
2. Transaksi
3. Tabungan
4. Laporan

Pengaturan diakses dari ikon profil/pengaturan pada header Beranda. Tombol tambah transaksi (FAB) tersedia pada Beranda dan Transaksi.

## 6. Persyaratan Fungsional

Prioritas: **P0** wajib untuk MVP; **P1** penting, dapat diselesaikan setelah alur utama stabil; **P2** pengembangan berikutnya.

### 6.1 Onboarding dan profil lokal

- **FR-001 (P0):** Aplikasi menampilkan onboarding saat pertama kali dijalankan.
- **FR-002 (P0):** Pengguna dapat memasukkan nama panggilan (opsional).
- **FR-003 (P0):** Pengguna wajib menentukan saldo awal dompet utama sebelum masuk dashboard.
- **FR-004 (P0):** Pengguna dapat membuat PIN aplikasi minimal 6 digit.
- **FR-005 (P0):** Pengguna dapat mengaktifkan biometrik jika perangkat mendukungnya.
- **FR-006 (P0):** Aplikasi membuat kunci database acak dan menyimpannya melalui secure storage/Android Keystore.
- **FR-007 (P0):** Aplikasi menjelaskan bahwa data utama tersimpan lokal dan hilang jika aplikasi dihapus tanpa backup.

### 6.2 Dashboard

- **FR-010 (P0):** Tampilkan saldo tersedia saat ini.
- **FR-011 (P0):** Tampilkan total pemasukan dan pengeluaran bulan berjalan.
- **FR-012 (P0):** Tampilkan total saldo tabungan aktif.
- **FR-013 (P0):** Tampilkan total kekayaan tunai terkelola = saldo tersedia + total tabungan.
- **FR-014 (P0):** Tampilkan ringkasan anggaran bulanan dan kategori yang hampir/melewati batas.
- **FR-015 (P0):** Tampilkan maksimal lima transaksi terakhir.
- **FR-016 (P1):** Tampilkan grafik ringkas pengeluaran 7 hari terakhir.
- **FR-017 (P0):** Sediakan shortcut tambah pengeluaran, pemasukan, dan setoran tabungan.
- **FR-018 (P1):** Pengguna dapat menyembunyikan nominal sensitif dari dashboard.

### 6.3 Pemasukan dan pengeluaran

- **FR-020 (P0):** Pengguna dapat menambahkan transaksi dengan jenis pemasukan atau pengeluaran.
- **FR-021 (P0):** Nominal wajib berupa integer rupiah dan lebih besar dari nol.
- **FR-022 (P0):** Kategori wajib dipilih untuk pemasukan/pengeluaran.
- **FR-023 (P0):** Tanggal transaksi wajib ada; default adalah tanggal lokal hari ini.
- **FR-024 (P0):** Catatan transaksi bersifat opsional.
- **FR-025 (P0):** Pengguna dapat mengubah transaksi.
- **FR-026 (P0):** Pengguna dapat menghapus transaksi setelah konfirmasi.
- **FR-027 (P0):** Pengguna dapat melihat daftar transaksi terbaru terlebih dahulu.
- **FR-028 (P0):** Pengguna dapat memfilter transaksi menurut rentang tanggal, jenis, dan kategori.
- **FR-029 (P1):** Pengguna dapat mencari transaksi berdasarkan catatan.
- **FR-030 (P0):** Perubahan transaksi memperbarui perhitungan saldo, anggaran, dan laporan.
- **FR-031 (P0):** Sistem tidak boleh mengubah data transaksi jika validasi gagal.

Kategori awal pengeluaran: Makanan, Transportasi, Belanja, Tagihan, Kesehatan, Pendidikan, Hiburan, Kebutuhan Rumah, dan Lainnya. Kategori awal pemasukan: Gaji, Uang Saku, Bonus, Hadiah, dan Lainnya. Pengguna dapat menambah, mengubah nama, mengarsipkan kategori sendiri. Kategori yang sudah dipakai tidak boleh dihapus secara permanen.

### 6.4 Tabungan

- **FR-040 (P0):** Pengguna dapat membuat target tabungan dengan nama dan nominal target.
- **FR-041 (P1):** Pengguna dapat menentukan tanggal target dan deskripsi.
- **FR-042 (P0):** Pengguna dapat mencatat setoran ke target tabungan.
- **FR-043 (P0):** Pengguna dapat mencatat penarikan dari target tabungan.
- **FR-044 (P0):** Setoran hanya diterima jika saldo tersedia mencukupi.
- **FR-045 (P0):** Penarikan hanya diterima jika saldo target mencukupi.
- **FR-046 (P0):** Sistem menampilkan progres nominal dan persentase pencapaian.
- **FR-047 (P0):** Pengguna dapat melihat riwayat setoran/penarikan.
- **FR-048 (P0):** Target yang memiliki riwayat tidak dihapus; pengguna dapat mengarsipkannya.
- **FR-049 (P0):** Setoran dan penarikan adalah transfer internal, bukan pengeluaran/pemasukan biasa.
- **FR-050 (P0):** Setelah setoran/penarikan berhasil, saldo tersedia dan saldo tabungan diperbarui secara atomik.

### 6.5 Anggaran

- **FR-060 (P0):** Pengguna dapat menentukan batas pengeluaran bulanan per kategori pengeluaran.
- **FR-061 (P0):** Sistem menghitung penggunaan anggaran dari transaksi EXPENSE pada bulan dan kategori yang sama.
- **FR-062 (P0):** Sistem menampilkan nominal terpakai, batas, dan persentase penggunaan.
- **FR-063 (P0):** Sistem memberi status normal, hampir mencapai batas, atau melewati batas.
- **FR-064 (P1):** Ambang “hampir mencapai batas” default 80% dan dapat diubah.
- **FR-065 (P0):** Setoran tabungan tidak dihitung sebagai pengeluaran anggaran.
- **FR-066 (P0):** Pengguna dapat mengubah atau menghapus pengaturan anggaran bulan tertentu.

### 6.6 Laporan

- **FR-070 (P0):** Tampilkan ringkasan pemasukan, pengeluaran, setoran tabungan, penarikan tabungan, dan saldo tersedia.
- **FR-071 (P0):** Tampilkan pengeluaran menurut kategori pada periode yang dipilih.
- **FR-072 (P0):** Periode laporan minimal: bulan ini, bulan lalu, dan rentang tanggal custom.
- **FR-073 (P1):** Tampilkan perbandingan pengeluaran dua bulan.
- **FR-074 (P1):** Ekspor laporan ke CSV.
- **FR-075 (P2):** Ekspor laporan PDF.

### 6.7 App lock dan privasi

- **FR-080 (P0):** Aplikasi meminta PIN atau biometrik saat pembukaan setelah terkunci.
- **FR-081 (P0):** Pengguna dapat memilih biometrik sebagai metode cepat dengan PIN aplikasi sebagai fallback.
- **FR-082 (P0):** Aplikasi otomatis terkunci setelah jeda tidak aktif yang dapat dipilih (default 1 menit).
- **FR-083 (P0):** Setelah aplikasi masuk background, aplikasi menutup tampilan sensitif dari recent-apps dengan privacy overlay.
- **FR-084 (P1):** Layar sensitif dapat menggunakan proteksi screenshot Android.
- **FR-085 (P0):** PIN tidak pernah disimpan dalam bentuk plaintext.
- **FR-086 (P0):** Percobaan PIN salah dibatasi dengan jeda bertingkat.
- **FR-087 (P0):** Tidak boleh menulis nominal, catatan, PIN, key, atau token ke log.

### 6.8 Backup otomatis Google Drive

- **FR-090 (P0):** Pengguna dapat mengaktifkan backup dengan menghubungkan akun Google.
- **FR-091 (P0):** Aplikasi meminta scope sekecil mungkin: `https://www.googleapis.com/auth/drive.appdata`.
- **FR-092 (P0):** Backup dienkripsi di perangkat sebelum upload.
- **FR-093 (P0):** Password pemulihan backup berbeda dari PIN aplikasi.
- **FR-094 (P0):** Password backup dikonfirmasi oleh pengguna dan disimpan lokal melalui secure storage agar proses otomatis dapat berjalan.
- **FR-095 (P0):** Backup dijadwalkan setelah perubahan data dan mempunyai pekerjaan berkala harian sebagai fallback.
- **FR-096 (P0):** Proses background membutuhkan koneksi jaringan; jadwal aktual mengikuti kebijakan Android.
- **FR-097 (P0):** Jika token Google kedaluwarsa dan membutuhkan interaksi pengguna, aplikasi mencatat status “perlu login ulang” dan menampilkan ajakan saat aplikasi dibuka.
- **FR-098 (P0):** Sistem mempertahankan backup terbaru dan satu backup sebelumnya.
- **FR-099 (P0):** Aplikasi menampilkan waktu backup terakhir, status, dan kesalahan yang dapat ditindaklanjuti.
- **FR-100 (P0):** Proses backup bersifat idempotent; retry tidak membuat salinan tak terbatas.
- **FR-101 (P0):** Pengguna dapat menjalankan backup sekarang secara manual.
- **FR-102 (P0):** Pengguna dapat mematikan backup otomatis dan memutus akun Google.
- **FR-103 (P0):** Aplikasi menjelaskan bahwa folder App Data tersembunyi, bukan folder yang dapat dilihat/dikelola langsung di Drive.
- **FR-104 (P0):** Aplikasi tetap menyediakan ekspor backup terenkripsi ke lokasi file yang dipilih pengguna.

### 6.9 Restore dan migrasi

- **FR-110 (P0):** Pengguna dapat memilih restore dari Google Drive saat setup ulang.
- **FR-111 (P0):** Pengguna dapat mengimpor file backup manual.
- **FR-112 (P0):** Restore meminta password pemulihan backup.
- **FR-113 (P0):** Aplikasi memverifikasi autentikasi/integritas file sebelum mengimpor data.
- **FR-114 (P0):** Aplikasi memeriksa versi format backup dan schema database.
- **FR-115 (P0):** Restore dilakukan ke database sementara; database aktif hanya diganti setelah seluruh validasi dan impor berhasil.
- **FR-116 (P0):** Restore menampilkan ringkasan tanggal backup, jumlah transaksi, dan target tabungan sebelum konfirmasi.
- **FR-117 (P0):** Restore tidak boleh menggabungkan dua snapshot dalam MVP; restore mengganti data lokal setelah konfirmasi eksplisit.
- **FR-118 (P0):** Jika restore gagal, database aktif sebelumnya tetap utuh.

### 6.10 Pengaturan

- **FR-120 (P0):** Pengguna dapat mengatur tema terang/gelap/system.
- **FR-121 (P0):** Pengguna dapat mengatur format tanggal dan tampilan nominal.
- **FR-122 (P0):** Pengguna dapat mengubah PIN setelah verifikasi PIN lama.
- **FR-123 (P0):** Pengguna dapat mengelola biometrik dan jeda auto-lock.
- **FR-124 (P0):** Pengguna dapat melihat status Google Drive backup.
- **FR-125 (P0):** Pengguna dapat menghapus seluruh data lokal dengan konfirmasi berlapis.
- **FR-126 (P0):** Pengguna dapat menghapus seluruh backup cloud melalui alur aplikasi sebelum memutus akses, jika masih memiliki otorisasi.

## 7. Aturan Bisnis dan Perhitungan

### 7.1 Model satu dompet

Satu instalasi hanya memiliki satu dompet utama. Nilai saldo tidak disimpan sebagai counter yang diedit manual; saldo diturunkan dari saldo awal dan riwayat transaksi agar tidak mudah mengalami ketidaksesuaian.

### 7.2 Definisi saldo

- `available_balance` = saldo awal + total pemasukan + penyesuaian masuk - total pengeluaran - penyesuaian keluar - total setoran tabungan + total penarikan tabungan.
- `savings_balance` = total setoran tabungan - total penarikan tabungan.
- `managed_total` = `available_balance` + `savings_balance`.

Transfer ke tabungan tidak mengurangi `managed_total`; transfer hanya mengubah alokasi uang antara saldo tersedia dan tabungan.

### 7.3 Anggaran kategori

`budget_used(category, month)` = jumlah transaksi bertipe EXPENSE untuk kategori dan bulan tersebut. Setoran tabungan, penyesuaian saldo, dan pemasukan tidak ikut dihitung.

Status:
- Normal: penggunaan < 80%.
- Hampir habis: 80% sampai 100%.
- Melebihi: > 100%.

### 7.4 Aturan nominal

- Semua nominal disimpan sebagai integer Rupiah (`int`/64-bit integer pada SQLite), bukan floating point.
- Nominal transaksi harus > 0.
- Tidak ada nilai negatif pada kolom nominal; arah transaksi disimpan melalui enum/type.
- Format tampilan Indonesia: `Rp1.250.000`.

### 7.5 Konsistensi transaksi

Operasi tabungan terdiri dari validasi saldo dan insert riwayat di dalam satu database transaction/atomic transaction. Perubahan transaksi yang diedit/dihapus memicu kalkulasi ulang saldo, laporan, dan penggunaan budget melalui query turunan, bukan mengubah beberapa saldo cache tanpa kontrol.

### 7.6 Tanggal dan waktu

- Tanggal transaksi disimpan sebagai local calendar date `YYYY-MM-DD` untuk menghindari transaksi bergeser hari akibat konversi UTC.
- Waktu pembuatan/perubahan disimpan sebagai UTC timestamp.
- Laporan bulanan menggunakan kalender lokal perangkat.

## 8. Alur Pengguna

### 8.1 First run

Splash → Welcome → nama panggilan (opsional) → saldo awal → buat PIN → konfirmasi PIN → tawarkan biometrik → buat database terenkripsi → tawarkan setup backup Google Drive → dashboard.

Backup Google Drive boleh dilewati. Pengguna tetap dapat memakai semua fitur lokal.

### 8.2 Tambah pengeluaran

Dashboard/Transaksi → tombol tambah → pilih Pengeluaran → masukkan nominal → pilih kategori → tanggal/catatan → validasi → simpan ke database → dashboard, daftar, dan anggaran diperbarui.

### 8.3 Menabung

Tabungan → pilih target atau buat target → Setor → masukkan nominal → cek saldo tersedia → simpan transfer atomik → saldo tersedia turun, saldo target naik, total managed money tetap.

### 8.4 Backup otomatis

Data berubah → tandai backup pending → debounce/schedule one-time task → saat jaringan tersedia, buka database dan buat snapshot konsisten → serialisasi dengan `backup_format_version` → derivasi kunci dari password backup → enkripsi AES-256-GCM → upload/update file pada `appDataFolder` → simpan metadata status dan waktu sukses.

### 8.5 Restore

Pengguna menghubungkan akun Google → aplikasi mengambil metadata backup → pengguna memilih snapshot → memasukkan password backup → aplikasi mendekripsi ke staging area → memvalidasi schema dan integritas → menampilkan preview → konfirmasi → restore ke database baru terenkripsi dengan device key baru → verifikasi hasil → buka dashboard.

## 9. Persyaratan Non-Fungsional

### 9.1 Keamanan

- Database dienkripsi menggunakan SQLite3MultipleCiphers; cipher yang dipilih dan konfigurasi harus eksplisit dan diuji pada build release.
- Pilih cipher terautentikasi (baseline: ChaCha20-Poly1305 bawaan SQLite3MultipleCiphers) dan verifikasi runtime bahwa build benar-benar mempunyai cipher sebelum database digunakan.
- Kunci database dibuat random dengan secure random; jangan hard-code dan jangan derive dari PIN pendek.
- Kunci database disimpan melalui secure storage yang pada Android melindungi material kunci menggunakan Android Keystore.
- App lock PIN + biometrik merupakan lapisan akses UI. Jangan mengklaim PIN/biometrik sendiri menggantikan enkripsi database.
- Backup dienkripsi client-side dengan AES-256-GCM dan kunci turunan Argon2id dari password pemulihan yang kuat.
- Nonce, salt, dan tag harus unik/tervalidasi sesuai spesifikasi algoritma.
- Android Auto Backup/Data Extraction tidak boleh menyalin database terenkripsi atau secure-storage key material ke device baru.
- Tidak menyimpan data sensitif dalam log, analytics, crash breadcrumbs, clipboard, atau notification preview.
- Gunakan HTTPS/TLS untuk komunikasi Google API.
- Token Google hanya disimpan melalui mekanisme token/secure storage yang disetujui SDK, tidak di database transaksi.

### 9.2 Privasi

- Tidak ada analytics pihak ketiga, iklan, atau pengumpulan data transaksi pada MVP.
- Izin Android dibatasi pada kebutuhan nyata.
- Scope Google Drive dibatasi ke `drive.appdata`.
- Pengguna dapat mematikan backup dan memutus akun.
- Backup App Data Folder tidak terlihat di UI Drive. Pengguna harus diberi penjelasan dan opsi ekspor manual.

### 9.3 Kinerja

- Dashboard umum tampil dalam < 1 detik pada perangkat kelas menengah setelah database siap, dengan query terindeks.
- Menyimpan transaksi lokal tidak membutuhkan koneksi internet.
- Daftar transaksi menggunakan paging/lazy loading.
- Grafik dibuat dari query agregasi, bukan memuat seluruh transaksi ke UI.
- Enkripsi dan snapshot besar tidak boleh memblokir UI thread.

### 9.4 Keandalan

- Migrasi schema database memiliki versi dan tes.
- Backup/restore menggunakan staging dan atomic replacement.
- Error jaringan tidak boleh mengganggu transaksi lokal.
- Backup gagal tidak menghapus backup terakhir yang berhasil.
- WorkManager retry memakai exponential backoff dan constraints.

### 9.5 Aksesibilitas dan usability

- Semua input memiliki label semantik.
- Kontras teks memenuhi WCAG 2.2 AA sebagai target desain.
- Touch target minimal 48 dp.
- Nominal menggunakan numeric keypad.
- Empty state dan error state menjelaskan tindakan berikutnya.
- Animasi ringan dan dapat mengikuti preferensi reduce motion bila tersedia.

## 10. Model Status Penting

### 10.1 Backup status

`NOT_CONFIGURED`, `PENDING`, `RUNNING`, `SUCCESS`, `FAILED_RETRYABLE`, `AUTH_REQUIRED`, `DISABLED`.

### 10.2 Savings goal status

`ACTIVE`, `COMPLETED`, `ARCHIVED`.

### 10.3 Transaction types

`INCOME`, `EXPENSE`, `ADJUSTMENT_IN`, `ADJUSTMENT_OUT`.

### 10.4 Savings transaction types

`DEPOSIT`, `WITHDRAWAL`.

## 11. Kriteria Penerimaan (Acceptance Criteria)

### 11.1 Transaksi

- Given saldo awal Rp1.000.000, when pengguna mencatat pengeluaran Rp100.000, then saldo tersedia menjadi Rp900.000.
- When transaksi diubah dari Rp100.000 menjadi Rp50.000, then saldo tersedia dihitung ulang menjadi Rp950.000.
- When transaksi dihapus, then saldo, daftar transaksi, grafik, dan budget ikut diperbarui.
- Transaksi dapat disimpan saat mode pesawat.

### 11.2 Tabungan

- Given saldo tersedia Rp500.000, when pengguna menyetor Rp100.000, then saldo tersedia Rp400.000 dan saldo tabungan Rp100.000.
- Total uang terkelola sebelum dan sesudah setoran tetap sama.
- Setoran Rp600.000 ditolak bila saldo tersedia hanya Rp500.000.
- Penarikan melebihi saldo target ditolak.

### 11.3 Anggaran

- Budget Makanan Rp1.000.000 dan transaksi Makanan Rp800.000 menghasilkan penggunaan 80%.
- Setoran tabungan tidak mengubah penggunaan budget.
- Transaksi yang diedit memperbarui budget kategori dan bulan yang sesuai.

### 11.4 Keamanan

- File database pada disk tidak dapat dibaca sebagai database SQLite plaintext.
- Aplikasi tidak membuka halaman keuangan sebelum autentikasi sukses.
- PIN salah mendapat jeda setelah beberapa percobaan.
- Log debug/release tidak memuat PIN, nominal, catatan, key, atau token.
- Jika kunci database hilang, aplikasi tidak mengklaim dapat membuka database lama.

### 11.5 Backup/restore

- Backup terenkripsi dapat diunggah tanpa mengirim data plaintext.
- File backup yang byte-nya diubah gagal didekripsi/diverifikasi.
- Password yang salah menghasilkan pesan aman dan tidak merusak data lokal.
- Restore ke perangkat/instalasi baru berhasil dengan akun Google dan password backup yang benar.
- Restore gagal tidak mengganti database aktif.
- Backup baru yang gagal tidak menghapus backup sukses sebelumnya.
- Status backup yang ditampilkan berasal dari hasil nyata, bukan status sukses sebelum upload selesai.

## 12. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Android menunda worker | Backup tertunda | Tampilkan last success, trigger foreground dan periodic worker |
| Token Google perlu interaksi | Background upload gagal | Status AUTH_REQUIRED dan prompt reauth ketika aplikasi aktif |
| Pengguna lupa password backup | Backup cloud tidak dapat dibuka | Wajibkan konfirmasi, tampilkan edukasi, uji restore, sediakan ekspor manual |
| Kehilangan Keystore saat uninstall/reset | Database lokal lama tak terbuka | Backup lintas perangkat memakai password independen dan device key baru saat restore |
| App Data Folder dihapus/revoked | Backup cloud hilang | Ekspor manual ke lokasi file; jelaskan batasan Google App Data |
| Perubahan schema | Restore tidak kompatibel | `backup_format_version`, schema migration, dan fixture backup versi lama |
| Salah hitung tabungan | Saldo menyesatkan | Semua perhitungan dari ledger transaksi dan test invariants |
| Library enkripsi berubah | Risiko data terkunci | Lock versi cipher/build, test open/restore, jangan upgrade DB cipher tanpa migrasi |

## 13. Definisi Selesai Produk MVP

MVP dianggap selesai hanya ketika semua kriteria P0 telah lulus, pengujian enkripsi berjalan pada build release, restore lintas instalasi telah diuji pada dua instalasi/perangkat, dan tidak ada defect blocker terkait kehilangan/korupsi data atau salah hitung saldo.
