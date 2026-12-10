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

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller; late Animation<double> _fadeAnimation; late Animation<double> _scaleAnimation; late Animation<Offset> _slideAnimation;

  @override void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.light));
    Timer(const Duration(seconds: 4), _checkAuth);
  }

  @override void dispose() { _controller.dispose(); super.dispose(); }

  Future<void> _checkAuth() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.checkLoginStatus();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(transitionDuration: const Duration(milliseconds: 800), pageBuilder: (_, __, ___) => auth.isAuthenticated ? const MainScreen() : const LoginScreen(), transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child)));
  }

  @override Widget build(BuildContext context) {
    // السبلاش = الصورة الجاهزة (فيها اللوجو واللودينج)
    return Scaffold(
      backgroundColor: const Color(0xFF08163D),
      body: SizedBox.expand(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Image.asset('assets/vantzia_splash.jpg', fit: BoxFit.cover),
        ),
      ),
    );
  }
}
