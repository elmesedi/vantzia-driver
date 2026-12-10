import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../providers/notification_provider.dart';
import '../utils/app_theme.dart';
import '../utils/arabic_time.dart';
import '../utils/notification_meta.dart';
import 'webview_screen.dart';

/// صفحة تفاصيل الإشعار (بدل الـ bottom sheet القديم).
///
/// بتاخد `notificationId` وبتقرأ الإشعار من الـ provider، عشان أي تعديل
/// (مقروء/غير مقروء، حذف) يظهر في القايمة على طول.
class NotificationDetailScreen extends StatelessWidget {
  final String notificationId;

  const NotificationDetailScreen({super.key, required this.notificationId});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<NotificationProvider>(context);
    final langProv = Provider.of<LanguageProvider>(context);
    final notification = provider.byId(notificationId);

    // الإشعار ممكن يكون اتحذف (مثلاً من تاب تاني) قبل ما الصفحة تتبني.
    if (notification == null) {
      return Directionality(
        textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: AppTheme.darkBg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: Text(langProv.t('notification_details')),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: AppTheme.dividerColor),
            ),
          ),
          body: Center(
            child: Text(langProv.t('deleted'), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
          ),
        ),
      );
    }

    final meta = NotificationMeta.of(notification.type);
    final url = (notification.url ?? '').trim();
    final hasLink = url.isNotEmpty;

    return Directionality(
      textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
            tooltip: langProv.t('back'),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(
            langProv.t('notification_details'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
          ),
          actions: [
            IconButton(
              tooltip: notification.isRead ? langProv.t('mark_as_unread') : langProv.t('mark_as_read'),
              icon: Icon(
                notification.isRead ? Icons.mark_email_unread_outlined : Icons.mark_email_read_outlined,
                color: AppTheme.primaryColor,
              ),
              onPressed: () => provider.setRead(notification.id, !notification.isRead),
            ),
            IconButton(
              tooltip: langProv.t('delete'),
              icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.errorColor),
              onPressed: () => _delete(context, provider, langProv, notification.id),
            ),
            const SizedBox(width: 4),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: AppTheme.dividerColor),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            // ───── كارت العنوان (جراديانت أزرق) ─────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppTheme.greenGradient,
                borderRadius: BorderRadius.circular(22),
                boxShadow: AppTheme.greenGlow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(meta.icon, color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              langProv.t(meta.labelKey),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withOpacity(0.75),
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              notification.title,
                              style: const TextStyle(
                                fontSize: 19,
                                height: 1.35,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(height: 1, color: Colors.white.withOpacity(0.14)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded, size: 14, color: Colors.white.withOpacity(0.75)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${ArabicTime.relative(notification.timestamp)} · ${ArabicTime.full(notification.timestamp)}',
                          style: TextStyle(fontSize: 11.5, height: 1.5, color: Colors.white.withOpacity(0.80)),
                        ),
                      ),
                      if (!notification.isRead)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.accent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            langProv.t('new_badge'),
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ───── نص الإشعار ─────
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.dividerColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 3,
                        height: 14,
                        decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(2)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        langProv.t('notification_body_label'),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.hint),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    notification.body,
                    style: const TextStyle(fontSize: 15.5, height: 1.85, color: AppTheme.textPrimary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ───── الرابط ─────
            if (hasLink)
              SizedBox(
                height: 54,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppTheme.greenGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppTheme.greenGlow,
                  ),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => _openLink(context, langProv, url),
                    icon: const Icon(Icons.open_in_browser_rounded, color: Colors.white, size: 20),
                    label: Text(
                      langProv.t('open_link'),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15.5),
                    ),
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.fieldBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.fieldBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 18, color: AppTheme.hint),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        langProv.t('no_link_note'),
                        style: const TextStyle(fontSize: 12.5, height: 1.55, color: AppTheme.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),

            // ───── حذف ─────
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorColor,
                  side: BorderSide(color: AppTheme.errorColor.withOpacity(0.35)),
                  backgroundColor: AppTheme.errorSoft,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => _delete(context, provider, langProv, notification.id),
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
                label: Text(
                  langProv.t('delete_notification'),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openLink(BuildContext context, LanguageProvider langProv, String url) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _NotificationLinkScreen(url: url, title: langProv.t('link_title')),
      ),
    );
  }

  void _delete(
    BuildContext context,
    NotificationProvider provider,
    LanguageProvider langProv,
    String id,
  ) {
    final removed = provider.removeById(id);
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop();
    if (removed == null) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(langProv.t('deleted'), style: const TextStyle(color: Colors.white)),
      backgroundColor: AppTheme.textPrimary,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      action: SnackBarAction(
        label: langProv.t('undo'),
        textColor: const Color(0xFF8FA0FF),
        onPressed: () => provider.restore(removed.item, removed.index),
      ),
    ));
  }
}

/// صفحة الرابط: بتفتح نفس الـ WebView اللي التطبيق بيستخدمه في التابات.
class _NotificationLinkScreen extends StatelessWidget {
  final String url;
  final String title;

  const _NotificationLinkScreen({required this.url, required this.title});

  @override
  Widget build(BuildContext context) {
    final langProv = Provider.of<LanguageProvider>(context);
    String host = url;
    try {
      final uri = Uri.parse(url);
      host = uri.host.isNotEmpty ? uri.host : url;
    } catch (_) {
      host = url;
    }

    return Directionality(
      textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: AppTheme.textPrimary),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              Text(
                host,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppTheme.hint),
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: AppTheme.dividerColor),
          ),
        ),
        body: WebTab(url: url),
      ),
    );
  }
}
