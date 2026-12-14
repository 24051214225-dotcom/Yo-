class BookingModel {
  const BookingModel({
    required this.id,
    required this.fieldId,
    required this.fieldName,
    required this.categoryId,
    required this.categoryName,
    required this.bookingDate,
    required this.startTime,
    required this.endTime,
    required this.totalPrice,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    this.promoCode,
    this.discountAmount = 0,
    this.userName,
    this.hasReview = false,
    this.createdAt,
    this.checkedInAt,
  });

  final int id;
  final int fieldId;
  final String fieldName;
  final int categoryId;
  final String categoryName;
  final String bookingDate;
  final String startTime;
  final String endTime;
  final int totalPrice;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final String? promoCode;
  final int discountAmount;
  final String? createdAt;
  final String? checkedInAt;
  final String? userName;
  final bool hasReview;

  int get durationHours {
    final minutes = _timeToMinutes(endTime) - _timeToMinutes(startTime);
    return minutes > 0 && minutes % 60 == 0 ? minutes ~/ 60 : 0;
  }

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: _asInt(json['id']),
      fieldId: _asInt(json['field_id']),
      fieldName: json['field_name'] as String? ?? '',
      categoryId: _asInt(json['category_id']),
      categoryName: json['category_name'] as String? ?? '',
      bookingDate: json['booking_date'] as String? ?? '',
      startTime: json['start_time'] as String? ?? '',
      endTime: json['end_time'] as String? ?? '',
      totalPrice: _asInt(json['total_price']),
      status: json['status'] as String? ?? 'pending',
      paymentMethod: json['payment_method'] as String? ?? 'QRIS',
      paymentStatus: json['payment_status'] as String? ?? 'unpaid',
      promoCode: json['promo_code'] as String?,
      discountAmount: _asInt(json['discount_amount']),
      userName: json['user_name'] as String?,
      hasReview: _asBool(json['has_review']),
      createdAt: json['created_at'] as String?,
      checkedInAt: json['checked_in_at'] as String?,
    );
  }
}

int _timeToMinutes(String value) {
  final parts = value.split(':');
  if (parts.length < 2) return 0;
  final hours = int.tryParse(parts[0]);
  final minutes = int.tryParse(parts[1]);
  if (hours == null || minutes == null) return 0;
  return hours * 60 + minutes;
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

bool _asBool(Object? value) => value == true || value == 1 || value == '1';
