import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/legend_chip.dart';

/// Skala sumbu Y dan format angka grafik garis.
enum ChartScale {
  /// Jumlah: jarak sumbu "bulat", label ringkas (1,2 jt).
  angka,

  /// Persen yang menyesuaikan data (maksimal 100).
  persen,

  /// Persen dengan sumbu tetap 0-100 (seperti web).
  persen100,
}

/// Satu garis. [values] sejajar dengan label sumbu X; null memutus garis.
class LineSeriesData {
  const LineSeriesData({
    required this.label,
    required this.color,
    required this.values,
    this.dashed = false,
    this.id,
  });

  final String label;
  final Color color;
  final List<double?> values;

  /// true = garis putus-putus (deret nasional).
  final bool dashed;

  /// Pembeda saat disembunyikan lewat legenda. Null = [label].
  final String? id;

  String get kunci => id ?? label;
}

/// Grafik garis seragam untuk seluruh aplikasi: garis lurus, titik berwarna,
/// legenda yang bisa diketuk untuk menyembunyikan/menampilkan garis. Warna
/// tiap garis ditentukan pemanggil, jadi tidak berubah saat ada yang
/// disembunyikan.
class SeriesLineChart extends StatefulWidget {
  const SeriesLineChart({
    super.key,
    required this.labels,
    required this.series,
    this.tooltipLabels,
    this.scale = ChartScale.angka,
    this.height = 260,
    this.fill = false,
    this.showLegend = true,
    this.belowLegend,
  });

  /// Label sumbu X, satu per titik.
  final List<String> labels;
  final List<LineSeriesData> series;

  /// Label panjang untuk tooltip (mis. nama bulan lengkap). Null = [labels].
  final List<String>? tooltipLabels;
  final ChartScale scale;
  final double height;

  /// true = area di bawah garis diwarnai (grafik tahunan satu deret).
  final bool fill;
  final bool showLegend;

  /// Widget di bawah legenda (mis. catatan deret dipotong).
  final Widget? belowLegend;

  @override
  State<SeriesLineChart> createState() => _SeriesLineChartState();
}

class _SeriesLineChartState extends State<SeriesLineChart> {
  final Set<String> _sembunyi = <String>{};

  void _toggle(LineSeriesData s) {
    setState(
      () => _sembunyi.contains(s.kunci)
          ? _sembunyi.remove(s.kunci)
          : _sembunyi.add(s.kunci),
    );
  }

  /// (nilai maksimum sumbu, jarak garis) dari nilai tertinggi yang tampil.
  (double, double) _skala(double tertinggi) {
    switch (widget.scale) {
      case ChartScale.persen100:
        return (tertinggi > 100 ? (tertinggi / 20).ceil() * 20.0 : 100.0, 20.0);
      case ChartScale.persen:
        final double maxY = tertinggi <= 0
            ? 100
            : math.min(100, ((tertinggi / 10).ceil() * 10 + 10).toDouble());
        return (maxY, maxY > 60 ? 20.0 : 10.0);
      case ChartScale.angka:
        final double interval = niceInterval(tertinggi);
        final double maxY = tertinggi <= 0
            ? interval * 4
            : ((tertinggi * 1.1) / interval).ceil() * interval;
        return (maxY, interval);
    }
  }

  String _nilai(double y) => widget.scale == ChartScale.angka
      ? formatNumber(y.round())
      : formatPersen(y, desimal: 2);

  String _sumbu(double v) =>
      widget.scale == ChartScale.angka ? formatRingkas(v) : '${v.toInt()}%';

  LineChartBarData _garis(LineSeriesData s) {
    return LineChartBarData(
      spots: <FlSpot>[
        for (int i = 0; i < widget.labels.length; i++)
          i < s.values.length && s.values[i] != null
              ? FlSpot(i.toDouble(), s.values[i]!)
              : FlSpot.nullSpot,
      ],
      color: s.color,
      barWidth: s.dashed ? 2 : 2.5,
      dashArray: s.dashed ? <int>[6, 4] : null,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: true),
      belowBarData: BarAreaData(
        show: widget.fill,
        color: s.color.withValues(alpha: 0.12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<LineSeriesData> tampil = <LineSeriesData>[
      for (final LineSeriesData s in widget.series)
        if (!_sembunyi.contains(s.kunci)) s,
    ];

    double tertinggi = 0;
    for (final LineSeriesData s in tampil) {
      for (final double? v in s.values) {
        if (v != null && v > tertinggi) tertinggi = v;
      }
    }
    final (double maxY, double interval) = _skala(tertinggi);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.showLegend)
          // Deret bisa banyak (provinsi): legenda digulir di kotak sendiri.
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 130),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (final LineSeriesData s in widget.series)
                    LegendChip(
                      label: s.label,
                      warna: s.color,
                      aktif: !_sembunyi.contains(s.kunci),
                      putus: s.dashed,
                      onTap: () => _toggle(s),
                    ),
                ],
              ),
            ),
          ),
        if (widget.belowLegend != null) widget.belowLegend!,
        if (widget.showLegend) const SizedBox(height: 14),
        if (tampil.isEmpty)
          SizedBox(
            height: 120,
            child: Center(
              child: Text(
                'Ketuk legenda untuk menampilkan garis.',
                style: TextStyle(color: AppTheme.textSecondary(context)),
              ),
            ),
          )
        else
          SizedBox(
            height: widget.height,
            child: Padding(
              padding: const EdgeInsets.only(right: 10, top: 6),
              child: LineChart(_data(context, tampil, maxY, interval)),
            ),
          ),
      ],
    );
  }

  LineChartData _data(
    BuildContext context,
    List<LineSeriesData> tampil,
    double maxY,
    double interval,
  ) {
    final TextStyle sumbu = TextStyle(
      fontSize: AppTheme.fontSumbu,
      color: AppTheme.textSecondary(context),
    );
    final int n = widget.labels.length;
    final List<String> tips = widget.tooltipLabels ?? widget.labels;
    final bool persen = widget.scale != ChartScale.angka;

    return LineChartData(
      minX: 0,
      maxX: n < 2 ? 1 : (n - 1).toDouble(),
      minY: 0,
      maxY: maxY,
      borderData: FlBorderData(show: false),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (double _) =>
            FlLine(color: AppTheme.border(context), strokeWidth: 0.5),
      ),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: persen ? 38 : 44,
            interval: interval,
            getTitlesWidget: (double v, TitleMeta meta) {
              if (v > maxY + 0.001) return const SizedBox.shrink();
              return SideTitleWidget(
                meta: meta,
                child: Text(_sumbu(v), style: sumbu),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 26,
            interval: 1,
            getTitlesWidget: (double v, TitleMeta meta) {
              final int i = v.toInt();
              if (i < 0 || i >= n || v != i.toDouble()) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                child: Text(widget.labels[i], style: sumbu),
              );
            },
          ),
        ),
      ),
      lineBarsData: <LineChartBarData>[for (final s in tampil) _garis(s)],
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (List<LineBarSpot> spots) {
            const TextStyle putih = TextStyle(
              color: Colors.white,
              fontSize: AppTheme.fontKeterangan,
              fontWeight: FontWeight.w700,
            );
            return <LineTooltipItem?>[
              for (int k = 0; k < spots.length; k++)
                () {
                  final LineSeriesData s = tampil[spots[k].barIndex];
                  final int i = spots[k].x.toInt();
                  final String waktu = i >= 0 && i < tips.length ? tips[i] : '';
                  return LineTooltipItem(
                    k == 0 ? '$waktu\n' : '',
                    putih,
                    children: <TextSpan>[
                      TextSpan(
                        text: '● ',
                        style: TextStyle(color: s.color),
                      ),
                      TextSpan(
                        text: '${s.label}: ${_nilai(spots[k].y)}',
                        style: putih.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ],
                  );
                }(),
            ];
          },
        ),
      ),
    );
  }
}