import 'package:flutter/services.dart';

class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.isEmpty) {
      return newValue.copyWith(text: '');
    }
    final formatted = format(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  static String format(String digits) {
    final clean = digits.replaceAll(RegExp(r'[^\d]'), '');
    if (clean.isEmpty) return '';
    final buf = StringBuffer();
    final reversed = clean.split('').reversed.toList();
    for (int i = 0; i < reversed.length; i++) {
      if (i > 0 && i % 3 == 0) buf.write('.');
      buf.write(reversed[i]);
    }
    return buf.toString().split('').reversed.join();
  }

  static double? parse(String formatted) {
    final digits = formatted.replaceAll('.', '');
    return digits.isEmpty ? null : double.tryParse(digits);
  }
}
