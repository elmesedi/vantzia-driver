import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../utils/app_theme.dart';

/// اختيار اللغة (العربية / English / اردو). مستخدم في شاشة الدخول وشاشة حسابي.
class LanguagePicker extends StatelessWidget {
  /// true = على خلفية فاتحة (حسابي)، false = على الهيرو الغامق (الدخول).
  final bool onLight;
  const LanguagePicker({super.key, this.onLight = false});

  static const names = {'ar': 'العربية', 'en': 'English', 'ur': 'اردو'};

  @override
  Widget build(BuildContext context) {
    final langProv = Provider.of<LanguageProvider>(context);
    final fg = onLight ? AppTheme.primaryColor : Colors.white;
    return PopupMenuButton<String>(
      onSelected: (v) => langProv.setLanguage(v),
      itemBuilder: (_) => [
        for (final e in names.entries)
          PopupMenuItem(
            value: e.key,
            child: Row(children: [
              Icon(e.key == langProv.currentLang ? Icons.check_circle : Icons.circle_outlined, size: 18),
              const SizedBox(width: 8),
              Text(e.value),
            ]),
          ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: onLight ? AppTheme.primarySoft : AppTheme.heroAlt,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: onLight ? AppTheme.primarySoft : const Color(0xFF4A55B0)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.language, color: fg, size: 18),
          const SizedBox(width: 8),
          Text(names[langProv.currentLang] ?? 'English', style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}
