import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../widgets/language_picker.dart';
import '../utils/app_theme.dart';
import 'main_screen.dart';
import '../widgets/hold_to_open_log.dart';
import '../services/api_service.dart';
import '../services/debug_log.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _companyCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;
  bool _obscure = true;
  bool _tried = false;

  @override
  void initState() {
    super.initState();
    _loadLastCompany();
  }

  Future<void> _loadLastCompany() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('company_code');
    if (code != null && mounted) _companyCtrl.text = code;
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendFcmToken(AuthProvider auth) async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await auth.updateFcmToken(token);
    } catch (e) {
      debugPrint('Error: $e');
    }
  }

  Future<void> _login(LanguageProvider langProv) async {
    setState(() => _tried = true);
    if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      _showSnack(langProv.t('empty_error'), langProv, isError: true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    // ── سطر في سجل الطلبات: الـ base الفعلي وهل فيه كود شركة ──
    final code = _companyCtrl.text.trim();
    DebugLog.instance.info(
      'LOGIN (شاشة الدخول): base=${ApiService.standaloneBaseUrl}'
      ' | company_code=${code.isEmpty ? '(فاضي — دخول بدون كود)' : code}'
      ' | البريد=${_emailCtrl.text.trim()}',
    );

    final loginRes = await auth.login(
      _emailCtrl.text.trim(),
      _passCtrl.text,
      langProv.currentLang,
      _companyCtrl.text.trim(),
    );

    if (loginRes['success']) {
      // الدخول نجح؛ جلب /me وإرسال FCM token مش بيمنعوا الدخول لو فشلوا
      await auth.fetchMe();
      await _sendFcmToken(auth);
      // جلسة ويب جديدة كل دخول: نمسح كوكيز قديمة عشان ما تبقاش جلسة حساب تاني.
      try { await WebViewCookieManager().clearCookies(); } catch (_) {}
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const MainScreen(),
          transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
        ),
      );
    } else {
      if (!mounted) return;
      setState(() => _isLoading = false);
      // رسالة واضحة بلغة المستخدم. التفاصيل الفنية (الرابط/الرد) في سجل الطلبات بس.
      final type = '${loginRes['error_type'] ?? 'server'}';
      final key = const {
        'invalid': 'err_invalid_data',
        'company': 'err_company_code',
        'network': 'err_network',
      }[type] ?? 'err_server';
      DebugLog.instance.info('LOGIN خطأ للمستخدم: type=$type | raw=${loginRes['message']}');
      _showSnack(langProv.t(key), langProv, isError: true);
    }
  }

  void _showSnack(String msg, LanguageProvider langProv, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr, style: const TextStyle(color: AppTheme.textPrimary)),
      backgroundColor: AppTheme.cardBg,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isError ? AppTheme.errorColor : AppTheme.primaryColor),
      ),
    ));
  }

  Widget _field({
    required String label,
    required TextEditingController ctrl,
    required String hint,
    required IconData icon,
    required bool hasError,
    TextInputType? keyboard,
    bool obscure = false,
    Widget? suffix,
    TextInputAction action = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
  }) {
    OutlineInputBorder b(Color c) => OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: 1.5));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: keyboard,
          obscureText: obscure,
          textDirection: TextDirection.ltr,
          textInputAction: action,
          onSubmitted: onSubmitted,
          autocorrect: false,
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15),
          decoration: AppTheme.inputDecoration(hint, icon).copyWith(
            suffixIcon: suffix,
            enabledBorder: b(hasError ? const Color(0xFFD92D20) : AppTheme.fieldBorder),
            border: b(hasError ? const Color(0xFFD92D20) : AppTheme.fieldBorder),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final langProv = Provider.of<LanguageProvider>(context);
    final isRtl = langProv.isRTL;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.light),
      child: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: AppTheme.darkBg,
          body: SingleChildScrollView(
            child: Stack(
              children: [
                // ───── Hero ─────
                SizedBox(
                  width: double.infinity,
                  height: 330,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        PositionedDirectional(top: -120, start: -90, child: Container(width: 260, height: 260, decoration: const BoxDecoration(shape: BoxShape.circle, color: AppTheme.heroAlt))),
                        PositionedDirectional(
                          bottom: -70,
                          end: -40,
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppTheme.accentBrand.withOpacity(0.9), width: 18)),
                          ),
                        ),
                        SafeArea(
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                                child: Align(alignment: AlignmentDirectional.centerEnd, child: _langButton(langProv)),
                              ),
                              const SizedBox(height: 14),
                              // ضغط مطوّل ٣ ثواني على اللوجو = سجل الطلبات
                              // (مهم هنا: لو الدخول فشل، المستخدم يقدر يشوف السبب ويبعته).
                              kDebugMode ? HoldToOpenLog(
                                child: Image.asset('assets/vantzia_logo_on_dark.png', width: 200, fit: BoxFit.contain),
                              ) : Image.asset('assets/vantzia_logo_on_dark.png', width: 200, fit: BoxFit.contain),
                              const SizedBox(height: 14),
                              Text(langProv.t('driver_portal'), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(langProv.t('tagline'), style: const TextStyle(color: Color(0xFFCDD2F0), fontSize: 14)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ───── Form sheet ─────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 286, 16, 24),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.10), blurRadius: 30, offset: const Offset(0, 10))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(langProv.t('login'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                            const SizedBox(height: 4),
                            Text(langProv.t('welcome_back'), style: const TextStyle(fontSize: 13.5, color: AppTheme.textSecondary)),
                            const SizedBox(height: 20),
                            _field(
                              label: langProv.t('company_code_optional'),
                              ctrl: _companyCtrl,
                              hint: langProv.t('company_code_hint'),
                              icon: Icons.business_rounded,
                              hasError: false,
                            ),
                            const SizedBox(height: 16),
                            _field(
                              label: langProv.t('email'),
                              ctrl: _emailCtrl,
                              hint: 'name@example.com',
                              icon: Icons.mail_outline_rounded,
                              keyboard: TextInputType.emailAddress,
                              hasError: _tried && _emailCtrl.text.trim().isEmpty,
                            ),
                            const SizedBox(height: 16),
                            _field(
                              label: langProv.t('password'),
                              ctrl: _passCtrl,
                              hint: langProv.t('password_hint'),
                              icon: Icons.lock_outline_rounded,
                              obscure: _obscure,
                              hasError: _tried && _passCtrl.text.isEmpty,
                              action: TextInputAction.done,
                              onSubmitted: (_) => _login(langProv),
                              suffix: IconButton(
                                icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppTheme.textSecondary, size: 20),
                                onPressed: () => setState(() => _obscure = !_obscure),
                              ),
                            ),
                            const SizedBox(height: 22),
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: DecoratedBox(
                                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: AppTheme.greenGlow),
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.primaryColor,
                                    disabledBackgroundColor: AppTheme.success,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  onPressed: _isLoading ? null : () => _login(langProv),
                                  child: _isLoading
                                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                                      : Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(langProv.t('login'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                                            const SizedBox(width: 10),
                                            Icon(isRtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: AppTheme.accentBrand)),
                          const SizedBox(width: 6),
                          Text(langProv.t('app_footer'), style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _langButton(LanguageProvider langProv) => const LanguagePicker();
}
