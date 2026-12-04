import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';

class RankBarItem {
  const RankBarItem(this.label, this.value);

  final String label;
  final double value;
}

/// Peringkat batang horizontal satu warna. Panjang batang = nilai / nilai
/// terbesar di daftar. [format] mengubah nilai menjadi teks (default angka
/// bulat dengan titik ribuan).
class RankBars extends StatelessWidget {
  const RankBars({
    super.key,
    required this.items,
    this.color = AppTheme.chartBar,
    this.format,
  });

  final List<RankBarItem> items;
  final Color color;
  final String Function(double)? format;

  @override
  Widget build(BuildContext context) {
    final String Function(double) teks =
        format ?? (double v) => formatNumber(v.round());

    double maks = 0;
    for (final RankBarItem r in items) {
      if (r.value > maks) maks = r.value;
    }

    return Column(
      children: <Widget>[
        for (int i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '${i + 1}. ${items[i].label}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.textColor(context),
                          fontSize: AppTheme.fontKeterangan,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      teks(items[i].value),
                      style: TextStyle(
                        color: color,
                        fontSize: AppTheme.fontKeterangan,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Stack(
                    children: <Widget>[
                      Container(
                        height: 10,
                        color: AppTheme.surfaceMuted(context),
                      ),
                      FractionallySizedBox(
                        widthFactor: maks <= 0
                            ? 0
                            : (items[i].value / maks).clamp(0.0, 1.0),
                        child: Container(height: 10, color: color),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}