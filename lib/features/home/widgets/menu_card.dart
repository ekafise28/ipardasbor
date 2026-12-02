import 'package:flutter/material.dart';

import 'package:ipardasbor/app/app_theme.dart';
import '../models/menu_data.dart';
import 'count_badge.dart';
import 'menu_icon_box.dart';

class MenuCard extends StatelessWidget {
  const MenuCard({
    super.key,
    required this.menu,
    required this.onTap,
    this.badgeCount = 0,
  });

  final MenuData menu;
  final VoidCallback onTap;

  /// Jumlah yang ditampilkan di pojok ikon. 0 = tidak ada badge.
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: menu.description,
      triggerMode: TooltipTriggerMode.longPress,
      showDuration: const Duration(seconds: 3),
      preferBelow: true,
      textStyle: const TextStyle(
        color: Colors.white,
        fontSize: AppTheme.fontKeterangan,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(10),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  MenuIconBox(menu: menu, size: 48),
                  if (badgeCount > 0)
                    Positioned(
                      top: -5,
                      right: -7,
                      child: IgnorePointer(
                        child: CountBadge(count: badgeCount),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                menu.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: AppTheme.fontKeterangan,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
