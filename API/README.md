# AYO Booking REST API

REST API JSON berbasis Node.js, Express, dan MySQL. Untuk database baru, import `../database/schema.sql` dan `../database/seed.sql`. Database lama perlu menjalankan migrasi `001` sampai `009` secara berurutan; migrasi `004_remove_admin_role.sql` menghapus kolom role dan akun admin demo, `005_set_promos_to_15_percent.sql` memperbarui promo aktif menjadi diskon 15%, `006_add_padel_and_minisoccer.sql` menambahkan venue dan kategori Mini Soccer, `007_update_minisoccer_padel_addresses.sql` memperbarui alamat venue, `008_create_field_reviews.sql` menambahkan ulasan dan data awal, serta `009_add_prima_and_inzia_fields.sql` menambahkan fasilitas dan dua lapangan baru.

## Menjalankan lokal

```bash
npm install
npm run dev
```

Salin `.env.example` menjadi `.env`, lalu isi konfigurasi database dan `JWT_SECRET` (minimal 32 karakter acak). Konfigurasi lokal bawaan mengikuti MySQL `localhost:3306`, database `ayo_booking`, user `root`, tanpa password. Flutter Web dapat mengatur `CORS_ORIGIN` ke origin aplikasi; Flutter native tidak dibatasi oleh CORS browser.

Semua endpoint menerima dan mengembalikan JSON. Untuk jadwal yang konsisten dengan ketersediaan per jam, booking harus menggunakan batas jam penuh dan memiliki durasi minimal satu jam. Status `pending`, `confirmed`, dan `completed` menahan slot; `cancelled` tidak. Endpoint `/health` menguji koneksi database.

Akun dari seed lokal: `test@ayo-booking.local` / `AyoDemo#2026`. Ganti atau hapus akun demo sebelum menggunakan database di lingkungan publik.

## Endpoint

| Method | Path | Auth | Fungsi |
|---|---|---|---|
| `GET` | `/health` | Tidak | Cek server dan koneksi MySQL |
| `POST` | `/api/auth/register` | Tidak | Daftar dengan `name`, `email`, `password`, `phone` |
| `POST` | `/api/auth/login` | Tidak | Login dengan `email`, `password`; mengembalikan JWT dan profil |
| `PUT` | `/api/users/:id` | Bearer JWT pemilik akun | Ubah `name` dan `phone`; email tidak dapat diubah |
| `PUT` | `/api/users/:id/password` | Bearer JWT pemilik akun | Ganti password memakai `old_password` dan `new_password` |
| `GET` | `/api/categories` | Tidak | Daftar kategori olahraga |
| `GET` | `/api/fields` | Tidak | Daftar lapangan termasuk fasilitas, `address`, dan `image_url`; filter opsional `category_id` dan `search` |
| `GET` | `/api/fields/:id` | Tidak | Detail lapangan termasuk fasilitas, `address`, dan `image_url` |
| `GET` | `/api/fields/:id/reviews` | Tidak | Ulasan terbaru untuk lapangan |
| `POST` | `/api/fields/:id/reviews` | Bearer JWT | Kirim ulasan untuk booking lunas milik pengguna; body: `booking_id`, `user_name`, `rating`, `comment` opsional |
| `GET` | `/api/fields/:id/availability?date=YYYY-MM-DD` | Tidak | Slot per jam dan status ketersediaan |
| `POST` | `/api/promos/validate` | Tidak | Validasi promo berdasarkan `code` dan `subtotal` sebelum diskon |
| `POST` | `/api/bookings` | Bearer JWT | Buat booking; body: `field_id`, `booking_date`, `start_time`, `end_time`, `payment_method` (opsional, default `QRIS`) |
| `PATCH` | `/api/bookings/:id/pay` | Bearer JWT | Konfirmasi pembayaran simulasi; menerima `payment_method` dan `promo_code` opsional |
| `PATCH` | `/api/bookings/:id/cancel` | Bearer JWT pemilik booking | Batalkan booking mendatang sesuai kebijakan waktu |
| `POST` | `/api/bookings/:id/checkin` | Bearer JWT pemilik booking | Simulasikan check-in booking lunas; mengubah status menjadi `completed` |
| `GET` | `/api/bookings/my` | Bearer JWT | Riwayat booking pengguna, termasuk metode dan status pembayaran; filter opsional `category_id` |

Booking diproses dalam transaksi dan mengunci baris lapangan sebelum memeriksa tumpang tindih jadwal, sehingga request bersamaan untuk lapangan yang sama diserialisasi.
Metode pembayaran yang diterima: `QRIS`, `Transfer Bank VA`, dan `Bayar di Tempat`. Endpoint pembayaran hanya dapat memperbarui booking milik pengguna yang sedang login; konfirmasi simulasi mengubah `payment_status` menjadi `paid`.
Harga booking memiliki biaya prime time 20% untuk booking yang **dimulai** antara pukul 18:00 dan 22:00 (inklusif). Kode `MAINBARENG15`, `MAINBARENG10`, dan `FUTSALHEMAT` memberi diskon 15% tanpa minimum transaksi. `POST /api/promos/validate` menerima `{"code":"MAINBARENG15","subtotal":120000}` untuk menampilkan diskon sebelum pembayaran. Saat pembayaran, kirim `promo_code` pada `PATCH /api/bookings/:id/pay`; API memvalidasi ulang promo lalu menyimpan potongan dan total akhir dalam transaksi yang sama dengan status `paid`. Kode yang tidak aktif atau tidak valid ditolak. Promo tidak lagi dimasukkan saat membuat booking.
Check-in mensyaratkan booking milik pengguna yang sedang login memiliki `payment_status = 'paid'` dan `status = 'confirmed'`. API mengubah status booking menjadi `completed` serta mengisi `checked_in_at`; status pembayaran tetap `paid`.
Pembatalan hanya berlaku untuk booking milik pengguna. Booking belum lunas dapat dibatalkan sebelum waktu mulai; booking lunas memerlukan setidaknya 12 jam sebelum jadwal. Booking berstatus `cancelled` atau `completed` tidak dapat dibatalkan. Karena schema menyimpan pembayaran pada `payment_status`, status tersebut dipakai untuk membedakan booking lunas dari booking menunggu.

Rating lapangan tersedia secara publik melalui `GET /api/fields/:id/reviews`. Pengiriman ulasan memerlukan JWT dan booking milik pengguna yang sama, berstatus lunas atau selesai, serta belum pernah diulas. `user_name` pada request harus cocok dengan nama akun; rating wajib bilangan bulat 1–5. Daftar lapangan dan detail lapangan menyertakan `average_rating` (satu desimal) dan `total_reviews`.

Contoh body booking:

```json
{
  "field_id": 1,
  "booking_date": "2026-12-10",
  "start_time": "18:00",
  "end_time": "20:00",
  "payment_method": "QRIS"
}
```

Respons `POST /api/bookings` berisi `booking_id`, `base_price`, `prime_time_fee`, `total_price`, dan objek `booking`. Untuk menerapkan promo dan menandai pembayaran lunas, kirim `{"payment_method":"QRIS","promo_code":"MAINBARENG15"}` ke `PATCH /api/bookings/:id/pay`. Respons memuat `total_price`, `promo_code`, dan `discount_amount` yang tersimpan di booking.
