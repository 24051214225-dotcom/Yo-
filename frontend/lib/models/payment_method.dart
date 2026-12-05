import 'package:flutter/material.dart';

class PaymentMethod {
  const PaymentMethod({
    required this.name,
    required this.description,
    required this.icon,
  });

  final String name;
  final String description;
  final IconData icon;

  static const all = [
    PaymentMethod(
      name: 'QRIS',
      description: 'Pindai kode QR simulasi',
      icon: Icons.qr_code_2_rounded,
    ),
    PaymentMethod(
      name: 'Transfer Bank VA',
      description: 'Transfer ke virtual account simulasi',
      icon: Icons.account_balance_rounded,
    ),
    PaymentMethod(
      name: 'Bayar di Tempat',
      description: 'Selesaikan simulasi pembayaran di venue',
      icon: Icons.storefront_rounded,
    ),
  ];
}
