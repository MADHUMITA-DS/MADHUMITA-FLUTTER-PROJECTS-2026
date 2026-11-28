const jwt = require('jsonwebtoken');

const JWT_SECRET = process.env.JWT_SECRET || 'noiseguard-development-secret-change-me';
const JWT_EXPIRES_IN = process.env.JWT_EXPIRES_IN || '30d';

function signToken(user) {
    return jwt.sign(
        {
            id: user.id,
            name: user.name,
            email: user.email,
        },
        JWT_SECRET,
        { expiresIn: JWT_EXPIRES_IN }
    );
}

function readBearerToken(req) {
    const header = req.headers.authorization || '';
    const parts = header.split(' ');
    if (parts.length !== 2 || parts[0] !== 'Bearer' || !parts[1]) {
        return null;
    }
    return parts[1];
}

function optionalAuth(req, res, next) {
    const token = readBearerToken(req);

    if (!token) {
        return next();
    }

    try {
        req.user = jwt.verify(token, JWT_SECRET);
        return next();
    } catch (error) {
        return res.status(401).json({
            message: 'Your session has expired. Please log in again.',
        });
    }
}

function requireAuth(req, res, next) {
    const token = readBearerToken(req);

    if (!token) {
        return res.status(401).json({
            message: 'Authentication required.',
        });
    }

    try {
        req.user = jwt.verify(token, JWT_SECRET);
        return next();
    } catch (error) {
        return res.status(401).json({
            message: 'Your session has expired. Please log in again.',
        });
    }
}

module.exports = {
    signToken,
    optionalAuth,
    requireAuth,
};
