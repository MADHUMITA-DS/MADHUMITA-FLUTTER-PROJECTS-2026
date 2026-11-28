const express = require('express');

const router = express.Router();

const authController = require('../../controllers/auth/authController');
const { requireAuth } = require('../../middleware/auth');

router.post('/register', authController.registerUser);

router.post('/login', authController.loginUser);

router.get('/me', requireAuth, authController.getCurrentUser);

module.exports = router;
