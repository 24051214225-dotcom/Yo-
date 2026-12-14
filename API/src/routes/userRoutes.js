const express = require('express');
const authenticateToken = require('../middleware/auth');
const {
  changePassword,
  updateProfile
} = require('../controllers/userController');

const router = express.Router();

router.use(authenticateToken);
router.put('/:id', updateProfile);
router.put('/:id/password', changePassword);

module.exports = router;
