const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const pool = require('../config/db');
const asyncHandler = require('../utils/asyncHandler');
const HttpError = require('../utils/httpError');

const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function createToken(user) {
  return jwt.sign({}, process.env.JWT_SECRET, {
    subject: String(user.id),
    expiresIn: process.env.JWT_EXPIRES_IN || '1d'
  });
}

function publicProfile(user) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    phone: user.phone,
    created_at: user.created_at
  };
}

const register = asyncHandler(async (req, res) => {
  const body = req.body && typeof req.body === 'object' && !Array.isArray(req.body)
    ? req.body
    : {};
  const name = typeof body.name === 'string' ? body.name.trim() : '';
  const email = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
  const password = body.password;
  const phone = typeof body.phone === 'string' ? body.phone.trim() : '';

  if (!name || name.length > 100 || !emailPattern.test(email) || email.length > 254) {
    throw new HttpError(400, 'Nama atau email tidak valid.');
  }
  if (typeof password !== 'string' || password.length < 8 || Buffer.byteLength(password, 'utf8') > 72) {
    throw new HttpError(400, 'Password harus 8-72 byte.');
  }
  if (!phone || phone.length > 20) {
    throw new HttpError(400, 'Nomor telepon wajib diisi dan maksimal 20 karakter.');
  }

  const passwordHash = await bcrypt.hash(password, 12);
  try {
    const [result] = await pool.execute(
      'INSERT INTO users (name, email, password, phone) VALUES (?, ?, ?, ?)',
      [name, email, passwordHash, phone]
    );
    const [users] = await pool.execute(
      'SELECT id, name, email, phone, created_at FROM users WHERE id = ?',
      [result.insertId]
    );
    const user = users[0];
    return res.status(201).json({
      token: createToken(user),
      user: publicProfile(user)
    });
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') {
      throw new HttpError(409, 'Email sudah terdaftar.');
    }
    throw error;
  }
});

const login = asyncHandler(async (req, res) => {
  const body = req.body && typeof req.body === 'object' && !Array.isArray(req.body)
    ? req.body
    : {};
  const email = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
  const password = body.password;
  if (!email || typeof password !== 'string') {
    throw new HttpError(400, 'Email dan password wajib diisi.');
  }

  const [rows] = await pool.execute(
    'SELECT id, name, email, phone, password, created_at FROM users WHERE email = ? LIMIT 1',
    [email]
  );
  const user = rows[0];
  if (!user || !(await bcrypt.compare(password, user.password))) {
    throw new HttpError(401, 'Email atau password salah.');
  }

  return res.json({
    token: createToken(user),
    user: publicProfile(user)
  });
});

module.exports = { login, register };
