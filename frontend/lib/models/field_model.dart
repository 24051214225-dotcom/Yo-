class FieldModel {
  const FieldModel({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.name,
    required this.pricePerHour,
    required this.openHour,
    required this.closeHour,
    this.averageRating = 0,
    this.totalReviews = 0,
    this.imageUrl,
    this.description,
    this.facilities,
    this.address,
  });

  final int id;
  final int categoryId;
  final String categoryName;
  final String name;
  final String? description;
  final String? facilities;
  final String? imageUrl;
  final String? address;
  final int pricePerHour;
  final String openHour;
  final String closeHour;
  final double averageRating;
  final int totalReviews;

  factory FieldModel.fromJson(Map<String, dynamic> json) {
    return FieldModel(
      id: _asInt(json['id']),
      categoryId: _asInt(json['category_id']),
      categoryName: json['category_name'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      facilities: json['facilities'] as String?,
      imageUrl: json['image_url'] as String?,
      address: json['address'] as String? ?? json['location'] as String?,
      pricePerHour: _asInt(json['price_per_hour']),
      openHour: json['open_hour'] as String? ?? '08:00:00',
      closeHour: json['close_hour'] as String? ?? '23:00:00',
      averageRating: _asDouble(json['average_rating']),
      totalReviews: _asInt(json['total_reviews']),
    );
  }
}

class AvailabilitySlot {
  const AvailabilitySlot({
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.available,
  });

  final String startTime;
  final String endTime;
  final String status;
  final bool available;

  factory AvailabilitySlot.fromJson(Map<String, dynamic> json) {
    final status = json['status'] as String?;
    final isBooked = json['is_booked'] == true || status == 'booked';
    final available = json['available'];
    return AvailabilitySlot(
      startTime: json['start_time'] as String? ?? '',
      endTime: json['end_time'] as String? ?? '',
      status: status ?? (isBooked ? 'booked' : 'available'),
      available: available is bool ? available : !isBooked,
    );
  }
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
