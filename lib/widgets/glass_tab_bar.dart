import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass.dart';
import 'sf_icon.dart';

/// `.tabbar` — the floating glass bottom bar: 文件 / 上传 / 我的.
class GlassTabBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final int badge;

  const GlassTabBar({super.key, required this.index, required this.onTap, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    const items = [
      (icon: 'list', label: '文件'),
      (icon: 'upload', label: '上传'),
      (icon: 'person', label: '我的'),
    ];
    return GlassPanel(
      radius: 24,
      blur: 13,
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < items.length; i++)
            _Tab(
              icon: items[i].icon,
              label: items[i].label,
              active: i == index,
              badge: i == 1 ? badge : 0,
              onTap: () => onTap(i),
            ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final String icon;
  final String label;
  final bool active;
  final int badge;
  final VoidCallback onTap;
  const _Tab({required this.icon, required this.label, required this.active, required this.badge, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final color = active ? AppColors.accent : t.dim;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                SfIcon(icon, size: 22, color: color),
                if (badge > 0)
                  Positioned(
                    right: -14,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        badge > 99 ? '99+' : '$badge',
                        style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700, height: 1.3),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 11, color: color, height: 1.2)),
          ],
        ),
      ),
    );
  }
}
