# Database

Database proyek ini menggunakan MySQL relasional dan engine InnoDB. Skema membuat database `ayo_booking` beserta tabel `users`, `categories`, `fields`, `promos`, `bookings`, dan `field_reviews`. Constraint `CHECK` diterapkan mulai MySQL 8.0.16.

## Import

Pastikan MySQL aktif, lalu jalankan dari root repository di terminal:

```bash
mysql -u root -p < database/schema.sql
mysql -u root -p < database/seed.sql
```

Masukkan password MySQL saat diminta. Di phpMyAdmin, pilih **Import**, unggah dan jalankan `schema.sql` terlebih dahulu, lalu ulangi dengan `seed.sql`.

Untuk database `ayo_booking` lama, jalankan migrasi satu kali secara berurutan: `migrations/001_add_booking_payment_columns.sql`, `migrations/002_add_field_image_url.sql`, `migrations/003_add_promos_admin_and_prime_time.sql`, `migrations/004_remove_admin_role.sql`, `migrations/005_set_promos_to_15_percent.sql`, `migrations/006_add_padel_and_minisoccer.sql`, `migrations/007_update_minisoccer_padel_addresses.sql`, `migrations/008_create_field_reviews.sql`, lalu `migrations/009_add_prima_and_inzia_fields.sql`. Migrasi keempat menghapus akun demo admin dan kolom role yang dibuat migrasi ketiga. Jika migrasi ketiga tidak pernah dijalankan, jangan jalankan migrasi keempat.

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
    FIELDS ||--o{ FIELD_REVIEWS : menerima
    BOOKINGS o|--o| FIELD_REVIEWS : dinilai

    USERS {
        INT id PK
        VARCHAR name
        VARCHAR email UK
        VARCHAR password
        VARCHAR phone
        TIMESTAMP created_at
    }

    PROMOS ||--o{ BOOKINGS : digunakan

    PROMOS {
        INT id PK
        VARCHAR code UK
        TEXT description
        ENUM discount_type
        INT discount_value
        INT min_transaction
        BOOLEAN is_active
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
        TEXT facilities
        VARCHAR address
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
        VARCHAR promo_code FK
        INT discount_amount
        DATETIME checked_in_at
        ENUM status
        TIMESTAMP created_at
    }

    FIELD_REVIEWS {
        INT id PK
        INT field_id FK
        INT booking_id FK
        VARCHAR user_name
        TINYINT rating
        TEXT comment
        TIMESTAMP created_at
    }
```

Foreign key menjaga relasi pengguna, kategori, lapangan, promo, pemesanan, dan ulasan. Setiap booking hanya dapat memiliki satu ulasan; ulasan demo memakai `booking_id = NULL`. `field_reviews.rating` dibatasi pada nilai 1 sampai 5. `bookings.promo_code` mereferensikan `promos.code`; promo yang sudah dipakai sebaiknya dinonaktifkan alih-alih dihapus agar riwayat tetap utuh. `fields.image_url` menyimpan URL network atau path aset lokal seperti `assets/images/prima.jpg`, dan boleh `NULL`; aplikasi menampilkan fallback jika gambar gagal dimuat. `fields.facilities` menyimpan daftar fasilitas venue. `payment_method` menyimpan metode simulasi, sedangkan `payment_status` mencatat `unpaid` atau `paid`. `status` booking juga mendukung `completed`, dengan waktu check-in pada `checked_in_at`. Indeks jadwal membantu pencarian bentrok; API memeriksa rentang waktu secara transaksional.
