import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/booking_model.dart';
import '../models/category_model.dart';
import '../models/payment_method.dart';
import '../services/api_exception.dart';
import '../services/booking_service.dart';
import '../services/field_service.dart';
import '../services/invoice_pdf_service.dart';
import '../utils/booking_cancellation.dart';
import '../utils/app_strings.dart';
import '../utils/formatters.dart';
import '../widgets/field_visual.dart';
import 'payment_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  final _bookingService = BookingService();
  final _fieldService = FieldService();
  final _invoicePdfService = InvoicePdfService();
  List<CategoryModel> _categories = [];
  List<BookingModel> _bookings = [];
  int? _selectedCategoryId;
  bool _loading = true;
  bool _generatingInvoice = false;
  String? _error;
  final Set<int> _cancellingBookingIds = {};
  final Set<int> _reviewingBookingIds = {};
  final Set<int> _reviewedBookingIds = {};

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final categories = await _fieldService.getCategories();
      final bookings = await _bookingService.getMyBookings();
      if (!mounted || !context.mounted) return;
      setState(() {
        _categories = categories;
        _bookings = bookings;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadBookings() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bookings = await _bookingService.getMyBookings(
        categoryId: _selectedCategoryId,
      );
      if (mounted) setState(() => _bookings = bookings);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _payBooking(BookingModel booking) async {
    final paid = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PaymentScreen(booking: booking)),
    );
    if (paid == true && mounted) {
      _loadBookings();
    }
  }

  Future<void> _downloadInvoice(BookingModel booking) async {
    setState(() => _generatingInvoice = true);
    try {
      await _invoicePdfService.generateAndPreviewInvoice(booking);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${tr(context, 'Invoice PDF gagal dibuka', 'Could not open invoice PDF')}: $error',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _generatingInvoice = false);
    }
  }

  Future<void> _cancelBooking(BookingModel booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr(context, 'Batalkan Pesanan?', 'Cancel booking?')),
        content: Text(
          tr(
            context,
            'Apakah Anda yakin ingin membatalkan pesanan ini? '
                'Slot jam akan dibuka kembali.',
            'Are you sure you want to cancel this booking? '
                'The time slots will become available again.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr(context, 'Kembali', 'Go back')),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: Text(tr(context, 'Batalkan Pesanan', 'Cancel booking')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cancellingBookingIds.add(booking.id));
    try {
      await _bookingService.cancelBooking(booking.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(context, 'Pesanan berhasil dibatalkan.', 'Booking cancelled.'),
          ),
        ),
      );
      await _loadBookings();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on FormatException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _cancellingBookingIds.remove(booking.id));
    }
  }

  Future<void> _reviewBooking(BookingModel booking) async {
    final controller = TextEditingController();
    var selectedRating = 5;
    final draft = await showDialog<_ReviewDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr(context, 'Beri Ulasan', 'Write a review')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                booking.fieldName,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                tr(context, 'Penilaian', 'Rating'),
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (index) => IconButton(
                    tooltip: '${index + 1} ${tr(context, 'bintang', 'stars')}',
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        setDialogState(() => selectedRating = index + 1),
                    icon: Icon(
                      index < selectedRating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: Colors.amber,
                      size: 31,
                    ),
                  ),
                ),
              ),
              TextField(
                controller: controller,
                maxLines: 3,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: tr(
                    context,
                    'Komentar (opsional)',
                    'Comment (optional)',
                  ),
                  hintText: tr(
                    context,
                    'Ceritakan pengalaman bermainmu',
                    'Share your playing experience',
                  ),
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr(context, 'Batal', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                _ReviewDraft(selectedRating, controller.text.trim()),
              ),
              child: Text(tr(context, 'Kirim Ulasan', 'Submit review')),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (draft == null || !mounted) return;

    final userName = booking.userName?.trim();
    if (userName == null || userName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'Profil pengguna tidak tersedia.',
              'User profile is unavailable.',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _reviewingBookingIds.add(booking.id));
    try {
      await _fieldService.submitReview(
        fieldId: booking.fieldId,
        bookingId: booking.id,
        userName: userName,
        rating: draft.rating,
        comment: draft.comment.isEmpty ? null : draft.comment,
      );
      if (!mounted) return;
      setState(() => _reviewedBookingIds.add(booking.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'Terima kasih, ulasanmu berhasil dikirim.',
              'Thanks, your review was submitted.',
            ),
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on FormatException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _reviewingBookingIds.remove(booking.id));
    }
  }

  Future<void> _showETicket(BookingModel booking) {
    final bookingCode = 'AYO-${booking.id.toString().padLeft(6, '0')}';
    final colorScheme = Theme.of(context).colorScheme;
    var ticket = booking;
    var isCheckingIn = false;
    return showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isCompleted = ticket.status == 'completed';
          final isCancelled = ticket.status == 'cancelled';
          return AlertDialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            contentPadding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            content: SizedBox(
              width: 380,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFB71C1C), Color(0xFFE53935)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.confirmation_number_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr(
                                  context,
                                  'E-TIKET AYO SEWA',
                                  'AYO SEWA E-TICKET',
                                ),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              Text(
                                bookingCode,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          child: QrImageView(
                            data: bookingCode,
                            version: QrVersions.auto,
                            size: 190,
                            backgroundColor: Colors.white,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: Color(0xFFC62828),
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: Color(0xFF17191D),
                            ),
                          ),
                        ),
                        const SizedBox(height: 17),
                        Text(
                          ticket.fieldName,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          ticket.categoryName,
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 15),
                        _TicketDetailRow(
                          label: tr(context, 'Tanggal', 'Date'),
                          value: _formatTicketDate(ticket.bookingDate),
                        ),
                        const SizedBox(height: 7),
                        _TicketDetailRow(
                          label: tr(context, 'Waktu', 'Time'),
                          value:
                              '${formatTime(ticket.startTime)} - '
                              '${formatTime(ticket.endTime)} '
                              '(${ticket.durationHours} ${tr(context, 'Jam', 'hours')})',
                        ),
                        if (ticket.promoCode != null) ...[
                          const SizedBox(height: 7),
                          _TicketDetailRow(
                            label: tr(context, 'Kode promo', 'Promo code'),
                            value: ticket.promoCode!,
                          ),
                          const SizedBox(height: 7),
                          _TicketDetailRow(
                            label: tr(context, 'Diskon 15%', '15% discount'),
                            value: '-${formatRupiah(ticket.discountAmount)}',
                          ),
                        ],
                        const SizedBox(height: 7),
                        _TicketDetailRow(
                          label: tr(context, 'Total dibayar', 'Total paid'),
                          value: formatRupiah(ticket.totalPrice),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isCompleted || isCancelled
                                ? colorScheme.surfaceContainerHighest
                                : colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isCompleted
                                ? tr(
                                    context,
                                    'SELESAI / SUDAH CHECK-IN',
                                    'COMPLETED / CHECKED IN',
                                  )
                                : isCancelled
                                ? tr(
                                    context,
                                    'STATUS TIKET: DIBATALKAN',
                                    'TICKET STATUS: CANCELLED',
                                  )
                                : tr(
                                    context,
                                    'STATUS TIKET: LUNAS',
                                    'TICKET STATUS: PAID',
                                  ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isCompleted || isCancelled
                                  ? colorScheme.onSurfaceVariant
                                  : colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        if (ticket.checkedInAt != null) ...[
                          const SizedBox(height: 9),
                          Text(
                            '${tr(context, 'Waktu check-in:', 'Check-in time:')} ${ticket.checkedInAt}',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              if (ticket.paymentStatus == 'paid' &&
                  ticket.status == 'confirmed')
                FilledButton.icon(
                  onPressed: isCheckingIn
                      ? null
                      : () async {
                          setDialogState(() => isCheckingIn = true);
                          try {
                            final updated = await _bookingService.checkIn(
                              ticket.id,
                            );
                            if (!mounted) return;
                            final index = _bookings.indexWhere(
                              (item) => item.id == updated.id,
                            );
                            if (index >= 0) {
                              setState(() => _bookings[index] = updated);
                            }
                            setDialogState(() => ticket = updated);
                          } on ApiException catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(error.message),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          } on FormatException catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(error.message),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          } finally {
                            if (context.mounted) {
                              setDialogState(() => isCheckingIn = false);
                            }
                          }
                        },
                  icon: isCheckingIn
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.how_to_reg_rounded),
                  label: Text(
                    tr(
                      context,
                      'Simulasikan Check-In di Venue',
                      'Simulate venue check-in',
                    ),
                  ),
                ),
              TextButton(
                onPressed: isCheckingIn ? null : () => Navigator.pop(context),
                child: Text(tr(context, 'Tutup', 'Close')),
              ),
            ],
          );
        },
      ),
    );
  }

  String _formatTicketDate(String value) {
    final date = DateTime.tryParse(value);
    return date == null
        ? value
        : DateFormat('EEEE, d MMMM yyyy', appIntlLocale(context)).format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(context, 'Riwayat booking', 'Booking history'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: tr(context, 'Muat ulang', 'Refresh'),
            onPressed: _loading ? null : _loadInitial,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadInitial,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Text(
              tr(
                context,
                'Semua permainanmu, tersimpan rapi.',
                'All your games, neatly organized.',
              ),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _HistoryFilter(
                    label: tr(context, 'Semua', 'All'),
                    selected: _selectedCategoryId == null,
                    onTap: () => _selectCategory(null),
                  ),
                  ..._categories.map(
                    (category) => _HistoryFilter(
                      label: category.name.toLowerCase() == 'minisoccer'
                          ? tr(context, 'Mini Soccer', 'Mini Soccer')
                          : category.name,
                      selected: _selectedCategoryId == category.id,
                      onTap: () => _selectCategory(category.id),
                    ),
                  ),
                ],
              ),
            ),
            if (_loading) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              _HistoryError(message: _error!, onRetry: _loadBookings),
            ],
            const SizedBox(height: 14),
            if (!_loading && _bookings.isEmpty && _error == null)
              const _EmptyHistory()
            else
              ..._bookings.map(
                (booking) => _BookingCard(
                  booking: booking,
                  hasReview:
                      booking.hasReview ||
                      _reviewedBookingIds.contains(booking.id),
                  reviewSubmitting: _reviewingBookingIds.contains(booking.id),
                  canCancel: canCancelBooking(booking),
                  cancellationInProgress: _cancellingBookingIds.contains(
                    booking.id,
                  ),
                  onPay: () => _payBooking(booking),
                  onCancel: () => _cancelBooking(booking),
                  onReview: () => _reviewBooking(booking),
                  onShowTicket: () => _showETicket(booking),
                  onInvoice: () => _downloadInvoice(booking),
                  invoiceBusy: _generatingInvoice,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _selectCategory(int? categoryId) {
    if (_selectedCategoryId == categoryId) return;
    setState(() => _selectedCategoryId = categoryId);
    _loadBookings();
  }
}

class _TicketDetailRow extends StatelessWidget {
  const _TicketDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _HistoryFilter extends StatelessWidget {
  const _HistoryFilter({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: Theme.of(context).colorScheme.primary,
        backgroundColor: Theme.of(context).colorScheme.surface,
        labelStyle: TextStyle(
          color: selected
              ? Theme.of(context).colorScheme.onPrimary
              : Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.hasReview,
    required this.reviewSubmitting,
    required this.canCancel,
    required this.cancellationInProgress,
    required this.onPay,
    required this.onCancel,
    required this.onReview,
    required this.onShowTicket,
    required this.onInvoice,
    required this.invoiceBusy,
  });

  final BookingModel booking;
  final bool hasReview;
  final bool reviewSubmitting;
  final bool canCancel;
  final bool cancellationInProgress;
  final VoidCallback onPay;
  final VoidCallback onCancel;
  final VoidCallback onReview;
  final VoidCallback onShowTicket;
  final VoidCallback onInvoice;
  final bool invoiceBusy;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isPaid = booking.status == 'paid' || booking.paymentStatus == 'paid';
    final isPending =
        !isPaid &&
        (booking.status == 'pending' || booking.status == 'confirmed');
    final canShowTicket =
        booking.status != 'cancelled' &&
        (isPaid || booking.status == 'completed');
    final canPay =
        !isPaid &&
        booking.status != 'cancelled' &&
        booking.status != 'completed';
    final canReview =
        booking.status != 'cancelled' &&
        (isPaid || booking.status == 'completed');
    final cancellationWindowClosed =
        isPaid &&
        booking.status != 'cancelled' &&
        booking.status != 'completed' &&
        !canCancel;
    final displayStatus =
        isPaid && booking.status != 'completed' && booking.status != 'cancelled'
        ? 'paid'
        : isPending
        ? 'pending'
        : booking.status;
    final statusColor = switch (displayStatus) {
      'confirmed' => colorScheme.primary,
      'cancelled' => colorScheme.error,
      'completed' => colorScheme.onSurfaceVariant,
      _ => colorScheme.secondary,
    };
    final statusLabel = switch (displayStatus) {
      'confirmed' => tr(context, 'Dikonfirmasi', 'Confirmed'),
      'paid' => tr(context, 'Lunas', 'Paid'),
      'pending' => tr(context, 'Menunggu Pembayaran', 'Awaiting payment'),
      'cancelled' => tr(context, 'Dibatalkan', 'Cancelled'),
      'completed' => tr(context, 'Selesai', 'Completed'),
      _ => tr(context, 'Menunggu Pembayaran', 'Awaiting payment'),
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 13),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              height: 80,
              child: FieldVisual(category: booking.categoryName, height: 80),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          booking.fieldName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${booking.categoryName}  •  '
                    '${_formatBookingDate(context, booking.bookingDate)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${formatTime(booking.startTime)} - '
                        '${formatTime(booking.endTime)} '
                        '(${booking.durationHours} ${tr(context, 'Jam', 'hours')})',
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatRupiah(booking.totalPrice),
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _PaymentBadge(paid: isPaid),
                      _PaymentMethodTag(method: booking.paymentMethod),
                    ],
                  ),
                  if (booking.promoCode != null) ...[
                    const SizedBox(height: 7),
                    Text(
                      'Promo ${booking.promoCode} • Diskon ${formatRupiah(booking.discountAmount)}',
                      style: TextStyle(
                        color: colorScheme.tertiary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (isPending && canCancel) ...[
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: cancellationInProgress ? null : onCancel,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colorScheme.error,
                              side: BorderSide(color: colorScheme.error),
                            ),
                            child: cancellationInProgress
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(tr(context, 'Batalkan', 'Cancel')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton(
                            onPressed: cancellationInProgress ? null : onPay,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.deepOrange,
                              foregroundColor: Colors.white,
                            ),
                            child: Text(
                              tr(context, 'Bayar Sekarang', 'Pay now'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else if (canShowTicket ||
                      canPay ||
                      canReview ||
                      cancellationWindowClosed) ...[
                    const SizedBox(height: 5),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 2,
                            children: [
                              if (isPaid && canCancel)
                                OutlinedButton(
                                  onPressed: cancellationInProgress
                                      ? null
                                      : onCancel,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: colorScheme.error,
                                    side: BorderSide(color: colorScheme.error),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  child: cancellationInProgress
                                      ? const SizedBox.square(
                                          dimension: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(
                                          tr(
                                            context,
                                            'Batalkan Pesanan',
                                            'Cancel booking',
                                          ),
                                        ),
                                ),
                              if (canReview && hasReview)
                                TextButton.icon(
                                  onPressed: null,
                                  icon: const Icon(
                                    Icons.star_rounded,
                                    size: 17,
                                    color: Colors.amber,
                                  ),
                                  label: Text(
                                    tr(context, 'Sudah Diulas', 'Reviewed'),
                                  ),
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                              else if (canReview)
                                TextButton.icon(
                                  onPressed: reviewSubmitting ? null : onReview,
                                  icon: reviewSubmitting
                                      ? const SizedBox.square(
                                          dimension: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.rate_review_outlined,
                                          size: 17,
                                        ),
                                  label: Text(
                                    tr(
                                      context,
                                      'Beri Ulasan',
                                      'Write a review',
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: colorScheme.primary,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              if (isPaid)
                                TextButton.icon(
                                  onPressed: invoiceBusy ? null : onInvoice,
                                  icon: const Icon(
                                    Icons.picture_as_pdf_outlined,
                                    size: 17,
                                  ),
                                  label: Text(
                                    tr(context, 'Invoice PDF', 'Invoice PDF'),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: colorScheme.primary,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              if (canShowTicket)
                                TextButton.icon(
                                  onPressed: onShowTicket,
                                  icon: const Icon(
                                    Icons.qr_code_2_rounded,
                                    size: 17,
                                  ),
                                  label: Text(
                                    tr(
                                      context,
                                      'Lihat E-Tiket QR',
                                      'View QR e-ticket',
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: colorScheme.primary,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              if (canPay)
                                TextButton.icon(
                                  onPressed: onPay,
                                  icon: const Icon(
                                    Icons.payments_outlined,
                                    size: 17,
                                  ),
                                  label: Text(
                                    tr(context, 'Bayar Sekarang', 'Pay now'),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: colorScheme.primary,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (cancellationWindowClosed) ...[
                          const SizedBox(height: 4),
                          Text(
                            tr(
                              context,
                              'Batas pembatalan H-12 jam telah lewat',
                              'The 12-hour cancellation deadline has passed',
                            ),
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatBookingDate(BuildContext context, String value) {
    final date = DateTime.tryParse(value);
    return date == null
        ? value
        : DateFormat('d MMM yyyy', appIntlLocale(context)).format(date);
  }
}

class _ReviewDraft {
  const _ReviewDraft(this.rating, this.comment);

  final int rating;
  final String comment;
}

class _PaymentBadge extends StatelessWidget {
  const _PaymentBadge({required this.paid});

  final bool paid;

  @override
  Widget build(BuildContext context) {
    final color = paid
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.secondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        paid
            ? tr(context, 'Lunas', 'Paid')
            : tr(context, 'Belum Dibayar', 'Unpaid'),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _PaymentMethodTag extends StatelessWidget {
  const _PaymentMethodTag({required this.method});

  final String method;

  @override
  Widget build(BuildContext context) {
    final paymentMethod = PaymentMethod.all.firstWhere(
      (item) => item.name == method,
      orElse: () => PaymentMethod.all.first,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          paymentMethod.icon,
          size: 14,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          method == 'Transfer Bank VA'
              ? tr(context, 'Transfer Bank VA', 'Bank Transfer')
              : method == 'Bayar di Tempat'
              ? tr(context, 'Bayar di Tempat', 'Pay at Venue')
              : method,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 54),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.event_available_rounded,
              color: Theme.of(context).colorScheme.primary,
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            tr(context, 'Belum ada riwayat booking', 'No booking history yet'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              context,
              'Yuk, pilih lapangan dan mulai bermain.',
              'Choose a field and start playing.',
            ),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryError extends StatelessWidget {
  const _HistoryError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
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
