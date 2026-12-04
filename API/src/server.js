const app = require('./app');
const pool = require('./config/db');

const port = Number(process.env.PORT || 3000);
const jwtSecret = process.env.JWT_SECRET;

if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error('PORT harus berupa bilangan bulat antara 1 dan 65535.');
}
if (!jwtSecret || jwtSecret.length < 32 || jwtSecret.startsWith('replace-with-')) {
  throw new Error('Atur JWT_SECRET minimal 32 karakter di file API/.env.');
}

const server = app.listen(port, () => {
  console.log(`AYO Booking API berjalan di http://localhost:${port}`);
});

server.on('error', (error) => {
  console.error('Gagal menjalankan server:', error);
  process.exitCode = 1;
});

async function shutdown() {
  server.close(async () => {
    await pool.end();
    process.exit(0);
  });
}

process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
