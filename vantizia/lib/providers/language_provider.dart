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
      'company_code': 'كود الشركة', 'company_code_optional': 'كود الشركة (اختياري)', 'company_code_hint': 'أدخل كود الشركة', 'welcome_back': 'أهلًا بعودتك، أدخل بياناتك للمتابعة',
      'tagline': 'رحلاتك وحجوزاتك في مكان واحد', 'my_trips': 'رحلاتي', 'quick_book': 'حجز سريع',
      'account_section': 'الحساب', 'back_home': 'العودة إلى الصفحة الرئيسية', 'retry': 'إعادة المحاولة',
      'load_error': 'تعذّر تحميل الصفحة، تحقق من الاتصال', 'member_driver': 'سائق', 'app_footer': 'تطبيق السائقين',

      'driver_app': 'برنامج السائق', 'login': 'تسجيل الدخول', 'subtitle': 'أدخل بياناتك للمتابعة',
      'email': 'البريد الإلكتروني', 'email_hint': 'أدخل بريدك الإلكتروني', 'password': 'كلمة المرور',
      'password_hint': 'أدخل كلمة المرور', 'empty_error': 'يرجى إدخال البريد الإلكتروني وكلمة المرور',
      'no_url_error': 'لم يتم العثور على رابط صفحة السائق', 'driver_data_error': 'فشل في جلب بيانات السائق',
      'login_failed': 'فشل تسجيل الدخول، حاول مرة أخرى', 'home': 'الرئيسية', 'notifications': 'الإشعارات',
      'my_account': 'حسابي', 'new_update': 'تحديث جديد', 'check_notifications': 'تحقق من الإشعارات.',
      'view': 'عرض', 'clear_all': 'مسح الكل', 'deleted': 'تم حذف الإشعار', 'close': 'إغلاق',
      'no_notifications': 'لا توجد إشعارات', 'no_new_notifications': 'ليس لديك أي إشعارات جديدة!',
      'unknown_user': 'مستخدم مجهول', 'name': 'الاسم', 'phone': 'رقم الهاتف', 'address': 'العنوان',
      'role': 'الدور', 'driver': 'سائق', 'logout': 'تسجيل الخروج', 'logout_confirm': 'هل أنت متأكد أنك تريد تسجيل الخروج؟',
      'cancel': 'إلغاء', 'exit': 'خروج', 'driver_portal': 'بوابة السائق',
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
      'company_code': 'Company code', 'company_code_optional': 'Company code (optional)', 'company_code_hint': 'Enter company code', 'welcome_back': 'Welcome back, enter your details to continue',
      'tagline': 'Your trips and bookings in one place', 'my_trips': 'My Trips', 'quick_book': 'Quick Book',
      'account_section': 'Account', 'back_home': 'Back to home page', 'retry': 'Retry',
      'load_error': 'Could not load the page, check your connection', 'member_driver': 'Driver', 'app_footer': 'Drivers app',

      'driver_app': 'Driver App', 'login': 'Login', 'subtitle': 'Enter your details to continue',
      'email': 'Email', 'email_hint': 'Enter your email address', 'password': 'Password',
      'password_hint': 'Enter your password', 'empty_error': 'Please enter email and password',
      'no_url_error': 'Driver page URL not found', 'driver_data_error': 'Failed to fetch driver data',
      'login_failed': 'Login failed, please try again', 'home': 'Home', 'notifications': 'Notifications',
      'my_account': 'My Account', 'new_update': 'New Update', 'check_notifications': 'Check your notifications.',
      'view': 'View', 'clear_all': 'Clear All', 'deleted': 'Notification deleted', 'close': 'Close',
      'no_notifications': 'No Notifications', 'no_new_notifications': 'You have no new notifications!',
      'unknown_user': 'Unknown User', 'name': 'Name', 'phone': 'Phone Number', 'address': 'Address',
      'role': 'Role', 'driver': 'Driver', 'logout': 'Logout', 'logout_confirm': 'Are you sure you want to logout?',
      'cancel': 'Cancel', 'exit': 'Exit', 'driver_portal': 'Driver Portal',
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
      'company_code': 'کمپنی کوڈ', 'company_code_optional': 'کمپنی کوڈ (اختیاری)', 'company_code_hint': 'کمپنی کوڈ درج کریں', 'welcome_back': 'خوش آمدید، جاری رکھنے کے لیے تفصیلات درج کریں',
      'tagline': 'آپ کے سفر اور بکنگ ایک جگہ', 'my_trips': 'میرے سفر', 'quick_book': 'فوری بکنگ',
      'account_section': 'اکاؤنٹ', 'back_home': 'ہوم پیج پر واپس', 'retry': 'دوبارہ کوشش کریں',
      'load_error': 'صفحہ لوڈ نہیں ہو سکا', 'member_driver': 'ڈرائیور', 'app_footer': 'ڈرائیورز ایپ',

      'driver_app': 'ڈرائیور ایپ', 'login': 'لاگ ان', 'subtitle': 'جاری رکھنے کے لیے تفصیلات درج کریں',
      'email': 'ای میل', 'email_hint': 'ای میل درج کریں', 'password': 'پاس ورڈ', 'password_hint': 'پاس ورڈ درج کریں',
      'empty_error': 'ای میل اور پاس ورڈ درج کریں', 'no_url_error': 'یو آر ایل نہیں ملا', 'driver_data_error': 'ڈیٹا لانے میں ناکام',
      'login_failed': 'لاگ ان ناکام، دوبارہ کوشش کریں', 'home': 'ہوم', 'notifications': 'اطلاعات', 'my_account': 'اکاؤنٹ',
      'new_update': 'نئی اپ ڈیٹ', 'check_notifications': 'اطلاعات چیک کریں', 'view': 'دیکھیں', 'clear_all': 'سب صاف کریں',
      'deleted': 'حذف کر دی گئی', 'close': 'بند کریں', 'no_notifications': 'کوئی اطلاعات نہیں', 'no_new_notifications': 'کوئی نئی اطلاعات نہیں!',
      'unknown_user': 'نامعلوم صارف', 'name': 'نام', 'phone': 'فون نمبر', 'address': 'پتہ', 'role': 'کردار', 'driver': 'ڈرائیور',
      'logout': 'لاگ آؤٹ', 'logout_confirm': 'کیا آپ لاگ آؤٹ کرنا چاہتے ہیں؟', 'cancel': 'منسوخ کریں', 'exit': 'باہر نکلیں', 'driver_portal': 'ڈرائیور پورٹل',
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