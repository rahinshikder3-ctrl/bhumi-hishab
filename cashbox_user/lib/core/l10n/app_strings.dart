import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleProvider extends ChangeNotifier {
  static const String _prefKey = 'cashbox_lang';
  String _lang = 'bn';

  String get lang => _lang;
  bool get isBangla => _lang == 'bn';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _lang = prefs.getString(_prefKey) ?? 'bn';
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    _lang = _lang == 'bn' ? 'en' : 'bn';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, _lang);
    notifyListeners();
  }

  String t(String key) => (_lang == 'bn' ? _bn : _en)[key] ?? key;

  String taka(double amount) {
    final formatted = amount.abs().toStringAsFixed(amount % 1 == 0 ? 0 : 2);
    return '৳$formatted';
  }

  static const Map<String, String> _bn = {
    'app_name': 'ক্যাশবক্স',
    'tagline': 'দোকানের সহজ ও স্মার্ট হিসাব',
    'home': 'হোম',
    'customers': 'বাকি খাতা',
    'cashbox': 'ক্যাশবক্স',
    'stock': 'স্টক',
    'more': 'আরও',
    'total_receivable': 'মোট পাবো',
    'total_payable': 'মোট দেবো',
    'today_cash': 'আজকের ক্যাশবক্স',
    'today_sale': 'আজকের বিক্রি',
    'today_expense': 'আজকের খরচ',
    'dilam': 'দিলাম (বাকি)',
    'pelam': 'পেলাম (জমা)',
    'cash_sale': 'নগদ বিক্রি',
    'income': 'অন্যান্য আয়',
    'expense': 'খরচ / ব্যয়',
    'tagada': 'তাগাদা পাঠান',
    'add_customer': 'নতুন কাস্টমার',
    'customer_name': 'কাস্টমারের নাম',
    'address': 'ঠিকানা (ঐচ্ছিক)',
    'search_customer': 'নাম বা নম্বর দিয়ে খুঁজুন...',
    'all': 'সব',
    'receivable': 'পাবো',
    'payable': 'দেবো',
    'settled': 'পরিশোধ',
    'amount': 'টাকার পরিমাণ',
    'note': 'বিবরণ / নোট (ঐচ্ছিক)',
    'save': 'সেভ করুন',
    'cancel': 'বাতিল',
    'login': 'লগইন করুন',
    'register': 'নতুন অ্যাকাউন্ট খুলুন',
    'owner_name': 'আপনার নাম',
    'shop_name': 'দোকানের নাম',
    'phone': 'মোবাইল নম্বর',
    'email': 'ইমেইল',
    'password': 'পাসওয়ার্ড',
    'switch_to_register': 'অ্যাকাউন্ট নেই? নতুন খুলুন',
    'switch_to_login': 'আগে থেকে অ্যাকাউন্ট আছে? লগইন করুন',
    'recent_tx': 'সাম্প্রতিক লেনদেন',
    'no_data': 'এখনো কোনো হিসাব নেই',
    'add_product': 'নতুন পণ্য',
    'product_name': 'পণ্যের নাম',
    'buy_price': 'ক্রয়মূল্য (৳)',
    'sell_price': 'বিক্রয়মূল্য (৳)',
    'stock_qty': 'স্টক পরিমাণ',
    'unit': 'একক (যেমন: পিস, কেজি)',
    'total_stock_value': 'মোট স্টক মূল্য',
    'low_stock': 'স্টক কম',
    'account_blocked': 'আপনার অ্যাকাউন্টটি সাময়িকভাবে স্থগিত করা হয়েছে। অ্যাডমিনের সাথে যোগাযোগ করুন।',
    'maintenance_title': 'অ্যাপ আপডেট চলছে',
    'maintenance_desc': 'সাময়িকভাবে সার্ভিস বন্ধ আছে। কিছুক্ষণ পর আবার চেষ্টা করুন।',
    'subscription': 'প্রিমিয়াম প্যাকেজ',
    'pdf_report': 'PDF রিপোর্ট',
    'logout': 'লগআউট',
    'free_plan': 'ফ্রি প্ল্যান',
    'pro_plan': 'প্রো প্ল্যান',
    'language': 'English',
    'step4_soon': 'ধাপ ৪-এ যুক্ত হবে',
    'quick_actions': 'দ্রুত হিসাব',
    'announcements': 'অ্যাডমিন নোটিশ',
  };

  static const Map<String, String> _en = {
    'app_name': 'CashBox',
    'tagline': 'Smart Business Accounting',
    'home': 'Home',
    'customers': 'Ledger',
    'cashbox': 'CashBox',
    'stock': 'Stock',
    'more': 'More',
    'total_receivable': 'You Will Get',
    'total_payable': 'You Will Give',
    'today_cash': "Today's CashBox",
    'today_sale': "Today's Sales",
    'today_expense': "Today's Expense",
    'dilam': 'Gave (Due)',
    'pelam': 'Got (Paid)',
    'cash_sale': 'Cash Sale',
    'income': 'Other Income',
    'expense': 'Expense',
    'tagada': 'Send Reminder',
    'add_customer': 'Add Customer',
    'customer_name': 'Customer Name',
    'address': 'Address (Optional)',
    'search_customer': 'Search by name or phone...',
    'all': 'All',
    'receivable': 'To Get',
    'payable': 'To Give',
    'settled': 'Settled',
    'amount': 'Amount (৳)',
    'note': 'Note (Optional)',
    'save': 'Save',
    'cancel': 'Cancel',
    'login': 'Login',
    'register': 'Create Shop Account',
    'owner_name': 'Your Name',
    'shop_name': 'Shop Name',
    'phone': 'Mobile Number',
    'email': 'Email',
    'password': 'Password',
    'switch_to_register': "Don't have an account? Register",
    'switch_to_login': 'Already have an account? Login',
    'recent_tx': 'Recent Transactions',
    'no_data': 'No records yet',
    'add_product': 'Add Product',
    'product_name': 'Product Name',
    'buy_price': 'Buy Price (৳)',
    'sell_price': 'Sell Price (৳)',
    'stock_qty': 'Stock Qty',
    'unit': 'Unit (e.g. pcs, kg)',
    'total_stock_value': 'Total Stock Value',
    'low_stock': 'Low Stock',
    'account_blocked': 'Your account has been temporarily suspended. Please contact admin.',
    'maintenance_title': 'Under Maintenance',
    'maintenance_desc': 'Service is temporarily paused for updates. Please try again shortly.',
    'subscription': 'Premium Plans',
    'pdf_report': 'PDF Report',
    'logout': 'Logout',
    'free_plan': 'Free Plan',
    'pro_plan': 'Pro Plan',
    'language': 'বাংলা',
    'step4_soon': 'Coming in Step 4',
    'quick_actions': 'Quick Actions',
    'announcements': 'Admin Notice',
  };
}
