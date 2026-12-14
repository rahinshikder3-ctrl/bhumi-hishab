import 'package:url_launcher/url_launcher.dart';

class TagadaService {
  static String buildMessage({
    required String shopName,
    required String customerName,
    required double dueAmount,
    required bool isBangla,
  }) {
    final amt = dueAmount.abs().toStringAsFixed(dueAmount % 1 == 0 ? 0 : 2);
    if (isBangla) {
      return 'আসসালামু আলাইকুম $customerName, $shopName-এ আপনার মোট ৳$amt টাকা বাকি রয়েছে। অনুগ্রহ করে সুবিধামতো পরিশোধ করার অনুরোধ রইলো। ধন্যবাদ। — CashBox';
    }
    return 'Hello $customerName, you have a pending due of BDT $amt at $shopName. Kindly settle at your convenience. Thank you. — CashBox';
  }

  static String _normalizeBdPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('880')) return digits;
    if (digits.startsWith('0')) return '88$digits';
    return digits;
  }

  static Future<bool> sendSms({
    required String phone,
    required String message,
  }) async {
    final uri = Uri(
      scheme: 'sms',
      path: phone.trim(),
      queryParameters: {'body': message},
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> sendWhatsApp({
    required String phone,
    required String message,
  }) async {
    final bdPhone = _normalizeBdPhone(phone);
    final uri = Uri.parse(
      'https://wa.me/$bdPhone?text=${Uri.encodeComponent(message)}',
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
