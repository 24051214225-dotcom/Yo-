const express = require('express');
const authenticateToken = require('../middleware/auth');
const {
  createBooking,
  getMyBookings
} = require('../controllers/bookingController');

const router = express.Router();

router.use(authenticateToken);
router.post('/', createBooking);
router.get('/my', getMyBookings);

module.exports = router;
