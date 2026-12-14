const express = require('express');
const {
  getAvailability,
  getFieldById,
  listCategories,
  listFields
} = require('../controllers/fieldController');
const {
  createFieldReview,
  getFieldReviews
} = require('../controllers/fieldReviewController');
const authenticateToken = require('../middleware/auth');

const router = express.Router();

router.get('/categories', listCategories);
router.get('/fields', listFields);
router.get('/fields/:id/reviews', getFieldReviews);
router.post('/fields/:id/reviews', authenticateToken, createFieldReview);
router.get('/fields/:id', getFieldById);
router.get('/fields/:id/availability', getAvailability);

module.exports = router;
