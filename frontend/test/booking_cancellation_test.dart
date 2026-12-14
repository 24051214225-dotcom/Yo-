import 'package:flutter_test/flutter_test.dart';

import 'package:ayo_sewa_lapangan/models/booking_model.dart';
import 'package:ayo_sewa_lapangan/utils/booking_cancellation.dart';

void main() {
  final now = DateTime(2026, 12, 15, 12);

  test('allows pending unpaid bookings until their start time', () {
    expect(
      canCancelBooking(
        _booking(
          status: 'confirmed',
          paymentStatus: 'unpaid',
          bookingDate: '2026-12-15',
          startTime: '13:00:00',
        ),
        now: now,
      ),
      isTrue,
    );
    expect(
      canCancelBooking(
        _booking(
          status: 'pending',
          paymentStatus: 'unpaid',
          bookingDate: '2026-12-15',
          startTime: '12:00:00',
        ),
        now: now,
      ),
      isFalse,
    );
  });

  test('requires at least 12 hours for paid bookings', () {
    expect(
      canCancelBooking(
        _booking(
          status: 'confirmed',
          paymentStatus: 'paid',
          bookingDate: '2026-12-16',
          startTime: '00:00:00',
        ),
        now: now,
      ),
      isTrue,
    );
    expect(
      canCancelBooking(
        _booking(
          status: 'confirmed',
          paymentStatus: 'paid',
          bookingDate: '2026-12-15',
          startTime: '23:59:00',
        ),
        now: now,
      ),
      isFalse,
    );
  });

  test('disallows cancelled and completed bookings', () {
    for (final status in ['cancelled', 'completed']) {
      expect(
        canCancelBooking(
          _booking(
            status: status,
            paymentStatus: 'paid',
            bookingDate: '2026-12-16',
            startTime: '12:00:00',
          ),
          now: now,
        ),
        isFalse,
      );
    }
  });
}

BookingModel _booking({
  required String status,
  required String paymentStatus,
  required String bookingDate,
  required String startTime,
}) {
  return BookingModel(
    id: 1,
    fieldId: 2,
    fieldName: 'Lapangan Contoh',
    categoryId: 1,
    categoryName: 'Futsal',
    bookingDate: bookingDate,
    startTime: startTime,
    endTime: '14:00:00',
    totalPrice: 100000,
    status: status,
    paymentMethod: 'QRIS',
    paymentStatus: paymentStatus,
  );
}
