// 3 kartu ringkasan (KPI) di bagian atas dashboard.
// Warna gradien disamakan dengan versi web.

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/kumpulan_data/industri_pariwisata/models/industri_dashboard_data.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/dashboard/dashboard_parts.dart';

class IndustriKpiCards extends StatelessWidget {
  const IndustriKpiCards({super.key, required this.kpi});

  /// null = data belum dimuat -> angka ditampilkan "—" (seperti di web).
  final IndustriKpi? kpi;

  @override
  Widget build(BuildContext context) {
    // Jika belum ada data, pakai nilai bawaan untuk judul & keterangan.
    final IndustriKpi data = kpi ?? const IndustriKpi();
    String angka(int value) => kpi == null ? '—' : formatNumber(value);

    return KpiGrid(
      children: <Widget>[
        GradientKpiCard(
          icon: Icons.apartment_rounded,
          label: 'Total Usaha',
          value: angka(data.totalUsaha),
          detail: 'Jumlah seluruh baris usaha sesuai filter',
          colors: AppTheme.kpiBiru,
        ),
        GradientKpiCard(
          icon: Icons.trending_up_rounded,
          label: data.usahaBaruLabel, // berubah mengikuti filter tahun
          value: angka(data.usahaBaru),
          detail: data.usahaBaruDetail,
          colors: AppTheme.kpiTeal,
        ),
        GradientKpiCard(
          icon: Icons.fingerprint_rounded,
          label: 'Total NIB',
          value: angka(data.totalNib),
          detail: 'Jumlah NIB unik, tanpa data ganda',
          colors: AppTheme.kpiUngu,
        ),
      ],
    );
  }
}
