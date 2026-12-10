USE ayo_booking;

ALTER TABLE users
  ADD COLUMN role ENUM('user', 'admin') NOT NULL DEFAULT 'user' AFTER phone;

INSERT INTO users (name, email, password, phone, role)
VALUES (
  'Admin Demo',
  'admin@ayo-booking.local',
  '$2a$12$AXnr4ARRlVcfb3sUT0JHmuQ1B0P4TWBfC6tfnpRrSKfHnz.Ou2bNa',
  '081234567891',
  'admin'
)
ON DUPLICATE KEY UPDATE role = 'admin';

CREATE TABLE promos (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  code VARCHAR(30) NOT NULL,
  description TEXT,
  discount_type ENUM('percent', 'fixed') NOT NULL,
  discount_value INT UNSIGNED NOT NULL,
  min_transaction INT UNSIGNED NOT NULL DEFAULT 0,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY uq_promos_code (code),
  CONSTRAINT chk_promos_discount_value
    CHECK (
      discount_value > 0
      AND (discount_type <> 'percent' OR discount_value <= 100)
    )
) ENGINE=InnoDB;

INSERT INTO promos (
  code, description, discount_type, discount_value, min_transaction, is_active
)
VALUES
  ('MAINBARENG10', 'Diskon 10% untuk transaksi minimal Rp100.000.', 'percent', 10, 100000, 1),
  ('FUTSALHEMAT', 'Potongan Rp15.000 untuk transaksi minimal Rp80.000.', 'fixed', 15000, 80000, 1);

ALTER TABLE bookings
  MODIFY COLUMN status
    ENUM('pending', 'confirmed', 'cancelled', 'completed')
    NOT NULL DEFAULT 'confirmed',
  ADD COLUMN promo_code VARCHAR(30) DEFAULT NULL AFTER payment_status,
  ADD COLUMN discount_amount INT UNSIGNED NOT NULL DEFAULT 0 AFTER promo_code,
  ADD COLUMN checked_in_at DATETIME DEFAULT NULL AFTER discount_amount,
  ADD KEY idx_bookings_payment_summary (payment_status, status),
  ADD CONSTRAINT fk_bookings_promo
    FOREIGN KEY (promo_code) REFERENCES promos (code)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
