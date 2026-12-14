const test = require('node:test');
const assert = require('node:assert/strict');
const {
  assertBookingCanBeCancelled
} = require('../src/utils/bookingCancellation');

function localDateTime(value) {
  const pad = (part) => String(part).padStart(2, '0');
  return {
    booking_date: `${value.getFullYear()}-${pad(value.getMonth() + 1)}-${pad(value.getDate())}`,
    start_time: `${pad(value.getHours())}:${pad(value.getMinutes())}:${pad(value.getSeconds())}`
  };
}

function bookingFor(playDateTime, overrides = {}) {
  return {
    ...localDateTime(playDateTime),
    status: 'pending',
    payment_status: 'unpaid',
    ...overrides
  };
}

test('allows an unpaid pending booking only before its start time', () => {
  const now = new Date(2026, 11, 15, 12);
  assert.doesNotThrow(() =>
    assertBookingCanBeCancelled(
      bookingFor(new Date(now.getTime() + 60 * 60 * 1000)),
      now
    )
  );
  assert.throws(
    () =>
      assertBookingCanBeCancelled(
        bookingFor(now),
        now
      ),
    (error) =>
      error.statusCode === 400 &&
      error.message === 'Jadwal bermain sudah berlalu.'
  );
});

test('allows paid booking at exactly 12 hours and rejects a shorter window', () => {
  const now = new Date(2026, 11, 15, 12);
  const paidBooking = (minutes) =>
    bookingFor(
      new Date(now.getTime() + minutes * 60 * 1000),
      { status: 'confirmed', payment_status: 'paid' }
    );

  assert.doesNotThrow(() =>
    assertBookingCanBeCancelled(paidBooking(12 * 60), now)
  );
  assert.throws(
    () => assertBookingCanBeCancelled(paidBooking(12 * 60 - 1), now),
    (error) =>
      error.statusCode === 400 &&
      error.message ===
        'Pesanan lunas hanya dapat dibatalkan maksimal 12 jam sebelum jadwal bermain.'
  );
});

test('rejects completed and already-cancelled bookings', () => {
  const now = new Date(2026, 11, 15, 12);
  for (const status of ['completed', 'cancelled']) {
    assert.throws(
      () =>
        assertBookingCanBeCancelled(
          bookingFor(new Date(now.getTime() + 24 * 60 * 60 * 1000), {
            status
          }),
          now
        ),
      (error) =>
        error.statusCode === 400 &&
        error.message === 'Pesanan tidak dapat dibatalkan.'
    );
  }
});
