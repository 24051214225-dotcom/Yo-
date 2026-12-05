const pool = require('../config/db');
const asyncHandler = require('../utils/asyncHandler');
const HttpError = require('../utils/httpError');
const {
  isValidDate,
  parsePositiveInteger,
  parseWholeHourTime
} = require('../utils/validation');

const PAYMENT_METHODS = [
  'QRIS',
  'Transfer Bank VA',
  'Bayar di Tempat'
];

const createBooking = asyncHandler(async (req, res) => {
  const body = req.body && typeof req.body === 'object' && !Array.isArray(req.body)
    ? req.body
    : {};
  const fieldId = parsePositiveInteger(body.field_id);
  const date = body.booking_date;
  const start = parseWholeHourTime(body.start_time);
  const end = parseWholeHourTime(body.end_time);
  const paymentMethod = body.payment_method === undefined
    ? 'QRIS'
    : body.payment_method;

  if (fieldId === null || !isValidDate(date) || !start || !end || end.minutes <= start.minutes) {
    throw new HttpError(
      400,
      'field_id, booking_date, start_time, atau end_time tidak valid. Waktu harus pada batas jam penuh.'
    );
  }
  if (!PAYMENT_METHODS.includes(paymentMethod)) {
    throw new HttpError(400, 'payment_method harus QRIS, Transfer Bank VA, atau Bayar di Tempat.');
  }

  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();

    const [fieldRows] = await connection.execute(
      `SELECT id, price_per_hour, open_hour, close_hour
       FROM fields
       WHERE id = ?
       FOR UPDATE`,
      [fieldId]
    );
    const field = fieldRows[0];
    if (!field) {
      throw new HttpError(404, 'Lapangan tidak ditemukan.');
    }

    if (start.value < field.open_hour || end.value > field.close_hour) {
      throw new HttpError(400, 'Waktu booking berada di luar jam operasional lapangan.');
    }

    const durationHours = (end.minutes - start.minutes) / 60;
    const totalPrice = Number(field.price_per_hour) * durationHours;
    if (!Number.isSafeInteger(totalPrice) || totalPrice > 4294967295) {
      throw new HttpError(400, 'Total harga booking berada di luar batas yang didukung.');
    }

    const [conflicts] = await connection.execute(
      `SELECT id
       FROM bookings
       WHERE field_id = ?
         AND booking_date = ?
         AND status IN ('pending', 'confirmed')
         AND start_time < ?
         AND end_time > ?
       LIMIT 1
       FOR UPDATE`,
      [fieldId, date, end.value, start.value]
    );
    if (conflicts.length > 0) {
      throw new HttpError(409, 'Jadwal lapangan sudah dibooking pada waktu tersebut.');
    }

    const [result] = await connection.execute(
      `INSERT INTO bookings
         (user_id, field_id, booking_date, start_time, end_time, total_price, payment_method)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [req.user.id, fieldId, date, start.value, end.value, totalPrice, paymentMethod]
    );
    const [bookingRows] = await connection.execute(
      `SELECT b.id, b.user_id, b.field_id, b.booking_date, b.start_time, b.end_time,
              b.total_price, b.payment_method, b.payment_status, b.status,
              b.created_at, f.name AS field_name,
              c.id AS category_id, c.name AS category_name
       FROM bookings b
       JOIN fields f ON f.id = b.field_id
       JOIN categories c ON c.id = f.category_id
       WHERE b.id = ?`,
      [result.insertId]
    );

    await connection.commit();
    const booking = bookingRows[0];
    return res.status(201).json({
      booking_id: booking.id,
      total_price: booking.total_price,
      booking
    });
  } catch (error) {
    try {
      await connection.rollback();
    } catch (rollbackError) {
      console.error('Booking transaction rollback failed:', rollbackError);
    }
    throw error;
  } finally {
    connection.release();
  }
});

const confirmPayment = asyncHandler(async (req, res) => {
  const bookingId = parsePositiveInteger(req.params.id);
  const body = req.body && typeof req.body === 'object' && !Array.isArray(req.body)
    ? req.body
    : {};
  const paymentMethod = body.payment_method;

  if (bookingId === null) {
    throw new HttpError(400, 'ID booking tidak valid.');
  }
  if (paymentMethod !== undefined && !PAYMENT_METHODS.includes(paymentMethod)) {
    throw new HttpError(400, 'payment_method harus QRIS, Transfer Bank VA, atau Bayar di Tempat.');
  }

  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    const [rows] = await connection.execute(
      `SELECT id, user_id, status, payment_status, payment_method
       FROM bookings
       WHERE id = ? AND user_id = ?
       FOR UPDATE`,
      [bookingId, req.user.id]
    );
    const booking = rows[0];
    if (!booking) {
      throw new HttpError(404, 'Booking tidak ditemukan.');
    }
    if (booking.status === 'cancelled') {
      throw new HttpError(409, 'Booking yang dibatalkan tidak dapat dibayar.');
    }

    const selectedMethod = booking.payment_status === 'paid'
      ? booking.payment_method
      : paymentMethod || booking.payment_method;
    await connection.execute(
      `UPDATE bookings
       SET payment_method = ?, payment_status = 'paid'
       WHERE id = ? AND user_id = ?`,
      [selectedMethod, bookingId, req.user.id]
    );
    const [updatedRows] = await connection.execute(
      `SELECT b.id, b.user_id, b.field_id, f.name AS field_name,
              c.id AS category_id, c.name AS category_name, b.booking_date,
              b.start_time, b.end_time, b.total_price, b.payment_method,
              b.payment_status, b.status, b.created_at
       FROM bookings b
       JOIN fields f ON f.id = b.field_id
       JOIN categories c ON c.id = f.category_id
       WHERE b.id = ?`,
      [bookingId]
    );
    await connection.commit();

    const updatedBooking = updatedRows[0];
    return res.json({
      booking_id: updatedBooking.id,
      total_price: updatedBooking.total_price,
      booking: updatedBooking
    });
  } catch (error) {
    try {
      await connection.rollback();
    } catch (rollbackError) {
      console.error('Payment transaction rollback failed:', rollbackError);
    }
    throw error;
  } finally {
    connection.release();
  }
});

const getMyBookings = asyncHandler(async (req, res) => {
  const conditions = ['b.user_id = ?'];
  const values = [req.user.id];

  if (req.query.category_id !== undefined) {
    const categoryId = parsePositiveInteger(req.query.category_id);
    if (categoryId === null) {
      throw new HttpError(400, 'category_id harus berupa bilangan bulat positif.');
    }
    conditions.push('c.id = ?');
    values.push(categoryId);
  }

  const [bookings] = await pool.execute(
    `SELECT b.id, b.user_id, b.field_id, f.name AS field_name,
            c.id AS category_id, c.name AS category_name, b.booking_date,
            b.start_time, b.end_time, b.total_price, b.payment_method,
            b.payment_status, b.status, b.created_at
     FROM bookings b
     JOIN fields f ON f.id = b.field_id
     JOIN categories c ON c.id = f.category_id
     WHERE ${conditions.join(' AND ')}
     ORDER BY b.booking_date DESC, b.start_time DESC`,
    values
  );

  return res.json({ bookings });
});

module.exports = { confirmPayment, createBooking, getMyBookings };
