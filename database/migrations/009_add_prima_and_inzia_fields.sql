USE ayo_booking;

ALTER TABLE fields
  ADD COLUMN facilities TEXT DEFAULT NULL AFTER description;

UPDATE fields f
JOIN categories c ON c.id = f.category_id
SET f.description = 'Lapangan futsal indoor khas Indonesia dengan lantai rata berkualitas, sirkulasi udara sejuk, tribun penonton, serta fasilitas lengkap untuk latihan dan turnamen.',
    f.facilities = 'Parkir Luas, Mushola, Kamar Mandi, Kantin, Sewa Rompi & Bola, WiFi',
    f.address = 'Jl. Bader No.5, Satakmanaruwi Lor, Kalirejo, Kec. Bangil, Pasuruan, Jawa Timur 67153',
    f.image_url = 'assets/images/prima.jpg',
    f.price_per_hour = 135000
WHERE c.name = 'Futsal'
  AND f.name = 'Prima Futsal';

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

UPDATE fields f
JOIN categories c ON c.id = f.category_id
SET f.description = 'Lapangan mini soccer outdoor rumput sintetis standar nasional dengan pagar jaring keliling tinggi, lampu sorot malam hari, serta fasilitas lengkap untuk komunitas.',
    f.facilities = 'Parkir Luas, Mushola, Kamar Mandi & Shower, Ruang Ganti, Kantin, Sewa Rompi & Bola',
    f.address = 'Jl. Erlangga, Paron II, Paron, Kec. Ngasem, Kabupaten Kediri, Jawa Timur 64182',
    f.image_url = 'assets/images/inzia.jpg',
    f.price_per_hour = 450000
WHERE c.name = 'Mini Soccer'
  AND f.name = 'Inzia Mini Soccer';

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
