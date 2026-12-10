import 'api_client.dart';

class PromoValidation {
  const PromoValidation({
    required this.code,
    required this.discountAmount,
    required this.payableAmount,
    this.description,
  });

  final String code;
  final int discountAmount;
  final int payableAmount;
  final String? description;

  factory PromoValidation.fromJson(Map<String, dynamic> json) {
    if (json['valid'] != true ||
        json['promo_code'] is! String ||
        json['discount_amount'] is! num ||
        json['payable_amount'] is! num) {
      throw const FormatException('Respons validasi promo tidak valid.');
    }
    return PromoValidation(
      code: json['promo_code'] as String,
      discountAmount: (json['discount_amount'] as num).toInt(),
      payableAmount: (json['payable_amount'] as num).toInt(),
      description: json['description'] as String?,
    );
  }
}

class PromoService {
  final _client = ApiClient.instance;

  Future<PromoValidation> validate({
    required String code,
    required int subtotal,
  }) async {
    final response = await _client.post(
      'promos/validate',
      body: {'code': code, 'subtotal': subtotal},
    );
    return PromoValidation.fromJson(response);
  }
}
