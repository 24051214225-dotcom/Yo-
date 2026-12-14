USE ayo_booking;

INSERT INTO users (id, name, email, password, phone)
VALUES (
  1,
  'Pengguna Demo',
  'test@ayo-booking.local',
  '$2a$12$RY4UzPpyMILxrLIgljQLDuZVL/ddldPU/SEpS7yQRJ8wgaI01OSia',
  '081234567890'
);

INSERT INTO categories (id, name, description)
VALUES
  (1, 'Futsal', 'Lapangan untuk olahraga futsal.'),
  (2, 'Padel', 'Lapangan untuk olahraga padel.'),
  (3, 'Mini Soccer', 'Lapangan untuk olahraga mini soccer.');

INSERT INTO fields (
  id, category_id, name, description, address, image_url, price_per_hour,
  open_hour, close_hour
)
VALUES
  (1, 1, 'Nisrina Futsal Center', 'No 103 Sambikerep, Jl. Made Barat, Made, Surabaya Barat, Surabaya, Jawa Timur 60219', NULL, 'https://media.istockphoto.com/id/153971273/id/foto/pemandangan-dari-sudut-di-dalam-aula-gym-sekolah-yang-menyala.jpg?s=1024x1024&w=is&k=20&c=OE3i1xgYHRuHL5rT6PBhpQz-apQ0iRs-vbzyzta81TQ=', 120000, '08:00:00', '23:00:00'),
  (2, 1, 'Baskhara Futsal Arena', 'Jl. Manyar Jaya Praja I No.47, Menur Pumpungan, Kec. Sukolilo, Surabaya, Jawa Timur 60118', NULL, 'https://media.istockphoto.com/id/481204432/id/foto/aula-permainan-olahraga.jpg?s=1024x1024&w=is&k=20&c=uAmO35_JiNOkNAKUL9MXf2VNu31u5zBtXicn6g0tqOQ=', 150000, '08:00:00', '23:00:00'),
  (3, 2, 'JUNGLE PADEL SURABAYA', 'Lapangan padel outdoor.', 'CBD CF-11, Citraland, Made, Kec. Sambikerep, Surabaya, Jawa Timur 60219', 'assets/images/padel_court.jpg', 200000, '08:00:00', '23:00:00'),
  (4, 2, 'Alma Padel', 'Lapangan padel dengan pencahayaan malam.', 'Blok G No.2B, Jl. Bukit Darmo Golf, Pradahkalikendal, Kec. Dukuhpakis, Surabaya, Jawa Timur 60226', 'assets/images/padel_court.jpg', 240000, '08:00:00', '23:00:00'),
  (5, 3, 'Derby Mini Soccer Kota Batu', 'Lapangan minisoccer rumput sintetis.', 'Jl. Sumber Urip, Tlekung, Kec. Junrejo, Kota Batu, Jawa Timur 65327', 'assets/images/minisoccer_field.jpg', 300000, '08:00:00', '23:00:00'),
  (6, 3, 'Surabaya Mini Soccer', 'Lapangan minisoccer outdoor.', 'Jln. Raya Kuwukan No. 61, Dk Kuwukan 1 No.1, RT.1/RW.6, Lontar, Kec. Sambikerep, Surabaya, Jawa Timur 60216', 'assets/images/minisoccer_field.jpg', 350000, '08:00:00', '23:00:00'),
  (7, 2, 'Surabaya Padel Club', 'Semi-Indoor, Kaca Tempered, Sewa Raket, Cafe, Parkir Luas.', 'Jl. Mayjen HR. Muhammad, Surabaya', 'assets/images/padel_court.jpg', 250000, '08:00:00', '23:00:00'),
  (8, 3, 'Graha Mini Soccer Arena', 'Rumput Sintetis FIFA Standard, Lampu Sorot Malam, Tribune, Ruang Ganti.', 'Jl. Raya Menganti Wiyung, Surabaya', 'assets/images/minisoccer_field.jpg', 450000, '08:00:00', '23:00:00');

INSERT INTO fields (
  category_id, name, description, facilities, address, image_url,
  price_per_hour, open_hour, close_hour
)
SELECT
  c.id,
  'Prima Futsal',
  'Lapangan futsal indoor khas Indonesia dengan lantai rata berkualitas, sirkulasi udara sejuk, tribun penonton, serta fasilitas lengkap untuk latihan dan turnamen.',
  'Parkir Luas, Mushola, Kamar Mandi, Kantin, Sewa Rompi & Bola, WiFi',
  'Jl. Bader No.5, Satakmanaruwi Lor, Kalirejo, Kec. Bangil, Pasuruan, Jawa Timur 67153',
  'assets/images/prima.jpg',
  135000,
  '08:00:00',
  '23:00:00'
FROM categories c
WHERE c.name = 'Futsal'
  AND NOT EXISTS (
    SELECT 1
    FROM fields f
    WHERE f.category_id = c.id
      AND f.name = 'Prima Futsal'
  );

INSERT INTO fields (
  category_id, name, description, facilities, address, image_url,
  price_per_hour, open_hour, close_hour
)
SELECT
  c.id,
  'Inzia Mini Soccer',
  'Lapangan mini soccer outdoor rumput sintetis standar nasional dengan pagar jaring keliling tinggi, lampu sorot malam hari, serta fasilitas lengkap untuk komunitas.',
  'Parkir Luas, Mushola, Kamar Mandi & Shower, Ruang Ganti, Kantin, Sewa Rompi & Bola',
  'Jl. Erlangga, Paron II, Paron, Kec. Ngasem, Kabupaten Kediri, Jawa Timur 64182',
  'assets/images/inzia.jpg',
  450000,
  '08:00:00',
  '23:00:00'
FROM categories c
WHERE c.name = 'Mini Soccer'
  AND NOT EXISTS (
    SELECT 1
    FROM fields f
    WHERE f.category_id = c.id
      AND f.name = 'Inzia Mini Soccer'
  );

INSERT INTO promos (
  code, description, discount_type, discount_value, min_transaction, is_active
)
VALUES
  ('MAINBARENG15', 'Diskon 15% tanpa minimum transaksi.', 'percent', 15, 0, 1),
  ('MAINBARENG10', 'Diskon 15% tanpa minimum transaksi.', 'percent', 15, 0, 1),
  ('FUTSALHEMAT', 'Diskon 15% tanpa minimum transaksi.', 'percent', 15, 0, 1);

INSERT INTO bookings (
  id, user_id, field_id, booking_date, start_time, end_time, total_price,
  payment_method, payment_status, status
)
VALUES
  (1, 1, 1, '2026-11-20', '08:00:00', '09:00:00', 120000, 'QRIS', 'paid', 'confirmed'),
  (2, 1, 3, '2026-11-24', '10:00:00', '12:00:00', 400000, 'Transfer Bank VA', 'paid', 'confirmed'),
  (3, 1, 5, '2026-11-28', '19:00:00', '20:00:00', 300000, 'Bayar di Tempat', 'unpaid', 'cancelled'),
  (4, 1, 2, '2026-12-02', '20:00:00', '21:00:00', 150000, 'QRIS', 'unpaid', 'confirmed'),
  (5, 1, 6, '2026-12-03', '16:00:00', '18:00:00', 700000, 'Transfer Bank VA', 'unpaid', 'pending');

INSERT INTO field_reviews (
  field_id, booking_id, user_name, rating, comment
)
VALUES
  (1, NULL, 'Rizky Pratama', 5, 'Lapangan bersih dan fasilitasnya nyaman.'),
  (2, NULL, 'Dina Maharani', 4, 'Lokasi mudah dijangkau, pelayanan ramah.'),
  (3, NULL, 'Fajar Ramadhan', 5, 'Court terawat dan raketnya berkualitas.'),
  (4, NULL, 'Nadia Putri', 4, 'Tempat nyaman untuk bermain bersama teman.'),
  (5, NULL, 'Bagas Santoso', 5, 'Rumput lapangan bagus dan area cukup luas.'),
  (6, NULL, 'Salsa Amelia', 5, 'Fasilitas lengkap, akan bermain lagi.');
