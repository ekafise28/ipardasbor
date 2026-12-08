// Seksi "Ikhtisar Strategis": 4 grafik + tabel data + tombol salin + perbesar.
// Padanan blok chart-wrap, chart-data-panel, dan modal detail di
// resources/views/dashboard/pariwisata/index.blade.php.

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/industri_pariwisata/models/industri_dashboard_data.dart';
import 'package:ipardasbor/shared/charts/chart_table_card.dart';
import 'package:ipardasbor/shared/charts/donut_chart.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/rank_options.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/skeleton.dart' show ChartCardSkeleton;

// ======================================================================
// Judul seksi (dipakai juga oleh tabel peringkat)
// ======================================================================

class IndustriSectionTitle extends StatelessWidget {
  const IndustriSectionTitle({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: TextStyle(
            color: AppTheme.textColor(context),
            fontSize: AppTheme.fontJudulHalaman,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: AppTheme.fontIsiKecil,
          ),
        ),
      ],
    );
  }
}

// ======================================================================
// Seksi 4 grafik
// ======================================================================

class IndustriChartSection extends StatelessWidget {
  const IndustriChartSection({
    super.key,
    required this.data,
    required this.loading,
  });

  /// null = belum ada data. Saat [loading] true tampil skeleton, selain itu
  /// kartu tampil kosong ("Tidak ada data untuk filter ini.").
  final IndustriDashboardData? data;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    const Widget judul = IndustriSectionTitle(
      title: 'Ikhtisar Strategis',
      subtitle: 'Visualisasi utama kondisi usaha pariwisata.',
    );

    if (data == null && loading) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[judul, SizedBox(height: 14), ChartCardSkeleton()],
      );
    }

    final IndustriDashboardData? d = data;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        judul,
        const SizedBox(height: 14),
        IndustriChartCard(
          kicker: 'Tren Tahunan',
          title: 'Perkembangan Total Usaha',
          tableTitle: 'Data Perkembangan Usaha',
          labelHeader: 'Tahun',
          data: d?.tahun,
          bar: true,
        ),
        const SizedBox(height: 14),
        IndustriChartCard(
          kicker: 'Komposisi',
          title: 'Skala Usaha',
          tableTitle: 'Data Skala Usaha',
          labelHeader: 'Skala Usaha',
          data: d?.skala,
        ),
        const SizedBox(height: 14),
        IndustriChartCard(
          kicker: 'Profil Risiko',
          title: 'Tingkat Risiko Proyek',
          tableTitle: 'Data Tingkat Risiko',
          labelHeader: 'Tingkat Risiko',
          data: d?.risiko,
        ),
        const SizedBox(height: 14),
        IndustriChartCard(
          kicker: 'Investasi',
          title: 'Status Penanaman Modal',
          tableTitle: 'Data Penanaman Modal',
          labelHeader: 'Status Modal',
          data: d?.modal,
        ),
      ],
    );
  }
}

// ======================================================================
// Satu kartu grafik
// ======================================================================

class IndustriChartCard extends StatelessWidget {
  const IndustriChartCard({
    super.key,
    required this.kicker,
    required this.title,
    required this.tableTitle,
    required this.labelHeader,
    required this.data,
    this.bar = false,
  });

  final String kicker;
  final String title;
  final String tableTitle;
  final String labelHeader;
  final IndustriChartData? data;

  /// true = grafik batang (Tahun), false = donat.
  final bool bar;

  @override
  Widget build(BuildContext context) {
    final IndustriChartData? d = data;
    final bool kosong = d == null || d.isEmpty || (!bar && d.total == 0);
    final List<String> labels = d?.labels ?? const <String>[];
    final List<int> values = d?.values ?? const <int>[];
    int nilai(int i) => i < values.length ? values[i] : 0;

    return ChartTableCard(
      kicker: kicker,
      title: title,
      tableTitle: tableTitle,
      note: 'Sesuai grafik dan filter aktif',
      kosong: kosong,
      dataset: RankDataset.satuSeri(
        title: title,
        subtitle: 'Sesuai grafik dan filter aktif.',
        itemLabel: bar ? 'tahun' : 'kategori',
        itemHeader: labelHeader,
        valueHeader: 'Jumlah Usaha',
        labels: labels,
        values: <double>[for (final int v in values) v.toDouble()],
        // Tahun harus urut kronologis, bukan menurut nilai.
        shapeAwal: bar ? RankChartShape.vertikal : RankChartShape.donat,
        sortAwal: bar ? RankSort.az : RankSort.terbesar,
      ),
      chart: (bool besar) => bar
          ? SizedBox(
              height: besar ? 340 : 260,
              child: _BarView(data: d!),
            )
          : DonutChart(
              height: besar ? 300 : 210,
              labels: d!.labels,
              values: <double>[for (final int v in d.values) v.toDouble()],
            ),
      headers: <String>[labelHeader, 'Jumlah Usaha'],
      columnWidths: const <double>[100],
      valueColor: AppTheme.primaryColor,
      rows: <List<String>>[
        for (int i = 0; i < labels.length; i++)
          <String>[labels[i], formatNumber(nilai(i))],
      ],
      // Angka disalin mentah (tanpa titik ribuan) supaya rapi di Excel.
      copyRows: <List<String>>[
        for (int i = 0; i < labels.length; i++)
          <String>[labels[i], '${nilai(i)}'],
      ],
    );
  }
}

class _BarView extends StatelessWidget {
  const _BarView({required this.data});

  final IndustriChartData data;

  @override
  Widget build(BuildContext context) {
    final List<double> values = data.values
        .map((int v) => v.toDouble())
        .toList();
    final double maxValue = values.fold<double>(0, math.max);
    final double interval = niceInterval(maxValue);
    final double maxY = maxValue <= 0
        ? interval * 4
        : ((maxValue * 1.1) / interval).ceil() * interval;
    final Color muted = AppTheme.textSecondary(context);
    final double lebarBatang = values.length > 8 ? 12 : 22;

    return BarChart(
      BarChartData(
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final String label = groupIndex < data.labels.length
                  ? data.labels[groupIndex]
                  : '';
              return BarTooltipItem(
                '$label: ${formatNumber(rod.toY.round())}',
                const TextStyle(
                  color: Colors.white,
                  fontSize: AppTheme.fontKeterangan,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: interval,
              getTitlesWidget: (value, meta) => Text(
                formatRingkas(value),
                style: TextStyle(color: muted, fontSize: AppTheme.fontSumbu),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final int index = value.toInt();
                if (index < 0 || index >= data.labels.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    data.labels[index],
                    style: TextStyle(
                      color: muted,
                      fontSize: AppTheme.fontSumbu,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (value) =>
              FlLine(color: AppTheme.border(context), strokeWidth: 0.5),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List<BarChartGroupData>.generate(values.length, (int i) {
          return BarChartGroupData(
            x: i,
            barRods: <BarChartRodData>[
              BarChartRodData(
                toY: values[i],
                color: AppTheme.chartBar,
                width: lebarBatang,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(7),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
