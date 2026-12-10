import 'package:flutter/material.dart';
import 'app_config.dart';

/// تحويل اسم الأيقونة اللي راجع من السيرفر (icon) لـ IconData.
///
/// بيتقبل أشكال مختلفة: `home` / `home_rounded` / `home_outline` / `ic_home` /
/// `fa-home` / `mdi:calendar`. أي اسم مش معروف بيرجع أيقونة افتراضية بدل كراش،
/// ولو الـ icon نفسه رابط صورة (http أو /) بنرجّع null عشان الواجهة تعرض الصورة.
class MenuIcons {
  MenuIcons._();

  // A clear non-circle icon for menu entries that have no recognized icon or tab.
  static const IconData fallback = Icons.widgets_outlined;
  static const IconData fallbackActive = Icons.widgets_rounded;

  /// Fixed tab icons are independent of API-provided names.
  static const Map<AppTab, List<IconData>> _tabPairs = {
    AppTab.home: [Icons.home_outlined, Icons.home_rounded],
    AppTab.trips: [Icons.directions_car_outlined, Icons.directions_car_rounded],
    AppTab.quickBook: [Icons.add_circle_outline_rounded, Icons.add_circle_rounded],
    AppTab.notifications: [Icons.notifications_none_rounded, Icons.notifications_rounded],
    AppTab.account: [Icons.person_outline_rounded, Icons.person_rounded],
  };

  /// [غير نشط, نشط] لكل اسم.
  static const Map<String, List<IconData>> _table = {
    'home': [Icons.home_outlined, Icons.home_rounded],
    'dashboard': [Icons.dashboard_outlined, Icons.dashboard_rounded],
    'trips': [Icons.calendar_month_outlined, Icons.calendar_month_rounded],
    'calendar': [Icons.calendar_month_outlined, Icons.calendar_month_rounded],
    'calendar_month': [Icons.calendar_month_outlined, Icons.calendar_month_rounded],
    'event': [Icons.event_outlined, Icons.event_rounded],
    'schedule': [Icons.schedule_outlined, Icons.schedule_rounded],
    'bookings': [Icons.calendar_month_outlined, Icons.calendar_month_rounded],
    'quick_book': [Icons.add_rounded, Icons.add_rounded],
    'add': [Icons.add_rounded, Icons.add_rounded],
    'add_circle': [Icons.add_circle_outline_rounded, Icons.add_circle_rounded],
    'plus': [Icons.add_rounded, Icons.add_rounded],
    'notifications': [Icons.notifications_none_rounded, Icons.notifications_rounded],
    'notification': [Icons.notifications_none_rounded, Icons.notifications_rounded],
    'bell': [Icons.notifications_none_rounded, Icons.notifications_rounded],
    'alerts': [Icons.notifications_none_rounded, Icons.notifications_rounded],
    'account': [Icons.person_outline_rounded, Icons.person_rounded],
    'person': [Icons.person_outline_rounded, Icons.person_rounded],
    'profile': [Icons.person_outline_rounded, Icons.person_rounded],
    'user': [Icons.person_outline_rounded, Icons.person_rounded],
    'map': [Icons.map_outlined, Icons.map_rounded],
    'location': [Icons.location_on_outlined, Icons.location_on_rounded],
    'place': [Icons.location_on_outlined, Icons.location_on_rounded],
    'pin': [Icons.location_on_outlined, Icons.location_on_rounded],
    'car': [Icons.directions_car_outlined, Icons.directions_car_rounded],
    'taxi': [Icons.local_taxi_outlined, Icons.local_taxi_rounded],
    'vehicle': [Icons.directions_car_outlined, Icons.directions_car_rounded],
    'wallet': [Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded],
    'payments': [Icons.payments_outlined, Icons.payments_rounded],
    'money': [Icons.payments_outlined, Icons.payments_rounded],
    'cash': [Icons.payments_outlined, Icons.payments_rounded],
    'price': [Icons.price_change_outlined, Icons.price_change_rounded],
    'history': [Icons.history_rounded, Icons.history_rounded],
    'clock': [Icons.access_time_rounded, Icons.access_time_filled_rounded],
    'receipt': [Icons.receipt_long_outlined, Icons.receipt_long_rounded],
    'invoice': [Icons.receipt_long_outlined, Icons.receipt_long_rounded],
    'document': [Icons.description_outlined, Icons.description_rounded],
    'docs': [Icons.description_outlined, Icons.description_rounded],
    'support': [Icons.support_agent_outlined, Icons.support_agent_rounded],
    'help': [Icons.help_outline_rounded, Icons.help_rounded],
    'chat': [Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded],
    'message': [Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded],
    'settings': [Icons.settings_outlined, Icons.settings_rounded],
    'star': [Icons.star_border_rounded, Icons.star_rounded],
    'favorite': [Icons.favorite_border_rounded, Icons.favorite_rounded],
    'gift': [Icons.card_giftcard_outlined, Icons.card_giftcard_rounded],
    'promo': [Icons.local_offer_outlined, Icons.local_offer_rounded],
    'offer': [Icons.local_offer_outlined, Icons.local_offer_rounded],
    'search': [Icons.search_rounded, Icons.search_rounded],
    'menu': [Icons.menu_rounded, Icons.menu_rounded],
    'more': [Icons.more_horiz_rounded, Icons.more_horiz_rounded],
    'work': [Icons.work_outline_rounded, Icons.work_rounded],
    'lock': [Icons.lock_outline_rounded, Icons.lock_rounded],
    'logout': [Icons.logout_rounded, Icons.logout_rounded],
    'qr': [Icons.qr_code_scanner_rounded, Icons.qr_code_scanner_rounded],
    'chart': [Icons.bar_chart_rounded, Icons.bar_chart_rounded],
    'stats': [Icons.bar_chart_rounded, Icons.bar_chart_rounded],
    'report': [Icons.assessment_outlined, Icons.assessment_rounded],
    'card': [Icons.credit_card_outlined, Icons.credit_card_rounded],
    'group': [Icons.group_outlined, Icons.group_rounded],
    'users': [Icons.group_outlined, Icons.group_rounded],
    'flag': [Icons.flag_outlined, Icons.flag_rounded],
    'info': [Icons.info_outline_rounded, Icons.info_rounded],
  };

  /// هل قيمة الـ icon رابط صورة؟ (بتتعرض بـ Image.network)
  static bool isImageUrl(String? raw) {
    if (raw == null) return false;
    final s = raw.trim().toLowerCase();
    if (s.startsWith('http://') || s.startsWith('https://')) return true;
    return s.startsWith('/') && (s.endsWith('.png') || s.endsWith('.svg') || s.endsWith('.jpg') || s.endsWith('.webp'));
  }

  /// بيرجع [غير نشط, نشط]، أو null لو الـ icon رابط صورة.
  static List<IconData>? pair(String? raw, {AppTab? tab, String? label}) {
    if (isImageUrl(raw)) return _tabPairs[tab];
    final name = _normalize(raw);
    if (name.isNotEmpty) {
      final hit = _table[name];
      if (hit != null) return hit;
      // Try the first word (for example, calendar_today -> calendar).
      final byFirst = _table[name.split('_').first];
      if (byFirst != null) return byFirst;
    }
    // السيرفر ممكن يبعت من غير icon ومن غير key معروف: بنستدل من اسم التاب
    // العربي نفسه، عشان الأيقونات ما تبقاش كلها نفس الأيقونة العامة.
    final byLabel = tabFromLabel(label);
    if (byLabel != null) return _tabPairs[byLabel] ?? [fallback, fallbackActive];
    return _tabPairs[tab] ?? [fallback, fallbackActive];
  }

  /// بيطابق نص التاب العربي (أو الإنجليزي) على تاب معروف.
  static AppTab? tabFromLabel(String? label) {
    final s = (label ?? '').trim().toLowerCase();
    if (s.isEmpty) return null;
    bool has(List<String> words) => words.any(s.contains);
    if (has(['إشعار', 'اشعار', 'تنبيه', 'notif', 'alert'])) return AppTab.notifications;
    if (has(['حساب', 'بروفايل', 'ملفي', 'account', 'profile'])) return AppTab.account;
    if (has(['حجوزات', 'رحلة', 'رحلات', 'رحلتي', 'رحلاتي', 'طلبات', 'trips', 'bookings', 'orders'])) return AppTab.trips;
    if (has(['حجز سريع', 'احجز', 'احجزلي', 'حجز', 'quick', 'book now'])) return AppTab.quickBook;
    if (has(['رئيسي', 'الرئيسيه', 'البداية', 'البدايه', 'home', 'main'])) return AppTab.home;
    return null;
  }

  /// أيقونة واحدة (للـ side menu) أو null لو الـ icon رابط صورة.
  static IconData? single(String? raw, {AppTab? tab, String? label}) {
    final p = pair(raw, tab: tab, label: label);
    if (p == null) return null;
    return p[1];
  }

  static String _normalize(String? raw) {
    if (raw == null) return '';
    var s = raw.trim().toLowerCase();
    // fa-home / mdi:calendar / ic_home / ion-home
    s = s.replaceAll(RegExp(r'^(fa|fas|far|mdi|ic|ion|material)[\-:_]'), '');
    s = s.replaceAll(RegExp(r'[\s\-:]+'), '_');
    // home_rounded / home_outlined / home_outline / home_filled / home_border
    s = s.replaceAll(RegExp(r'_(rounded|outlined|outline|filled|border|sharp|two_tone)$'), '');
    return s;
  }
}
