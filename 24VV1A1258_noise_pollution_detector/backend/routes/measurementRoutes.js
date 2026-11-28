const express = require('express');

const router = express.Router();

const measurementController = require('../controllers/measurementController');
const { optionalAuth } = require('../middleware/auth');

router.use(optionalAuth);

router.get('/', measurementController.getMeasurements);
router.post('/', measurementController.createMeasurement);
router.get('/:id', measurementController.getMeasurementById);
router.put('/:id', measurementController.updateMeasurement);
router.patch('/:id', measurementController.updateMeasurement);
router.delete('/:id', measurementController.deleteMeasurement);

module.exports = router;
