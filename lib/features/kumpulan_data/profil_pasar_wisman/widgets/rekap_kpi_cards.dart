// 3 kartu KPI Profil Pasar Wisman: Total Kunjungan, Pasar Terbesar,
// Pintu Masuk Utama. (Kartu YoY tidak ada: di web juga tidak ditampilkan.)

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/kumpulan_data/profil_pasar_wisman/models/rekap_dashboard_data.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/dashboard/dashboard_parts.dart';

class RekapKpiCards extends StatelessWidget {
  const RekapKpiCards({super.key, required this.summary});

  /// null = belum ada data -> tampil "—".
  final RekapSummary? summary;

  @override
  Widget build(BuildContext context) {
    final RekapSummary? s = summary;

    return KpiGrid(
      children: <Widget>[
        GradientKpiCard(
          icon: Icons.groups_rounded,
          label: 'Total Kunjungan',
          value: s == null ? '—' : formatNumber(s.total),
          detail: 'Sesuai filter aktif',
          colors: AppTheme.kpiBiru,
        ),
        GradientKpiCard(
          icon: Icons.public_rounded,
          label: 'Pasar Terbesar',
          value: s == null ? '—' : (s.topNationality ?? '—'),
          detail: s == null
              ? '—'
              : '${formatNumber(s.topNationalityTotal)} kunjungan',
          colors: AppTheme.kpiTeal,
          compactValue: true,
        ),
        GradientKpiCard(
          icon: Icons.signpost_rounded,
          label: 'Pintu Masuk Utama',
          value: s == null ? '—' : (s.topPort ?? 'Belum dipetakan'),
          detail: s == null ? '—' : '${formatNumber(s.topPortTotal)} kunjungan',
          colors: AppTheme.kpiUngu,
          compactValue: true,
        ),
      ],
    );
  }
}
