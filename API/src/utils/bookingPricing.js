function calculateBookingPrice(pricePerHour, durationHours, startHour) {
  const basePrice = Number(pricePerHour) * durationHours;
  const primeTimeFee = startHour >= 18 && startHour <= 22
    ? Math.round(basePrice * 0.2)
    : 0;
  return {
    basePrice,
    primeTimeFee,
    priceBeforeDiscount: basePrice + primeTimeFee
  };
}

module.exports = { calculateBookingPrice };
