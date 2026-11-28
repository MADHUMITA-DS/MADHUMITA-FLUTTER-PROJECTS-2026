require('dotenv').config();

const express = require('express');
const cors = require('cors');
const pool = require('./db');

const measurementRoutes = require('./routes/measurementRoutes');
const authRoutes = require('./routes/auth/authRoutes');

const app = express();

const configuredOrigins = (process.env.CORS_ORIGIN || '')
    .split(',')
    .map(origin => origin.trim())
    .filter(Boolean);

app.disable('x-powered-by');
app.use(cors({
    origin: configuredOrigins.length > 0 ? configuredOrigins : true,
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
}));
app.use(express.json({ limit: '1mb' }));

app.use('/api/measurements', measurementRoutes);
app.use('/api/auth', authRoutes);

app.get('/', (req, res) => {
    res.json({
        name: 'NoiseGuard API',
        version: '1.0.0',
        status: 'running',
    });
});

app.get('/api/health', async (req, res) => {
    try {
        const [[row]] = await pool.query('SELECT 1 AS connected');
        res.json({
            status: 'ok',
            database: row.connected === 1 ? 'connected' : 'unknown',
            uptimeSeconds: Math.round(process.uptime()),
            timestamp: new Date().toISOString(),
        });
    } catch (error) {
        console.error('Health check database error:', error);
        res.status(503).json({
            status: 'degraded',
            database: 'disconnected',
            message: 'Database is not reachable',
        });
    }
});

app.get('/api/test-db', async (req, res) => {
    try {
        const [rows] = await pool.query('SELECT 1 AS connected');
        res.json({
            message: 'MySQL connection successful',
            result: rows,
        });
    } catch (error) {
        console.error('Database error:', error);
        res.status(500).json({
            message: 'MySQL connection failed',
            ...(process.env.NODE_ENV !== 'production' ? { error: error.message } : {}),
        });
    }
});

app.use((req, res) => {
    res.status(404).json({ message: 'Route not found' });
});

app.use((error, req, res, next) => {
    if (error.type === 'entity.parse.failed') {
        return res.status(400).json({ message: 'Invalid JSON request body' });
    }

    console.error('Unhandled API error:', error);
    return res.status(500).json({ message: 'Internal server error' });
});

module.exports = app;
