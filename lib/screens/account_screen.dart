// foundation: مستوردة عشان String.characters (أول حرف من الاسم) اللي جوه foundation.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../utils/app_theme.dart';
import '../utils/app_config.dart';
import '../widgets/language_picker.dart';
import 'debug_log_screen.dart';
import 'login_screen.dart';

/// حسابي (Native) — بنفس تصميم الـ artifact.
class AccountScreen extends StatefulWidget {
  final VoidCallback? onGoHome;
  const AccountScreen({super.key, this.onGoHome});

  /// نفس الدالة القديمة (كانت static) عشان أي استدعاء خارجي يفضل شغال.
  static void confirmLogout(BuildContext context, AuthProvider auth, LanguageProvider langProv) =>
      _AccountScreenState.confirmLogout(context, auth, langProv);

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  VoidCallback? get onGoHome => widget.onGoHome;

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final langProv = Provider.of<LanguageProvider>(context);

    final userData = auth.userData ?? {};
    final driverData = auth.driverData ?? {};

    final String driverName = (userData['name'] ?? driverData['name'] ?? langProv.t('unknown_user')).toString();
    final String driverEmail = (userData['email'] ?? driverData['email'] ?? '').toString();
    final String driverPhone = (driverData['mobile'] ?? userData['phone'] ?? '—').toString();
    final String driverAddress = (driverData['address'] ?? '—').toString();
    final String initial = driverName.trim().isNotEmpty ? driverName.trim().characters.first : '؟';

    return Directionality(
      textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        color: AppTheme.darkBg,
        child: SingleChildScrollView(
          child: Column(
            children: [
              // ───── Header ─────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 70),
                decoration: const BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                ),
                child: Text(langProv.t('my_account'), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
              ),
              Transform.translate(
                offset: const Offset(0, -54),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ───── Profile card ─────
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, 6))],
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 96,
                              height: 96,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(shape: BoxShape.circle, color: AppTheme.primarySoft),
                              child: Text(initial, style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: AppTheme.primaryColor)),
                            ),
                            const SizedBox(height: 10),
                            Text(driverName, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(color: AppTheme.accentSoft, borderRadius: BorderRadius.circular(999)),
                              child: Text(langProv.t('member_driver'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFB23A0A))),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(child: _MiniStat(label: langProv.t('phone'), value: driverPhone, ltr: true)),
                                const SizedBox(width: 8),
                                Expanded(child: _MiniStat(label: langProv.t('email'), value: driverEmail.isNotEmpty ? driverEmail : '—', ltr: true)),
                              ],
                            ),
                            if (driverAddress != '—') ...[
                              const SizedBox(height: 8),
                              _MiniStat(label: langProv.t('address'), value: driverAddress),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                        child: Row(
                          children: [
                            Container(width: 40, height: 40, decoration: BoxDecoration(color: AppTheme.primarySoft, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.language, color: AppTheme.primaryColor, size: 20)),
                            const SizedBox(width: 12),
                            Expanded(child: Text(langProv.t('change_language'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary))),
                            const LanguagePicker(onLight: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(langProv.t('account_section'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            _ActionTile(
                              icon: Icons.home_outlined,
                              iconBg: AppTheme.primarySoft,
                              iconColor: AppTheme.primaryColor,
                              title: langProv.t('back_home'),
                              onTap: onGoHome,
                            ),
                            const Divider(height: 1, color: Color(0xFFEEF0F6)),
                            _ActionTile(
                              icon: Icons.logout_rounded,
                              iconBg: AppTheme.errorSoft,
                              iconColor: AppTheme.errorColor,
                              title: langProv.t('logout'),
                              titleColor: AppTheme.errorColor,
                              onTap: () => confirmLogout(context, auth, langProv),
                            ),
                          ],
                        ),
                      ),
                      if (AppConfig.showDebugTools) ...[
                        const SizedBox(height: 16),
                        Container(
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                          clipBehavior: Clip.antiAlias,
                          child: _ActionTile(
                            icon: Icons.terminal_rounded,
                            iconBg: const Color(0xFFE7EAF6),
                            iconColor: AppTheme.primaryColor,
                            title: langProv.t('debug_mode'),
                            onTap: () => DebugLogScreen.open(context),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void confirmLogout(BuildContext context, AuthProvider auth, LanguageProvider langProv) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: AppTheme.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(langProv.t('logout'), style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
          content: Text(langProv.t('logout_confirm'), style: const TextStyle(color: AppTheme.textSecondary)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(langProv.t('cancel'), style: const TextStyle(color: AppTheme.textSecondary))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              onPressed: () async {
                Navigator.pop(ctx);
                await auth.logout();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (context) => const LoginScreen()), (_) => false);
                }
              },
              child: Text(langProv.t('exit'), style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final bool ltr;
  const _MiniStat({required this.label, required this.value, this.ltr = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppTheme.darkBg, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          const SizedBox(height: 2),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, textDirection: ltr ? TextDirection.ltr : null, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final Color titleColor;
  final VoidCallback? onTap;
  const _ActionTile({required this.icon, required this.iconBg, required this.iconColor, required this.title, this.titleColor = AppTheme.textPrimary, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(width: 40, height: 40, decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: iconColor, size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: titleColor))),
              Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: AppTheme.hint, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
