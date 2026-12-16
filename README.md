# DompetKu — Project Pack

Dokumen spesifikasi untuk aplikasi pencatatan keuangan pribadi Android.

## Konfigurasi produk

- Platform MVP: Android
- Framework: Flutter + Dart
- UI: Material 3, modern minimalis
- Arsitektur: feature-first, MVVM/presentation + repository/data layer
- State management: Riverpod
- Navigasi: go_router
- Database: Drift + SQLite3MultipleCiphers (encrypted native database)
- Kunci database: random key yang dilindungi Android secure storage / Android Keystore
- App lock: PIN + biometrik
- Backup: otomatis ke Google Drive `appDataFolder`, dienkripsi di perangkat sebelum upload
- Dompet: satu dompet utama
- Anggaran: bulanan per kategori
- Operasi: offline-first; tidak ada backend transaksi untuk MVP

## Urutan membaca

1. `docs/PRD.md` — apa yang harus dibuat dan bagaimana perilakunya.
2. `docs/TECHNICAL_ARCHITECTURE.md` — bagaimana aplikasi dibangun.
3. `docs/DATABASE_SCHEMA.md` — struktur dan aturan data.
4. `docs/DESIGN.md` — arahan UI/UX.
5. `docs/IMPLEMENTATION_ROADMAP.md` — urutan implementasi dan Definition of Done.
6. `docs/AGENT_GUIDE.md` — instruksi kerja untuk coding agent.

## Keputusan yang sengaja dikunci

- Google Drive hanya untuk backup, bukan sinkronisasi transaksi dua arah.
- Data transaksi utama selalu berada di database lokal terenkripsi.
- File backup cloud dienkripsi client-side dengan password pemulihan khusus backup; PIN aplikasi tidak digunakan sebagai password backup.
- Backup otomatis bersifat best-effort karena Android dapat menunda pekerjaan latar belakang. UI wajib menampilkan status dan waktu backup terakhir.
- Backup Drive `appDataFolder` tersembunyi dan hanya dapat dibaca aplikasi. Pengguna tetap harus diberi fitur ekspor manual ke file sebagai salinan yang dapat disimpan sendiri.
- `allowBackup` Android dimatikan / aturan data extraction mengecualikan database dan secure-storage. Backup aplikasi dilakukan melalui alur DompetKu sendiri.

## Catatan versi dependency

Versi package yang disebut dalam dokumen teknis merupakan baseline yang diverifikasi pada 5 Desember 2026, bukan pengganti pengujian kompatibilitas. Coding agent wajib memeriksa versi stabil terkini, kompatibilitas Dart/Flutter, changelog, dan lisensi sebelum mengunci `pubspec.lock`.
