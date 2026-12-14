import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/booking_model.dart';
import '../utils/formatters.dart';

class InvoicePdfService {
  Future<void> generateAndPreviewInvoice(BookingModel booking) async {
    if (booking.paymentStatus != 'paid') {
      throw StateError(
        'Invoice hanya tersedia untuk booking yang sudah lunas.',
      );
    }

    final invoiceNumber = 'INV-${booking.id}';
    final document = pw.Document();
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(42),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(22),
              decoration: const pw.BoxDecoration(color: PdfColors.red900),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'AYO SEWA LAPANGAN',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 1.3,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'INVOICE PEMBAYARAN',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 23,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    invoiceNumber,
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 28),
            _invoiceRow('Status pembayaran', 'LUNAS'),
            pw.SizedBox(height: 11),
            _invoiceRow('Venue', booking.fieldName),
            pw.SizedBox(height: 11),
            _invoiceRow('Kategori', booking.categoryName),
            pw.SizedBox(height: 11),
            _invoiceRow('Tanggal', formatShortDate(booking.bookingDate)),
            pw.SizedBox(height: 11),
            _invoiceRow(
              'Waktu',
              '${formatTime(booking.startTime)} - '
                  '${formatTime(booking.endTime)} '
                  '(${booking.durationHours} Jam)',
            ),
            pw.SizedBox(height: 11),
            _invoiceRow('Metode pembayaran', booking.paymentMethod),
            pw.SizedBox(height: 22),
            pw.Divider(color: PdfColors.grey400),
            pw.SizedBox(height: 14),
            if (booking.promoCode != null) ...[
              _invoiceRow('Kode promo', booking.promoCode!),
              pw.SizedBox(height: 9),
              _invoiceRow(
                'Diskon promo 15%',
                '-${formatRupiah(booking.discountAmount)}',
                valueColor: PdfColors.green700,
              ),
              pw.SizedBox(height: 10),
            ],
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 13,
              ),
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              child: _invoiceRow(
                'TOTAL LUNAS',
                formatRupiah(booking.totalPrice),
                bold: true,
                valueColor: PdfColors.red900,
              ),
            ),
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey300),
            pw.SizedBox(height: 8),
            pw.Text(
              'Invoice ini merupakan bukti pembayaran simulasi dari AYO Sewa Lapangan.',
              style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 9),
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      name: 'invoice-$invoiceNumber.pdf',
      onLayout: (_) => document.save(),
    );
  }

  pw.Widget _invoiceRow(
    String label,
    String value, {
    bool bold = false,
    PdfColor? valueColor,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Text(
            label,
            style: pw.TextStyle(
              color: PdfColors.grey700,
              fontSize: 11,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
        pw.SizedBox(width: 14),
        pw.Expanded(
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
              color: valueColor ?? PdfColors.grey900,
              fontSize: 11,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }
}
