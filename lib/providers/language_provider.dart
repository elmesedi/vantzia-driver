import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider with ChangeNotifier {
  String _currentLang = 'ar';

  String get currentLang => _currentLang;
  bool get isRTL => _currentLang == 'ar' || _currentLang == 'ur';

  Future<void> loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    _currentLang = prefs.getString('app_lang') ?? 'ar';
    notifyListeners();
  }

  Future<void> setLanguage(String lang) async {
    _currentLang = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_lang', lang);
    notifyListeners();
  }

  String t(String key) => _translations[_currentLang]?[key] ?? key;

  final Map<String, Map<String, String>> _translations = {
    'ar': {
      'no_tabs': 'لا توجد صفحات من السيرفر',
      'err_invalid_data': 'البيانات التي أدخلتها غير صحيحة، راجع البريد الإلكتروني وكلمة المرور وحاول مرة أخرى', 'err_company_code': 'كود الشركة غير صحيح، راجعه أو اتركه فارغاً', 'err_network': 'تعذر الاتصال بالإنترنت، تحقق من الاتصال وحاول مرة أخرى', 'err_server': 'تعذر تسجيل الدخول الآن، حاول مرة أخرى بعد قليل', 'language': 'اللغة', 'change_language': 'تغيير اللغة',
      'company_code': 'كود الشركة', 'company_code_optional': 'كود الشركة (اختياري)', 'company_code_hint': 'أدخل كود الشركة', 'welcome_back': 'أهلًا بعودتك، أدخل بياناتك للمتابعة',
      'tagline': 'رحلاتك وحجوزاتك في مكان واحد', 'my_trips': 'رحلاتي', 'quick_book': 'حجز سريع',
      'account_section': 'الحساب', 'back_home': 'العودة إلى الصفحة الرئيسية', 'retry': 'إعادة المحاولة',
      'load_error': 'تعذّر تحميل الصفحة، تحقق من الاتصال', 'member_driver': 'سائق', 'app_footer': 'تطبيق السائقين',
      'menu_item_unavailable': 'الصفحة غير متاحة حالياً', 'request_log': 'سجل الطلبات',

      'driver_app': 'برنامج السائق', 'login': 'تسجيل الدخول', 'subtitle': 'أدخل بياناتك للمتابعة',
      'email': 'البريد الإلكتروني', 'email_hint': 'أدخل بريدك الإلكتروني', 'password': 'كلمة المرور',
      'password_hint': 'أدخل كلمة المرور', 'empty_error': 'يرجى إدخال البريد الإلكتروني وكلمة المرور',
      'no_url_error': 'لم يتم العثور على رابط صفحة السائق', 'driver_data_error': 'فشل في جلب بيانات السائق',
      'login_failed': 'فشل تسجيل الدخول، حاول مرة أخرى', 'home': 'الرئيسية', 'notifications': 'الإشعارات',
      'my_account': 'حسابي', 'new_update': 'تحديث جديد', 'check_notifications': 'تحقق من الإشعارات.',
      'view': 'عرض', 'clear_all': 'مسح الكل', 'deleted': 'تم حذف الإشعار', 'close': 'إغلاق',
      // ── شاشة الإشعارات وتفاصيلها ──
      'back': 'رجوع', 'unread_count': 'غير مقروء', 'all_read': 'كله مقروء', 'mark_all_read': 'تحديد الكل كمقروء',
      'mark_as_read': 'تمييز كمقروء', 'mark_as_unread': 'تمييز كغير مقروء', 'filter_all': 'الكل', 'filter_unread': 'غير المقروء',
      'has_link': 'فيه رابط', 'new_badge': 'جديد', 'undo': 'تراجع', 'delete': 'حذف', 'delete_notification': 'حذف الإشعار',
      'clear_all_confirm': 'مسح كل الإشعارات؟', 'clear_all_note': 'كل الإشعارات هتتشال من الجهاز، والخطوة دي مش هتتراجع.',
      'empty_hint': 'لما يوصلك إشعار جديد من الشركة هيظهر هنا.', 'no_unread': 'مفيش إشعارات غير مقروءة',
      'no_unread_hint': 'كل الإشعارات اتقرأت، تمام كده.', 'notification_details': 'تفاصيل الإشعار',
      'notification_body_label': 'نص الإشعار', 'open_link': 'فتح الرابط', 'no_link_note': 'الإشعار ده مفيش معاه رابط، فمفيش صفحة تتفتح.',
      'link_title': 'الرابط', 'kind_trip': 'رحلة', 'kind_cancelled': 'إلغاء رحلة', 'kind_payment': 'مستحقات',
      'kind_reminder': 'تذكير', 'kind_general': 'إشعار',
      'debug_mode': 'ديبج مود', 'debug_tools': 'أدوات الديبج', 'debug_hint': 'اللي داخل واللي طالع من التطبيق',
      'no_notifications': 'لا توجد إشعارات', 'no_new_notifications': 'ليس لديك أي إشعارات جديدة!',
      'unknown_user': 'مستخدم مجهول', 'name': 'الاسم', 'phone': 'رقم الهاتف', 'address': 'العنوان',
      'role': 'الدور', 'driver': 'سائق', 'logout': 'تسجيل الخروج', 'logout_confirm': 'هل أنت متأكد أنك تريد تسجيل الخروج؟',
      'fcm_token': 'Firebase Token (FCM)', 'copy_token': 'نسخ التوكن', 'token_copied': 'تم نسخ التوكن', 'token_unavailable': 'التوكن غير متاح حالياً', 'cancel': 'إلغاء', 'exit': 'خروج', 'driver_portal': 'بوابة السائق',
      'pickLocation': 'مكان الانطلاق', 'choosePickLocation': 'اختر مكان الانطلاق', 'returnLocation': 'مكان العودة',
      'chooseReturnLocation': 'اختر مكان العودة', 'hours': 'عدد الساعات', 'pickDateTime': 'تاريخ ووقت الانطلاق',
      'selectPickDateTime': 'اختر التاريخ والوقت', 'returnDateTime': 'تاريخ ووقت العودة', 'selectReturnDateTime': 'اختر التاريخ والوقت',
      'withDriver': 'بسائق', 'withBack': 'ذهاب وعودة', 'search': 'بحث', 'passengers': 'عدد الركاب', 'cars': 'السيارات',
      'welcome': 'مرحباً بك', 'book_ride': 'احجز رحلتك الآن', 'premium_service': 'خدمة مميزة · سائق خاص',
      'notes': 'ملاحظات', 'enter_hours': 'أدخل عدد الساعات', 'min_hours': 'اقل عدد ساعات', 'findingCars': 'جاري البحث...',
      'addingToCart': 'جاري الإضافة للسلة...', 'carsCount': 'سيارات', 'seats': 'مقاعد', 'bags': 'حقائب',
      'hourly': 'بالساعة', 'book': 'احجز الآن', 'nocars': 'لا توجد سيارات', 'modifySearch': 'تعديل البحث', 'error': 'حدث خطأ'
    },
    'en': {
      'no_tabs': 'No pages returned from the server',
      'err_invalid_data': 'The data you entered is not correct. Check your email and password and try again.', 'err_company_code': 'The company code is not correct. Check it or leave it empty.', 'err_network': 'Could not connect. Check your internet and try again.', 'err_server': 'Could not log in right now. Please try again in a moment.', 'language': 'Language', 'change_language': 'Change language',
      'company_code': 'Company code', 'company_code_optional': 'Company code (optional)', 'company_code_hint': 'Enter company code', 'welcome_back': 'Welcome back, enter your details to continue',
      'tagline': 'Your trips and bookings in one place', 'my_trips': 'My Trips', 'quick_book': 'Quick Book',
      'account_section': 'Account', 'back_home': 'Back to home page', 'retry': 'Retry',
      'load_error': 'Could not load the page, check your connection', 'member_driver': 'Driver', 'app_footer': 'Drivers app',
      'menu_item_unavailable': 'This page is not available right now', 'request_log': 'Request log',

      'driver_app': 'Driver App', 'login': 'Login', 'subtitle': 'Enter your details to continue',
      'email': 'Email', 'email_hint': 'Enter your email address', 'password': 'Password',
      'password_hint': 'Enter your password', 'empty_error': 'Please enter email and password',
      'no_url_error': 'Driver page URL not found', 'driver_data_error': 'Failed to fetch driver data',
      'login_failed': 'Login failed, please try again', 'home': 'Home', 'notifications': 'Notifications',
      'my_account': 'My Account', 'new_update': 'New Update', 'check_notifications': 'Check your notifications.',
      'view': 'View', 'clear_all': 'Clear All', 'deleted': 'Notification deleted', 'close': 'Close',
      // ── notifications screen + details ──
      'back': 'Back', 'unread_count': 'unread', 'all_read': 'All read', 'mark_all_read': 'Mark all read',
      'mark_as_read': 'Mark as read', 'mark_as_unread': 'Mark as unread', 'filter_all': 'All', 'filter_unread': 'Unread',
      'has_link': 'Has link', 'new_badge': 'New', 'undo': 'Undo', 'delete': 'Delete', 'delete_notification': 'Delete notification',
      'clear_all_confirm': 'Clear all notifications?', 'clear_all_note': 'Every notification will be removed from this device. This cannot be undone.',
      'empty_hint': 'New notifications from the company will show up here.', 'no_unread': 'No unread notifications',
      'no_unread_hint': 'Everything is read. You are all caught up.', 'notification_details': 'Notification details',
      'notification_body_label': 'Notification text', 'open_link': 'Open link', 'no_link_note': 'This notification has no link, so there is no page to open.',
      'link_title': 'Link', 'kind_trip': 'Trip', 'kind_cancelled': 'Trip cancelled', 'kind_payment': 'Payout',
      'kind_reminder': 'Reminder', 'kind_general': 'Notification',
      'debug_mode': 'Debug mode', 'debug_tools': 'Debug tools', 'debug_hint': 'What goes in and out of the app',
      'no_notifications': 'No Notifications', 'no_new_notifications': 'You have no new notifications!',
      'unknown_user': 'Unknown User', 'name': 'Name', 'phone': 'Phone Number', 'address': 'Address',
      'role': 'Role', 'driver': 'Driver', 'logout': 'Logout', 'logout_confirm': 'Are you sure you want to logout?',
      'fcm_token': 'Firebase Token (FCM)', 'copy_token': 'Copy token', 'token_copied': 'Token copied', 'token_unavailable': 'Token not available', 'cancel': 'Cancel', 'exit': 'Exit', 'driver_portal': 'Driver Portal',
      'pickLocation': 'Pickup Location', 'choosePickLocation': 'Choose Pickup Location', 'returnLocation': 'Return Location',
      'chooseReturnLocation': 'Choose Return Location', 'hours': 'Hours', 'pickDateTime': 'Pickup Date & Time',
      'selectPickDateTime': 'Select Date & Time', 'returnDateTime': 'Return Date & Time', 'selectReturnDateTime': 'Select Date & Time',
      'withDriver': 'With Driver', 'withBack': 'Round Trip', 'search': 'Search', 'passengers': 'Passengers', 'cars': 'Cars',
      'welcome': 'Welcome', 'book_ride': 'Book your ride now', 'premium_service': 'Premium Service · Private Driver',
      'notes': 'Notes', 'enter_hours': 'Enter hours', 'min_hours': 'Minimum allowed hours', 'findingCars': 'Finding Cars...',
      'addingToCart': 'Adding to Cart...', 'carsCount': 'Cars', 'seats': 'Seats', 'bags': 'Bags',
      'hourly': 'Hourly', 'book': 'Book Now', 'nocars': 'No Cars Found', 'modifySearch': 'Modify Search', 'error': 'Error'
    },
    'ur': {
      'no_tabs': 'سرور سے کوئی صفحہ نہیں ملا',
      'err_invalid_data': 'آپ کا درج کردہ ڈیٹا درست نہیں ہے۔ ای میل اور پاس ورڈ چیک کریں اور دوبارہ کوشش کریں۔', 'err_company_code': 'کمپنی کوڈ درست نہیں ہے۔ اسے چیک کریں یا خالی چھوڑ دیں۔', 'err_network': 'کنکشن نہیں ہو سکا۔ انٹرنیٹ چیک کریں اور دوبارہ کوشش کریں۔', 'err_server': 'ابھی لاگ ان نہیں ہو سکا، تھوڑی دیر بعد کوشش کریں۔', 'language': 'زبان', 'change_language': 'زبان تبدیل کریں',
      'company_code': 'کمپنی کوڈ', 'company_code_optional': 'کمپنی کوڈ (اختیاری)', 'company_code_hint': 'کمپنی کوڈ درج کریں', 'welcome_back': 'خوش آمدید، جاری رکھنے کے لیے تفصیلات درج کریں',
      'tagline': 'آپ کے سفر اور بکنگ ایک جگہ', 'my_trips': 'میرے سفر', 'quick_book': 'فوری بکنگ',
      'account_section': 'اکاؤنٹ', 'back_home': 'ہوم پیج پر واپس', 'retry': 'دوبارہ کوشش کریں',
      'load_error': 'صفحہ لوڈ نہیں ہو سکا', 'member_driver': 'ڈرائیور', 'app_footer': 'ڈرائیورز ایپ',
      'menu_item_unavailable': 'یہ صفحہ ابھی دستیاب نہیں', 'request_log': 'درخواستوں کا لاگ',

      'driver_app': 'ڈرائیور ایپ', 'login': 'لاگ ان', 'subtitle': 'جاری رکھنے کے لیے تفصیلات درج کریں',
      'email': 'ای میل', 'email_hint': 'ای میل درج کریں', 'password': 'پاس ورڈ', 'password_hint': 'پاس ورڈ درج کریں',
      'empty_error': 'ای میل اور پاس ورڈ درج کریں', 'no_url_error': 'یو آر ایل نہیں ملا', 'driver_data_error': 'ڈیٹا لانے میں ناکام',
      'login_failed': 'لاگ ان ناکام، دوبارہ کوشش کریں', 'home': 'ہوم', 'notifications': 'اطلاعات', 'my_account': 'اکاؤنٹ',
      'new_update': 'نئی اپ ڈیٹ', 'check_notifications': 'اطلاعات چیک کریں', 'view': 'دیکھیں', 'clear_all': 'سب صاف کریں',
      'deleted': 'حذف کر دی گئی', 'close': 'بند کریں',
      // ── اطلاعات کی اسکرین اور تفصیلات ──
      'back': 'واپس', 'unread_count': 'غیر پڑھی', 'all_read': 'سب پڑھ لی گئیں', 'mark_all_read': 'سب کو پڑھا ہوا کریں',
      'mark_as_read': 'پڑھا ہوا کریں', 'mark_as_unread': 'غیر پڑھا کریں', 'filter_all': 'سب', 'filter_unread': 'غیر پڑھی',
      'has_link': 'لنک موجود', 'new_badge': 'نئی', 'undo': 'واپس لائیں', 'delete': 'حذف کریں', 'delete_notification': 'اطلاع حذف کریں',
      'clear_all_confirm': 'سب اطلاعات حذف کریں؟', 'clear_all_note': 'تمام اطلاعات اس ڈیوائس سے ہٹ جائیں گی، اور یہ واپس نہیں ہوگا۔',
      'empty_hint': 'کمپنی کی نئی اطلاع یہاں نظر آئے گی۔', 'no_unread': 'کوئی غیر پڑھی اطلاع نہیں',
      'no_unread_hint': 'سب پڑھ لی گئیں۔', 'notification_details': 'اطلاع کی تفصیل',
      'notification_body_label': 'اطلاع کا متن', 'open_link': 'لنک کھولیں', 'no_link_note': 'اس اطلاع کے ساتھ کوئی لنک نہیں، اس لیے کھولنے کے لیے صفحہ نہیں ہے۔',
      'link_title': 'لنک', 'kind_trip': 'سفر', 'kind_cancelled': 'سفر منسوخ', 'kind_payment': 'ادائیگی',
      'kind_reminder': 'یاد دہانی', 'kind_general': 'اطلاع',
      'debug_mode': 'ڈیبگ موڈ', 'debug_tools': 'ڈیبگ ٹولز', 'debug_hint': 'ایپ میں کیا آ رہا اور جا رہا ہے', 'no_notifications': 'کوئی اطلاعات نہیں', 'no_new_notifications': 'کوئی نئی اطلاعات نہیں!',
      'unknown_user': 'نامعلوم صارف', 'name': 'نام', 'phone': 'فون نمبر', 'address': 'پتہ', 'role': 'کردار', 'driver': 'ڈرائیور',
      'logout': 'لاگ آؤٹ', 'logout_confirm': 'کیا آپ لاگ آؤٹ کرنا چاہتے ہیں؟', 'fcm_token': 'Firebase Token (FCM)', 'copy_token': 'ٹوکن کاپی کریں', 'token_copied': 'ٹوکن کاپی ہو گیا', 'token_unavailable': 'ٹوکن دستیاب نہیں', 'cancel': 'منسوخ کریں', 'exit': 'باہر نکلیں', 'driver_portal': 'ڈرائیور پورٹل',
      'pickLocation': 'پک اپ لوکیشن', 'choosePickLocation': 'پک اپ لوکیشن منتخب کریں', 'returnLocation': 'واپسی لوکیشن',
      'chooseReturnLocation': 'واپسی لوکیشن منتخب کریں', 'hours': 'گھنٹے', 'pickDateTime': 'پک اپ تاریخ اور وقت',
      'selectPickDateTime': 'تاریخ اور وقت منتخب کریں', 'returnDateTime': 'واپسی تاریخ اور وقت', 'selectReturnDateTime': 'تاریخ اور وقت منتخب کریں',
      'withDriver': 'ڈرائیور کے ساتھ', 'withBack': 'راؤنڈ ٹرپ', 'search': 'تلاش کریں', 'passengers': 'مسافر', 'cars': 'گاڑیاں',
      'welcome': 'خوش آمدید', 'book_ride': 'سواری بک کریں', 'premium_service': 'پریمیئم سروس · پرائیویٹ ڈرائیور',
      'notes': 'نوٹس', 'enter_hours': 'گھنٹے درج کریں', 'min_hours': 'کم از کم گھنٹے', 'findingCars': 'تلاش کی جا رہی ہیں...',
      'addingToCart': 'کارٹ میں شامل کیا جا رہا ہے...', 'carsCount': 'گاڑیاں', 'seats': 'نشستیں', 'bags': 'بیگ',
      'hourly': 'فی گھنٹہ', 'book': 'ابھی بک کریں', 'nocars': 'کوئی گاڑی نہیں ملی', 'modifySearch': 'تلاش میں ترمیم کریں', 'error': 'خرابی'
    }
  };
}