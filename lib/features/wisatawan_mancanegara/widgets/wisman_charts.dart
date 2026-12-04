// Seksi "Ikhtisar Operasional": 6 grafik Wisman + tabel data + tombol salin
// + tampilan diperbesar. Padanan x-wisman-chart-card di web.

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/wisatawan_mancanegara/models/wisman_dashboard_data.dart';
import 'package:ipardasbor/shared/charts/rank_bars.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/charts/chart_table_card.dart' show ChartTableCard;
import 'package:ipardasbor/shared/charts/dashboard_line_chart.dart' show DashboardLineChart, LineSeriesData;
import 'package:ipardasbor/shared/widgets/skeleton.dart'
    show ChartCardSkeleton;

class WismanChartSection extends StatelessWidget {
  const WismanChartSection({
    super.key,
    required this.data,
    required this.loading,
  });

  /// null = belum ada data. Saat [loading] true tampil kerangka loading.
  final WismanDashboardData? data;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final Widget judul = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Ikhtisar Operasional',
          style: TextStyle(
            color: AppTheme.textColor(context),
            fontSize: AppTheme.fontJudulHalaman,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Perbandingan kunjungan bulanan menurut jenis pintu masuk, '
          'provinsi/lokasi, dan tahun.',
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

    final WismanDashboardData? d = data;
    final List<WismanMonthlySeries> monthly =
        d?.monthly ?? const <WismanMonthlySeries>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        judul,
        const SizedBox(height: 14),

        // 1. Perbandingan kunjungan antar-tahun
        ChartTableCard(
          kicker: 'Tren Bulanan',
          title: 'Perbandingan Kunjungan Antar-Tahun',
          kosong: monthly.every(
            (WismanMonthlySeries s) => s.data.every((int? v) => v == null),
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
            for (final WismanMonthlySeries s in monthly)
              for (int i = 0; i < 12; i++)
                if (s.data[i] != null)
                  <String>[
                    '${s.tahun}',
                    namaBulan[i],
                    formatNumber(s.data[i]!),
                  ],
          ],
        ),

        // 2-4. Perbandingan pintu darat / laut / udara
        const SizedBox(height: 14),
        _gateCard(
          'Perbandingan Pintu Darat',
          d?.gateLand ?? const <WismanGateSeries>[],
        ),
        const SizedBox(height: 14),
        _gateCard(
          'Perbandingan Pintu Laut',
          d?.gateSea ?? const <WismanGateSeries>[],
        ),
        const SizedBox(height: 14),
        _gateCard(
          'Perbandingan Pintu Udara',
          d?.gateAir ?? const <WismanGateSeries>[],
        ),

        // 5-6. Peringkat (tetap, tidak ikut filter)
        const SizedBox(height: 14),
        _rankCard(
          'Peringkat',
          '10 Pintu Masuk Terbesar',
          d?.topGates ?? const <WismanRank>[],
        ),
        const SizedBox(height: 14),
        _rankCard(
          'Persebaran',
          '10 Provinsi/Lokasi Terbesar',
          d?.topProvinces ?? const <WismanRank>[],
        ),
      ],
    );
  }

  Widget _gateCard(String title, List<WismanGateSeries> rows) {
    return ChartTableCard(
      kicker: 'Tren Bulanan',
      title: title,
      kosong: rows.isEmpty,
      chart: (bool besar) => DashboardLineChart(
        labels: bulanSingkat,
        height: besar ? 340 : 260,
        series: <LineSeriesData>[
          for (int i = 0; i < rows.length; i++)
            LineSeriesData.ints(
              rows[i].label,
              AppTheme.warnaGarisBagiRata(i, rows.length),
              rows[i].months,
            ),
        ],
      ),
      headers: <String>['Provinsi/Lokasi', 'Tahun', ...bulanSingkat],
      // Lebar tetap + gulir mendatar: tabelnya 14 kolom.
      firstWidth: 150,
      columnWidths: <double>[52, ...List<double>.filled(12, 50)],
      rows: <List<String>>[
        for (final WismanGateSeries r in rows)
          <String>[
            r.province,
            '${r.year}',
            for (final int? v in r.months) v == null ? '—' : formatNumber(v),
          ],
      ],
    );
  }

  Widget _rankCard(String kicker, String title, List<WismanRank> rows) {
    return ChartTableCard(
      kicker: kicker,
      title: title,
      kosong: rows.isEmpty,
      note: 'Peringkat tetap seluruh data',
      chart: (bool besar) => RankBars(
        items: <RankBarItem>[
          for (final WismanRank r in rows)
            RankBarItem(r.label, r.total.toDouble()),
        ],
      ),
      headers: const <String>['Kategori', 'Jumlah'],
      rows: <List<String>>[
        for (final WismanRank r in rows)
          <String>[r.label, formatNumber(r.total)],
      ],
    );
  }
}