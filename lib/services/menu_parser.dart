import '../models/menu_item.dart';
import '../utils/app_config.dart';

/// Parser متسامح لرد GET /api/v1/driver/menu.
///
/// السيرفر مش مضمون شكله، فالـ parser بيجرّب كل الأشكال المعقولة:
///
/// 1) القايمة نفسها ممكن تكون في:
///    `items` / `data` / `menu` / `tabs` / `navigation` / `list` / `results` /
///    `sections` / `children`، أو تكون الـ response نفسه List، أو `data.menu`
///    جوه `data` (بينزل مستويات متداخلة).
/// 2) العنصر ممكن يكون فيه:
///    - key: `key` / `slug` / `code` / `menu_key` / `identifier` / `alias` / `id`
///    - label: `label` / `title` / `name` / `menu_title` / `text` / `display_name`
///      (وممكن يكون مترجم: `{ar: ..., en: ...}` أو `title_ar` / `title_en`)
///    - icon: `icon` / `icon_name` / `image`
///    - url: `url` / `link` / `href` / `path` / `webview_url` / `page_url`
///    - route: `route` / `screen` / `native_route` / `route_name`
/// 3) أي عنصر مخفي (`hidden: true` / `visible: false` / `enabled: false`) بيتشال.
/// 4) أي عنصر مالوش label ولا url ولا route ولا key بيتشال، وأي مجموعة
///    (`children` / `items`) من غير رابط بتتفك وتتحول لعناصر عادية.
///
/// الـ parser ما بيرميش exception في أي حالة: أي شكل مش مفهوم بيرجع قايمة فاضية،
/// وMainScreen بترجع للتابات الافتراضية.
class MenuParser {
  MenuParser._();

  static const List<String> _containerKeys = [
    'items',
    'data',
    'menu',
    'tabs',
    'navigation',
    'sections',
    'list',
    'results',
    'links',
    'children',
  ];

  static const List<String> _keyFields = ['key', 'slug', 'code', 'menu_key', 'menukey', 'identifier', 'alias', 'id'];

  static const List<String> _labelFields = ['label', 'title', 'name', 'menu_title', 'text', 'display_name', 'caption'];

  static const List<String> _urlFields = ['url', 'link', 'href', 'webview_url', 'page_url', 'target_url', 'path', 'endpoint'];

  static const List<String> _routeFields = ['route', 'screen', 'native_route', 'route_name', 'page'];

  static const List<String> _iconFields = ['icon', 'icon_name', 'iconname', 'image', 'icon_url'];

  /// بيحوّل أي رد من /driver/menu لقايمة عناصر جاهزة للعرض.
  /// [lang] بتتستخدم لاختيار الترجمة من الحقول المترجمة.
  /// [fallbackLabel] اختيارية: بترجع اسم بديل لو العنصر مش فيه label
  /// (بنتنده عليها بـ langProv.t عشان نستخدم ترجمة التطبيق).
  static List<AppMenuItem> parse(
    dynamic raw, {
    required String lang,
    String Function(String key)? fallbackLabel,
  }) {
    final nodes = _findItems(raw, 0);
    if (nodes == null || nodes.isEmpty) return const [];

    final out = <AppMenuItem>[];
    final usedIds = <String>{};
    _walk(nodes, lang: lang, fallbackLabel: fallbackLabel, usedIds: usedIds, out: out);
    return out;
  }

  // ───────────────────────── إيجاد القايمة ─────────────────────────

  static List<dynamic>? _findItems(dynamic node, int depth) {
    if (node == null || depth > 4) return null;

    if (node is List) return node;
    if (node is! Map) return null;

    for (final key in _containerKeys) {
      final v = node[key];
      if (v is List) return v;
      if (v is Map) {
        final r = _findItems(v, depth + 1);
        if (r != null && r.isNotEmpty) return r;
      }
    }

    // الرد ممكن يكون عنصر واحد مش قايمة.
    if (_looksLikeItem(node)) return <dynamic>[node];

    // آخر محاولة: أي List أو Map جوه الرد فيه عناصر.
    for (final e in node.entries) {
      final v = e.value;
      if (v is List && v.isNotEmpty) return v;
      if (v is Map) {
        final r = _findItems(v, depth + 1);
        if (r != null && r.isNotEmpty) return r;
      }
    }
    return null;
  }

  static bool _looksLikeItem(Map node) {
    final hasLabel = _labelFields.any((f) => _localized(node, f, '') != '');
    final hasTarget = _urlFields.any((f) => _localized(node, f, '') != '') ||
        _routeFields.any((f) => _localized(node, f, '') != '') ||
        _keyOf(node) != '';
    return hasLabel && hasTarget;
  }

  // ───────────────────────── بناء العناصر ─────────────────────────

  static void _walk(
    List<dynamic> nodes, {
    required String lang,
    required String Function(String key)? fallbackLabel,
    required Set<String> usedIds,
    required List<AppMenuItem> out,
  }) {
    for (final node in nodes) {
      if (node is! Map) continue;
      final m = node;

      if (_isHidden(m)) continue;

      final key = _keyOf(m);
      final label = _labelOf(m, lang);
      final url = _firstOf(m, _urlFields, lang);
      final route = _firstOf(m, _routeFields, lang);
      final knownTab = AppTab.fromKey(key) ?? AppTab.fromKey(route);

      // مجموعة (Section) من غير رابط: بنفكها ونكمّل عناصرها بنفس الترتيب.
      if (url == null && route == null && knownTab == null) {
        final nested = _nestedList(m);
        if (nested != null && nested.isNotEmpty) {
          _walk(nested, lang: lang, fallbackLabel: fallbackLabel, usedIds: usedIds, out: out);
          continue;
        }
      }

      // مفيش أي حاجة تفتحها (لا url ولا route ولا تاب معروف ولا key): مش تاب.
      if (url == null && route == null && knownTab == null && key.isEmpty) continue;

      final baseId = key.isNotEmpty ? key : (route ?? url ?? 'item_${out.length}');
      var id = baseId;
      var n = 2;
      while (usedIds.contains(id)) {
        id = '$baseId~${n++}';
      }
      usedIds.add(id);

      out.add(AppMenuItem(
        id: id,
        key: key.isEmpty ? id : key,
        label: label.isNotEmpty ? label : _fallbackText(key, route, url, fallbackLabel),
        url: url,
        route: route,
        iconName: _firstOf(m, _iconFields, lang),
        tab: knownTab,
        highlight: _isTrue(m['highlight']) || _isTrue(m['is_highlight']) || _isTrue(m['featured']),
        forceNative: _isTrue(m['native']) || _typeOf(m) == 'native',
      ));
    }
  }

  static List<dynamic>? _nestedList(Map m) {
    for (final key in _containerKeys) {
      final v = m[key];
      if (v is List) return v;
    }
    return null;
  }

  static bool _isHidden(Map m) {
    if (_isTrue(m['hidden'])) return true;
    for (final f in ['visible', 'enabled', 'show']) {
      final v = m[f];
      if (v == false || '${v ?? ''}'.toLowerCase() == 'false' || '${v ?? ''}'.trim() == '0') return true;
    }
    return false;
  }

  static String _typeOf(Map m) {
    final t = '${m['type'] ?? m['target'] ?? ''}'.trim().toLowerCase();
    return t;
  }

  static bool _isTrue(dynamic v) {
    if (v == true) return true;
    if (v is num) return v != 0;
    final s = '${v ?? ''}'.trim().toLowerCase();
    return s == 'true' || s == '1' || s == 'yes';
  }

  // ───────────────────────── الحقول ─────────────────────────

  static String _keyOf(Map m) {
    for (final f in _keyFields) {
      final v = m[f];
      if (v is String && v.trim().isNotEmpty) {
        final s = v.trim();
        // id رقمي مش مفتاح.
        if (f == 'id' && num.tryParse(s) != null) continue;
        return s;
      }
      if (v is num && f != 'id') return v.toString();
    }
    return '';
  }

  static String _labelOf(Map m, String lang) {
    for (final f in _labelFields) {
      final v = _localized(m, f, lang);
      if (v.isNotEmpty) return v;
    }
    // title/label جوه translations أو locales.
    for (final holder in ['translations', 'translation', 'locales', 'i18n']) {
      final h = m[holder];
      if (h is Map) {
        final v = _localized(h, 'title', lang);
        if (v.isNotEmpty) return v;
        final v2 = _localized(h, 'label', lang);
        if (v2.isNotEmpty) return v2;
        final v3 = _localized(h, 'name', lang);
        if (v3.isNotEmpty) return v3;
      }
    }
    return '';
  }

  /// بيقرأ حقل ممكن يكون String أو Map مترجم أو فيه لاحقة اللغة.
  static String _localized(Map m, String field, String lang) {
    final short = lang.trim().toLowerCase();
    final base = short.contains('-') || short.contains('_') ? short.split(RegExp(r'[-_]')).first : short;
    final candidates = <String>[
      field,
      if (short.isNotEmpty) '${field}_$short',
      if (base.isNotEmpty && base != short) '${field}_$base',
      '${field}_ar',
      '${field}_en',
    ];
    for (final c in candidates) {
      final v = _locValue(m[c], short, base);
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  static String _locValue(dynamic v, [String lang = '', String base = '']) {
    if (v == null) return '';
    if (v is String) return v.trim();
    if (v is num) return v.toString();
    if (v is Map) {
      // {ar: 'الرئيسية', en: 'Home'} → اللغة المطلوبة الأول
      final keys = <String>[
        if (lang.isNotEmpty) lang,
        if (base.isNotEmpty && base != lang) base,
        'ar',
        'en',
        'name',
        'value',
        'text',
        'label',
        'title',
      ];
      for (final k in keys) {
        final x = _locValue(v[k], lang, base);
        if (x.isNotEmpty) return x;
      }
      for (final e in v.entries) {
        final x = _locValue(e.value, lang, base);
        if (x.isNotEmpty) return x;
      }
    }
    if (v is List) {
      for (final e in v) {
        final x = _locValue(e, lang, base);
        if (x.isNotEmpty) return x;
      }
    }
    return '';
  }

  static String? _firstOf(Map m, List<String> fields, String lang) {
    for (final f in fields) {
      final v = _localized(m, f, lang);
      if (v.isNotEmpty) return v;
    }
    return null;
  }

  /// اسم بديل لما السيرفر يبعت عنصر من غير label:
  /// ترجمة التطبيق (fallbackLabel) → أو الـ key نفسه بشكل مقروء.
  static String _fallbackText(String key, String? route, String? url, String Function(String key)? fallbackLabel) {
    final k = key.isNotEmpty ? key : (route ?? '');
    if (k.isNotEmpty && fallbackLabel != null) {
      final t = fallbackLabel(k);
      if (t.isNotEmpty && t != k) return t;
    }
    if (k.isNotEmpty) return _prettify(k);
    if (url != null && url.isNotEmpty) {
      // آخر جزء من المسار: /driver/trips → trips
      final segs = url.split('/').where((s) => s.trim().isNotEmpty && !s.contains('?')).toList();
      if (segs.isNotEmpty) return _prettify(segs.last);
    }
    return '';
  }

  static String _prettify(String s) {
    final words = s.replaceAll(RegExp(r'[_\-]+'), ' ').trim();
    if (words.isEmpty) return '';
    return words[0].toUpperCase() + words.substring(1);
  }
}
