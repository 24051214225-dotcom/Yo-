# AYO Sewa Lapangan Olahraga

Aplikasi untuk melihat ketersediaan dan memesan lapangan futsal, padel, dan minisoccer. Pengguna dapat mendaftar, masuk, mencari lapangan berdasarkan kategori olahraga, memesan jadwal, dan melihat riwayat pemesanannya yang dikelompokkan berdasarkan kategori.

## Arsitektur sistem

Proyek menggunakan pola monorepo dalam satu repository dengan tiga area utama:

- **`frontend/`** — aplikasi client menggunakan Flutter.
- **`API/`** — REST API mandiri menggunakan Node.js dan Express.js. API menangani autentikasi, data lapangan dan ketersediaan, serta pemesanan.
- **`database/`** — skema dan skrip database relasional MySQL, termasuk migrasi dan seed data.

Alur komunikasi: aplikasi Flutter mengirim request ke REST API Express.js; API membaca dan mengubah data melalui MySQL. Pemeriksaan bentrok jadwal pemesanan dilakukan di sisi API dengan dukungan transaksi/aturan database agar pemesanan tidak tumpang tindih.

```text
Flutter app  <-->  Express REST API  <-->  MySQL
 frontend/          API/                database/
```

## Batasan masalah

Versi awal dibatasi pada:

1. Registrasi dan login pengguna.
2. Melihat daftar lapangan dan jadwal yang tersedia menurut kategori: futsal, padel, dan minisoccer.
3. Memesan lapangan untuk tanggal dan jam tertentu, dengan pencegahan bentrok jadwal.
4. Melihat riwayat pemesanan pengguna yang dapat dikelompokkan atau difilter berdasarkan kategori olahraga.
5. Simulasi pembayaran booking dengan metode QRIS, Transfer Bank VA, atau Bayar di Tempat; simulasi tidak memproses dana sungguhan.

Fitur di luar scope awal meliputi pembayaran online sungguhan, ulasan, chat, notifikasi, promosi, dan fitur administrasi/pengelolaan venue. Database menggunakan MySQL relasional; NoSQL dan layanan backend/BaaS seperti Firebase tidak digunakan.

## Struktur folder

```text
.
├── frontend/
│   ├── assets/
│   ├── lib/
│   └── test/
├── API/
│   ├── src/
│   │   ├── config/
│   │   ├── controllers/
│   │   ├── middleware/
│   │   ├── routes/
│   │   └── services/
│   └── test/
├── database/
│   ├── migrations/
│   └── seeds/
├── .gitignore
└── README.md
```

Folder `frontend/`, `API/`, dan `database/` disiapkan sebagai kerangka awal; konfigurasi aplikasi, endpoint, skema, serta migrasi akan ditambahkan pada tahap implementasi berikutnya.
