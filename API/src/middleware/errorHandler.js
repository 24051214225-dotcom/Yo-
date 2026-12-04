function notFound(req, res) {
  return res.status(404).json({ error: { message: 'Endpoint tidak ditemukan.' } });
}

function errorHandler(error, req, res, next) {
  if (res.headersSent) {
    return next(error);
  }

  const statusCode = error.statusCode || (error.type === 'entity.parse.failed' ? 400 : 500);
  if (statusCode >= 500) {
    console.error(error);
  }

  const message = statusCode >= 500
    ? 'Terjadi kesalahan pada server.'
    : error.type === 'entity.parse.failed'
      ? 'JSON request tidak valid.'
      : error.message;
  return res.status(statusCode).json({ error: { message } });
}

module.exports = { errorHandler, notFound };
