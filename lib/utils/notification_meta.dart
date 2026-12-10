import 'package:flutter/material.dart';

import 'app_theme.dart';

/// نوع الإشعار جاي من حقل `type` اللي بيتبعت في بيانات FCM
/// (زي trip_assigned / trip_cancelled). لو الحقل مش موجود أو مش معروف
/// بنرجع للنوع العام، فالشكل بيفضل سليم مع أي إشعار.
enum NotificationKind { trip, cancelled, payment, reminder, general }

class NotificationMeta {
  final NotificationKind kind;
  final IconData icon;
  final Color color;
  final Color softColor;

  /// مفتاح الترجمة اللي بيوصف نوع الإشعار ("رحلة" / "إلغاء" / ...).
  final String labelKey;

  const NotificationMeta({
    required this.kind,
    required this.icon,
    required this.color,
    required this.softColor,
    required this.labelKey,
  });

  static const NotificationMeta trip = NotificationMeta(
    kind: NotificationKind.trip,
    labelKey: 'kind_trip',
    icon: Icons.directions_car_filled_rounded,
    color: AppTheme.primaryColor,
    softColor: AppTheme.primarySoft,
  );

  static const NotificationMeta cancelled = NotificationMeta(
    kind: NotificationKind.cancelled,
    labelKey: 'kind_cancelled',
    icon: Icons.event_busy_rounded,
    color: AppTheme.errorColor,
    softColor: AppTheme.errorSoft,
  );

  static const NotificationMeta payment = NotificationMeta(
    kind: NotificationKind.payment,
    labelKey: 'kind_payment',
    icon: Icons.payments_rounded,
    color: AppTheme.success,
    softColor: Color(0xFFE6F4EF),
  );

  static const NotificationMeta reminder = NotificationMeta(
    kind: NotificationKind.reminder,
    labelKey: 'kind_reminder',
    icon: Icons.alarm_rounded,
    color: AppTheme.accent,
    softColor: AppTheme.accentSoft,
  );

  static const NotificationMeta general = NotificationMeta(
    kind: NotificationKind.general,
    labelKey: 'kind_general',
    icon: Icons.notifications_rounded,
    color: AppTheme.primaryColor,
    softColor: AppTheme.primarySoft,
  );

  /// بيقرأ `type` الجاي من الـ backend ويطلع منه شكل الأيقونة.
  static NotificationMeta of(String? type) {
    final t = (type ?? '').toLowerCase().trim();
    if (t.isEmpty) return general;

    if (t.contains('cancel')) return cancelled;
    if (t.contains('trip') || t.contains('booking') || t.contains('order') || t.contains('ride')) {
      return trip;
    }
    if (t.contains('pay') || t.contains('invoice') || t.contains('wallet') || t.contains('settle')) {
      return payment;
    }
    if (t.contains('remind') || t.contains('schedule') || t.contains('due')) {
      return reminder;
    }
    return general;
  }
}
