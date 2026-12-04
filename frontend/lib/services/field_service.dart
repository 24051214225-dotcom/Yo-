import '../models/category_model.dart';
import '../models/field_model.dart';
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
