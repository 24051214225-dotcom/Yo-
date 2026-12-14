USE ayo_booking;

ALTER TABLE categories
  DROP CHECK chk_categories_name;

UPDATE categories
SET name = 'Mini Soccer',
    description = 'Lapangan untuk olahraga mini soccer.'
WHERE name = 'Minisoccer';

ALTER TABLE categories
  ADD CONSTRAINT chk_categories_name
    CHECK (name IN ('Futsal', 'Padel', 'Mini Soccer'));

INSERT INTO fields (
  category_id, name, description, image_url, price_per_hour, open_hour, close_hour
)
SELECT
  c.id,
  'Surabaya Padel Club',
  'Alamat: Jl. Mayjen HR. Muhammad, Surabaya. Fasilitas: Semi-Indoor, Kaca Tempered, Sewa Raket, Cafe, Parkir Luas.',
  'assets/images/padel_court.jpg',
  250000,
  '08:00:00',
  '23:00:00'
FROM categories c
WHERE c.name = 'Padel'
  AND NOT EXISTS (
    SELECT 1
    FROM fields f
    WHERE f.category_id = c.id
      AND f.name = 'Surabaya Padel Club'
  );

INSERT INTO fields (
  category_id, name, description, image_url, price_per_hour, open_hour, close_hour
)
SELECT
  c.id,
  'Graha Mini Soccer Arena',
  'Alamat: Jl. Raya Menganti Wiyung, Surabaya. Fasilitas: Rumput Sintetis FIFA Standard, Lampu Sorot Malam, Tribune, Ruang Ganti.',
  'assets/images/minisoccer_field.jpg',
  450000,
  '08:00:00',
  '23:00:00'
FROM categories c
WHERE c.name = 'Mini Soccer'
  AND NOT EXISTS (
    SELECT 1
    FROM fields f
    WHERE f.category_id = c.id
      AND f.name = 'Graha Mini Soccer Arena'
  );
