import '../models/category_model.dart';
import '../models/field_model.dart';
import '../models/field_review_model.dart';
import 'api_client.dart';

class FieldService {
  final _client = ApiClient.instance;

  Future<List<CategoryModel>> getCategories() async {
    final response = await _client.get('categories');
    return _parseList(response['categories'], CategoryModel.fromJson);
  }

  Future<List<FieldModel>> getFields({int? categoryId, String? search}) async {
    final query = <String, String>{};
    if (categoryId != null) query['category_id'] = '$categoryId';
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    final response = await _client.get('fields', query: query);
    return _parseList(response['fields'], FieldModel.fromJson);
  }

  Future<List<AvailabilitySlot>> getAvailability({
    required int fieldId,
    required String date,
  }) async {
    final response = await _client.get(
      'fields/$fieldId/availability',
      query: {'date': date},
    );
    return _parseList(response['slots'], AvailabilitySlot.fromJson);
  }

  Future<List<FieldReviewModel>> getReviews(int fieldId) async {
    final response = await _client.get('fields/$fieldId/reviews');
    return _parseList(response['reviews'], FieldReviewModel.fromJson);
  }

  Future<FieldReviewModel> submitReview({
    required int fieldId,
    required int bookingId,
    required String userName,
    required int rating,
    String? comment,
  }) async {
    final response = await _client.post(
      'fields/$fieldId/reviews',
      authenticated: true,
      body: {
        'booking_id': bookingId,
        'user_name': userName,
        'rating': rating,
        'comment': comment,
      },
    );
    final review = response['review'];
    if (review is! Map<String, dynamic>) {
      throw const FormatException('Respons ulasan dari server tidak valid.');
    }
    return FieldReviewModel.fromJson(review);
  }
}

List<T> _parseList<T>(
  Object? value,
  T Function(Map<String, dynamic>) fromJson,
) {
  if (value is! List) {
    throw const FormatException('Daftar data dari server tidak valid.');
  }
  return value
      .whereType<Map<String, dynamic>>()
      .map(fromJson)
      .toList(growable: false);
}
