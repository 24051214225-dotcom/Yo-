import '../models/booking_model.dart';

bool canCancelBooking(BookingModel booking, {DateTime? now}) {
  if (booking.status == 'cancelled' || booking.status == 'completed') {
    return false;
  }

  final playDateTime = _playDateTime(booking);
  if (playDateTime == null) return false;
  final currentTime = now ?? DateTime.now();
  final timeUntilPlay = playDateTime.difference(currentTime);
  final isPaid = booking.status == 'paid' || booking.paymentStatus == 'paid';

  if (isPaid) return timeUntilPlay.inMinutes >= 12 * 60;

  final isPending =
      booking.status == 'pending' ||
      (booking.status == 'confirmed' && booking.paymentStatus != 'paid');
  return isPending && playDateTime.isAfter(currentTime);
}

DateTime? _playDateTime(BookingModel booking) {
  final date = booking.bookingDate.split('-');
  final time = booking.startTime.split(':');
  if (date.length != 3 || time.length < 2) return null;

  final parts = [...date.map(int.tryParse), ...time.take(2).map(int.tryParse)];
  if (parts.any((part) => part == null)) return null;
  return DateTime(parts[0]!, parts[1]!, parts[2]!, parts[3]!, parts[4]!);
}
