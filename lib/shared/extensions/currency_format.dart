import 'package:intl/intl.dart';

extension CurrencyFormat on double {
  String formatAs(String currency) {
    switch (currency.toUpperCase()) {
      case 'CLP':
        return NumberFormat.currency(
          locale: 'es_CL',
          symbol: '\$',
          decimalDigits: 0,
        ).format(this);
      case 'USD':
        return NumberFormat.currency(
          locale: 'en_US',
          symbol: 'US\$',
          decimalDigits: 2,
        ).format(this);
      case 'EUR':
        return NumberFormat.currency(
          locale: 'es_ES',
          symbol: '€',
          decimalDigits: 2,
        ).format(this);
      default:
        return NumberFormat.currency(
          symbol: '$currency ',
          decimalDigits: 2,
        ).format(this);
    }
  }
}
