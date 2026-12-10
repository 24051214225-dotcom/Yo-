const pool = require('../config/db');
const asyncHandler = require('../utils/asyncHandler');
const HttpError = require('../utils/httpError');
const {
  calculateDiscount,
  normalizePromoCode
} = require('../utils/promo');

const validatePromo = asyncHandler(async (req, res) => {
  const body = req.body && typeof req.body === 'object' && !Array.isArray(req.body)
    ? req.body
    : {};
  const code = normalizePromoCode(body.code);
  const amount = body.subtotal;

  if (!code) {
    throw new HttpError(400, 'Kode promo tidak valid.');
  }
  if (!Number.isSafeInteger(amount) || amount <= 0) {
    throw new HttpError(400, 'subtotal harus berupa bilangan bulat positif dalam rupiah.');
  }

  const [rows] = await pool.execute(
    `SELECT code, description, discount_type, discount_value, min_transaction
     FROM promos
     WHERE code = ? AND is_active = 1
     LIMIT 1`,
    [code]
  );
  const promo = rows[0];
  if (!promo) {
    throw new HttpError(404, 'Kode promo tidak ditemukan atau sudah tidak aktif.');
  }

  const discountAmount = calculateDiscount(promo, amount);
  return res.json({
    valid: true,
    promo_code: promo.code,
    description: promo.description,
    discount_amount: discountAmount,
    payable_amount: amount - discountAmount
  });
});

module.exports = { validatePromo };
