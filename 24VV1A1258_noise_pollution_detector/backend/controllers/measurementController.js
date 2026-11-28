const pool = require('../db');

function toNumber(value) {
    if (value === null || value === undefined || value === '') {
        return null;
    }
    const num = Number(value);
    return Number.isFinite(num) ? num : null;
}

function toInt(value) {
    const num = toNumber(value);
    if (num === null) {
        return null;
    }
    return Math.trunc(num);
}

function normalizeTimestamp(input) {
    if (!input) {
        return new Date().toISOString().slice(0, 19).replace('T', ' ');
    }

    const str = String(input).trim();

    // If it already looks like SQL DATETIME, pass through
    if (/^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$/.test(str)) {
        return str;
    }

    // Try parsing ISO
    const date = new Date(str);
    if (Number.isNaN(date.getTime())) {
        return new Date().toISOString().slice(0, 19).replace('T', ' ');
    }

    const pad = (n) => String(n).padStart(2, '0');
    return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`;
}

const createMeasurement = async (req, res) => {
    try {
        const decibel = toNumber(req.body.decibel);
        const noiseLevel = String(req.body.noise_level || req.body.noiseLevel || '').trim();
        const timestamp = normalizeTimestamp(req.body.timestamp);
        const duration = toInt(req.body.duration);
        const latitude = toNumber(req.body.latitude);
        const longitude = toNumber(req.body.longitude);
        const locationName = req.body.location_name ? String(req.body.location_name).trim() : (req.body.locationName ? String(req.body.locationName).trim() : null);
        const clientId = req.body.client_id ? String(req.body.client_id).trim() : (req.body.clientId ? String(req.body.clientId).trim() : null);
        const userId = req.user && req.user.id ? req.user.id : (toInt(req.body.user_id) ?? null);

        if (decibel === null || Number.isNaN(decibel)) {
            return res.status(400).json({
                message: 'decibel must be a valid number',
            });
        }

        if (decibel < 0 || decibel > 200) {
            return res.status(400).json({
                message: 'decibel must be between 0 and 200',
            });
        }

        if (!noiseLevel) {
            return res.status(400).json({
                message: 'noise_level is required',
            });
        }

        if (duration !== null && (duration < 0 || duration > 3600)) {
            return res.status(400).json({
                message: 'duration must be between 0 and 3600 seconds',
            });
        }

        let sql = `
            INSERT INTO measurements
            (decibel, noise_level, timestamp, duration, latitude, longitude, location_name, user_id, client_id)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        `;
        const values = [Number(decibel.toFixed(2)), noiseLevel, timestamp, duration, latitude, longitude, locationName, userId, clientId];

        try {
            const [result] = await pool.execute(sql, values);
            return res.status(201).json({
                message: 'Measurement saved successfully',
                id: result.insertId,
            });
        } catch (error) {
            if (error.code === 'ER_DUP_ENTRY' && clientId) {
                // Idempotent upsert for offline sync
                const [existing] = await pool.execute('SELECT id FROM measurements WHERE client_id = ? LIMIT 1', [clientId]);
                if (existing.length > 0) {
                    return res.status(200).json({
                        message: 'Measurement already exists',
                        id: existing[0].id,
                    });
                }
            }
            throw error;
        }
    } catch (error) {
        console.error('Error saving measurement:', error);

        return res.status(500).json({
            message: 'Failed to save measurement',
            ...(process.env.NODE_ENV !== 'production' ? { error: error.message } : {}),
        });
    }
};

const getMeasurements = async (req, res) => {
    try {
        const limit = Math.min(Math.max(toInt(req.query.limit) || 500, 1), 2000);
        const offset = Math.max(toInt(req.query.offset) || 0, 0);
        const userId = req.user && req.user.id ? req.user.id : (toInt(req.query.user_id) ?? null);

        let sql = `
            SELECT
                id,
                decibel,
                noise_level,
                timestamp,
                duration,
                latitude,
                longitude,
                location_name,
                user_id,
                client_id,
                created_at,
                updated_at
            FROM measurements
        `;
        const where = [];
        const params = [];

        if (userId !== null) {
            where.push('(user_id = ? OR user_id IS NULL)');
            params.push(userId);
        }

        if (where.length > 0) {
            sql += ' WHERE ' + where.join(' AND ');
        }

        sql += ' ORDER BY timestamp DESC, id DESC LIMIT ? OFFSET ?';
        params.push(limit, offset);

        const [rows] = await pool.execute(sql, params);

        // Also return total count for pagination if requested
        let countSql = 'SELECT COUNT(*) AS total FROM measurements';
        const countParams = [];
        if (userId !== null) {
            countSql += ' WHERE (user_id = ? OR user_id IS NULL)';
            countParams.push(userId);
        }
        const [[countRow]] = await pool.execute(countSql, countParams);

        return res.status(200).json({
            measurements: rows,
            total: countRow.total,
            limit,
            offset,
        });
    } catch (error) {
        console.error('Error fetching measurements:', error);

        return res.status(500).json({
            message: 'Failed to fetch measurements',
            ...(process.env.NODE_ENV !== 'production' ? { error: error.message } : {}),
        });
    }
};

const getMeasurementById = async (req, res) => {
    try {
        const id = toInt(req.params.id);
        if (id === null) {
            return res.status(400).json({ message: 'Invalid measurement id' });
        }

        const [rows] = await pool.execute(
            `SELECT id, decibel, noise_level, timestamp, duration, latitude, longitude, location_name, user_id, client_id, created_at, updated_at
             FROM measurements WHERE id = ? LIMIT 1`,
            [id]
        );

        if (rows.length === 0) {
            return res.status(404).json({ message: 'Measurement not found' });
        }

        return res.json(rows[0]);
    } catch (error) {
        console.error('Error fetching measurement:', error);
        return res.status(500).json({
            message: 'Failed to fetch measurement',
            ...(process.env.NODE_ENV !== 'production' ? { error: error.message } : {}),
        });
    }
};

const updateMeasurement = async (req, res) => {
    try {
        const id = toInt(req.params.id);
        if (id === null) {
            return res.status(400).json({ message: 'Invalid measurement id' });
        }

        const [existing] = await pool.execute('SELECT id FROM measurements WHERE id = ? LIMIT 1', [id]);
        if (existing.length === 0) {
            return res.status(404).json({ message: 'Measurement not found' });
        }

        const fields = [];
        const values = [];

        if (req.body.decibel !== undefined) {
            const decibel = toNumber(req.body.decibel);
            if (decibel === null || decibel < 0 || decibel > 200) {
                return res.status(400).json({ message: 'decibel must be between 0 and 200' });
            }
            fields.push('decibel = ?');
            values.push(Number(decibel.toFixed(2)));
        }

        if (req.body.noise_level !== undefined || req.body.noiseLevel !== undefined) {
            const noiseLevel = String(req.body.noise_level || req.body.noiseLevel || '').trim();
            if (!noiseLevel) {
                return res.status(400).json({ message: 'noise_level cannot be empty' });
            }
            fields.push('noise_level = ?');
            values.push(noiseLevel);
        }

        if (req.body.timestamp !== undefined) {
            fields.push('timestamp = ?');
            values.push(normalizeTimestamp(req.body.timestamp));
        }

        if (req.body.duration !== undefined) {
            const duration = toInt(req.body.duration);
            if (duration !== null && (duration < 0 || duration > 3600)) {
                return res.status(400).json({ message: 'duration must be between 0 and 3600 seconds' });
            }
            fields.push('duration = ?');
            values.push(duration);
        }

        if (req.body.latitude !== undefined) {
            fields.push('latitude = ?');
            values.push(toNumber(req.body.latitude));
        }

        if (req.body.longitude !== undefined) {
            fields.push('longitude = ?');
            values.push(toNumber(req.body.longitude));
        }

        if (req.body.location_name !== undefined || req.body.locationName !== undefined) {
            fields.push('location_name = ?');
            values.push(req.body.location_name ? String(req.body.location_name).trim() : (req.body.locationName ? String(req.body.locationName).trim() : null));
        }

        if (fields.length === 0) {
            return res.status(400).json({ message: 'No updatable fields provided' });
        }

        values.push(id);
        await pool.execute(`UPDATE measurements SET ${fields.join(', ')} WHERE id = ?`, values);

        return res.json({ message: 'Measurement updated successfully', id });
    } catch (error) {
        console.error('Error updating measurement:', error);
        return res.status(500).json({
            message: 'Failed to update measurement',
            ...(process.env.NODE_ENV !== 'production' ? { error: error.message } : {}),
        });
    }
};

const deleteMeasurement = async (req, res) => {
    try {
        const id = toInt(req.params.id);
        if (id === null) {
            return res.status(400).json({ message: 'Invalid measurement id' });
        }

        const [result] = await pool.execute('DELETE FROM measurements WHERE id = ?', [id]);

        if (result.affectedRows === 0) {
            return res.status(404).json({ message: 'Measurement not found' });
        }

        return res.json({ message: 'Measurement deleted successfully', id });
    } catch (error) {
        console.error('Error deleting measurement:', error);
        return res.status(500).json({
            message: 'Failed to delete measurement',
            ...(process.env.NODE_ENV !== 'production' ? { error: error.message } : {}),
        });
    }
};

const deleteAllMeasurements = async (req, res) => {
    try {
        const [result] = await pool.execute('DELETE FROM measurements');
        return res.json({ message: 'All measurements deleted', deleted: result.affectedRows });
    } catch (error) {
        console.error('Error deleting all measurements:', error);
        return res.status(500).json({
            message: 'Failed to delete measurements',
            ...(process.env.NODE_ENV !== 'production' ? { error: error.message } : {}),
        });
    }
};

module.exports = {
    createMeasurement,
    getMeasurements,
    getMeasurementById,
    updateMeasurement,
    deleteMeasurement,
    deleteAllMeasurements,
};
