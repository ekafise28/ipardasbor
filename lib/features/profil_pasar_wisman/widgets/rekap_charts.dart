// Seksi "Ikhtisar Wisman Rekap": 5 grafik + tabel data + tombol salin.
// Padanan blok wr-card di wisman_rekap.blade.php:
//   1. Total Kunjungan per Tahun   (garis, area terisi)
//   2. Perbandingan Bulanan Antar-Tahun (garis per tahun)
//   3. 10 Kewarganegaraan Terbesar (batang horizontal)
//   4. Komposisi Kewarganegaraan   (donat)
//   5. 10 Pintu Masuk Terbesar     (batang horizontal)

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/chart_table_card.dart';
import 'package:ipardasbor/shared/charts/dashboard_line_chart.dart';
import 'package:ipardasbor/shared/charts/donut_chart.dart';
import 'package:ipardasbor/shared/charts/rank_bars.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/skeleton.dart'
    show ChartCardSkeleton;

import '../models/rekap_dashboard_data.dart';

class RekapChartSection extends StatelessWidget {
  const RekapChartSection({
    super.key,
    required this.data,
    required this.loading,
  });

  /// null = belum ada data. Saat [loading] true tampil kerangka loading.
  final RekapDashboardData? data;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final Widget judul = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Ikhtisar Wisman Rekap',
          style: TextStyle(
            color: AppTheme.textColor(context),
            fontSize: AppTheme.fontJudulHalaman,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Data Rekap Wisatawan Mancanegara',
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: AppTheme.fontIsiKecil,
          ),
        ),
      ],
    );

    if (data == null && loading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          judul,
          const SizedBox(height: 14),
          const ChartCardSkeleton(),
        ],
      );
    }

    final RekapDashboardData? d = data;
    final List<RekapPoint> annual = d?.annual ?? const <RekapPoint>[];
    final List<RekapMonthlySeries> monthly =
        d?.monthly ?? const <RekapMonthlySeries>[];
    final List<RekapPoint> countries = d?.nationalities ?? const <RekapPoint>[];
    final List<RekapPoint> share = d?.marketShare ?? const <RekapPoint>[];
    final List<RekapPoint> ports = d?.ports ?? const <RekapPoint>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        judul,
        const SizedBox(height: 14),

        // 1. Tren historis
        ChartTableCard(
          kicker: 'Tren Historis',
          title: 'Total Kunjungan per Tahun',
          kosong: annual.isEmpty,
          chart: (bool besar) => DashboardLineChart(
            labels: <String>[for (final RekapPoint p in annual) p.label],
            height: besar ? 340 : 260,
            fill: true,
            showLegend: false,
            series: <LineSeriesData>[
              LineSeriesData.ints('Kunjungan', AppTheme.chartBar, <int?>[
                for (final RekapPoint p in annual) p.total,
              ]),
            ],
          ),
          headers: const <String>['Tahun', 'Jumlah'],
          rows: <List<String>>[
            for (final RekapPoint p in annual)
              <String>[p.label, formatNumber(p.total)],
          ],
        ),

        // 2. Tren bulanan antar-tahun
        const SizedBox(height: 14),
        ChartTableCard(
          kicker: 'Tren Bulanan',
          title: 'Perbandingan Bulanan Antar-Tahun',
          kosong: monthly.every(
            (RekapMonthlySeries s) => s.data.every((int? v) => v == null),
          ),
          chart: (bool besar) => DashboardLineChart(
            labels: bulanSingkat,
            height: besar ? 340 : 260,
            series: <LineSeriesData>[
              for (int i = 0; i < monthly.length; i++)
                LineSeriesData.ints(
                  '${monthly[i].tahun}',
                  AppTheme.warnaDeret(i),
                  monthly[i].data,
                ),
            ],
          ),
          headers: const <String>['Tahun', 'Bulan', 'Jumlah'],
          columnWidths: const <double>[80, 76],
          rows: <List<String>>[
            for (final RekapMonthlySeries s in monthly)
              for (int i = 0; i < 12; i++)
                if (s.data[i] != null)
                  <String>[
                    '${s.tahun}',
                    namaBulan[i],
                    formatNumber(s.data[i]!),
                  ],
          ],
        ),

        // 3. Peringkat pasar
        const SizedBox(height: 14),
        _rankCard('Peringkat Pasar', '10 Kewarganegaraan Terbesar', countries),

        // 4. Pangsa pasar
        const SizedBox(height: 14),
        ChartTableCard(
          kicker: 'Pangsa Pasar',
          title: 'Komposisi Kewarganegaraan',
          kosong: share.isEmpty || share.every((RekapPoint p) => p.total == 0),
          chart: (bool besar) => DonutChart(
            height: besar ? 300 : 250,
            labels: <String>[for (final RekapPoint p in share) p.label],
            values: <double>[for (final RekapPoint p in share) p.total.toDouble()],
          ),
          headers: const <String>['Negara', 'Jumlah'],
          rows: <List<String>>[
            for (final RekapPoint p in share)
              <String>[p.label, formatNumber(p.total)],
          ],
        ),

        // 5. Pintu kanonik
        const SizedBox(height: 14),
        _rankCard('Pintu Kanonik', '10 Pintu Masuk Terbesar', ports),
      ],
    );
  }

  Widget _rankCard(String kicker, String title, List<RekapPoint> rows) {
    return ChartTableCard(
      kicker: kicker,
      title: title,
      kosong: rows.isEmpty,
      chart: (bool besar) => RankBars(
        items: <RankBarItem>[
          for (final RekapPoint p in rows) RankBarItem(p.label, p.total.toDouble()),
        ],
      ),
      headers: const <String>['Kategori', 'Jumlah'],
      rows: <List<String>>[
        for (final RekapPoint p in rows)
          <String>[p.label, formatNumber(p.total)],
      ],
    );
  }
}