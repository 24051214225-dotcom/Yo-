const pool = require('../config/db');
const asyncHandler = require('../utils/asyncHandler');
const HttpError = require('../utils/httpError');
const {
  formatTime,
  isValidDate,
  parsePositiveInteger,
  timeToMinutes
} = require('../utils/validation');

const FIELD_RATING_JOIN = `
  LEFT JOIN (
    SELECT field_id, ROUND(AVG(rating), 1) AS average_rating,
           COUNT(*) AS total_reviews
    FROM field_reviews
    GROUP BY field_id
  ) AS review_summary ON review_summary.field_id = f.id
`;

const listCategories = asyncHandler(async (req, res) => {
  const [categories] = await pool.execute(
    `SELECT id, name, description
     FROM categories
     ORDER BY FIELD(name, 'Futsal', 'Padel', 'Mini Soccer')`
  );
  return res.json({ categories });
});

const listFields = asyncHandler(async (req, res) => {
  const conditions = [];
  const values = [];

  if (req.query.category_id !== undefined) {
    const categoryId = parsePositiveInteger(req.query.category_id);
    if (categoryId === null) {
      throw new HttpError(400, 'category_id harus berupa bilangan bulat positif.');
    }
    conditions.push('f.category_id = ?');
    values.push(categoryId);
  }

  if (req.query.search !== undefined) {
    if (typeof req.query.search !== 'string' || req.query.search.trim().length > 100) {
      throw new HttpError(400, 'search harus berupa teks maksimal 100 karakter.');
    }
    const search = req.query.search.trim();
    if (search) {
      conditions.push('(f.name LIKE ? OR f.description LIKE ? OR f.address LIKE ?)');
      values.push(`%${search}%`, `%${search}%`, `%${search}%`);
    }
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const [fields] = await pool.execute(
    `SELECT f.id, f.category_id, c.name AS category_name, f.name, f.description,
            f.facilities,
            f.address, f.image_url, f.price_per_hour, f.open_hour, f.close_hour,
            f.created_at,
            COALESCE(review_summary.average_rating, 0) AS average_rating,
            COALESCE(review_summary.total_reviews, 0) AS total_reviews
     FROM fields f
     JOIN categories c ON c.id = f.category_id
     ${FIELD_RATING_JOIN}
     ${where}
     ORDER BY c.name, f.id`,
    values
  );
  return res.json({ fields });
});

const getFieldById = asyncHandler(async (req, res) => {
  const fieldId = parsePositiveInteger(req.params.id);
  if (fieldId === null) {
    throw new HttpError(400, 'ID lapangan tidak valid.');
  }

  const [fields] = await pool.execute(
    `SELECT f.id, f.category_id, c.name AS category_name, f.name, f.description,
            f.facilities,
            f.address, f.image_url, f.price_per_hour, f.open_hour, f.close_hour,
            f.created_at,
            COALESCE(review_summary.average_rating, 0) AS average_rating,
            COALESCE(review_summary.total_reviews, 0) AS total_reviews
     FROM fields f
     JOIN categories c ON c.id = f.category_id
     ${FIELD_RATING_JOIN}
     WHERE f.id = ?
     LIMIT 1`,
    [fieldId]
  );
  if (!fields[0]) {
    throw new HttpError(404, 'Lapangan tidak ditemukan.');
  }
  return res.json({ field: fields[0] });
});

const getAvailability = asyncHandler(async (req, res) => {
  const fieldId = parsePositiveInteger(req.params.id);
  const date = req.query.date;
  if (fieldId === null) {
    throw new HttpError(400, 'ID lapangan tidak valid.');
  }
  if (!isValidDate(date)) {
    throw new HttpError(400, 'date wajib menggunakan format YYYY-MM-DD yang valid.');
  }

  const [fieldRows] = await pool.execute(
    `SELECT id, name, open_hour, close_hour
     FROM fields
     WHERE id = ?
     LIMIT 1`,
    [fieldId]
  );
  const field = fieldRows[0];
  if (!field) {
    throw new HttpError(404, 'Lapangan tidak ditemukan.');
  }

  const opening = timeToMinutes(field.open_hour);
  const closing = timeToMinutes(field.close_hour);
  const [bookings] = await pool.execute(
    `SELECT start_time, end_time
     FROM bookings
     WHERE field_id = ?
       AND booking_date = ?
       AND status IN ('pending', 'confirmed', 'completed')`,
    [fieldId, date]
  );

  const slots = [];
  for (let start = opening; start + 60 <= closing; start += 60) {
    const end = start + 60;
    const booked = bookings.some((booking) => {
      const bookingStart = timeToMinutes(booking.start_time);
      const bookingEnd = timeToMinutes(booking.end_time);
      return bookingStart < end && bookingEnd > start;
    });
    slots.push({
      start_time: formatTime(start),
      end_time: formatTime(end),
      status: booked ? 'booked' : 'available',
      is_booked: booked,
      available: !booked
    });
  }

  return res.json({
    field: {
      id: field.id,
      name: field.name,
      open_hour: field.open_hour,
      close_hour: field.close_hour
    },
    date,
    slots
  });
});

module.exports = {
  getAvailability,
  getFieldById,
  listCategories,
  listFields
};
