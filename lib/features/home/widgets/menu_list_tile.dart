import 'package:flutter/material.dart';

import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/home/models/menu_data.dart';
import 'package:ipardasbor/features/home/widgets/count_badge.dart';
import 'package:ipardasbor/features/home/widgets/menu_icon_box.dart';

/// Satu baris menu gaya iOS: ikon solid, judul, keterangan, lalu [trailing]
/// (mis. Switch) atau tanda panah bila [onTap] diisi. Tidak punya kartu
/// sendiri: letakkan di dalam `InsetGroup`.
class MenuListTile extends StatelessWidget {
  const MenuListTile({
    super.key,
    required this.menu,
    this.onTap,
    this.badgeCount = 0,
    this.trailing,
    this.maxBarisKeterangan = 2,
  });

  final MenuData menu;

  /// Null = baris tidak bisa ditekan (mis. baris berisi Switch).
  final VoidCallback? onTap;

  /// Jumlah yang ditampilkan di pojok ikon. 0 = tidak ada badge.
  final int badgeCount;

  /// Pengganti tanda panah di ujung kanan (Switch, nilai terpilih, dsb).
  final Widget? trailing;

  final int maxBarisKeterangan;

  @override
  Widget build(BuildContext context) {
    final Widget? ujung =
        trailing ??
        (onTap == null
            ? null
            : const Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.textMuted,
                size: 22,
              ));

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                MenuIconBox(menu: menu, size: 30),
                if (badgeCount > 0)
                  Positioned(
                    top: -5,
                    right: -7,
                    child: IgnorePointer(child: CountBadge(count: badgeCount)),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    menu.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textColor(context),
                      fontSize: AppTheme.fontJudulKartu,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (menu.description.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      menu.description,
                      maxLines: maxBarisKeterangan,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: AppTheme.fontKeterangan,
                        height: 1.25,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (ujung != null) ...<Widget>[const SizedBox(width: 8), ujung],
          ],
        ),
      ),
    );
  }
}
