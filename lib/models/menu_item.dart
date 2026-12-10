import '../utils/app_config.dart';

/// عنصر واحد في المنيو (تاب سفلي + عنصر في الـ side menu).
///
/// الموديل ده نضيف (pure Dart) ومفيهوش أي حاجة من Flutter عشان يبقى قابل
/// للاختبار لوحده، ولإنه بيتخزن في SharedPreferences بعد ما يتقرأ من السيرفر.
class AppMenuItem {
  /// معرّف ثابت للعنصر جوه التطبيق. هو اللي بيمسك الـ state بتاع التاب
  /// (الـ WebView key، والتاب المفتوح، والتابات اللي اتزارت).
  final String id;

  /// الـ key الخام اللي راجع من السيرفر بعد التطبيع (key/slug/code...).
  final String key;

  /// الاسم اللي بيتعرض (من السيرفر بلغة التطبيق، أو fallback).
  final String label;

  /// رابط الويب لو العنصر بيتفتح في WebView.
  final String? url;

  /// route الـ Native لو العنصر راجع بـ route.
  final String? route;

  /// اسم الأيقونة زي ما راجع من السيرفر (icon) أو رابط صورة.
  final String? iconName;

  /// التاب المعروف اللي العنصر ده بيطابقه (لو فيه شاشة Native أو مسار افتراضي).
  final AppTab? tab;

  /// العنصر ياخد شكل زرار الحجز السريع (البرتقالي).
  final bool highlight;

  /// السيرفر قال صريح إن العنصر Native (`native: true` أو `type: "native"`).
  final bool forceNative;

  const AppMenuItem({
    required this.id,
    required this.key,
    required this.label,
    this.url,
    this.route,
    this.iconName,
    this.tab,
    this.highlight = false,
    this.forceNative = false,
  });

  bool get hasUrl => url != null && url!.trim().isNotEmpty;

  /// تاب Native معروف ليه شاشة Flutter فعلية (حسابي / الإشعارات).
  bool get isNativeTab {
    if (tab == null) return false;
    if (forceNative) return true;
    return AppConfig.isNative(tab!);
  }

  AppMenuItem copyWith({String? label, String? url, String? iconName}) => AppMenuItem(
        id: id,
        key: key,
        label: label ?? this.label,
        url: url ?? this.url,
        route: route,
        iconName: iconName ?? this.iconName,
        tab: tab,
        highlight: highlight,
        forceNative: forceNative,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'key': key,
        'label': label,
        if (url != null) 'url': url,
        if (route != null) 'route': route,
        if (iconName != null) 'icon': iconName,
        if (tab != null) 'tab': tab!.menuKey,
        if (highlight) 'highlight': true,
        if (forceNative) 'native': true,
      };

  /// بيقرأ العنصر من النسخة المخزّنة محلياً (نفس شكل toJson).
  /// متسامح مع أي حقل ناقص أو غلط: بيرجع null بدل ما يرمي exception.
  static AppMenuItem? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final m = Map<String, dynamic>.from(raw);
    final id = '${m['id'] ?? m['key'] ?? ''}'.trim();
    if (id.isEmpty) return null;
    final key = '${m['key'] ?? id}'.trim();
    final tabKey = '${m['tab'] ?? ''}'.trim();
    return AppMenuItem(
      id: id,
      key: key,
      label: '${m['label'] ?? ''}'.trim().isEmpty ? key : '${m['label']}'.trim(),
      url: _str(m['url']),
      route: _str(m['route']),
      iconName: _str(m['icon']),
      tab: AppTab.fromKey(tabKey) ?? AppTab.fromKey(key),
      highlight: m['highlight'] == true,
      forceNative: m['native'] == true,
    );
  }

  static List<AppMenuItem> listFromJson(dynamic raw) {
    if (raw is! List) return const [];
    final out = <AppMenuItem>[];
    for (final e in raw) {
      final item = fromJson(e);
      if (item != null) out.add(item);
    }
    return out;
  }

  static String? _str(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}
