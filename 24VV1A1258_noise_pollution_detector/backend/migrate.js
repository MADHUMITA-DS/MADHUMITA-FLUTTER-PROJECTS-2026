require('dotenv').config();
const pool = require('./db');

async function hasIndex(conn, table, indexName) {
    const [rows] = await conn.query(
        'SELECT 1 FROM information_schema.statistics WHERE table_schema = DATABASE() AND table_name = ? AND index_name = ? LIMIT 1',
        [table, indexName]
    );
    return rows.length > 0;
}

async function migrate() {
    const conn = await pool.getConnection();
    try {
        console.log('Running non-destructive migrations...');

        await conn.query(`
            CREATE TABLE IF NOT EXISTS users (
                id INT AUTO_INCREMENT PRIMARY KEY,
                name VARCHAR(100) NOT NULL,
                email VARCHAR(150) NOT NULL UNIQUE,
                password VARCHAR(255) NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
        `);

        await conn.query(`
            CREATE TABLE IF NOT EXISTS measurements (
                id INT AUTO_INCREMENT PRIMARY KEY,
                decibel DECIMAL(6,2) NOT NULL,
                noise_level VARCHAR(50) NOT NULL,
                timestamp DATETIME NOT NULL,
                duration INT DEFAULT NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
        `);

        await conn.query(`
            CREATE TABLE IF NOT EXISTS locations (
                id INT AUTO_INCREMENT PRIMARY KEY,
                latitude DECIMAL(10,7),
                longitude DECIMAL(10,7),
                location_name VARCHAR(255)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
        `);

        const [mCols] = await conn.query('SHOW COLUMNS FROM measurements');
        const mSet = new Set(mCols.map(c => c.Field));

        const columns = [
            ['latitude', 'DECIMAL(10,7) DEFAULT NULL'],
            ['longitude', 'DECIMAL(10,7) DEFAULT NULL'],
            ['location_name', 'VARCHAR(255) DEFAULT NULL'],
            ['user_id', 'INT DEFAULT NULL'],
            ['client_id', 'VARCHAR(80) DEFAULT NULL'],
            ['created_at', 'TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP'],
            ['updated_at', 'TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP'],
        ];

        for (const [name, definition] of columns) {
            if (!mSet.has(name)) {
                await conn.query(`ALTER TABLE measurements ADD COLUMN \`${name}\` ${definition}`);
                console.log(`Added measurements.${name}`);
            }
        }

        if (!(await hasIndex(conn, 'measurements', 'idx_measurements_timestamp'))) {
            await conn.query('CREATE INDEX idx_measurements_timestamp ON measurements (timestamp)');
            console.log('Created index idx_measurements_timestamp');
        }

        if (!(await hasIndex(conn, 'measurements', 'uq_measurements_client_id'))) {
            await conn.query('CREATE UNIQUE INDEX uq_measurements_client_id ON measurements (client_id)');
            console.log('Created unique index uq_measurements_client_id');
        }

        const [[mm]] = await conn.query('SELECT COUNT(*) AS c FROM measurements');
        const [[mu]] = await conn.query('SELECT COUNT(*) AS c FROM users');
        console.log(`OK measurements=${mm.c} users=${mu.c}`);
    } finally {
        conn.release();
        await pool.end();
    }
}

migrate().catch(err => {
    console.error('MIGRATE_FAIL', err.code || '', err.message);
    process.exit(1);
});
