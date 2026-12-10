const jwt = require('jsonwebtoken');
const pool = require('../config/db');
const asyncHandler = require('../utils/asyncHandler');

const authenticateToken = asyncHandler(async (req, res, next) => {
  const authorization = req.get('authorization');
  const match = authorization && /^Bearer\s+(.+)$/i.exec(authorization);

  if (!match) {
    return res.status(401).json({ error: { message: 'Token autentikasi diperlukan.' } });
  }

  let payload;
  try {
    const secret = process.env.JWT_SECRET;
    if (!secret) {
      throw new Error('JWT_SECRET is not configured.');
    }
    payload = jwt.verify(match[1], secret);
  } catch (error) {
    return res.status(401).json({ error: { message: 'Token tidak valid atau sudah kedaluwarsa.' } });
  }

  const userId = Number(payload.sub);
  if (!Number.isSafeInteger(userId) || userId < 1) {
    return res.status(401).json({ error: { message: 'Token tidak valid.' } });
  }

  const [users] = await pool.execute(
    'SELECT id FROM users WHERE id = ? LIMIT 1',
    [userId]
  );
  if (!users[0]) {
    return res.status(401).json({ error: { message: 'Akun untuk token ini tidak ditemukan.' } });
  }

  req.user = { id: userId };
  return next();
});

module.exports = authenticateToken;
