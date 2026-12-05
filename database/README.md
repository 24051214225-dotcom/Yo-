# Database

Database proyek ini menggunakan MySQL relasional dan engine InnoDB. Skema membuat database `ayo_booking` beserta tabel `users`, `categories`, `fields`, dan `bookings`. Constraint `CHECK` diterapkan mulai MySQL 8.0.16.

## Import

Pastikan MySQL aktif, lalu jalankan dari root repository di terminal:

```bash
mysql -u root -p < database/schema.sql
mysql -u root -p < database/seed.sql
```

Masukkan password MySQL saat diminta. Di phpMyAdmin, pilih **Import**, unggah dan jalankan `schema.sql` terlebih dahulu, lalu ulangi dengan `seed.sql`.

Untuk database `ayo_booking` yang sudah dibuat sebelum kolom pembayaran dan gambar ditambahkan, jalankan migrasi satu kali secara berurutan: `migrations/001_add_booking_payment_columns.sql`, lalu `migrations/002_add_field_image_url.sql`. Migrasi kedua juga memperbarui dua lapangan Futsal demo yang sudah ada.

Seed membuat akun demo berikut. Gunakan hanya untuk pengujian lokal dan jangan gunakan kredensial ini di lingkungan publik.

- Email: `test@ayo-booking.local`
- Kata sandi: `AyoDemo#2026`

Nilai `password` di tabel merupakan hash bcrypt agar dapat diverifikasi oleh API yang menggunakan bcrypt.

## ERD

```mermaid
erDiagram
    USERS ||--o{ BOOKINGS : membuat
    FIELDS ||--o{ BOOKINGS : dipesan
    CATEGORIES ||--o{ FIELDS : mengelompokkan

    USERS {
        INT id PK
        VARCHAR name
        VARCHAR email UK
        VARCHAR password
        VARCHAR phone
        TIMESTAMP created_at
    }

    CATEGORIES {
        INT id PK
        VARCHAR name UK
        TEXT description
    }

    FIELDS {
        INT id PK
        INT category_id FK
        VARCHAR name
        TEXT description
        VARCHAR image_url
        INT price_per_hour
        TIME open_hour
        TIME close_hour
        TIMESTAMP created_at
    }

    BOOKINGS {
        INT id PK
        INT user_id FK
        INT field_id FK
        DATE booking_date
        TIME start_time
        TIME end_time
        INT total_price
        VARCHAR payment_method
        ENUM payment_status
        ENUM status
        TIMESTAMP created_at
    }
```

Foreign key menjaga relasi pengguna, kategori, lapangan, dan pemesanan. `fields.image_url` menyimpan URL gambar lapangan dan boleh `NULL`; aplikasi menampilkan fallback gradasi jika URL kosong atau gagal dimuat. `payment_method` menyimpan metode simulasi (QRIS, Transfer Bank VA, atau Bayar di Tempat), sedangkan `payment_status` mencatat `unpaid` atau `paid`. Indeks jadwal membantu pencarian bentrok; API tetap perlu memeriksa rentang waktu yang tumpang tindih secara transaksional saat menerima booking.
