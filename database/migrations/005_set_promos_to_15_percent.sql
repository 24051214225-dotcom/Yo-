USE ayo_booking;

INSERT INTO promos (
  code, description, discount_type, discount_value, min_transaction, is_active
)
VALUES
  ('MAINBARENG15', 'Diskon 15% tanpa minimum transaksi.', 'percent', 15, 0, 1)
ON DUPLICATE KEY UPDATE
  description = VALUES(description),
  discount_type = VALUES(discount_type),
  discount_value = VALUES(discount_value),
  min_transaction = VALUES(min_transaction),
  is_active = VALUES(is_active);

UPDATE promos
SET description = 'Diskon 15% tanpa minimum transaksi.',
    discount_type = 'percent',
    discount_value = 15,
    min_transaction = 0,
    is_active = 1
WHERE code IN ('MAINBARENG10', 'FUTSALHEMAT');
