import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final DateFormat _dateFormat = DateFormat('d MMMM yyyy', 'id_ID');
  static final DateFormat _shortDateFormat = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _timeFormat = DateFormat('HH:mm', 'id_ID');

  /// Format angka ke dalam mata uang Rupiah (contoh: Rp 50.000)
  static String formatRupiah(num amount) {
    return _currencyFormat.format(amount);
  }

  /// Format tanggal lengkap (contoh: 20 Oktober 2026)
  static String formatDate(DateTime date) {
    return _dateFormat.format(date);
  }

  /// Format tanggal pendek (contoh: 20 Okt 2026)
  static String formatShortDate(DateTime date) {
    return _shortDateFormat.format(date);
  }

  /// Format waktu (contoh: 14:30)
  static String formatTime(DateTime date) {
    return _timeFormat.format(date);
  }
}
