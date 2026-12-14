class FieldReviewModel {
  const FieldReviewModel({
    required this.id,
    required this.fieldId,
    required this.userName,
    required this.rating,
    this.bookingId,
    this.comment,
    this.createdAt,
  });

  final int id;
  final int fieldId;
  final int? bookingId;
  final String userName;
  final int rating;
  final String? comment;
  final String? createdAt;

  factory FieldReviewModel.fromJson(Map<String, dynamic> json) {
    return FieldReviewModel(
      id: _asInt(json['id']),
      fieldId: _asInt(json['field_id']),
      bookingId: json['booking_id'] == null ? null : _asInt(json['booking_id']),
      userName: json['user_name'] as String? ?? 'Pengguna AYO',
      rating: _asInt(json['rating']),
      comment: json['comment'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
