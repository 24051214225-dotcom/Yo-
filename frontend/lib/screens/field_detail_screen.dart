import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/field_model.dart';
import '../models/field_review_model.dart';
import '../models/payment_method.dart';
import '../services/api_exception.dart';
import '../services/booking_service.dart';
import '../services/field_service.dart';
import '../utils/app_strings.dart';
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
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  List<AvailabilitySlot> _slots = [];
  List<FieldReviewModel> _reviews = [];
  final List<String> _selectedSlots = [];
  String? _error;
  String? _reviewsError;
  bool _loading = true;
  bool _reviewsLoading = true;
  bool _booking = false;
  Timer? _availabilityRefresh;
  int _availabilityRequest = 0;

  String? get _selectedStartTime =>
      _selectedSlots.isEmpty ? null : _selectedSlots.first;

  String? get _selectedEndTime {
    if (_selectedSlots.isEmpty) return null;
    final lastIndex = _slots.indexWhere(
      (slot) => slot.startTime == _selectedSlots.last,
    );
    return lastIndex < 0 ? null : _slots[lastIndex].endTime;
  }

  @override
  void initState() {
    super.initState();
    _loadAvailability();
    _loadReviews();
    _availabilityRefresh = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && !_loading && !_booking) _loadAvailability();
    });
  }

  @override
  void dispose() {
    _availabilityRefresh?.cancel();
    super.dispose();
  }

  bool get _isPrimeTime {
    final selectedTime = _selectedStartTime;
    if (selectedTime == null) return false;
    final hour = int.tryParse(selectedTime.split(':').first);
    return hour != null && hour >= 18 && hour <= 22;
  }

  int get _basePrice => widget.field.pricePerHour * _selectedSlots.length;

  int get _primeTimeFee => _isPrimeTime ? (_basePrice * 0.2).round() : 0;

  int get _subtotal => _basePrice + _primeTimeFee;

  Future<void> _loadReviews() async {
    setState(() {
      _reviewsLoading = true;
      _reviewsError = null;
    });
    try {
      final reviews = await _fieldService.getReviews(widget.field.id);
      if (mounted) setState(() => _reviews = reviews);
    } on ApiException catch (error) {
      if (mounted) setState(() => _reviewsError = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => _reviewsError = error.message);
    } finally {
      if (mounted) setState(() => _reviewsLoading = false);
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
        if (!_selectionIsAvailable(slots)) {
          _selectedSlots.clear();
        } else {
          _selectedSlots.sort(
            (left, right) => slots
                .indexWhere((slot) => slot.startTime == left)
                .compareTo(slots.indexWhere((slot) => slot.startTime == right)),
          );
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
      helpText: tr(context, 'Pilih tanggal bermain', 'Choose a play date'),
    );
    if (date == null || !mounted) return;
    setState(() {
      _selectedDate = DateUtils.dateOnly(date);
      _selectedSlots.clear();
    });
    _loadAvailability();
  }

  Future<void> _copyAddress() async {
    final address = widget.field.address;
    if (address == null || address.trim().isEmpty) return;
    try {
      await Clipboard.setData(ClipboardData(text: address));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(context, 'Alamat berhasil disalin.', 'Address copied.'),
            ),
          ),
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${tr(context, 'Alamat gagal disalin', 'Could not copy address')}: '
              '${error.message}',
            ),
          ),
        );
      }
    }
  }

  Future<void> _openAddressInMaps() async {
    final address = widget.field.address;
    if (address == null || address.trim().isEmpty) return;
    final mapUri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': address,
    });
    try {
      final launched = await launchUrl(
        mapUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                context,
                'Tidak dapat membuka aplikasi peta.',
                'Could not open the maps app.',
              ),
            ),
          ),
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${tr(context, 'Peta gagal dibuka', 'Could not open maps')}: '
              '${error.message}',
            ),
          ),
        );
      }
    }
  }

  bool _selectionIsAvailable(List<AvailabilitySlot> slots) {
    var previousIndex = -1;
    for (final selectedTime in _selectedSlots) {
      final index = slots.indexWhere((slot) => slot.startTime == selectedTime);
      if (index < 0 || !slots[index].available) return false;
      if (previousIndex >= 0 && index != previousIndex + 1) return false;
      previousIndex = index;
    }
    return true;
  }

  void _toggleSlot(AvailabilitySlot slot) {
    if (!slot.available) return;
    final slotIndex = _slots.indexWhere(
      (candidate) => candidate.startTime == slot.startTime,
    );
    if (slotIndex < 0) return;

    final selectedIndex = _selectedSlots.indexOf(slot.startTime);
    if (selectedIndex >= 0) {
      setState(() {
        if (_selectedSlots.length == 1) {
          _selectedSlots.clear();
        } else if (selectedIndex == 0) {
          _selectedSlots.removeAt(0);
        } else if (selectedIndex == _selectedSlots.length - 1) {
          _selectedSlots.removeLast();
        } else {
          _selectedSlots
            ..clear()
            ..add(slot.startTime);
        }
      });
      return;
    }

    if (_selectedSlots.isEmpty) {
      setState(() => _selectedSlots.add(slot.startTime));
      return;
    }

    final firstIndex = _slots.indexWhere(
      (candidate) => candidate.startTime == _selectedSlots.first,
    );
    final lastIndex = _slots.indexWhere(
      (candidate) => candidate.startTime == _selectedSlots.last,
    );
    if (slotIndex == firstIndex - 1) {
      setState(() => _selectedSlots.insert(0, slot.startTime));
    } else if (slotIndex == lastIndex + 1) {
      setState(() => _selectedSlots.add(slot.startTime));
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              tr(
                context,
                'Pilih slot yang berurutan tanpa melompati jam.',
                'Select consecutive time slots without skipping an hour.',
              ),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<void> _confirmBooking() async {
    final selectedSlots = List<String>.unmodifiable(_selectedSlots);
    final startTime = _selectedStartTime;
    final endTime = _selectedEndTime;
    if (startTime == null || endTime == null || selectedSlots.isEmpty) return;

    final paymentMethod = await _choosePaymentMethod();
    if (paymentMethod == null || !mounted) return;

    final date = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final duration = selectedSlots.length;
    setState(() => _booking = true);
    try {
      final booking = await _bookingService.createBooking(
        fieldId: widget.field.id,
        bookingDate: date,
        startTime: startTime,
        endTime: endTime,
        duration: duration,
        paymentMethod: paymentMethod,
      );
      if (!mounted) return;
      widget.onBookingCreated();
      setState(_selectedSlots.clear);
      _loadAvailability();
      final paymentCompleted = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            booking: booking,
            selectedSlots: selectedSlots,
            startTime: startTime,
            endTime: endTime,
            duration: duration,
            subtotal: booking.totalPrice,
          ),
        ),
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
                tr(
                  context,
                  'Pilih metode pembayaran',
                  'Choose a payment method',
                ),
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                tr(
                  context,
                  'Metode dapat diubah lagi pada halaman pembayaran.',
                  'You can change this on the payment screen.',
                ),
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
                  title: Text(_paymentMethodName(context, method.name)),
                  subtitle: Text(
                    _paymentMethodDescription(context, method.name),
                  ),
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

  @override
  Widget build(BuildContext context) {
    final selectedStartTime = _selectedStartTime;
    final selectedEndTime = _selectedEndTime;
    final totalReviews = _reviews.isEmpty
        ? widget.field.totalReviews
        : _reviews.length;
    final averageRating = _reviews.isEmpty
        ? widget.field.averageRating
        : _reviews.fold<int>(0, (total, review) => total + review.rating) /
              _reviews.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Detail lapangan', 'Field details')),
      ),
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
            if (widget.field.address?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            tr(context, 'Alamat venue', 'Venue address'),
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.field.address!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(
                            onPressed: _copyAddress,
                            icon: const Icon(Icons.copy_rounded, size: 17),
                            label: Text(
                              tr(context, 'Salin alamat', 'Copy address'),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _openAddressInMaps,
                            icon: const Icon(Icons.map_outlined, size: 17),
                            label: Text(tr(context, 'Buka peta', 'Open map')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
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
            if (widget.field.facilities?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 18),
              Text(
                tr(context, 'Fasilitas', 'Facilities'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.field.facilities!
                    .split(',')
                    .map((facility) => Chip(label: Text(facility.trim())))
                    .toList(growable: false),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr(context, 'Pilih tanggal', 'Choose date'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: Text(
                    DateFormat(
                      'd MMM yyyy',
                      appIntlLocale(context),
                    ).format(_selectedDate),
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
                Text(
                  tr(context, 'Tersedia', 'Available'),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(width: 14),
                Icon(
                  Icons.circle,
                  size: 9,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  tr(context, 'Sudah dibooking', 'Booked'),
                  style: const TextStyle(fontSize: 12),
                ),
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
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: Text(
                  tr(
                    context,
                    'Tidak ada slot pada tanggal ini.',
                    'No slots on this date.',
                  ),
                ),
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
                  final selected = _selectedSlots.contains(slot.startTime);
                  return _SlotTile(
                    slot: slot,
                    selected: selected,
                    onTap: slot.available ? () => _toggleSlot(slot) : null,
                  );
                },
              ),
            if (_selectedSlots.isNotEmpty && _isPrimeTime) ...[
              const SizedBox(height: 22),
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  avatar: const Icon(Icons.bolt_rounded, size: 18),
                  label: Text(
                    tr(context, 'Prime Time (+20%)', 'Prime time (+20%)'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                  side: BorderSide.none,
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              tr(context, 'Rating & Ulasan', 'Ratings & reviews'),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            if (totalReviews > 0)
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: Colors.amber, size: 22),
                  const SizedBox(width: 5),
                  Text(
                    '${averageRating.toStringAsFixed(1)} / 5',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '· $totalReviews ${tr(context, 'ulasan', 'reviews')}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              )
            else
              Text(
                tr(
                  context,
                  'Belum ada ulasan untuk lapangan ini.',
                  'No reviews for this field yet.',
                ),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            if (_reviewsLoading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ] else if (_reviewsError != null) ...[
              const SizedBox(height: 10),
              _AvailabilityError(
                message: _reviewsError!,
                onRetry: _loadReviews,
              ),
            ] else if (_reviews.isNotEmpty) ...[
              const SizedBox(height: 8),
              ..._reviews.map((review) => _FieldReviewTile(review: review)),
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
                      _selectedSlots.isEmpty ||
                              selectedStartTime == null ||
                              selectedEndTime == null
                          ? tr(
                              context,
                              'Pilih slot jam tersedia',
                              'Choose available time slots',
                            )
                          : '${_selectedSlots.length} ${tr(context, 'Jam', 'hours')} '
                                '(${formatTime(selectedStartTime)} - '
                                '${formatTime(selectedEndTime)})',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _selectedSlots.isEmpty
                          ? tr(context, 'Total Rp 0', 'Total Rp 0')
                          : '${tr(context, 'Total', 'Total')} ${formatRupiah(_subtotal)}',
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
                onPressed:
                    _selectedSlots.isEmpty ||
                        selectedEndTime == null ||
                        _booking ||
                        _loading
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
                    : Text(
                        tr(context, 'Konfirmasi booking', 'Confirm booking'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldReviewTile extends StatelessWidget {
  const _FieldReviewTile({required this.review});

  final FieldReviewModel review;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(review.createdAt ?? '');
    final dateLabel = date == null
        ? ''
        : DateFormat('d MMM yyyy', appIntlLocale(context)).format(date);
    final comment = review.comment?.trim() ?? '';

    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    review.userName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Colors.amber,
                      size: 17,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${review.rating}/5',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
            if (dateLabel.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                dateLabel,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
            if (comment.isNotEmpty) ...[
              const SizedBox(height: 9),
              Text(comment, style: const TextStyle(height: 1.45)),
            ],
          ],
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
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Theme.of(context).colorScheme.primary),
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
                booked
                    ? tr(context, 'Terisi', 'Booked')
                    : tr(context, 'Tersedia', 'Available'),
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
          TextButton(
            onPressed: onRetry,
            child: Text(tr(context, 'Coba lagi', 'Try again')),
          ),
        ],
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
