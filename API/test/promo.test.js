const test = require('node:test');
const assert = require('node:assert/strict');
const { calculateDiscount, normalizePromoCode } = require('../src/utils/promo');
const { calculateBookingPrice } = require('../src/utils/bookingPricing');

test('normalizes promo codes and rejects invalid values', () => {
  assert.equal(normalizePromoCode('  mainbareng10 '), 'MAINBARENG10');
  assert.equal(normalizePromoCode(''), null);
  assert.equal(normalizePromoCode('BAD CODE'), null);
});

test('calculates percentage and fixed discounts without exceeding subtotal', () => {
  assert.equal(
    calculateDiscount({
      discount_type: 'percent',
      discount_value: 15,
      min_transaction: 0
    }, 123456),
    18518
  );
  assert.equal(
    calculateDiscount({
      discount_type: 'percent',
      discount_value: 10,
      min_transaction: 100000
    }, 120000),
    12000
  );
  assert.equal(
    calculateDiscount({
      discount_type: 'fixed',
      discount_value: 15000,
      min_transaction: 80000
    }, 80000),
    15000
  );
  assert.equal(
    calculateDiscount({
      discount_type: 'fixed',
      discount_value: 15000,
      min_transaction: 0
    }, 10000),
    10000
  );
});

test('rejects transactions below the promo minimum', () => {
  assert.throws(
    () => calculateDiscount({
      discount_type: 'percent',
      discount_value: 10,
      min_transaction: 100000
    }, 99999),
    (error) => error.statusCode === 400
  );
});

test('adds prime-time surcharge only when start hour is 18:00 through 22:00', () => {
  assert.deepEqual(calculateBookingPrice(150000, 2, 17), {
    basePrice: 300000,
    primeTimeFee: 0,
    priceBeforeDiscount: 300000
  });
  assert.deepEqual(calculateBookingPrice(150000, 2, 18), {
    basePrice: 300000,
    primeTimeFee: 60000,
    priceBeforeDiscount: 360000
  });
  assert.deepEqual(calculateBookingPrice(150000, 3, 18), {
    basePrice: 450000,
    primeTimeFee: 90000,
    priceBeforeDiscount: 540000
  });
  assert.deepEqual(calculateBookingPrice(150000, 1, 22), {
    basePrice: 150000,
    primeTimeFee: 30000,
    priceBeforeDiscount: 180000
  });
  assert.deepEqual(calculateBookingPrice(150000, 1, 23), {
    basePrice: 150000,
    primeTimeFee: 0,
    priceBeforeDiscount: 150000
  });
});
