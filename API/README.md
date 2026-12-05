# AYO Booking REST API

REST API JSON berbasis Node.js, Express, dan MySQL. Untuk database baru, import `../database/schema.sql` dan `../database/seed.sql`. Database lama perlu menjalankan `../database/migrations/001_add_booking_payment_columns.sql` satu kali.

## Menjalankan lokal

```bash
npm install
npm run dev
```

Salin `.env.example` menjadi `.env`, lalu isi konfigurasi database dan `JWT_SECRET` (minimal 32 karakter acak). Konfigurasi lokal bawaan mengikuti MySQL `localhost:3306`, database `ayo_booking`, user `root`, tanpa password. Flutter Web dapat mengatur `CORS_ORIGIN` ke origin aplikasi; Flutter native tidak dibatasi oleh CORS browser.

Semua endpoint menerima dan mengembalikan JSON. Untuk jadwal yang konsisten dengan ketersediaan per jam, booking harus menggunakan batas jam penuh dan memiliki durasi minimal satu jam. Status `pending` dan `confirmed` sama-sama menahan slot. Endpoint `/health` menguji koneksi database.

Akun dari seed lokal: `test@ayo-booking.local` / `AyoDemo#2026`. Ganti atau hapus akun demo sebelum menggunakan database di lingkungan publik.

## Endpoint

| Method | Path | Auth | Fungsi |
|---|---|---|---|
| `GET` | `/health` | Tidak | Cek server dan koneksi MySQL |
| `POST` | `/api/auth/register` | Tidak | Daftar dengan `name`, `email`, `password`, `phone` |
| `POST` | `/api/auth/login` | Tidak | Login dengan `email`, `password`; mengembalikan JWT dan profil |
| `GET` | `/api/categories` | Tidak | Daftar kategori olahraga |
| `GET` | `/api/fields` | Tidak | Daftar lapangan termasuk `image_url`; filter opsional `category_id` dan `search` |
| `GET` | `/api/fields/:id` | Tidak | Detail lapangan termasuk `image_url` |
| `GET` | `/api/fields/:id/availability?date=YYYY-MM-DD` | Tidak | Slot per jam dan status ketersediaan |
| `POST` | `/api/bookings` | Bearer JWT | Buat booking; body: `field_id`, `booking_date`, `start_time`, `end_time`, `payment_method` (opsional, default `QRIS`) |
| `PATCH` | `/api/bookings/:id/pay` | Bearer JWT | Konfirmasi pembayaran simulasi; `payment_method` opsional untuk memilih/mengubah metode |
| `GET` | `/api/bookings/my` | Bearer JWT | Riwayat booking pengguna, termasuk metode dan status pembayaran; filter opsional `category_id` |

Booking diproses dalam transaksi dan mengunci baris lapangan sebelum memeriksa tumpang tindih jadwal, sehingga request bersamaan untuk lapangan yang sama diserialisasi.
Metode pembayaran yang diterima: `QRIS`, `Transfer Bank VA`, dan `Bayar di Tempat`. Endpoint pembayaran hanya dapat memperbarui booking milik pengguna yang sedang login; konfirmasi simulasi mengubah `payment_status` menjadi `paid`.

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

Respons `POST /api/bookings` dan `PATCH /api/bookings/:id/pay` berisi `booking_id`, `total_price`, dan objek `booking`.
