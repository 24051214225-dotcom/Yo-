CREATE DATABASE IF NOT EXISTS ayo_booking
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE ayo_booking;

CREATE TABLE IF NOT EXISTS users (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(254) NOT NULL,
  password VARCHAR(255) NOT NULL,
  phone VARCHAR(20) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS categories (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(30) NOT NULL,
  description TEXT,
  PRIMARY KEY (id),
  UNIQUE KEY uq_categories_name (name),
  CONSTRAINT chk_categories_name
    CHECK (name IN ('Futsal', 'Padel', 'Mini Soccer'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS fields (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  category_id INT UNSIGNED NOT NULL,
  name VARCHAR(120) NOT NULL,
  description TEXT,
  facilities TEXT DEFAULT NULL,
  address VARCHAR(255) DEFAULT NULL,
  image_url VARCHAR(500) DEFAULT NULL,
  price_per_hour INT UNSIGNED NOT NULL,
  open_hour TIME NOT NULL,
  close_hour TIME NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_fields_category_id (category_id),
  CONSTRAINT fk_fields_category
    FOREIGN KEY (category_id) REFERENCES categories (id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT,
  CONSTRAINT chk_fields_operating_hours
    CHECK (open_hour < close_hour)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS promos (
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

CREATE TABLE IF NOT EXISTS bookings (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id INT UNSIGNED NOT NULL,
  field_id INT UNSIGNED NOT NULL,
  booking_date DATE NOT NULL,
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  total_price INT UNSIGNED NOT NULL,
  payment_method VARCHAR(50) NOT NULL DEFAULT 'QRIS',
  payment_status ENUM('unpaid', 'paid') NOT NULL DEFAULT 'unpaid',
  promo_code VARCHAR(30) DEFAULT NULL,
  discount_amount INT UNSIGNED NOT NULL DEFAULT 0,
  checked_in_at DATETIME DEFAULT NULL,
  status ENUM('pending', 'confirmed', 'cancelled', 'completed') NOT NULL DEFAULT 'confirmed',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_bookings_user_date (user_id, booking_date),
  KEY idx_bookings_payment_summary (payment_status, status),
  KEY idx_bookings_field_schedule (field_id, booking_date, start_time, end_time, status),
  CONSTRAINT fk_bookings_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT,
  CONSTRAINT fk_bookings_field
    FOREIGN KEY (field_id) REFERENCES fields (id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT,
  CONSTRAINT fk_bookings_promo
    FOREIGN KEY (promo_code) REFERENCES promos (code)
    ON UPDATE CASCADE
    ON DELETE RESTRICT,
  CONSTRAINT chk_bookings_time_range
    CHECK (start_time < end_time)
) ENGINE=InnoDB;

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
