import 'package:flutter_test/flutter_test.dart';

import 'package:ayo_sewa_lapangan/models/user_model.dart';
import 'package:ayo_sewa_lapangan/models/booking_model.dart';
import 'package:ayo_sewa_lapangan/models/field_model.dart';
import 'package:ayo_sewa_lapangan/models/field_review_model.dart';
import 'package:ayo_sewa_lapangan/services/promo_service.dart';

void main() {
  test('field model reads numeric values returned by the API', () {
    final field = FieldModel.fromJson({
      'id': 4,
      'category_id': 2,
      'category_name': 'Padel',
      'name': 'Padel Court B',
      'description': 'Outdoor court',
      'facilities': 'Parkir, Mushola',
      'address': 'Jl. Contoh, Surabaya',
      'image_url': 'https://example.test/padel.jpg',
      'price_per_hour': 240000,
      'open_hour': '08:00:00',
      'close_hour': '23:00:00',
      'average_rating': '4.8',
      'total_reviews': 12,
    });

    expect(field.categoryName, 'Padel');
    expect(field.address, 'Jl. Contoh, Surabaya');
    expect(field.facilities, 'Parkir, Mushola');
    expect(field.pricePerHour, 240000);
    expect(field.openHour, '08:00:00');
    expect(field.imageUrl, 'https://example.test/padel.jpg');
    expect(field.averageRating, 4.8);
    expect(field.totalReviews, 12);
  });

  test('booking model maps joined category and schedule fields', () {
    final booking = BookingModel.fromJson({
      'id': 9,
      'field_id': 3,
      'field_name': 'Padel Court A',
      'category_id': 2,
      'category_name': 'Padel',
      'booking_date': '2026-12-10',
      'start_time': '18:00:00',
      'end_time': '20:00:00',
      'total_price': 400000,
      'payment_method': 'Transfer Bank VA',
      'payment_status': 'unpaid',
      'promo_code': 'MAINBARENG15',
      'discount_amount': 60000,
      'user_name': 'Dina Maharani',
      'has_review': 1,
      'status': 'confirmed',
    });

    expect(booking.categoryName, 'Padel');
    expect(booking.endTime, '20:00:00');
    expect(booking.durationHours, 2);
    expect(booking.totalPrice, 400000);
    expect(booking.paymentMethod, 'Transfer Bank VA');
    expect(booking.paymentStatus, 'unpaid');
    expect(booking.promoCode, 'MAINBARENG15');
    expect(booking.discountAmount, 60000);
    expect(booking.userName, 'Dina Maharani');
    expect(booking.hasReview, isTrue);
  });

  test('field review model maps a review returned by the API', () {
    final review = FieldReviewModel.fromJson({
      'id': 14,
      'field_id': 3,
      'booking_id': 9,
      'user_name': 'Dina Maharani',
      'rating': 5,
      'comment': 'Court sangat terawat.',
      'created_at': '2026-12-10 10:30:00',
    });

    expect(review.fieldId, 3);
    expect(review.bookingId, 9);
    expect(review.rating, 5);
    expect(review.comment, 'Court sangat terawat.');
  });

  test(
    'availability model respects booked slots and maps slot availability',
    () {
      final bookedSlot = AvailabilitySlot.fromJson({
        'start_time': '10:00:00',
        'end_time': '11:00:00',
        'status': 'booked',
        'is_booked': true,
      });
      final availableSlot = AvailabilitySlot.fromJson({
        'start_time': '11:00:00',
        'end_time': '12:00:00',
        'status': 'available',
        'is_booked': false,
      });

      expect(bookedSlot.available, isFalse);
      expect(availableSlot.available, isTrue);
    },
  );

  test('user model reads user profile without a role field', () {
    final user = UserModel.fromJson({
      'id': 1,
      'name': 'Pengguna Demo',
      'email': 'test@ayo-booking.local',
      'phone': '081234567890',
    });

    expect(user.email, 'test@ayo-booking.local');
    expect(user.toJson().containsKey('role'), isFalse);
  });

  test('promo validation response maps API data', () {
    final promo = PromoValidation.fromJson({
      'valid': true,
      'promo_code': 'MAINBARENG10',
      'discount_amount': 12000,
      'payable_amount': 120000,
    });

    expect(promo.discountAmount, 12000);
    expect(promo.payableAmount, 120000);
  });
}
