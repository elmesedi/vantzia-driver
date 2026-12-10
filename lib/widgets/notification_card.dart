import 'package:flutter/material.dart';

import '../providers/language_provider.dart';
import '../providers/notification_provider.dart';
import '../utils/app_theme.dart';
import '../utils/arabic_time.dart';
import '../utils/notification_meta.dart';

/// كارت الإشعار الواحد في القايمة.
///
/// غير المقروء: خلفية بيضاء + برواز أزرق خفيف + ظل صغير + شريط أزرق على الجنب
/// + نقطة برتقالية جنب الوقت. المقروء: نفس الكارت بس باهت من غير شريط ولا نقطة.
class NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final LanguageProvider langProv;
  final VoidCallback onTap;

  const NotificationCard({
    super.key,
    required this.notification,
    required this.langProv,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final meta = NotificationMeta.of(notification.type);
    final unread = !notification.isRead;
    final iconColor = unread ? meta.color : AppTheme.hint;
    final iconBg = unread ? meta.softColor : const Color(0xFFF1F2F7);
    final hasLink = (notification.url ?? '').trim().isNotEmpty;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: unread ? AppTheme.primaryColor.withOpacity(0.20) : AppTheme.dividerColor,
              width: unread ? 1.2 : 1,
            ),
            boxShadow: unread
                ? [
                    BoxShadow(
                      color: AppTheme.primaryColor.withOpacity(0.07),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Stack(
            children: [
              if (unread)
                PositionedDirectional(
                  start: 0,
                  top: 16,
                  bottom: 16,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: const BorderRadiusDirectional.horizontal(end: Radius.circular(4)),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(unread ? 18 : 14, 14, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(meta.icon, size: 23, color: iconColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  notification.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    height: 1.35,
                                    fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                                    color: unread ? AppTheme.textPrimary : const Color(0xFF3A3F55),
                                  ),
                                ),
                              ),
                              if (unread) ...[
                                const SizedBox(width: 8),
                                Container(
                                  margin: const EdgeInsets.only(top: 5),
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(color: AppTheme.accent, shape: BoxShape.circle),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            notification.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.55,
                              color: unread ? AppTheme.textSecondary : AppTheme.hint,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Icon(Icons.schedule_rounded, size: 13, color: AppTheme.hint.withOpacity(0.9)),
                              const SizedBox(width: 4),
                              Text(
                                ArabicTime.relative(notification.timestamp),
                                style: const TextStyle(fontSize: 11.5, color: AppTheme.hint, fontWeight: FontWeight.w500),
                              ),
                              const SizedBox(width: 8),
                              Container(width: 3, height: 3, decoration: BoxDecoration(color: AppTheme.dividerColor, shape: BoxShape.circle)),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  langProv.t(meta.labelKey),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: unread ? meta.color : AppTheme.hint,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (hasLink)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentSoft,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.open_in_new_rounded, size: 11, color: AppTheme.accent),
                                      const SizedBox(width: 3),
                                      Text(
                                        langProv.t('has_link'),
                                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppTheme.accent),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Padding(
                      padding: EdgeInsets.only(top: 13),
                      child: Icon(Icons.chevron_left_rounded, size: 20, color: AppTheme.hint),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// الشاشة الفاضية: مفيش إشعارات خالص.
class NotificationEmptyState extends StatelessWidget {
  final LanguageProvider langProv;
  const NotificationEmptyState({super.key, required this.langProv});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 64),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 132,
              height: 132,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.primarySoft.withOpacity(0.55)),
                  ),
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: AppTheme.dividerColor),
                      boxShadow: [
                        BoxShadow(color: AppTheme.primaryColor.withOpacity(0.07), blurRadius: 18, offset: const Offset(0, 8)),
                      ],
                    ),
                    child: const Icon(Icons.notifications_none_rounded, size: 44, color: AppTheme.primaryColor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              langProv.t('no_notifications'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              langProv.t('empty_hint'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, height: 1.6, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
