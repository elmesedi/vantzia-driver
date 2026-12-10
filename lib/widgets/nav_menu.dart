import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/menu_item.dart';
import '../providers/language_provider.dart';
import '../utils/app_config.dart';
import '../utils/app_theme.dart';
import '../utils/menu_icons.dart';

/// ودجتس التنقل اللي بتتبني من عناصر المنيو (GET /driver/menu):
///   • AppSideMenu   → القائمة الجانبية (Drawer)
///   • AppBottomMenu → التاب بار السفلي
/// الاتنين بياخدوا نفس القايمة بنفس الترتيب، فمفيش أي ترتيب ثابت جوه الكود.

/// تاب معروف زي "حجز سريع" بياخد شكل الزرار البرتقالي.
bool isHighlighted(AppMenuItem item) => item.highlight || item.tab == AppTab.quickBook;

/// البادج (عدد الإشعارات غير المقروءة) بيتحط على تاب الإشعارات بس.
int badgeFor(AppMenuItem item, int unread) => item.tab == AppTab.notifications ? unread : 0;

/// أيقونة التاب: أيقونة Material، أو صورة من السيرفر لو الـ icon رابط.
class TabIcon extends StatelessWidget {
  final IconData? icon;
  final String? iconUrl;
  final double size;
  final Color color;
  const TabIcon({super.key, this.icon, this.iconUrl, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    final url = iconUrl?.trim() ?? '';
    if (url.isNotEmpty) {
      return Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(icon ?? MenuIcons.fallback, size: size, color: color),
      );
    }
    return Icon(icon ?? MenuIcons.fallback, size: size, color: color);
  }
}

/// تاب مالوش رابط ومفيش له شاشة Native (عنصر من المنيو مش مفهوم).
class UnavailableTab extends StatelessWidget {
  final String label;
  const UnavailableTab({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final langProv = Provider.of<LanguageProvider>(context);
    return Container(
      color: AppTheme.darkBg,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.extension_off_rounded, size: 52, color: AppTheme.hint),
          const SizedBox(height: 16),
          if (label.isNotEmpty) ...[
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
          ],
          Text(langProv.t('menu_item_unavailable'), textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
        ],
      ),
    );
  }
}

// ───────────────────────── الـ Side Menu (Native) ─────────────────────────
class AppSideMenu extends StatelessWidget {
  final List<AppMenuItem> items;
  final String currentId;
  final int unread;
  final String name;
  final String? company;
  final String logoutLabel;
  final ValueChanged<String> onSelect;
  final VoidCallback onLogout;

  /// لو مش null: بيظهر عنصر "سجل الطلبات" في القايمة (debug builds).
  final VoidCallback? onDebugLog;
  final String debugLogLabel;
  const AppSideMenu({
    super.key,
    required this.items,
    required this.currentId,
    required this.unread,
    required this.name,
    required this.company,
    required this.logoutLabel,
    required this.onSelect,
    required this.onLogout,
    this.onDebugLog,
    this.debugLogLabel = 'سجل الطلبات',
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 300,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(),
      child: Column(
        children: [
          // ───── Header ─────
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 22, 20, 22),
            decoration: const BoxDecoration(color: AppTheme.primaryColor, borderRadius: BorderRadiusDirectional.only(bottomEnd: Radius.circular(28))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset('assets/vantzia_logo_on_dark.png', width: 190, fit: BoxFit.contain),
                const SizedBox(height: 16),
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                if (company != null && company!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(company!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFCDD2F0), fontSize: 13.5)),
                ],
              ],
            ),
          ),
          // ───── Items (نفس ترتيب رد المنيو) ─────
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
              children: [
                for (final item in items)
                  _SideMenuItem(
                    icon: MenuIcons.single(item.iconName, tab: item.tab, label: item.label),
                    iconUrl: item.tab == null && MenuIcons.isImageUrl(item.iconName) ? item.iconName : null,
                    label: item.label,
                    selected: currentId == item.id,
                    highlight: isHighlighted(item),
                    badge: badgeFor(item, unread),
                    onTap: () => onSelect(item.id),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.dividerColor),
          // عنصر سجل الطلبات (debug builds بس — من غير ADB).
          if (onDebugLog != null)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: _SideMenuItem(icon: Icons.receipt_long_rounded, label: debugLogLabel, selected: false, onTap: onDebugLog!),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: _SideMenuItem(icon: Icons.logout_rounded, label: logoutLabel, selected: false, danger: true, onTap: onLogout),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideMenuItem extends StatelessWidget {
  final IconData? icon;
  final String? iconUrl;
  final String label;
  final bool selected;
  final bool highlight; // زرار الحجز السريع (برتقالي)
  final bool danger;
  final int badge;
  final VoidCallback onTap;
  const _SideMenuItem({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.iconUrl,
    this.highlight = false,
    this.danger = false,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    final Color fg = danger
        ? AppTheme.errorColor
        : highlight
            ? const Color(0xFFC2410C)
            : selected
                ? AppTheme.primaryColor
                : AppTheme.textPrimary;
    final Color iconBg = danger
        ? AppTheme.errorSoft
        : highlight
            ? AppTheme.accent
            : selected
                ? Colors.white
                : AppTheme.primarySoft;
    final Color iconFg = highlight ? Colors.white : (danger ? AppTheme.errorColor : AppTheme.primaryColor);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: selected ? AppTheme.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
                  child: TabIcon(icon: icon, iconUrl: iconUrl, size: 22, color: iconFg),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: selected || highlight ? FontWeight.w700 : FontWeight.w600, color: fg))),
                if (badge > 0)
                  Container(
                    constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(999)),
                    child: Text(badge > 99 ? '99+' : '$badge', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── المنيو السفلي (Native) ─────────────────────────
class AppBottomMenu extends StatelessWidget {
  final List<AppMenuItem> items;
  final String currentId;
  final int unread;
  final ValueChanged<String> onSelect;
  const AppBottomMenu({super.key, required this.items, required this.currentId, required this.unread, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      for (final item in items)
        isHighlighted(item)
            ? _FabItem(
                label: item.label,
                // لو السيرفر مبعتش icon لزرار الحجز السريع، نستخدم علامة +
                icon: (item.iconName == null || item.iconName!.trim().isEmpty)
                    ? Icons.add_rounded
                    : MenuIcons.single(item.iconName, tab: item.tab, label: item.label),
                iconUrl: item.tab == null && MenuIcons.isImageUrl(item.iconName) ? item.iconName : null,
                onTap: () => onSelect(item.id),
              )
            : _NavItem(
                label: item.label,
                icon: (MenuIcons.pair(item.iconName, tab: item.tab, label: item.label) ?? const [MenuIcons.fallback, MenuIcons.fallbackActive])[currentId == item.id ? 1 : 0],
                iconUrl: item.tab == null && MenuIcons.isImageUrl(item.iconName) ? item.iconName : null,
                selected: currentId == item.id,
                badge: badgeFor(item, unread),
                onTap: () => onSelect(item.id),
              ),
    ];

    // لو السيرفر رجّع تابات أكتر من 5، بنخليها تتسحب أفقياً بدل ما تزنق.
    final scrollable = children.length > 5;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppTheme.dividerColor)),
        boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.06), blurRadius: 18, offset: const Offset(0, -6))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
          child: scrollable
              ? SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [for (final c in children) SizedBox(width: 74, child: c)],
                  ),
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [for (final c in children) Expanded(child: c)],
                ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final String? iconUrl;
  final bool selected;
  final int badge;
  final VoidCallback onTap;
  const _NavItem({required this.label, required this.icon, required this.selected, required this.badge, required this.onTap, this.iconUrl});

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.primaryColor : AppTheme.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 52,
                  height: 30,
                  decoration: BoxDecoration(color: selected ? AppTheme.primarySoft : Colors.transparent, borderRadius: BorderRadius.circular(999)),
                  child: Center(child: TabIcon(icon: icon, iconUrl: iconUrl, size: 22, color: color)),
                ),
                if (badge > 0)
                  PositionedDirectional(
                    top: -4,
                    start: 4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white, width: 2)),
                      child: Text(badge > 99 ? '99+' : '$badge', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700, height: 1.1)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: color)),
          ],
        ),
      ),
    );
  }
}

class _FabItem extends StatelessWidget {
  final String label;
  final IconData? icon;
  final String? iconUrl;
  final VoidCallback onTap;
  const _FabItem({required this.label, required this.onTap, this.icon, this.iconUrl});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 36,
              child: OverflowBox(
                maxHeight: 64,
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.accent,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [BoxShadow(color: AppTheme.accent.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6))],
                  ),
                  child: Center(child: TabIcon(icon: icon ?? Icons.add_rounded, iconUrl: iconUrl, size: 28, color: Colors.white)),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFC2410C))),
          ],
        ),
      ),
    );
  }
}
