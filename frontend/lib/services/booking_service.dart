import '../models/booking_model.dart';
import 'api_client.dart';

class BookingService {
  final _client = ApiClient.instance;

  Future<BookingModel> createBooking({
    required int fieldId,
    required String bookingDate,
    required String startTime,
    required String endTime,
    required int duration,
    required String paymentMethod,
  }) async {
    final response = await _client.post(
      'bookings',
      authenticated: true,
      body: {
        'field_id': fieldId,
        'booking_date': bookingDate,
        'start_time': startTime,
        'end_time': endTime,
        'duration': duration,
        'payment_method': paymentMethod,
      },
    );
    return _parseBooking(response);
  }

  Future<BookingModel> confirmPayment({
    required int bookingId,
    required String paymentMethod,
    String? promoCode,
  }) async {
    final body = <String, dynamic>{'payment_method': paymentMethod};
    if (promoCode != null) body['promo_code'] = promoCode;
    final response = await _client.patch(
      'bookings/$bookingId/pay',
      authenticated: true,
      body: body,
    );
    return _parseBooking(response);
  }

  Future<BookingModel> checkIn(int bookingId) async {
    final response = await _client.post(
      'bookings/$bookingId/checkin',
      authenticated: true,
      body: const {},
    );
    return _parseBooking(response);
  }

  Future<void> cancelBooking(int bookingId) async {
    await _client.patch(
      'bookings/$bookingId/cancel',
      authenticated: true,
      body: const {},
    );
  }

  Future<List<BookingModel>> getMyBookings({int? categoryId}) async {
    final response = await _client.get(
      'bookings/my',
      authenticated: true,
      query: categoryId == null ? const {} : {'category_id': '$categoryId'},
    );
    final bookings = response['bookings'];
    if (bookings is! List) {
      throw const FormatException('Riwayat booking dari server tidak valid.');
    }
    return bookings
        .whereType<Map<String, dynamic>>()
        .map(BookingModel.fromJson)
        .toList(growable: false);
  }

  BookingModel _parseBooking(Map<String, dynamic> response) {
    final booking = response['booking'];
    if (booking is! Map<String, dynamic>) {
      throw const FormatException('Respons booking tidak valid.');
    }
    return BookingModel.fromJson(booking);
  }
}
