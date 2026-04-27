import 'package:intl/intl.dart';

extension CurrencyFormat on double {
  String formatAs(String currency) {
    final code = currency.toUpperCase();
    switch (code) {
      case 'CLP':
        return '${NumberFormat('#,###', 'es_CL').format(this)} CLP';
      case 'USD':
        return '${NumberFormat('#,##0.00', 'en_US').format(this)} USD';
      case 'EUR':
        return '${NumberFormat('#,##0.00', 'es_ES').format(this)} EUR';
      default:
        return '${NumberFormat('#,##0.00').format(this)} $code';
    }
  }
}
