import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../screens/debug_log_screen.dart';

/// غطاء بيفتح شاشة "سجل الطلبات" لو المستخدم ضغط مطوّل على [child] (٣ ثواني).
/// متاح في debug builds فقط، ولا يفتح السجل في نسخ release.
class HoldToOpenLog extends StatefulWidget {
  const HoldToOpenLog({
    super.key,
    required this.child,
    this.hold = const Duration(seconds: 3),
  });

  final Widget child;
  final Duration hold;

  @override
  State<HoldToOpenLog> createState() => _HoldToOpenLogState();
}

class _HoldToOpenLogState extends State<HoldToOpenLog> {
  Timer? _timer;

  void _start() {
    _timer?.cancel();
    _timer = Timer(widget.hold, _open);
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void _open() {
    _timer = null;
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    DebugLogScreen.open(context);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return widget.child;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _start(),
      onPointerUp: (_) => _cancel(),
      onPointerCancel: (_) => _cancel(),
      child: widget.child,
    );
  }
}
