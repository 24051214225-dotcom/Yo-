const express = require('express');
const cors = require('cors');
const pool = require('./config/db');
const asyncHandler = require('./utils/asyncHandler');
const authRoutes = require('./routes/authRoutes');
const fieldRoutes = require('./routes/fieldRoutes');
const bookingRoutes = require('./routes/bookingRoutes');
const promoRoutes = require('./routes/promoRoutes');
const userRoutes = require('./routes/userRoutes');
const { errorHandler, notFound } = require('./middleware/errorHandler');

const app = express();
const configuredOrigins = (process.env.CORS_ORIGIN || '*')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);

app.use(cors({
  origin(origin, callback) {
    if (!origin || configuredOrigins.includes('*') || configuredOrigins.includes(origin)) {
      return callback(null, true);
    }
    const error = new Error('Origin tidak diizinkan oleh kebijakan CORS.');
    error.statusCode = 403;
    return callback(error);
  }
}));
app.use(express.json({ limit: '1mb' }));

app.get('/health', asyncHandler(async (req, res) => {
  await pool.query('SELECT 1');
  return res.json({ status: 'ok', database: 'connected' });
}));

app.use('/api/auth', authRoutes);
app.use('/api', fieldRoutes);
app.use('/api/promos', promoRoutes);
app.use('/api/bookings', bookingRoutes);
app.use('/api/users', userRoutes);

app.use(notFound);
app.use(errorHandler);

module.exports = app;
