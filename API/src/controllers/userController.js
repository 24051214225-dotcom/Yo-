const bcrypt = require('bcryptjs');
const pool = require('../config/db');
const asyncHandler = require('../utils/asyncHandler');
const HttpError = require('../utils/httpError');
const { parsePositiveInteger } = require('../utils/validation');

const updateProfile = asyncHandler(async (req, res) => {
  const userId = parsePositiveInteger(req.params.id);
  const body = req.body && typeof req.body === 'object' && !Array.isArray(req.body)
    ? req.body
    : {};
  const name = typeof body.name === 'string' ? body.name.trim() : '';
  const phone = typeof body.phone === 'string' ? body.phone.trim() : '';

  if (userId === null) {
    throw new HttpError(400, 'ID pengguna tidak valid.');
  }
  if (userId !== req.user.id) {
    throw new HttpError(403, 'Anda tidak dapat mengubah profil pengguna lain.');
  }
  if (!name || name.length > 100) {
    throw new HttpError(400, 'Nama wajib diisi dan maksimal 100 karakter.');
  }
  if (!phone || phone.length > 20) {
    throw new HttpError(400, 'Nomor telepon wajib diisi dan maksimal 20 karakter.');
  }

  await pool.execute(
    'UPDATE users SET name = ?, phone = ? WHERE id = ?',
    [name, phone, userId]
  );
  const [users] = await pool.execute(
    'SELECT id, name, email, phone, created_at FROM users WHERE id = ? LIMIT 1',
    [userId]
  );
  if (!users[0]) {
    throw new HttpError(404, 'Pengguna tidak ditemukan.');
  }
  return res.json({ user: users[0] });
});

const changePassword = asyncHandler(async (req, res) => {
  const userId = parsePositiveInteger(req.params.id);
  const body = req.body && typeof req.body === 'object' && !Array.isArray(req.body)
    ? req.body
    : {};

  if (userId === null) {
    throw new HttpError(400, 'ID pengguna tidak valid.');
  }
  if (userId !== req.user.id) {
    throw new HttpError(403, 'Anda tidak dapat mengubah password pengguna lain.');
  }
  if (typeof body.old_password !== 'string' || typeof body.new_password !== 'string') {
    throw new HttpError(400, 'Password lama dan password baru wajib diisi.');
  }
  if (
    body.new_password.length < 6 ||
    Buffer.byteLength(body.new_password, 'utf8') > 72
  ) {
    throw new HttpError(400, 'Password baru harus minimal 6 karakter dan maksimal 72 byte.');
  }

  const [users] = await pool.execute(
    'SELECT id, password FROM users WHERE id = ? LIMIT 1',
    [userId]
  );
  const user = users[0];
  if (!user) {
    throw new HttpError(404, 'Pengguna tidak ditemukan.');
  }
  if (!(await bcrypt.compare(body.old_password, user.password))) {
    throw new HttpError(400, 'Password lama tidak sesuai.');
  }

  const passwordHash = await bcrypt.hash(body.new_password, 12);
  await pool.execute(
    'UPDATE users SET password = ? WHERE id = ?',
    [passwordHash, userId]
  );
  return res.json({ message: 'Password berhasil diubah.' });
});

module.exports = {
  changePassword,
  updateProfile
};
