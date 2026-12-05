USE ayo_booking;

ALTER TABLE bookings
  ADD COLUMN payment_method VARCHAR(50) NOT NULL DEFAULT 'QRIS' AFTER total_price,
  ADD COLUMN payment_status ENUM('unpaid', 'paid') NOT NULL DEFAULT 'unpaid' AFTER payment_method;
