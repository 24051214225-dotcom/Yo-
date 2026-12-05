const express = require('express');
const {
  getAvailability,
  getFieldById,
  listCategories,
  listFields
} = require('../controllers/fieldController');

const router = express.Router();

router.get('/categories', listCategories);
router.get('/fields', listFields);
router.get('/fields/:id', getFieldById);
router.get('/fields/:id/availability', getAvailability);

module.exports = router;
