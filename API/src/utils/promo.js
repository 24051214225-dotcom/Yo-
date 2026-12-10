const HttpError = require('./httpError');

function normalizePromoCode(value) {
  if (typeof value !== 'string') {
    return null;
  }
  const code = value.trim().toUpperCase();
  return /^[A-Z0-9_-]{1,30}$/.test(code) ? code : null;
}

function calculateDiscount(promo, amount) {
  if (amount < Number(promo.min_transaction)) {
    throw new HttpError(
      400,
      `Kode promo memerlukan transaksi minimal Rp${Number(promo.min_transaction)}.`
    );
  }

  const calculated = promo.discount_type === 'percent'
    ? Math.round(amount * Number(promo.discount_value) / 100)
    : Number(promo.discount_value);

  return Math.min(amount, calculated);
}

module.exports = { calculateDiscount, normalizePromoCode };
