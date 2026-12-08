// 3 kartu KPI Wisman: Total Wisman, Wisman YTD, Pintu Masuk Terbesar.
// (Kartu Pertumbuhan YoY sengaja tidak ada: di web juga dinonaktifkan.)

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/kumpulan_data/wisatawan_mancanegara/models/wisman_dashboard_data.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/dashboard/dashboard_parts.dart';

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

    return KpiGrid(
      children: <Widget>[
        GradientKpiCard(
          icon: Icons.groups_rounded,
          label: 'Total Wisman',
          value: s == null ? '—' : formatNumber(s.total),
          detail: 'Sesuai seluruh filter aktif',
          colors: AppTheme.kpiBiru,
        ),
        GradientKpiCard(
          icon: Icons.event_available_rounded,
          label: ytdLabel,
          value: s == null ? '—' : formatNumber(s.ytd),
          detail: ytdDetail,
          colors: AppTheme.kpiTeal,
        ),
        GradientKpiCard(
          icon: Icons.signpost_rounded,
          label: 'Pintu Masuk Terbesar',
          value: s == null ? '—' : (s.topGate ?? 'Tidak ada data'),
          detail: s == null
              ? '— kunjungan'
              : '${formatNumber(s.topGateTotal)} kunjungan',
          colors: AppTheme.kpiUngu,
          compactValue: true,
        ),
      ],
    );
  }
}
