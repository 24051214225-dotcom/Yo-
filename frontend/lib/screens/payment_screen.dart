import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/booking_model.dart';
import '../models/payment_method.dart';
import '../services/api_exception.dart';
import '../services/booking_service.dart';
import '../services/invoice_pdf_service.dart';
import '../services/promo_service.dart';
import '../utils/app_strings.dart';
import '../utils/formatters.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    required this.booking,
    this.selectedSlots = const [],
    this.startTime,
    this.endTime,
    this.duration,
    this.subtotal,
    super.key,
  });

  final BookingModel booking;
  final List<String> selectedSlots;
  final String? startTime;
  final String? endTime;
  final int? duration;
  final int? subtotal;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _bookingService = BookingService();
  final _invoicePdfService = InvoicePdfService();
  final _promoService = PromoService();
  final _promoController = TextEditingController();
  late String _selectedMethod;
  late DateTime _deadline;
  Timer? _timer;
  bool _confirming = false;
  bool _validatingPromo = false;
  String? _appliedPromoCode;
  String? _promoError;
  int _discountAmount = 0;
  String? _error;

  String get _startTime => widget.startTime ?? widget.booking.startTime;

  String get _endTime => widget.endTime ?? widget.booking.endTime;

  int get _duration =>
      widget.duration ??
      (widget.selectedSlots.isEmpty
          ? widget.booking.durationHours
          : widget.selectedSlots.length);

  int get _subtotal => widget.subtotal ?? widget.booking.totalPrice;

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
    _promoController.dispose();
    super.dispose();
  }

  void _clearPromo() {
    setState(() {
      _appliedPromoCode = null;
      _discountAmount = 0;
      _promoError = null;
    });
    _promoController.clear();
  }

  Future<void> _applyPromo() async {
    if (_appliedPromoCode != null) {
      _clearPromo();
      return;
    }

    final code = _promoController.text.trim().toUpperCase();
    if (code.isEmpty || _validatingPromo || _confirming) {
      setState(
        () => _promoError = tr(
          context,
          'Masukkan kode promo terlebih dahulu.',
          'Enter a promo code first.',
        ),
      );
      return;
    }

    setState(() {
      _validatingPromo = true;
      _promoError = null;
    });
    try {
      final result = await _promoService.validate(
        code: code,
        subtotal: _subtotal,
      );
      if (!mounted) return;
      if (_promoController.text.trim().toUpperCase() != result.code) return;
      setState(() {
        _appliedPromoCode = result.code;
        _discountAmount = result.discountAmount;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _promoError = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => _promoError = error.message);
    } finally {
      if (mounted) setState(() => _validatingPromo = false);
    }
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
      final updatedBooking = await _bookingService.confirmPayment(
        bookingId: widget.booking.id,
        paymentMethod: _selectedMethod,
        promoCode: _appliedPromoCode,
      );
      if (!mounted) return;
      if (updatedBooking.paymentStatus != 'paid') {
        throw const FormatException(
          'Server belum mengonfirmasi status pembayaran lunas.',
        );
      }
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var generatingInvoice = false;
          String? invoiceError;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              icon: const Icon(
                Icons.check_circle,
                color: Color(0xFF2E7D32),
                size: 48,
              ),
              title: Text(
                tr(context, 'Pembayaran Berhasil!', 'Payment Successful!'),
                textAlign: TextAlign.center,
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        'Invoice INV-${updatedBooking.id}',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _BillRow(
                      label: tr(context, 'Venue', 'Venue'),
                      value: updatedBooking.fieldName,
                    ),
                    const SizedBox(height: 8),
                    _BillRow(
                      label: tr(context, 'Jadwal', 'Schedule'),
                      value:
                          '${formatShortDate(updatedBooking.bookingDate, locale: appIntlLocale(context))} · '
                          '${formatTime(updatedBooking.startTime)} - '
                          '${formatTime(updatedBooking.endTime)} '
                          '(${updatedBooking.durationHours} ${tr(context, 'Jam', 'hours')})',
                    ),
                    if (updatedBooking.promoCode != null &&
                        updatedBooking.discountAmount > 0) ...[
                      const SizedBox(height: 8),
                      _BillRow(
                        label: tr(
                          context,
                          'Hemat promo 15%',
                          '15% promo savings',
                        ),
                        value: formatRupiah(updatedBooking.discountAmount),
                        labelColor: const Color(0xFF2E7D32),
                        valueColor: const Color(0xFF2E7D32),
                      ),
                    ],
                    const Divider(height: 24),
                    _BillRow(
                      label: tr(context, 'Total Lunas', 'Total Paid'),
                      value: formatRupiah(updatedBooking.totalPrice),
                      emphasized: true,
                    ),
                    if (invoiceError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        invoiceError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: generatingInvoice
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: Text(
                    tr(
                      context,
                      'Ke Riwayat / E-Tiket',
                      'Go to Bookings / E-Ticket',
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: generatingInvoice
                      ? null
                      : () async {
                          setDialogState(() {
                            generatingInvoice = true;
                            invoiceError = null;
                          });
                          try {
                            await _invoicePdfService.generateAndPreviewInvoice(
                              updatedBooking,
                            );
                          } catch (error) {
                            setDialogState(
                              () => invoiceError =
                                  'Invoice PDF gagal dibuka: $error',
                            );
                          } finally {
                            setDialogState(() => generatingInvoice = false);
                          }
                        },
                  icon: generatingInvoice
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf),
                  label: Text(
                    tr(
                      context,
                      'Lihat & Unduh Invoice PDF',
                      'View & Download Invoice PDF',
                    ),
                  ),
                ),
              ],
            ),
          );
        },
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
    final discountColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF81C784)
        : const Color(0xFF2E7D32);

    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Pembayaran', 'Payment'))),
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
                    tr(context, 'Rincian tagihan', 'Payment summary'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  _BillRow(
                    label: tr(context, 'Kode booking', 'Booking code'),
                    value: '#${booking.id}',
                  ),
                  const SizedBox(height: 10),
                  _BillRow(
                    label: tr(context, 'Lapangan', 'Field'),
                    value: booking.fieldName,
                  ),
                  const SizedBox(height: 10),
                  _BillRow(
                    label: tr(context, 'Tanggal', 'Date'),
                    value: formatShortDate(
                      booking.bookingDate,
                      locale: appIntlLocale(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _BillRow(
                    label: tr(context, 'Waktu', 'Time'),
                    value:
                        '${formatTime(_startTime)} - ${formatTime(_endTime)} '
                        '($_duration ${tr(context, 'Jam', 'hours')})',
                  ),
                  const Divider(height: 26),
                  _BillRow(
                    label: tr(context, 'Harga Awal', 'Original price'),
                    value: formatRupiah(_subtotal),
                  ),
                  if (_appliedPromoCode != null) ...[
                    const SizedBox(height: 10),
                    _BillRow(
                      label: tr(
                        context,
                        'Diskon Promo 15%',
                        '15% promo discount',
                      ),
                      value: '-${formatRupiah(_discountAmount)}',
                      labelColor: discountColor,
                      valueColor: discountColor,
                    ),
                  ],
                  const SizedBox(height: 10),
                  _BillRow(
                    label: tr(context, 'Total Bayar Akhir', 'Final total'),
                    value: formatRupiah(_subtotal - _discountAmount),
                    emphasized: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(context, 'Punya Kode Promo?', 'Have a promo code?'),
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _promoController,
                          enabled: !isPaid && !_confirming,
                          textCapitalization: TextCapitalization.characters,
                          autocorrect: false,
                          textInputAction: TextInputAction.done,
                          onChanged: (value) {
                            if (_appliedPromoCode != null &&
                                value.trim().toUpperCase() !=
                                    _appliedPromoCode) {
                              setState(() {
                                _appliedPromoCode = null;
                                _discountAmount = 0;
                              });
                            }
                            if (_promoError != null) {
                              setState(() => _promoError = null);
                            }
                          },
                          onSubmitted: (_) => _applyPromo(),
                          decoration: InputDecoration(
                            hintText: tr(
                              context,
                              'Masukkan kode promo',
                              'Enter promo code',
                            ),
                            prefixIcon: Icon(Icons.sell_outlined),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: isPaid || _confirming || _validatingPromo
                            ? null
                            : _applyPromo,
                        child: _validatingPromo
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                _appliedPromoCode == null
                                    ? tr(context, 'Pakai', 'Apply')
                                    : tr(context, 'Hapus', 'Remove'),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: ['MAINBARENG15', 'MAINBARENG10']
                        .map(
                          (code) => ActionChip(
                            label: Text(
                              '$code • ${tr(context, 'Diskon 15%', '15% off')}',
                            ),
                            onPressed: isPaid || _confirming || _validatingPromo
                                ? null
                                : () {
                                    if (_appliedPromoCode != null) {
                                      _clearPromo();
                                    }
                                    _promoController.text = code;
                                    _applyPromo();
                                  },
                          ),
                        )
                        .toList(growable: false),
                  ),
                  if (_appliedPromoCode != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        context,
                        '$_appliedPromoCode berhasil digunakan.',
                        '$_appliedPromoCode applied successfully.',
                      ),
                      style: TextStyle(
                        color: discountColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (_promoError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _promoError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            tr(context, 'Pilih metode pembayaran', 'Choose a payment method'),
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
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            tr(
              context,
              'Pembayaran ini adalah simulasi. Tidak ada dana yang ditagihkan; '
                  'konfirmasi akan menandai pembayaran sebagai lunas.',
              'This is a simulated payment. No money will be charged; '
                  'confirmation will mark the booking as paid.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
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
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
          child: FilledButton(
            onPressed: _confirming ? null : _confirmPayment,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: _confirming
                ? SizedBox(
                    width: 21,
                    height: 21,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  )
                : Text(
                    isPaid
                        ? tr(context, 'Lihat riwayat booking', 'View bookings')
                        : tr(context, 'Bayar Sekarang', 'Pay now'),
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
        color: isPaid
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(
            isPaid ? Icons.check_circle_rounded : Icons.timer_outlined,
            color: isPaid
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.tertiary,
            size: 27,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPaid
                      ? tr(context, 'Pembayaran lunas', 'Payment complete')
                      : tr(
                          context,
                          'Selesaikan pembayaran',
                          'Complete payment',
                        ),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  isPaid
                      ? tr(
                          context,
                          'Booking kamu sudah terbayar.',
                          'Your booking is paid.',
                        )
                      : '${tr(context, 'Batas waktu simulasi:', 'Simulation time limit:')} $remainingTime',
                  style: TextStyle(
                    color: isPaid
                        ? Theme.of(context).colorScheme.onPrimaryContainer
                        : Theme.of(context).colorScheme.onSecondaryContainer,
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
    this.labelColor,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool emphasized;
  final Color? labelColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final color =
        valueColor ??
        (emphasized
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurface);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color:
                  labelColor ?? Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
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
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  method.icon,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _paymentMethodName(context, method.name),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _paymentMethodDescription(context, method.name),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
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
            Text(
              tr(context, 'Kode QR simulasi', 'Simulated QR code'),
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Container(
              width: 164,
              height: 164,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: CustomPaint(
                painter: _QrPatternPainter(seed: reference.hashCode),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${tr(context, 'Simulated QR', 'Simulated QR')} — $reference',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    final paint = Paint()..color = const Color(0xFF17191D);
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
            Text(
              tr(
                context,
                'Virtual account simulasi',
                'Simulated virtual account',
              ),
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.account_balance_rounded,
                  color: Theme.of(context).colorScheme.primary,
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
                Text(
                  'DEMO',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              tr(
                context,
                'Tidak melakukan transfer sungguhan.',
                'Do not make a real transfer.',
              ),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _paymentMethodName(BuildContext context, String name) {
  if (name == 'Transfer Bank VA') {
    return tr(context, 'Transfer Bank VA', 'Bank Transfer');
  }
  if (name == 'Bayar di Tempat') {
    return tr(context, 'Bayar di Tempat', 'Pay at Venue');
  }
  return name;
}

String _paymentMethodDescription(BuildContext context, String name) {
  if (name == 'QRIS') {
    return tr(context, 'Pindai kode QR simulasi', 'Scan a simulated QR code');
  }
  if (name == 'Transfer Bank VA') {
    return tr(
      context,
      'Transfer ke virtual account simulasi',
      'Transfer to a simulated virtual account',
    );
  }
  return tr(
    context,
    'Selesaikan simulasi pembayaran di venue',
    'Complete the simulated payment at the venue',
  );
}
