import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationModel {
  /// معرّف ثابت للإشعار. بنستخدمه كمفتاح في القائمة (Dismissible) وكمان
  /// عشان نعدّل/نحذف إشعار واحد بالذات من غير ما نعتمد على الـ index،
  /// لأن الـ index بيتغير لما نحذف أو نضيف.
  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final String? url;

  /// نوع الإشعار من بيانات FCM (trip_assigned / trip_cancelled / ...).
  /// اختياري: الإشعارات القديمة المتخزنة مش فيها الحقل ده.
  final String? type;
  bool isRead;

  NotificationModel({
    String? id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.url,
    this.type,
    this.isRead = false,
  }) : id = (id != null && id.trim().isNotEmpty) ? id : 'n${timestamp.microsecondsSinceEpoch}';

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'timestamp': timestamp.toIso8601String(),
    if (url != null) 'url': url,
    if (type != null) 'type': type,
    'isRead': isRead,
  };

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final ts = json['timestamp'] != null
        ? (DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now())
        : DateTime.now();
    return NotificationModel(
      id: json['id']?.toString(),
      title: json['title'] ?? 'بدون عنوان',
      body: json['body'] ?? '',
      timestamp: ts,
      url: json['url']?.toString(),
      type: json['type']?.toString(),
      isRead: json['isRead'] ?? false,
    );
  }

  /// نسخة معدّلة (بنستخدمها في "تراجع" بعد الحذف).
  NotificationModel copyWith({bool? isRead}) => NotificationModel(
    id: id,
    title: title,
    body: body,
    timestamp: timestamp,
    url: url,
    type: type,
    isRead: isRead ?? this.isRead,
  );
}

/// الإشعارات هنا جاية من Firebase (FCM) بس، ومتخزنة محلياً على الجهاز.
/// الترتيب جوه القايمة: الأقدم أولاً (الشاشة بتعرضها معكوسة: الأحدث فوق).
class NotificationProvider extends ChangeNotifier {
  List<NotificationModel> _notifications = [];

  /// اتطلب فتح صفحة الإشعارات (مثلاً لما السائق ضغط على إشعار من بره التطبيق).
  /// بيفضل true لحد ما MainScreen تستهلكه، فمش بيضيع لو التطبيق كان لسه بيفتح.
  bool _openRequested = false;

  /// [initial] و [autoLoad] موجودين عشان المعاينة/الاختبارات: نبدأ بقايمة جاهزة
  /// من غير ما نلمس SharedPreferences. الاستخدام العادي: `NotificationProvider()`.
  NotificationProvider({List<NotificationModel>? initial, bool autoLoad = true}) {
    if (initial != null && initial.isNotEmpty) {
      _notifications = [...initial]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    }
    if (autoLoad) loadFromPrefs(); // Load when app starts
  }

  List<NotificationModel> get notifications => _notifications;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  bool get isEmpty => _notifications.isEmpty;

  bool get openRequested => _openRequested;

  void requestOpen() {
    _openRequested = true;
    notifyListeners();
  }

  /// من غير notifyListeners عشان تتنده بأمان من جوه listener.
  void consumeOpenRequest() => _openRequested = false;

  NotificationModel? byId(String id) {
    for (final n in _notifications) {
      if (n.id == id) return n;
    }
    return null;
  }

  void addNotification({
    required String title,
    required String body,
    String? url,
    String? type,
    DateTime? at,
  }) {
    final normalizedUrl = url?.trim().isNotEmpty == true ? url!.trim() : null;
    final normalizedType = type?.trim().isNotEmpty == true ? type!.trim() : null;
    final now = at ?? DateTime.now();
    // نفس الإشعار ممكن يوصل من أكتر من مسار (onMessage + handler + tap) → نتجاهل التكرار.
    final isDuplicate = _notifications.any((n) =>
        n.title == title &&
        n.body == body &&
        n.url == normalizedUrl &&
        (!n.isRead || DateTime.now().difference(n.timestamp).inSeconds.abs() < 120));

    if (!isDuplicate) {
      _notifications.add(NotificationModel(
        title: title,
        body: body,
        timestamp: now,
        url: normalizedUrl,
        type: normalizedType,
      ));
      _saveToPrefs();
      notifyListeners();
    }
  }

  /// بيزامن اللي اتخزن في الخلفية (background handler) وبعدين يضيف الإشعار.
  Future<void> addFromFirebase({
    required String title,
    required String body,
    String? url,
    String? type,
  }) async {
    await loadFromPrefs();
    addNotification(title: title, body: body, url: url, type: type);
  }

  void markAsRead(int index) {
    if (index >= 0 && index < _notifications.length && !_notifications[index].isRead) {
      _notifications[index].isRead = true;
      _saveToPrefs();
      notifyListeners();
    }
  }

  void markAsUnread(int index) {
    if (index >= 0 && index < _notifications.length && _notifications[index].isRead) {
      _notifications[index].isRead = false;
      _saveToPrefs();
      notifyListeners();
    }
  }

  /// بيدوّر على الإشعار بالـ id ويعدّل حالته (أأمن من الـ index).
  void setRead(String id, bool read) {
    final i = _notifications.indexWhere((n) => n.id == id);
    if (i < 0 || _notifications[i].isRead == read) return;
    _notifications[i].isRead = read;
    _saveToPrefs();
    notifyListeners();
  }

  void markAllAsRead() {
    if (unreadCount == 0) return;
    for (final n in _notifications) {
      n.isRead = true;
    }
    _saveToPrefs();
    notifyListeners();
  }

  void removeNotification(int index) {
    if (index >= 0 && index < _notifications.length) {
      _notifications.removeAt(index);
      _saveToPrefs();
      notifyListeners();
    }
  }

  /// بيحذف بالـ id ويرجّع الإشعار اللي اتحذف ومكانه (عشان زرار "تراجع").
  ({NotificationModel item, int index})? removeById(String id) {
    final i = _notifications.indexWhere((n) => n.id == id);
    if (i < 0) return null;
    final item = _notifications.removeAt(i);
    _saveToPrefs();
    notifyListeners();
    return (item: item, index: i);
  }

  /// رجّع إشعار اتحذف (زرار "تراجع" في الـ SnackBar).
  void restore(NotificationModel item, int index) {
    if (_notifications.any((n) => n.id == item.id)) return;
    final at = index < 0 || index > _notifications.length ? _notifications.length : index;
    _notifications.insert(at, item);
    _saveToPrefs();
    notifyListeners();
  }

  void clearAll() {
    if (_notifications.isEmpty) return;
    _notifications.clear();
    _saveToPrefs();
    notifyListeners();
  }

  // --- LOCAL STORAGE LOGIC ---
  static const String _storageKey = 'saved_notifications';

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedData = jsonEncode(
      _notifications.map((n) => n.toJson()).toList(),
    );
    await prefs.setString(_storageKey, encodedData);
  }

  /// بيقرأ من الذاكرة المحلية ويدمج اللي اتضاف في الخلفية (التطبيق مقفول/في الخلفية).
  /// بيتنده عند الفتح وعند رجوع التطبيق للمقدمة.
  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // الـ background isolate بيكتب في نسخة تانية من الـ prefs
    final String? savedData = prefs.getString(_storageKey);
    if (savedData == null) return;

    try {
      final List<dynamic> decoded = jsonDecode(savedData);
      final fromDisk = [
        for (final item in decoded)
          if (item is Map) NotificationModel.fromJson(Map<String, dynamic>.from(item)),
      ];

      bool same(NotificationModel a, NotificationModel b) =>
          a.title == b.title && a.body == b.body && a.timestamp.isAtSameMomentAs(b.timestamp);

      var changed = false;
      for (final d in fromDisk) {
        if (!_notifications.any((m) => same(m, d))) {
          _notifications.add(d);
          changed = true;
        }
      }
      if (changed || _notifications.length > 1) {
        // الأقدم أولاً (الشاشة بتعكس الترتيب وتعرض الأحدث فوق)
        _notifications.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      }
      if (changed) notifyListeners();
    } catch (e) {
      debugPrint('❌ [NOTIF] load error: $e');
    }
  }
}
