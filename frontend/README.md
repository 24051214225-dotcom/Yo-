# AYO Sewa Lapangan — Flutter

Aplikasi Flutter untuk mendaftar/masuk, mencari lapangan futsal, padel, dan minisoccer, melihat foto lapangan melalui `image_url` (dengan fallback gradasi), memeriksa ketersediaan per jam, membuat booking, serta memfilter riwayat booking.

Pemesanan menghitung tarif prime time (+20% untuk jam mulai 18:00–22:00) dan dapat menerapkan kode promo yang divalidasi oleh API. Alur pembayaran dibuat khusus simulasi: setelah booking pengguna memilih QRIS, Transfer Bank VA, atau Bayar di Tempat. Kode QR/VA simulasi tidak menerima pembayaran sungguhan; tombol konfirmasi memanggil API untuk memperbarui status menjadi lunas. Booking lunas menampilkan E-Tiket QR dengan kode booking, venue, jadwal, dan status tiket.

Di dialog E-Tiket, booking yang sudah lunas dapat menjalankan simulasi check-in venue. API hanya mengizinkan pemilik booking yang sudah lunas untuk mengubah status tiket menjadi selesai.

## Menjalankan lokal

Jalankan REST API terlebih dahulu dari folder `API/`. Dari folder `frontend/`:

```bash
flutter pub get
flutter run
```

Default API URL:

- Semua platform pada jaringan hotspot lokal: `http://172.20.10.8:3000/api`

Untuk Android Emulator, gunakan `--dart-define=API_BASE_URL=http://10.0.2.2:3000/api`. Untuk mengganti alamat API saat build/run, gunakan `--dart-define=API_BASE_URL=http://alamat-server:3000/api`. Android mengizinkan HTTP cleartext hanya pada build debug/profile untuk pengembangan lokal; gunakan HTTPS untuk deployment.

Ketersediaan lapangan dimuat ulang ketika tanggal dibuka/diubah, setelah booking, saat tarik-untuk-muat-ulang, dan otomatis setiap 20 detik selama layar detail terbuka.

Akun lokal dari seed database: `test@ayo-booking.local` / `AyoDemo#2026`.
