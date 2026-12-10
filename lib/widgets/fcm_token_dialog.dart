import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// نافذة بتعرض FCM registration token بتاع الجهاز مع زرار نسخ.
///
/// كانت ظاهرة في صفحة «حسابي» واتشالت من هناك. مكانها دلوقتي «ديبج مود» بس،
/// لأن استخدامها الوحيد: تجربة إشعار من Firebase Console > Messaging > Test on device.
Future<void> showFcmTokenDialog(BuildContext context) async {
  String value;
  try {
    final t = await FirebaseMessaging.instance.getToken();
    value = (t == null || t.isEmpty) ? 'التوكن مش متاح دلوقتي' : t;
  } catch (e) {
    value = 'تعذر قراءة التوكن: $e';
  }
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF161E31),
      title: const Text('FCM token', style: TextStyle(color: Color(0xFFE6E9F2), fontSize: 16, fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(
        child: SelectableText(
          value,
          textDirection: TextDirection.ltr,
          style: const TextStyle(color: Color(0xFFE6E9F2), fontSize: 12, height: 1.4),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: value));
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('اتنسخ'), behavior: SnackBarBehavior.floating, duration: Duration(seconds: 2)),
            );
          },
          child: const Text('انسخ'),
        ),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق', style: TextStyle(color: Color(0xFF8A93A8)))),
      ],
    ),
  );
}
