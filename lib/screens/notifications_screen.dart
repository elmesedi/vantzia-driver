import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../providers/notification_provider.dart';
import '../utils/app_theme.dart';
import '../utils/arabic_time.dart';
import '../widgets/notification_card.dart';
import 'notification_detail_screen.dart';

/// شاشة الإشعارات (Native).
///
/// التصميم: شريط أدوات (تحديد الكل كمقروء / مسح الكل) + فلتر (الكل / غير المقروء)
/// + قايمة مقسومة بعناوين أيام (اليوم / أمس / تاريخ) وكروت لكل إشعار.
/// الضغط على أي إشعار بيفتح صفحة تفاصيل كاملة (NotificationDetailScreen).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  /// فلتر القايمة: كل الإشعارات ولا غير المقروء بس.
  bool _onlyUnread = false;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<NotificationProvider>(context);
    final langProv = Provider.of<LanguageProvider>(context);

    final all = provider.notifications;
    final unread = provider.unreadCount;
    final visible = _onlyUnread ? all.where((n) => !n.isRead).toList() : all;
    // المخزن الأقدم أولاً، والقايمة بتعرض الأحدث فوق.
    final display = visible.reversed.toList();

    return Directionality(
      textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        body: Column(
          children: [
            // لو مفيش إشعارات خالص: منعرضش أدوات ولا فلاتر، الحالة الفاضية بس.
            if (all.isNotEmpty) ...[
              _Toolbar(
                langProv: langProv,
                unread: unread,
                total: all.length,
                onMarkAllRead: provider.markAllAsRead,
                onClearAll: () => _confirmClearAll(context, provider, langProv),
              ),
              _Filters(
                langProv: langProv,
                total: all.length,
                unread: unread,
                onlyUnread: _onlyUnread,
                onChanged: (v) => setState(() => _onlyUnread = v),
              ),
            ],
            Expanded(
              child: all.isEmpty
                  ? NotificationEmptyState(langProv: langProv)
                  : display.isEmpty
                      ? _NoUnread(langProv: langProv, onShowAll: () => setState(() => _onlyUnread = false))
                      : RefreshIndicator(
                          color: AppTheme.primaryColor,
                          onRefresh: provider.loadFromPrefs,
                          child: _buildList(context, provider, langProv, display),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    NotificationProvider provider,
    LanguageProvider langProv,
    List<NotificationModel> display,
  ) {
    // بنجهّز عناصر القايمة: عنوان يوم + كروت. عشان نستخدم ListView.builder.
    final entries = <Object>[];
    String? lastSection;
    for (final n in display) {
      final key = ArabicTime.sectionKey(n.timestamp);
      if (key != lastSection) {
        entries.add(ArabicTime.sectionTitle(n.timestamp));
        lastSection = key;
      }
      entries.add(n);
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        if (entry is String) return _SectionHeader(title: entry);
        final notification = entry as NotificationModel;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Dismissible(
            key: ValueKey(notification.id),
            direction: DismissDirection.endToStart,
            onDismissed: (_) => _delete(context, provider, langProv, notification.id),
            background: Container(
              alignment: AlignmentDirectional.centerEnd,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                color: AppTheme.errorColor,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
            ),
            child: NotificationCard(
              notification: notification,
              langProv: langProv,
              onTap: () => _open(context, provider, notification),
            ),
          ),
        );
      },
    );
  }

  void _open(BuildContext context, NotificationProvider provider, NotificationModel notification) {
    // أي إشعار بيتفتح بيبقى مقروء على طول.
    provider.setRead(notification.id, true);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => NotificationDetailScreen(notificationId: notification.id)),
    );
  }

  void _delete(BuildContext context, NotificationProvider provider, LanguageProvider langProv, String id) {
    final removed = provider.removeById(id);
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

  Future<void> _confirmClearAll(
    BuildContext context,
    NotificationProvider provider,
    LanguageProvider langProv,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: AppTheme.errorSoft, shape: BoxShape.circle),
                child: const Icon(Icons.delete_sweep_rounded, color: AppTheme.errorColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  langProv.t('clear_all_confirm'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                ),
              ),
            ],
          ),
          content: Text(
            langProv.t('clear_all_note'),
            style: const TextStyle(fontSize: 14, height: 1.6, color: AppTheme.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(langProv.t('cancel'), style: const TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(langProv.t('clear_all'), style: const TextStyle(color: AppTheme.errorColor, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
    if (ok == true) provider.clearAll();
  }
}

/// شريط الأدوات: عدد غير المقروء + زرار "تحديد الكل كمقروء" + زرار "مسح الكل".
class _Toolbar extends StatelessWidget {
  final LanguageProvider langProv;
  final int unread;
  final int total;
  final VoidCallback onMarkAllRead;
  final VoidCallback onClearAll;

  const _Toolbar({
    required this.langProv,
    required this.unread,
    required this.total,
    required this.onMarkAllRead,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final hasAny = total > 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: unread > 0 ? AppTheme.primarySoft : const Color(0xFFEDEFF5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: unread > 0 ? AppTheme.accent : AppTheme.hint,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  unread > 0 ? '$unread ${langProv.t('unread_count')}' : langProv.t('all_read'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: unread > 0 ? AppTheme.primaryColor : AppTheme.hint,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _ToolButton(
            icon: Icons.done_all_rounded,
            label: langProv.t('mark_all_read'),
            color: AppTheme.primaryColor,
            bg: AppTheme.primarySoft,
            enabled: unread > 0,
            onTap: onMarkAllRead,
          ),
          const SizedBox(width: 8),
          _ToolButton(
            icon: Icons.delete_sweep_rounded,
            label: langProv.t('clear_all'),
            color: AppTheme.errorColor,
            bg: AppTheme.errorSoft,
            enabled: hasAny,
            onTap: onClearAll,
          ),
        ],
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final bool enabled;
  final VoidCallback onTap;

  const _ToolButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// فلتر: الكل / غير المقروء، مع العدد.
class _Filters extends StatelessWidget {
  final LanguageProvider langProv;
  final int total;
  final int unread;
  final bool onlyUnread;
  final ValueChanged<bool> onChanged;

  const _Filters({
    required this.langProv,
    required this.total,
    required this.unread,
    required this.onlyUnread,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Row(
        children: [
          _Pill(
            label: langProv.t('filter_all'),
            count: total,
            selected: !onlyUnread,
            onTap: () => onChanged(false),
          ),
          const SizedBox(width: 8),
          _Pill(
            label: langProv.t('filter_unread'),
            count: unread,
            selected: onlyUnread,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _Pill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppTheme.textSecondary;
    return Material(
      color: selected ? AppTheme.primaryColor : Colors.white,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: selected ? AppTheme.primaryColor : AppTheme.dividerColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: fg)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? Colors.white.withOpacity(0.20) : const Color(0xFFEDEFF5),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppTheme.hint,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
          ),
          const SizedBox(width: 10),
          Expanded(child: Container(height: 1, color: AppTheme.dividerColor)),
        ],
      ),
    );
  }
}

/// فلتر "غير المقروء" وفيه صفر إشعارات.
class _NoUnread extends StatelessWidget {
  final LanguageProvider langProv;
  final VoidCallback onShowAll;

  const _NoUnread({required this.langProv, required this.onShowAll});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 64),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.success.withOpacity(0.10),
              ),
              child: const Icon(Icons.mark_email_read_outlined, size: 40, color: AppTheme.success),
            ),
            const SizedBox(height: 20),
            Text(
              langProv.t('no_unread'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              langProv.t('no_unread_hint'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, height: 1.6, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 18),
            TextButton(
              onPressed: onShowAll,
              child: Text(langProv.t('filter_all'), style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.primaryColor)),
            ),
          ],
        ),
      ),
    );
  }
}
