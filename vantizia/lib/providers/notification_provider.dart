import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationModel {
  final String title;
  final String body;
  final DateTime timestamp;
  bool isRead;

  NotificationModel({
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'timestamp': timestamp.toIso8601String(),
    'isRead': isRead,
  };

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
    title: json['title'] ?? 'بدون عنوان',
    body: json['body'] ?? '',
    timestamp: json['timestamp'] != null
        ? DateTime.parse(json['timestamp'])
        : DateTime.now(),
    isRead: json['isRead'] ?? false,
  );
}

class NotificationProvider extends ChangeNotifier {
  List<NotificationModel> _notifications = [];

  NotificationProvider() {
    loadFromPrefs(); // Load when app starts
  }

  List<NotificationModel> get notifications => _notifications;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  void addNotification({required String title, required String body}) {
    bool isDuplicate = _notifications.any((n) =>
    n.title == title && n.body == body && !n.isRead);

    if (!isDuplicate) {
      _notifications.add(NotificationModel(
          title: title, body: body, timestamp: DateTime.now()
      ));
      _saveToPrefs();
      notifyListeners();
    }
  }

  void markAsRead(int index) {
    if (index >= 0 && index < _notifications.length) {
      _notifications[index].isRead = true;
      _saveToPrefs();
      notifyListeners();
    }
  }

  void removeNotification(int index) {
    if (index >= 0 && index < _notifications.length) {
      _notifications.removeAt(index);
      _saveToPrefs();
      notifyListeners();
    }
  }

  void clearAll() {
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

  // ✅ Made public so we can reload when app opens from background
  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedData = prefs.getString(_storageKey);

    if (savedData != null) {
      final List<dynamic> decodedData = jsonDecode(savedData);

      // Sort by newest first just in case
      var loaded = decodedData.map((item) => NotificationModel.fromJson(item)).toList();
      loaded.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      _notifications = loaded;
      notifyListeners();
    }
  }
}