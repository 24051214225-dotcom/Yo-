USE ayo_booking;

DELETE FROM users
WHERE email = 'admin@ayo-booking.local';

ALTER TABLE users
  DROP COLUMN role;
