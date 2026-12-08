// Seksi "Ikhtisar Operasional": 6 grafik Wisman + tabel data + tombol salin
// + tampilan diperbesar. Padanan x-wisman-chart-card di web.

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/wisatawan_mancanegara/models/wisman_dashboard_data.dart';
import 'package:ipardasbor/shared/charts/chart_table_card.dart';
import 'package:ipardasbor/shared/charts/monthly_series.dart';
import 'package:ipardasbor/shared/charts/rank_bars.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/series_line_chart.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/skeleton.dart' show ChartCardSkeleton;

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
    final List<MonthlySeries> monthly = d?.monthly ?? const <MonthlySeries>[];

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
            (MonthlySeries s) => s.values.every((double? v) => v == null),
          ),
          chart: (bool besar) => SeriesLineChart(
            labels: bulanSingkat,
            tooltipLabels: namaBulan,
            height: besar ? 340 : 260,
            series: <LineSeriesData>[
              for (int i = 0; i < monthly.length; i++)
                LineSeriesData(
                  label: monthly[i].label,
                  color: AppTheme.warnaDeret(i),
                  values: monthly[i].values,
                ),
            ],
          ),
          headers: const <String>['Tahun', 'Bulan', 'Jumlah'],
          columnWidths: const <double>[80, 76],
          rows: <List<String>>[
            for (final MonthlySeries s in monthly)
              for (int i = 0; i < 12; i++)
                if (s.values[i] != null)
                  <String>[
                    '${s.tahun}',
                    namaBulan[i],
                    formatNumber(s.values[i]!.round()),
                  ],
          ],
        ),

        // 2-4. Perbandingan pintu darat / laut / udara
        const SizedBox(height: 14),
        _gateCard(
          'Perbandingan Pintu Darat',
          d?.gateLand ?? const <MonthlySeries>[],
        ),
        const SizedBox(height: 14),
        _gateCard(
          'Perbandingan Pintu Laut',
          d?.gateSea ?? const <MonthlySeries>[],
        ),
        const SizedBox(height: 14),
        _gateCard(
          'Perbandingan Pintu Udara',
          d?.gateAir ?? const <MonthlySeries>[],
        ),

        // 5-6. Peringkat (tetap, tidak ikut filter)
        const SizedBox(height: 14),
        _rankCard(
          'Peringkat',
          '10 Pintu Masuk Terbesar',
          d?.topGates ?? const <WismanRank>[],
          'pintu masuk',
        ),
        const SizedBox(height: 14),
        _rankCard(
          'Persebaran',
          '10 Provinsi/Lokasi Terbesar',
          d?.topProvinces ?? const <WismanRank>[],
          'provinsi/lokasi',
        ),
      ],
    );
  }

  Widget _gateCard(String title, List<MonthlySeries> rows) {
    return ChartTableCard(
      kicker: 'Tren Bulanan',
      title: title,
      kosong: rows.isEmpty,
      chart: (bool besar) => SeriesLineChart(
        labels: bulanSingkat,
        tooltipLabels: namaBulan,
        height: besar ? 340 : 260,
        series: <LineSeriesData>[
          for (int i = 0; i < rows.length; i++)
            LineSeriesData(
              id: '${rows[i].kunci}|$i',
              label: rows[i].label,
              color: AppTheme.warnaGarisBagiRata(i, rows.length),
              values: rows[i].values,
            ),
        ],
      ),
      headers: <String>['Provinsi/Lokasi', 'Tahun', ...bulanSingkat],
      // Lebar tetap + gulir mendatar: tabelnya 14 kolom.
      firstWidth: 150,
      columnWidths: <double>[52, ...List<double>.filled(12, 50)],
      rows: <List<String>>[
        for (final MonthlySeries r in rows)
          <String>[
            r.provinsi,
            '${r.tahun}',
            for (final double? v in r.values)
              v == null ? '—' : formatNumber(v.round()),
          ],
      ],
    );
  }

  Widget _rankCard(
    String kicker,
    String title,
    List<WismanRank> rows,
    String itemLabel,
  ) {
    return ChartTableCard(
      kicker: kicker,
      title: title,
      kosong: rows.isEmpty,
      note: 'Peringkat tetap seluruh data',
      dataset: RankDataset.satuSeri(
        title: title,
        subtitle: 'Peringkat tetap seluruh data.',
        itemLabel: itemLabel,
        itemHeader: 'Kategori',
        valueHeader: 'Jumlah',
        labels: <String>[for (final WismanRank r in rows) r.label],
        values: <double>[for (final WismanRank r in rows) r.total.toDouble()],
      ),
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
