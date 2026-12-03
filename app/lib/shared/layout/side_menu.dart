import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../localization/l10n.dart';
import '../../models/user.dart';
import '../../router/nav_items.dart';
import '../widgets/brand_logo.dart';

/// Navy side menu used on wide screens (extended with labels ≥ 1240px).
class SideMenu extends StatelessWidget {
  const SideMenu({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.extended,
    required this.onSelect,
    required this.user,
    this.badges = const {},
  });

  final List<NavItem> items;
  final int selectedIndex;
  final bool extended;
  final ValueChanged<int> onSelect;
  final User user;
  final Map<String, int> badges;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: extended ? 248 : 88,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [AppColors.navyDark, Color(0xFF06111F)]
              : const [AppColors.navy, AppColors.navyDark],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
              child: extended ? const BrandLogo(size: 44, onDark: true) : const BrandMark(size: 44),
            ),
            Container(height: 2, margin: const EdgeInsets.symmetric(horizontal: 16), color: AppColors.gold.withValues(alpha: .5)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                itemCount: items.length,
                itemBuilder: (context, i) => _SideItem(
                  item: items[i],
                  label: items[i].label(l),
                  selected: i == selectedIndex,
                  extended: extended,
                  badge: badges[items[i].path] ?? 0,
                  onTap: () => onSelect(i),
                ),
              ),
            ),
            if (extended)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user_outlined, color: AppColors.goldLight, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFFFFFFFF), fontWeight: FontWeight.w700),
                          ),
                          Text(
                            l.roleLabel(user.roleName, user.role?.label),
                            style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.item,
    required this.label,
    required this.selected,
    required this.extended,
    required this.badge,
    required this.onTap,
  });

  final NavItem item;
  final String label;
  final bool selected;
  final bool extended;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.goldLight : const Color(0xD9FFFFFF);
    final icon = Badge(
      isLabelVisible: badge > 0,
      label: Text('$badge'),
      child: Icon(selected ? item.selectedIcon : item.icon, color: color),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Tooltip(
        message: extended ? '' : label,
        child: Material(
          color: selected ? AppColors.gold.withValues(alpha: .18) : const Color(0x00000000),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: extended ? 14 : 0, vertical: 11),
              child: extended
                  ? Row(
                      children: [
                        icon,
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            label,
                            style: TextStyle(
                              color: color,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        icon,
                        const SizedBox(height: 4),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: color, fontSize: 11),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
