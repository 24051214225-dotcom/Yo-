import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/booking_model.dart';
import '../models/payment_method.dart';
import '../services/api_exception.dart';
import '../services/booking_service.dart';
import '../utils/formatters.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({required this.booking, super.key});

  final BookingModel booking;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _bookingService = BookingService();
  late String _selectedMethod;
  late DateTime _deadline;
  Timer? _timer;
  bool _confirming = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedMethod =
        PaymentMethod.all.any(
          (method) => method.name == widget.booking.paymentMethod,
        )
        ? widget.booking.paymentMethod
        : PaymentMethod.all.first.name;
    _deadline = DateTime.now().add(const Duration(minutes: 15));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _remainingTime {
    final remaining = _deadline.difference(DateTime.now());
    if (remaining.isNegative) return '00:00';
    final minutes = remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _confirmPayment() async {
    if (widget.booking.paymentStatus == 'paid') {
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _confirming = true;
      _error = null;
    });
    try {
      await _bookingService.confirmPayment(
        bookingId: widget.booking.id,
        paymentMethod: _selectedMethod,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          icon: const Icon(
            Icons.check_circle_rounded,
            color: AppTheme.emerald,
            size: 46,
          ),
          title: const Text('Pembayaran berhasil'),
          content: const Text(
            'Status pembayaran booking kamu sekarang sudah lunas.',
            textAlign: TextAlign.center,
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Lihat riwayat booking'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final isPaid = booking.paymentStatus == 'paid';

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _PaymentBanner(isPaid: isPaid, remainingTime: _remainingTime),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rincian tagihan',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  _BillRow(label: 'Kode booking', value: '#${booking.id}'),
                  const SizedBox(height: 10),
                  _BillRow(label: 'Lapangan', value: booking.fieldName),
                  const SizedBox(height: 10),
                  _BillRow(
                    label: 'Tanggal',
                    value: formatShortDate(booking.bookingDate),
                  ),
                  const SizedBox(height: 10),
                  _BillRow(
                    label: 'Waktu',
                    value:
                        '${formatTime(booking.startTime)} - ${formatTime(booking.endTime)}',
                  ),
                  const Divider(height: 26),
                  _BillRow(
                    label: 'Total pembayaran',
                    value: formatRupiah(booking.totalPrice),
                    emphasized: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Pilih metode pembayaran',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          RadioGroup<String>(
            groupValue: _selectedMethod,
            onChanged: (value) {
              if (isPaid || _confirming || value == null) return;
              setState(() {
                _selectedMethod = value;
                _error = null;
              });
            },
            child: Column(
              children: PaymentMethod.all
                  .map(
                    (method) => _PaymentMethodTile(
                      method: method,
                      selected: method.name == _selectedMethod,
                      enabled: !isPaid && !_confirming,
                      onTap: () => setState(() {
                        _selectedMethod = method.name;
                        _error = null;
                      }),
                    ),
                  )
                  .toList(),
            ),
          ),
          if (_selectedMethod == 'QRIS' && !isPaid) ...[
            const SizedBox(height: 8),
            _QrSimulation(
              reference: 'AYO-${booking.id.toString().padLeft(6, '0')}',
            ),
          ],
          if (_selectedMethod == 'Transfer Bank VA' && !isPaid) ...[
            const SizedBox(height: 8),
            _VirtualAccount(reference: booking.id),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F0),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFFB42318)),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Pembayaran ini adalah simulasi. Tidak ada dana yang ditagihkan; '
            'konfirmasi akan menandai pembayaran sebagai lunas.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.blueGrey.shade600,
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 13, 20, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE7EEEA))),
          ),
          child: FilledButton(
            onPressed: _confirming ? null : _confirmPayment,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: _confirming
                ? const SizedBox(
                    width: 21,
                    height: 21,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    isPaid ? 'Lihat riwayat booking' : 'Konfirmasi Pembayaran',
                  ),
          ),
        ),
      ),
    );
  }
}

class _PaymentBanner extends StatelessWidget {
  const _PaymentBanner({required this.isPaid, required this.remainingTime});

  final bool isPaid;
  final String remainingTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isPaid ? const Color(0xFFE8F6EF) : const Color(0xFFFFF7E7),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(
            isPaid ? Icons.check_circle_rounded : Icons.timer_outlined,
            color: isPaid ? AppTheme.emerald : const Color(0xFF9A6700),
            size: 27,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPaid ? 'Pembayaran lunas' : 'Selesaikan pembayaran',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  isPaid
                      ? 'Booking kamu sudah terbayar.'
                      : 'Batas waktu simulasi: $remainingTime',
                  style: TextStyle(
                    color: Colors.blueGrey.shade700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final color = emphasized ? AppTheme.deepEmerald : AppTheme.ink;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13),
          ),
        ),
        Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(
            color: color,
            fontSize: emphasized ? 17 : 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({
    required this.method,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.emerald.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(method.icon, color: AppTheme.emerald),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      method.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      method.description,
                      style: TextStyle(
                        color: Colors.blueGrey.shade600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Radio<String>(value: method.name),
            ],
          ),
        ),
      ),
    );
  }
}

class _QrSimulation extends StatelessWidget {
  const _QrSimulation({required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const Text(
              'Kode QR simulasi',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Container(
              width: 164,
              height: 164,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE2EAE5)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: CustomPaint(
                painter: _QrPatternPainter(seed: reference.hashCode),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'QR simulasi — $reference',
              style: const TextStyle(
                color: AppTheme.muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QrPatternPainter extends CustomPainter {
  _QrPatternPainter({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    const cells = 21;
    final cell = size.width / cells;
    final paint = Paint()..color = AppTheme.ink;
    final random = math.Random(seed);

    for (var y = 0; y < cells; y++) {
      for (var x = 0; x < cells; x++) {
        if (_isFinderZone(x, y)) {
          if (_finderPixel(x, y)) {
            canvas.drawRect(
              Rect.fromLTWH(x * cell, y * cell, cell, cell),
              paint,
            );
          }
        } else if (random.nextBool()) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
        }
      }
    }
  }

  bool _isFinderZone(int x, int y) {
    return (x < 7 && y < 7) || (x >= 14 && y < 7) || (x < 7 && y >= 14);
  }

  bool _finderPixel(int x, int y) {
    final localX = x >= 14 ? x - 14 : x;
    final localY = y >= 14 ? y - 14 : y;
    final edge = localX == 0 || localX == 6 || localY == 0 || localY == 6;
    final center = localX >= 2 && localX <= 4 && localY >= 2 && localY <= 4;
    return edge || center;
  }

  @override
  bool shouldRepaint(covariant _QrPatternPainter oldDelegate) {
    return oldDelegate.seed != seed;
  }
}

class _VirtualAccount extends StatelessWidget {
  const _VirtualAccount({required this.reference});

  final int reference;

  @override
  Widget build(BuildContext context) {
    final accountNumber = '8808${reference.toString().padLeft(10, '0')}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Virtual account simulasi',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.account_balance_rounded,
                  color: AppTheme.emerald,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    accountNumber,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const Text(
                  'DEMO',
                  style: TextStyle(
                    color: AppTheme.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              'Tidak melakukan transfer sungguhan.',
              style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
