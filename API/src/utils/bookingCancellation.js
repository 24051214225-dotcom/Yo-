const HttpError = require('./httpError');

const TWELVE_HOURS_MS = 12 * 60 * 60 * 1000;

function assertBookingCanBeCancelled(booking, now = new Date()) {
  if (booking.status === 'cancelled' || booking.status === 'completed') {
    throw new HttpError(400, 'Pesanan tidak dapat dibatalkan.');
  }

  const playDateTime = new Date(
    `${booking.booking_date}T${booking.start_time}`
  );
  if (Number.isNaN(playDateTime.getTime())) {
    throw new HttpError(400, 'Jadwal bermain tidak valid.');
  }

  const timeUntilPlay = playDateTime.getTime() - now.getTime();
  const isPaid = booking.status === 'paid' || booking.payment_status === 'paid';
  if (isPaid) {
    if (timeUntilPlay < TWELVE_HOURS_MS) {
      throw new HttpError(
        400,
        'Pesanan lunas hanya dapat dibatalkan maksimal 12 jam sebelum jadwal bermain.'
      );
    }
    return;
  }

  const isPending = booking.status === 'pending' ||
    (booking.status === 'confirmed' && booking.payment_status !== 'paid');
  if (!isPending) {
    throw new HttpError(400, 'Pesanan tidak dapat dibatalkan.');
  }
  if (timeUntilPlay <= 0) {
    throw new HttpError(400, 'Jadwal bermain sudah berlalu.');
  }
}

module.exports = {
  assertBookingCanBeCancelled
};
