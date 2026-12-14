const pool = require('../config/db');
const asyncHandler = require('../utils/asyncHandler');
const HttpError = require('../utils/httpError');
const { parsePositiveInteger } = require('../utils/validation');

const getFieldReviews = asyncHandler(async (req, res) => {
  const fieldId = parsePositiveInteger(req.params.id);
  if (fieldId === null) {
    throw new HttpError(400, 'ID lapangan tidak valid.');
  }

  const [fields] = await pool.execute(
    'SELECT id FROM fields WHERE id = ? LIMIT 1',
    [fieldId]
  );
  if (!fields[0]) {
    throw new HttpError(404, 'Lapangan tidak ditemukan.');
  }

  const [reviews] = await pool.execute(
    `SELECT id, field_id, booking_id, user_name, rating, comment, created_at
     FROM field_reviews
     WHERE field_id = ?
     ORDER BY created_at DESC, id DESC`,
    [fieldId]
  );
  return res.json({ reviews });
});

const createFieldReview = asyncHandler(async (req, res) => {
  const fieldId = parsePositiveInteger(req.params.id);
  const body = req.body && typeof req.body === 'object' && !Array.isArray(req.body)
    ? req.body
    : {};
  const bookingId = parsePositiveInteger(body.booking_id);
  const userName = typeof body.user_name === 'string'
    ? body.user_name.trim()
    : '';
  const comment = body.comment === undefined || body.comment === null
    ? null
    : typeof body.comment === 'string'
      ? body.comment.trim()
      : undefined;

  if (fieldId === null) {
    throw new HttpError(400, 'ID lapangan tidak valid.');
  }
  if (bookingId === null) {
    throw new HttpError(400, 'booking_id wajib berupa bilangan bulat positif.');
  }
  if (userName.length === 0 || userName.length > 100) {
    throw new HttpError(400, 'user_name wajib diisi maksimal 100 karakter.');
  }
  if (!Number.isSafeInteger(body.rating) || body.rating < 1 || body.rating > 5) {
    throw new HttpError(400, 'rating harus berupa bilangan bulat antara 1 dan 5.');
  }
  if (comment === undefined || (comment !== null && comment.length > 2000)) {
    throw new HttpError(400, 'comment harus berupa teks maksimal 2000 karakter.');
  }

  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    const [bookings] = await connection.execute(
      `SELECT b.id, b.field_id, b.payment_status, b.status, u.name AS user_name
       FROM bookings AS b
       JOIN users AS u ON u.id = b.user_id
       WHERE b.id = ? AND b.user_id = ?
       FOR UPDATE`,
      [bookingId, req.user.id]
    );
    const booking = bookings[0];
    if (!booking) {
      throw new HttpError(404, 'Booking milik pengguna tidak ditemukan.');
    }
    if (Number(booking.field_id) !== fieldId) {
      throw new HttpError(409, 'Booking ini tidak terkait dengan lapangan tersebut.');
    }
    if (
      booking.status === 'cancelled' ||
      (booking.payment_status !== 'paid' && booking.status !== 'completed')
    ) {
      throw new HttpError(409, 'Ulasan hanya dapat diberikan untuk booking lunas atau selesai.');
    }
    if (userName !== booking.user_name) {
      throw new HttpError(400, 'user_name harus sesuai dengan nama akun yang login.');
    }

    const [existingReviews] = await connection.execute(
      'SELECT id FROM field_reviews WHERE booking_id = ? LIMIT 1',
      [bookingId]
    );
    if (existingReviews.length > 0) {
      throw new HttpError(409, 'Booking ini sudah memiliki ulasan.');
    }

    const [result] = await connection.execute(
      `INSERT INTO field_reviews
         (field_id, booking_id, user_name, rating, comment)
       VALUES (?, ?, ?, ?, ?)`,
      [fieldId, bookingId, booking.user_name, body.rating, comment || null]
    );
    const [reviews] = await connection.execute(
      `SELECT id, field_id, booking_id, user_name, rating, comment, created_at
       FROM field_reviews
       WHERE id = ?`,
      [result.insertId]
    );

    await connection.commit();
    return res.status(201).json({ review: reviews[0] });
  } catch (error) {
    try {
      await connection.rollback();
    } catch (rollbackError) {
      console.error('Field review transaction rollback failed:', rollbackError);
    }
    if (error.code === 'ER_DUP_ENTRY') {
      throw new HttpError(409, 'Booking ini sudah memiliki ulasan.');
    }
    throw error;
  } finally {
    connection.release();
  }
});

module.exports = {
  createFieldReview,
  getFieldReviews
};
