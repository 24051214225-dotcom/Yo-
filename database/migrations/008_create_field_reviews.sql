USE ayo_booking;

CREATE TABLE IF NOT EXISTS field_reviews (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  field_id INT UNSIGNED NOT NULL,
  booking_id INT UNSIGNED DEFAULT NULL,
  user_name VARCHAR(100) NOT NULL,
  rating TINYINT UNSIGNED NOT NULL,
  comment TEXT DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_field_reviews_booking_id (booking_id),
  KEY idx_field_reviews_field_created (field_id, created_at),
  CONSTRAINT fk_field_reviews_field
    FOREIGN KEY (field_id) REFERENCES fields (id)
    ON UPDATE CASCADE
    ON DELETE CASCADE,
  CONSTRAINT fk_field_reviews_booking
    FOREIGN KEY (booking_id) REFERENCES bookings (id)
    ON UPDATE CASCADE
    ON DELETE SET NULL,
  CONSTRAINT chk_field_reviews_rating CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB;

INSERT INTO field_reviews (field_id, booking_id, user_name, rating, comment)
SELECT field.id, NULL, sample.user_name, sample.rating, sample.comment
FROM (
  SELECT 'Nisrina Futsal Center' AS field_name, 'Rizky Pratama' AS user_name,
         5 AS rating, 'Lapangan bersih dan fasilitasnya nyaman.' AS comment
  UNION ALL
  SELECT 'Baskhara Futsal Arena', 'Dina Maharani', 4,
         'Lokasi mudah dijangkau, pelayanan ramah.'
  UNION ALL
  SELECT 'JUNGLE PADEL SURABAYA', 'Fajar Ramadhan', 5,
         'Court terawat dan raketnya berkualitas.'
  UNION ALL
  SELECT 'Alma Padel', 'Nadia Putri', 4,
         'Tempat nyaman untuk bermain bersama teman.'
  UNION ALL
  SELECT 'Derby Mini Soccer Kota Batu', 'Bagas Santoso', 5,
         'Rumput lapangan bagus dan area cukup luas.'
  UNION ALL
  SELECT 'Surabaya Mini Soccer', 'Salsa Amelia', 5,
         'Fasilitas lengkap, akan bermain lagi.'
) AS sample
JOIN fields AS field ON field.name = sample.field_name
WHERE NOT EXISTS (
  SELECT 1
  FROM field_reviews AS existing
  WHERE existing.field_id = field.id
    AND existing.user_name = sample.user_name
    AND existing.comment = sample.comment
);
