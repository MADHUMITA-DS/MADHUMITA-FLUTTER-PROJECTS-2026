const pool = require('../../db');
const bcrypt = require('bcryptjs');
const { signToken } = require('../../middleware/auth');

const EMAIL_PATTERN = /^[\w.+-]+@([\w-]+\.)+[\w-]{2,}$/;

function publicUser(user) {
    return {
        id: user.id,
        name: user.name,
        email: user.email,
    };
}

const registerUser = async (req, res) => {
    try {
        const name = String(req.body.name || '').trim();
        const email = String(req.body.email || '').trim().toLowerCase();
        const password = String(req.body.password || '');

        if (!name || !email || !password) {
            return res.status(400).json({
                message: 'Name, email and password are required',
            });
        }

        if (name.length < 2 || name.length > 100) {
            return res.status(400).json({
                message: 'Name must be between 2 and 100 characters',
            });
        }

        if (!EMAIL_PATTERN.test(email) || email.length > 150) {
            return res.status(400).json({
                message: 'Please enter a valid email address',
            });
        }

        if (password.length < 6 || password.length > 128) {
            return res.status(400).json({
                message: 'Password must be between 6 and 128 characters',
            });
        }

        const [existingUsers] = await pool.execute(
            'SELECT id FROM users WHERE email = ? LIMIT 1',
            [email]
        );

        if (existingUsers.length > 0) {
            return res.status(409).json({
                message: 'Email already registered',
            });
        }

        const hashedPassword = await bcrypt.hash(password, 10);

        const [result] = await pool.execute(
            `INSERT INTO users (name, email, password)
             VALUES (?, ?, ?)`,
            [name, email, hashedPassword]
        );

        const user = { id: result.insertId, name, email };
        const token = signToken(user);

        return res.status(201).json({
            message: 'User registered successfully',
            token,
            user,
        });
    } catch (error) {
        console.error('Registration error:', error);

        if (error.code === 'ER_DUP_ENTRY') {
            return res.status(409).json({
                message: 'Email already registered',
            });
        }

        return res.status(500).json({
            message: 'Registration failed',
            ...(process.env.NODE_ENV !== 'production' ? { error: error.message } : {}),
        });
    }
};

const loginUser = async (req, res) => {
    try {
        const email = String(req.body.email || '').trim().toLowerCase();
        const password = String(req.body.password || '');

        if (!email || !password) {
            return res.status(400).json({
                message: 'Email and password are required',
            });
        }

        const [users] = await pool.execute(
            `SELECT id, name, email, password
             FROM users
             WHERE email = ?
             LIMIT 1`,
            [email]
        );

        if (users.length === 0) {
            return res.status(401).json({
                message: 'Invalid email or password',
            });
        }

        const user = users[0];
        const passwordMatch = await bcrypt.compare(password, user.password);

        if (!passwordMatch) {
            return res.status(401).json({
                message: 'Invalid email or password',
            });
        }

        const safeUser = publicUser(user);
        const token = signToken(safeUser);

        return res.status(200).json({
            message: 'Login successful',
            token,
            user: safeUser,
        });
    } catch (error) {
        console.error('Login error:', error);

        return res.status(500).json({
            message: 'Login failed',
            ...(process.env.NODE_ENV !== 'production' ? { error: error.message } : {}),
        });
    }
};

const getCurrentUser = async (req, res) => {
    try {
        const [users] = await pool.execute(
            'SELECT id, name, email, created_at FROM users WHERE id = ? LIMIT 1',
            [req.user.id]
        );

        if (users.length === 0) {
            return res.status(404).json({ message: 'User account not found' });
        }

        return res.json({ user: users[0] });
    } catch (error) {
        console.error('Get current user error:', error);
        return res.status(500).json({ message: 'Unable to load user profile' });
    }
};

module.exports = {
    registerUser,
    loginUser,
    getCurrentUser,
};
