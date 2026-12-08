// Seksi "Ikhtisar Okupansi Hotel Bintang": 4 grafik + tabel data + tombol
// salin. Padanan blok ok-card di dashboard/okupansi.blade.php:
//   1. Okupansi Bulanan             (garis per provinsi+tahun, skala 0-100%)
//   2. Tren Okupansi Tahunan        (garis, area terisi)
//   3. 10 Provinsi Okupansi Tertinggi (batang horizontal, biru)
//   4. 10 Provinsi Okupansi Terendah  (batang horizontal, kuning)

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/chart_table_card.dart';
import 'package:ipardasbor/shared/charts/monthly_series.dart';
import 'package:ipardasbor/shared/charts/rank_bars.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/series_line_chart.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/skeleton.dart' show ChartCardSkeleton;

import '../models/okupansi_dashboard_data.dart';

String _persen(double v) => formatPersen(v);

class OkupansiChartSection extends StatelessWidget {
  const OkupansiChartSection({
    super.key,
    required this.data,
    required this.loading,
  });

  /// null = belum ada data. Saat [loading] true tampil kerangka loading.
  final OkupansiDashboardData? data;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final Widget judul = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Ikhtisar Okupansi Hotel Bintang',
          style: TextStyle(
            color: AppTheme.textColor(context),
            fontSize: AppTheme.fontJudulHalaman,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Nilai merupakan persentase tingkat penghunian kamar.',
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

    final OkupansiDashboardData? d = data;
    final List<MonthlySeries> comparison =
        d?.comparison ?? const <MonthlySeries>[];
    final List<OkupansiPoint> annual = d?.annual ?? const <OkupansiPoint>[];
    final List<OkupansiPoint> ranking = d?.ranking ?? const <OkupansiPoint>[];
    final List<OkupansiPoint> bottom = d?.bottom ?? const <OkupansiPoint>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        judul,
        const SizedBox(height: 14),

        // 1. Okupansi bulanan
        ChartTableCard(
          title: 'Okupansi Bulanan',
          kosong: comparison.isEmpty,
          chart: (bool besar) => SeriesLineChart(
            labels: bulanSingkat,
            tooltipLabels: namaBulan,
            scale: ChartScale.persen100,
            height: besar ? 380 : 300,
            series: <LineSeriesData>[
              for (int i = 0; i < comparison.length; i++)
                LineSeriesData(
                  id: '${comparison[i].kunci}|$i',
                  label: comparison[i].label,
                  color: AppTheme.warnaGarisBagiRata(i, comparison.length),
                  values: comparison[i].values,
                ),
            ],
          ),
          headers: <String>['Provinsi', 'Tahun', ...bulanSingkat],
          // Lebar tetap + gulir mendatar: tabelnya 14 kolom.
          firstWidth: 150,
          columnWidths: <double>[52, ...List<double>.filled(12, 58)],
          rows: <List<String>>[
            for (final MonthlySeries r in comparison)
              <String>[
                r.provinsi,
                '${r.tahun}',
                for (final double? v in r.values) formatPersen(v),
              ],
          ],
        ),

        // 2. Tren tahunan
        const SizedBox(height: 14),
        ChartTableCard(
          title: 'Tren Okupansi Tahunan',
          kosong: annual.isEmpty,
          chart: (bool besar) => SeriesLineChart(
            labels: <String>[for (final OkupansiPoint p in annual) p.label],
            scale: ChartScale.persen,
            fill: true,
            showLegend: false,
            height: besar ? 340 : 260,
            series: <LineSeriesData>[
              LineSeriesData(
                label: 'Okupansi',
                color: AppTheme.chartBar,
                values: <double?>[
                  for (final OkupansiPoint p in annual) p.value,
                ],
              ),
            ],
          ),
          headers: const <String>['Tahun', 'Okupansi'],
          rows: <List<String>>[
            for (final OkupansiPoint p in annual)
              <String>[p.label, formatPersen(p.value)],
          ],
        ),

        // 3. Tertinggi
        const SizedBox(height: 14),
        _rankCard(
          '10 Provinsi Okupansi Tertinggi',
          ranking,
          AppTheme.chartBar,
          'Provinsi dengan tingkat penghunian kamar tertinggi.',
        ),

        // 4. Terendah
        const SizedBox(height: 14),
        _rankCard(
          '10 Provinsi Okupansi Terendah',
          bottom,
          AppTheme.amber,
          'Provinsi dengan tingkat penghunian kamar terendah.',
        ),
      ],
    );
  }

  Widget _rankCard(
    String title,
    List<OkupansiPoint> rows,
    Color color,
    String subtitle,
  ) {
    return ChartTableCard(
      title: title,
      kosong: rows.isEmpty,
      dataset: RankDataset.satuSeri(
        title: title,
        subtitle: subtitle,
        itemLabel: 'provinsi',
        itemHeader: 'Provinsi',
        valueHeader: 'Okupansi',
        labels: <String>[for (final OkupansiPoint p in rows) p.label],
        values: <double>[for (final OkupansiPoint p in rows) p.value],
        color: color,
        format: _persen,
        komposisi: false,
      ),
      chart: (bool besar) => RankBars(
        color: color,
        format: _persen,
        items: <RankBarItem>[
          for (final OkupansiPoint p in rows) RankBarItem(p.label, p.value),
        ],
      ),
      headers: const <String>['Provinsi', 'Okupansi'],
      rows: <List<String>>[
        for (final OkupansiPoint p in rows)
          <String>[p.label, formatPersen(p.value)],
      ],
    );
  }
}
