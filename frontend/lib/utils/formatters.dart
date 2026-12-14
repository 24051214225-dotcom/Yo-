import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);
String formatRupiah(int amount) => _rupiah.format(amount);

String formatDate(DateTime date, {String locale = 'id_ID'}) =>
    DateFormat('EEEE, d MMMM yyyy', locale).format(date);

String formatShortDate(String date, {String locale = 'id_ID'}) {
  final parsed = DateTime.tryParse(date);
  return parsed == null
      ? date
      : DateFormat('d MMM yyyy', locale).format(parsed);
}

String formatTime(String time) {
  final parts = time.split(':');
  if (parts.length < 2) return time;
  return '${parts[0]}:${parts[1]}';
}
