import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/notification_provider.dart';
import '../providers/language_provider.dart'; // 👇
import '../utils/app_theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override Widget build(BuildContext context) {
    final provider = Provider.of<NotificationProvider>(context);
    final langProv = Provider.of<LanguageProvider>(context); // 👇
    final notifications = provider.notifications;

    return Directionality(
      textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        appBar: AppBar(
          backgroundColor: AppTheme.darkBg, title: Text(langProv.t('notifications'), style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
          actions: [if (notifications.isNotEmpty) IconButton(icon: const Icon(Icons.delete_sweep_outlined, color: AppTheme.primaryColor), tooltip: langProv.t('clear_all'), onPressed: () => provider.clearAll())],
          bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(height: 1, color: AppTheme.dividerColor)),
        ),
        body: notifications.isEmpty
            ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(padding: const EdgeInsets.all(28), decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.cardBg, border: Border.all(color: AppTheme.dividerColor)), child: const Icon(Icons.notifications_none, size: 56, color: AppTheme.textSecondary)), const SizedBox(height: 20), Text(langProv.t('no_notifications'), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 18, fontWeight: FontWeight.w500)), const SizedBox(height: 8), Text(langProv.t('no_new_notifications'), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14))]))
            : ListView.builder(
          padding: const EdgeInsets.all(16), itemCount: notifications.length,
          itemBuilder: (context, index) {
            final reversedIndex = notifications.length - 1 - index;
            final notification = notifications[reversedIndex];
            return Dismissible(
              key: UniqueKey(), direction: DismissDirection.endToStart,
              onDismissed: (_) {
                provider.removeNotification(reversedIndex);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(langProv.t('deleted'), style: const TextStyle(color: AppTheme.textPrimary)), backgroundColor: AppTheme.cardBg, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
              },
              background: Container(alignment: langProv.isRTL ? Alignment.centerLeft : Alignment.centerRight, padding: const EdgeInsets.symmetric(horizontal: 20), margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: AppTheme.errorColor, borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.delete, color: Colors.white)),
              child: GestureDetector(
                onTap: () { if (!notification.isRead) provider.markAsRead(reversedIndex); _showMsg(context, notification, langProv); },
                child: AnimatedContainer(duration: const Duration(milliseconds: 300), margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: notification.isRead ? AppTheme.darkBg : AppTheme.cardBg, borderRadius: BorderRadius.circular(16), border: notification.isRead ? Border.all(color: AppTheme.dividerColor.withOpacity(0.4)) : Border.all(color: AppTheme.primaryColor, width: 1.5), boxShadow: notification.isRead ? [] : [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.12), blurRadius: 12, offset: const Offset(0, 4))]), child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14), leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: notification.isRead ? AppTheme.dividerColor.withOpacity(0.4) : AppTheme.primaryColor.withOpacity(0.15), shape: BoxShape.circle), child: Icon(Icons.notifications_active, color: notification.isRead ? AppTheme.textSecondary : AppTheme.primaryColor)), title: Text(notification.title, style: TextStyle(fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold, color: notification.isRead ? AppTheme.textSecondary : AppTheme.textPrimary, fontSize: 16)), subtitle: Padding(padding: const EdgeInsets.only(top: 6.0), child: Text(notification.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: notification.isRead ? AppTheme.textSecondary.withOpacity(0.7) : AppTheme.textSecondary))), trailing: notification.isRead ? const Icon(Icons.check_circle, color: AppTheme.textSecondary, size: 16) : const Icon(Icons.circle, color: AppTheme.primaryColor, size: 12))),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showMsg(BuildContext context, NotificationModel notification, LanguageProvider langProv) {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (context) => Directionality(textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr, child: Container(height: MediaQuery.of(context).size.height * 0.6, decoration: const BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24))), child: Column(children: [Container(margin: const EdgeInsets.symmetric(vertical: 14), width: 48, height: 4, decoration: BoxDecoration(color: AppTheme.dividerColor, borderRadius: BorderRadius.circular(10))), Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.15), shape: BoxShape.circle), child: const Icon(Icons.info_outline, color: AppTheme.primaryColor, size: 24)), const SizedBox(width: 12), Expanded(child: Text(notification.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)))]), const SizedBox(height: 20), const Divider(color: AppTheme.dividerColor), const SizedBox(height: 20), Text(notification.body, style: const TextStyle(fontSize: 17, height: 1.7, color: AppTheme.textSecondary)), const SizedBox(height: 40), SizedBox(width: double.infinity, height: 52, child: DecoratedBox(decoration: BoxDecoration(gradient: AppTheme.greenGradient, borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.greenGlow), child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), onPressed: () => Navigator.pop(context), child: Text(langProv.t('close'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)))))])))]))));
  }
}