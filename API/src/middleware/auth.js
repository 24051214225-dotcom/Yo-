const jwt = require('jsonwebtoken');

function authenticateToken(req, res, next) {
  const authorization = req.get('authorization');
  const match = authorization && /^Bearer\s+(.+)$/i.exec(authorization);

  if (!match) {
    return res.status(401).json({ error: { message: 'Token autentikasi diperlukan.' } });
  }

  try {
    const secret = process.env.JWT_SECRET;
    if (!secret) {
      throw new Error('JWT_SECRET is not configured.');
    }

    const payload = jwt.verify(match[1], secret);
    const userId = Number(payload.sub);
    if (!Number.isSafeInteger(userId) || userId < 1) {
      return res.status(401).json({ error: { message: 'Token tidak valid.' } });
    }

    req.user = { id: userId };
    return next();
  } catch (error) {
    return res.status(401).json({ error: { message: 'Token tidak valid atau sudah kedaluwarsa.' } });
  }
}

module.exports = authenticateToken;
