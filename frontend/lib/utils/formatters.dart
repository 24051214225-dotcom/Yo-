import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);
final _date = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
final _shortDate = DateFormat('d MMM yyyy', 'id_ID');

String formatRupiah(int amount) => _rupiah.format(amount);

String formatDate(DateTime date) => _date.format(date);

String formatShortDate(String date) {
  final parsed = DateTime.tryParse(date);
  return parsed == null ? date : _shortDate.format(parsed);
}

String formatTime(String time) {
  final parts = time.split(':');
  if (parts.length < 2) return time;
  return '${parts[0]}:${parts[1]}';
}
