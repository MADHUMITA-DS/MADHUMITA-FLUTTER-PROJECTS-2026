require('dotenv').config();

const assert = require('node:assert/strict');
const app = require('../app');
const pool = require('../db');

async function main() {
    const server = app.listen(0, '127.0.0.1');
    await new Promise(resolve => server.once('listening', resolve));

    const baseUrl = `http://127.0.0.1:${server.address().port}/api`;
    const clientId = `itest-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
    const email = `${clientId}@example.test`;
    let measurementId = null;
    let userId = null;

    try {
        const healthResponse = await fetch(`${baseUrl}/health`);
        const health = await healthResponse.json();
        assert.equal(healthResponse.status, 200);
        assert.equal(health.status, 'ok');
        console.log('PASS health');

        const createResponse = await fetch(`${baseUrl}/measurements`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                decibel: 72.45,
                noise_level: 'High',
                timestamp: new Date().toISOString(),
                duration: 12,
                latitude: 17.385044,
                longitude: 78.486671,
                location_name: 'Integration test',
                client_id: clientId,
            }),
        });
        const created = await createResponse.json();
        assert.equal(createResponse.status, 201, JSON.stringify(created));
        assert.ok(created.id);
        measurementId = created.id;
        console.log('PASS create measurement');

        const duplicateResponse = await fetch(`${baseUrl}/measurements`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                decibel: 72.45,
                noise_level: 'High',
                timestamp: new Date().toISOString(),
                client_id: clientId,
            }),
        });
        const duplicate = await duplicateResponse.json();
        assert.equal(duplicateResponse.status, 200, JSON.stringify(duplicate));
        assert.equal(duplicate.id, measurementId);
        console.log('PASS idempotent create');

        const listResponse = await fetch(`${baseUrl}/measurements?limit=50`);
        const list = await listResponse.json();
        assert.equal(listResponse.status, 200);
        assert.ok(Array.isArray(list.measurements));
        assert.ok(list.measurements.some(row => row.id === measurementId));
        console.log('PASS list measurements');

        const getResponse = await fetch(`${baseUrl}/measurements/${measurementId}`);
        const found = await getResponse.json();
        assert.equal(getResponse.status, 200);
        assert.equal(found.client_id, clientId);
        console.log('PASS get measurement');

        const updateResponse = await fetch(`${baseUrl}/measurements/${measurementId}`, {
            method: 'PATCH',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ decibel: 81.2, noise_level: 'Very High', duration: 30 }),
        });
        const updated = await updateResponse.json();
        assert.equal(updateResponse.status, 200, JSON.stringify(updated));

        const verifyResponse = await fetch(`${baseUrl}/measurements/${measurementId}`);
        const verified = await verifyResponse.json();
        assert.equal(Number(verified.decibel), 81.2);
        assert.equal(verified.noise_level, 'Very High');
        assert.equal(verified.duration, 30);
        console.log('PASS update measurement');

        const registerResponse = await fetch(`${baseUrl}/auth/register`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ name: 'Integration Test', email, password: 'secret123' }),
        });
        const registered = await registerResponse.json();
        assert.equal(registerResponse.status, 201, JSON.stringify(registered));
        assert.ok(registered.token);
        userId = registered.user.id;
        console.log('PASS register');

        const loginResponse = await fetch(`${baseUrl}/auth/login`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ email, password: 'secret123' }),
        });
        const loggedIn = await loginResponse.json();
        assert.equal(loginResponse.status, 200, JSON.stringify(loggedIn));
        assert.ok(loggedIn.token);

        const meResponse = await fetch(`${baseUrl}/auth/me`, {
            headers: { Authorization: `Bearer ${loggedIn.token}` },
        });
        const me = await meResponse.json();
        assert.equal(meResponse.status, 200);
        assert.equal(me.user.email, email);
        console.log('PASS login and profile');

        const badLoginResponse = await fetch(`${baseUrl}/auth/login`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ email, password: 'wrong-password' }),
        });
        assert.equal(badLoginResponse.status, 401);
        console.log('PASS rejects bad password');

        const deleteResponse = await fetch(`${baseUrl}/measurements/${measurementId}`, {
            method: 'DELETE',
        });
        assert.equal(deleteResponse.status, 200);
        measurementId = null;
        console.log('PASS delete measurement');

        const missingResponse = await fetch(`${baseUrl}/measurements/999999999`);
        assert.equal(missingResponse.status, 404);
        console.log('PASS returns 404 for missing measurement');

        console.log('\nAll backend integration tests passed.');
    } finally {
        if (measurementId) {
            await pool.execute('DELETE FROM measurements WHERE id = ?', [measurementId]).catch(() => {});
        }
        if (userId) {
            await pool.execute('DELETE FROM users WHERE id = ?', [userId]).catch(() => {});
        }
        await new Promise(resolve => server.close(resolve));
        await pool.end();
    }
}

main().catch(error => {
    console.error('INTEGRATION_TEST_FAIL', error);
    process.exitCode = 1;
});
