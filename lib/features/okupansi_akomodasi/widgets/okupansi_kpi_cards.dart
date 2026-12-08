// 4 kartu KPI Okupansi: Rata-rata Okupansi, Perubahan YoY, Provinsi
// Tertinggi, Bulan Puncak.

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/dashboard/dashboard_parts.dart';

import '../models/okupansi_dashboard_data.dart';

class OkupansiKpiCards extends StatelessWidget {
  const OkupansiKpiCards({super.key, required this.summary});

  /// null = belum ada data -> tampil "—".
  final OkupansiSummary? summary;

  @override
  Widget build(BuildContext context) {
    final OkupansiSummary? s = summary;

    final bool turun = s?.growthYoy != null && s!.growthYoy! < 0;
    final String info = s == null
        ? 'Dibanding tahun sebelumnya'
        : '${formatPersen(s.latestAverage)} vs ${formatPersen(s.previousAverage)} '
              '(${(s.changePoint ?? 0) > 0 ? '+' : ''}${formatPersen(s.changePoint)} poin)';

    final int? bulan = s?.peakMonth;

    return KpiGrid(
      children: <Widget>[
        GradientKpiCard(
          icon: Icons.percent_rounded,
          label: 'Rata-rata Okupansi',
          value: s == null ? '—' : formatPersen(s.average),
          detail: 'Sesuai filter aktif',
          colors: AppTheme.kpiBiru,
        ),
        GradientKpiCard(
          icon: Icons.trending_up_rounded,
          label: 'Perubahan YoY',
          value: s == null ? '—' : formatPertumbuhan(s.growthYoy),
          detail: info,
          colors: AppTheme.kpiTeal,
          negative: turun,
        ),
        GradientKpiCard(
          icon: Icons.emoji_events_rounded,
          label: 'Provinsi Tertinggi',
          value: s == null ? '—' : (s.topProvince ?? '—'),
          detail: s == null ? '—' : formatPersen(s.topValue),
          colors: AppTheme.kpiUngu,
          compactValue: true,
        ),
        GradientKpiCard(
          icon: Icons.event_rounded,
          label: 'Bulan Puncak',
          value: bulan == null || bulan < 1 || bulan > 12
              ? '—'
              : namaBulan[bulan - 1],
          detail: s == null ? '—' : formatPersen(s.peakValue),
          colors: AppTheme.kpiAmber,
        ),
      ],
    );
  }
}
