// 3 kartu KPI Wisman: Total Wisman, Wisman YTD, Pintu Masuk Terbesar.
// (Kartu Pertumbuhan YoY sengaja tidak ada: di web juga dinonaktifkan.)

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/wisatawan_mancanegara/models/wisman_dashboard_data.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/skeleton.dart'
    show SkeletonShimmer, SkeletonBox;

class WismanKpiCards extends StatelessWidget {
  const WismanKpiCards({super.key, required this.summary});

  /// null = belum ada data -> tampil "—".
  final WismanSummary? summary;

  @override
  Widget build(BuildContext context) {
    final WismanSummary? s = summary;

    final String ytdLabel = s == null || s.ytdYear == 0
        ? 'Wisman YTD'
        : 'Wisman YTD ${s.ytdYear}';
    final String ytdDetail = s == null || s.ytdMonth < 1 || s.ytdMonth > 12
        ? 'Periode tahun berjalan'
        : 'Januari–${namaBulan[s.ytdMonth - 1]}';

    final List<Widget> cards = <Widget>[
      _KpiCard(
        icon: Icons.groups_rounded,
        label: 'Total Wisman',
        value: s == null ? '—' : formatNumber(s.total),
        detail: 'Sesuai seluruh filter aktif',
        colors: AppTheme.kpiBiru,
      ),
      _KpiCard(
        icon: Icons.event_available_rounded,
        label: ytdLabel,
        value: s == null ? '—' : formatNumber(s.ytd),
        detail: ytdDetail,
        colors: AppTheme.kpiTeal,
      ),
      _KpiCard(
        icon: Icons.signpost_rounded,
        label: 'Pintu Masuk Terbesar',
        value: s == null ? '—' : (s.topGate ?? 'Tidak ada data'),
        detail: s == null
            ? '— kunjungan'
            : '${formatNumber(s.topGateTotal)} kunjungan',
        colors: AppTheme.kpiUngu,
        compactValue: true,
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        if (c.maxWidth >= 700) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < cards.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }
        return Column(
          children: <Widget>[
            for (int i = 0; i < cards.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 12),
              cards[i],
            ],
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.colors,
    this.compactValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final List<Color> colors;

  /// true = teks nilai lebih kecil (untuk nama pintu yang panjang).
  final bool compactValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      constraints: const BoxConstraints(minHeight: 118),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: AppTheme.fontKeterangan,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  maxLines: compactValue ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compactValue ? 16 : 24,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.80),
                    fontSize: AppTheme.fontKeterangan,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kerangka loading 3 kartu KPI.
class WismanKpiSkeleton extends StatelessWidget {
  const WismanKpiSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: Column(
        children: <Widget>[
          for (int i = 0; i < 3; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 12),
            const SkeletonBox(height: 110, radius: 16),
          ],
        ],
      ),
    );
  }
}
