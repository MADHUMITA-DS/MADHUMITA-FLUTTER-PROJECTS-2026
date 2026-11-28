require('dotenv').config();

const app = require('./app');
const pool = require('./db');

const PORT = Number(process.env.PORT) || 3000;
const HOST = process.env.HOST || '0.0.0.0';

const server = app.listen(PORT, HOST, () => {
    console.log(`NoiseGuard API running on http://${HOST}:${PORT}`);
    console.log(`Database: ${process.env.DB_NAME || 'noise_guard'} @ ${process.env.DB_HOST || '127.0.0.1'}`);
});

async function shutdown(signal) {
    console.log(`\n${signal} received. Shutting down...`);
    server.close(async () => {
        try {
            await pool.end();
        } finally {
            process.exit(0);
        }
    });

    setTimeout(() => process.exit(1), 10000).unref();
}

process.on('SIGINT', () => shutdown('SIGINT'));
process.on('SIGTERM', () => shutdown('SIGTERM'));

module.exports = server;
