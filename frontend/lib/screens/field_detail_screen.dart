import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/field_model.dart';
import '../models/payment_method.dart';
import '../services/api_exception.dart';
import '../services/booking_service.dart';
import '../services/field_service.dart';
import '../services/promo_service.dart';
import '../utils/formatters.dart';
import '../widgets/field_visual.dart';
import 'payment_screen.dart';

class FieldDetailScreen extends StatefulWidget {
  const FieldDetailScreen({
    required this.field,
    required this.onBookingCreated,
    required this.onPaymentCompleted,
    super.key,
  });

  final FieldModel field;
  final VoidCallback onBookingCreated;
  final VoidCallback onPaymentCompleted;

  @override
  State<FieldDetailScreen> createState() => _FieldDetailScreenState();
}

class _FieldDetailScreenState extends State<FieldDetailScreen> {
  final _fieldService = FieldService();
  final _bookingService = BookingService();
  final _promoService = PromoService();
  final _promoController = TextEditingController();
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  List<AvailabilitySlot> _slots = [];
  String? _selectedStartTime;
  String? _error;
  int _durationHours = 1;
  bool _loading = true;
  bool _booking = false;
  bool _promoLoading = false;
  String? _appliedPromoCode;
  int _discountAmount = 0;
  Timer? _availabilityRefresh;
  int _availabilityRequest = 0;

  @override
  void initState() {
    super.initState();
    _loadAvailability();
    _availabilityRefresh = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && !_loading && !_booking) _loadAvailability();
    });
  }

  @override
  void dispose() {
    _availabilityRefresh?.cancel();
    _promoController.dispose();
    super.dispose();
  }

  bool get _isPrimeTime {
    final selectedTime = _selectedStartTime;
    if (selectedTime == null) return false;
    final hour = int.tryParse(selectedTime.split(':').first);
    return hour != null && hour >= 18 && hour <= 22;
  }

  int get _basePrice => widget.field.pricePerHour * _durationHours;

  int get _primeTimeFee => _isPrimeTime ? (_basePrice * 0.2).round() : 0;

  int get _subtotal => _basePrice + _primeTimeFee;

  int get _totalPrice => _subtotal - _discountAmount;

  void _clearAppliedPromo() {
    _appliedPromoCode = null;
    _discountAmount = 0;
  }

  Future<void> _applyPromo() async {
    final code = _promoController.text.trim();
    if (_selectedStartTime == null || code.isEmpty || _promoLoading) return;
    final subtotal = _subtotal;
    setState(() => _promoLoading = true);
    try {
      final result = await _promoService.validate(
        code: code,
        subtotal: subtotal,
      );
      if (!mounted) return;
      if (_selectedStartTime == null ||
          _subtotal != subtotal ||
          _promoController.text.trim().toUpperCase() != result.code) {
        return;
      }
      setState(() {
        _appliedPromoCode = result.code;
        _discountAmount = result.discountAmount;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Promo ${result.code} berhasil digunakan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        setState(_clearAppliedPromo);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on FormatException catch (error) {
      if (mounted) {
        setState(_clearAppliedPromo);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _promoLoading = false);
    }
  }

  Future<void> _loadAvailability() async {
    final requestId = ++_availabilityRequest;
    final requestedDate = DateFormat('yyyy-MM-dd').format(_selectedDate);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final slots = await _fieldService.getAvailability(
        fieldId: widget.field.id,
        date: requestedDate,
      );
      if (!mounted || requestId != _availabilityRequest) return;
      setState(() {
        _slots = slots;
        final selectionValid =
            _selectedStartTime != null &&
            slots.any(
              (slot) => slot.startTime == _selectedStartTime && slot.available,
            );
        if (!selectionValid) {
          _selectedStartTime = null;
          _durationHours = 1;
          _clearAppliedPromo();
        } else {
          final maximumDuration = _maximumDurationFor(
            slots,
            _selectedStartTime,
          );
          if (_durationHours > maximumDuration) {
            _durationHours = maximumDuration;
          }
        }
      });
    } on ApiException catch (error) {
      if (mounted && requestId == _availabilityRequest) {
        setState(() => _error = error.message);
      }
    } on FormatException catch (error) {
      if (mounted && requestId == _availabilityRequest) {
        setState(() => _error = error.message);
      }
    } finally {
      if (mounted && requestId == _availabilityRequest) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateUtils.dateOnly(
        DateTime.now().add(const Duration(days: 365)),
      ),
      helpText: 'Pilih tanggal bermain',
    );
    if (date == null || !mounted) return;
    setState(() {
      _selectedDate = DateUtils.dateOnly(date);
      _selectedStartTime = null;
      _clearAppliedPromo();
    });
    _loadAvailability();
  }

  int _maximumDuration() {
    return _maximumDurationFor(_slots, _selectedStartTime);
  }

  int _maximumDurationFor(List<AvailabilitySlot> slots, String? startTime) {
    if (startTime == null) return 0;
    final startIndex = slots.indexWhere((slot) => slot.startTime == startTime);
    if (startIndex < 0) return 0;

    var count = 0;
    var expectedStart = slots[startIndex].startTime;
    for (var index = startIndex; index < slots.length; index++) {
      final slot = slots[index];
      if (!slot.available || slot.startTime != expectedStart) break;
      count++;
      expectedStart = slot.endTime;
    }
    return count;
  }

  Future<void> _confirmBooking() async {
    final startTime = _selectedStartTime;
    if (startTime == null || _maximumDuration() < _durationHours) return;

    final paymentMethod = await _choosePaymentMethod();
    if (paymentMethod == null || !mounted) return;

    final date = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final startMinutes = _minutesFromTime(startTime);
    final endTime = _timeFromMinutes(startMinutes + (_durationHours * 60));
    setState(() => _booking = true);
    try {
      final booking = await _bookingService.createBooking(
        fieldId: widget.field.id,
        bookingDate: date,
        startTime: startTime,
        endTime: endTime,
        paymentMethod: paymentMethod,
        promoCode: _appliedPromoCode,
      );
      if (!mounted) return;
      widget.onBookingCreated();
      setState(() {
        _selectedStartTime = null;
        _clearAppliedPromo();
      });
      _loadAvailability();
      final paymentCompleted = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => PaymentScreen(booking: booking)),
      );
      if (paymentCompleted == true && mounted) {
        widget.onPaymentCompleted();
        Navigator.of(context).pop();
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
        if (error.statusCode == 409) _loadAvailability();
      }
    } on FormatException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  Future<String?> _choosePaymentMethod() {
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih metode pembayaran',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'Metode dapat diubah lagi pada halaman pembayaran.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              ...PaymentMethod.all.map(
                (method) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    method.icon,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(method.name),
                  subtitle: Text(method.description),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.pop(context, method.name),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _minutesFromTime(String value) {
    final parts = value.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  String _timeFromMinutes(int value) {
    final hour = (value ~/ 60).toString().padLeft(2, '0');
    final minute = (value % 60).toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final maximumDuration = _maximumDuration();
    return Scaffold(
      appBar: AppBar(title: const Text('Detail lapangan')),
      body: RefreshIndicator(
        onRefresh: _loadAvailability,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            FieldVisual(
              category: widget.field.categoryName,
              imageUrl: widget.field.imageUrl,
              height: 190,
            ),
            const SizedBox(height: 20),
            Text(
              widget.field.name,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _InfoPill(
                  icon: Icons.sports_soccer_rounded,
                  label: widget.field.categoryName,
                ),
                const SizedBox(width: 8),
                _InfoPill(
                  icon: Icons.schedule_rounded,
                  label:
                      '${formatTime(widget.field.openHour)} - ${formatTime(widget.field.closeHour)}',
                ),
              ],
            ),
            if (widget.field.description?.isNotEmpty == true) ...[
              const SizedBox(height: 14),
              Text(
                widget.field.description!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pilih tanggal',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: Text(
                    DateFormat('d MMM yyyy', 'id_ID').format(_selectedDate),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 9,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                const Text('Tersedia', style: TextStyle(fontSize: 12)),
                const SizedBox(width: 14),
                Icon(
                  Icons.circle,
                  size: 9,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                const Text('Sudah dibooking', style: TextStyle(fontSize: 12)),
              ],
            ),
            const SizedBox(height: 14),
            if (_loading && _slots.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _AvailabilityError(message: _error!, onRetry: _loadAvailability)
            else if (_slots.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Text('Tidak ada slot pada tanggal ini.'),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _slots.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 1.72,
                  crossAxisSpacing: 9,
                  mainAxisSpacing: 9,
                ),
                itemBuilder: (context, index) {
                  final slot = _slots[index];
                  final selected = slot.startTime == _selectedStartTime;
                  return _SlotTile(
                    slot: slot,
                    selected: selected,
                    onTap: slot.available
                        ? () => setState(() {
                            _selectedStartTime = slot.startTime;
                            _durationHours = 1;
                            _clearAppliedPromo();
                          })
                        : null,
                  );
                },
              ),
            if (_selectedStartTime != null && maximumDuration > 0) ...[
              const SizedBox(height: 22),
              if (_isPrimeTime) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    avatar: const Icon(Icons.bolt_rounded, size: 18),
                    label: const Text(
                      'Prime Time (+20%)',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    labelStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                    side: BorderSide.none,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                'Durasi bermain',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 9,
                children: List.generate(maximumDuration, (index) {
                  final hours = index + 1;
                  final selected = hours == _durationHours;
                  return ChoiceChip(
                    label: Text('$hours jam'),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) => setState(() {
                      _durationHours = hours;
                      _clearAppliedPromo();
                    }),
                    selectedColor: Theme.of(context).colorScheme.primary,
                    labelStyle: TextStyle(
                      color: selected
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kode Promo',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _promoController,
                              textCapitalization: TextCapitalization.characters,
                              textInputAction: TextInputAction.done,
                              onChanged: (value) {
                                if (_appliedPromoCode != null &&
                                    value.trim().toUpperCase() !=
                                        _appliedPromoCode) {
                                  setState(_clearAppliedPromo);
                                }
                              },
                              onSubmitted: (_) => _applyPromo(),
                              decoration: const InputDecoration(
                                hintText: 'Masukkan kode promo',
                                prefixIcon: Icon(Icons.sell_outlined),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed:
                                _promoLoading || _selectedStartTime == null
                                ? null
                                : _applyPromo,
                            child: _promoLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Pakai'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: ['MAINBARENG10', 'FUTSALHEMAT']
                            .map(
                              (code) => ActionChip(
                                label: Text(code),
                                onPressed: () {
                                  _promoController.text = code;
                                  _applyPromo();
                                },
                              ),
                            )
                            .toList(growable: false),
                      ),
                      if (_appliedPromoCode != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          '$_appliedPromoCode menghemat ${formatRupiah(_discountAmount)}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Harga dasar ${formatRupiah(_basePrice)}'
                      '${_primeTimeFee > 0 ? ' + ${formatRupiah(_primeTimeFee)} prime time' : ''}'
                      '${_discountAmount > 0 ? ' - ${formatRupiah(_discountAmount)} promo' : ''}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatRupiah(_totalPrice),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              FilledButton(
                onPressed: _selectedStartTime == null || _booking || _loading
                    ? null
                    : _confirmBooking,
                style: FilledButton.styleFrom(minimumSize: const Size(165, 50)),
                child: _booking
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      )
                    : const Text('Konfirmasi booking'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.slot,
    required this.selected,
    required this.onTap,
  });

  final AvailabilitySlot slot;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final booked = !slot.available;
    final colorScheme = Theme.of(context).colorScheme;
    final background = selected
        ? colorScheme.primary
        : booked
        ? colorScheme.surfaceContainerHighest
        : colorScheme.surface;
    final foreground = selected
        ? colorScheme.onPrimary
        : booked
        ? colorScheme.onSurfaceVariant
        : colorScheme.onSurface;
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : booked
                  ? colorScheme.surfaceContainerHighest
                  : colorScheme.outlineVariant,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                formatTime(slot.startTime),
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                booked ? 'Terisi' : 'Tersedia',
                style: TextStyle(color: foreground, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvailabilityError extends StatelessWidget {
  const _AvailabilityError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
