import '../models/booking_model.dart';
import 'api_client.dart';

class BookingService {
  final _client = ApiClient.instance;

  Future<BookingModel> createBooking({
    required int fieldId,
    required String bookingDate,
    required String startTime,
    required String endTime,
  }) async {
    final response = await _client.post(
      'bookings',
      authenticated: true,
      body: {
        'field_id': fieldId,
        'booking_date': bookingDate,
        'start_time': startTime,
        'end_time': endTime,
      },
    );
    final booking = response['booking'];
    if (booking is! Map<String, dynamic>) {
      throw const FormatException('Respons booking tidak valid.');
    }
    return BookingModel.fromJson(booking);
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
}
