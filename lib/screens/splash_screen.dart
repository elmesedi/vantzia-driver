import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'main_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // خلفية السبلاش بيضاء، فأيقونات شريط الحالة لازم تكون غامقة.
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ));
    Timer(const Duration(seconds: 4), _checkAuth);
  }

  Future<void> _checkAuth() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.checkLoginStatus();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(transitionDuration: const Duration(milliseconds: 800), pageBuilder: (_, __, ___) => auth.isAuthenticated ? const MainScreen() : const LoginScreen(), transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child)));
  }

  @override
  Widget build(BuildContext context) {
    // نفس شكل سبلاش النظام بالظبط (اللوجو في النص على أبيض) عشان الانتقال
    // من سبلاش الأندرويد لسبلاش فلاتر يبان كأنه شاشة واحدة، مش اتنين.
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: Image.asset('assets/vantzia_logo_on_light.png', fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
