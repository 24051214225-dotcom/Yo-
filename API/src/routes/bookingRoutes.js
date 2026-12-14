const express = require('express');
const authenticateToken = require('../middleware/auth');
const {
  cancelBooking,
  checkInBooking,
  confirmPayment,
  createBooking,
  getMyBookings
} = require('../controllers/bookingController');

const router = express.Router();

router.use(authenticateToken);
router.post('/', createBooking);
router.patch('/:id/pay', confirmPayment);
router.patch('/:id/cancel', cancelBooking);
router.post('/:id/checkin', checkInBooking);
router.get('/my', getMyBookings);

module.exports = router;
