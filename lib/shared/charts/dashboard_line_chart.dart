import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';

/// Satu garis: [values] sejajar dengan label sumbu X; null memutus garis.
class LineSeriesData {
  const LineSeriesData(this.label, this.color, this.values);

  factory LineSeriesData.ints(String label, Color color, List<int?> values) =>
      LineSeriesData(label, color, <double?>[
        for (final int? v in values) v?.toDouble(),
      ]);

  final String label;
  final Color color;
  final List<double?> values;
}

/// Grafik garis dashboard (melengkung, titik putih). [fixed100] = sumbu Y
/// 0-100 (persen). [valueFormat] dipakai tooltip, [axisFormat] sumbu Y.
class DashboardLineChart extends StatelessWidget {
  const DashboardLineChart({
    super.key,
    required this.labels,
    required this.series,
    this.height = 260,
    this.fill = false,
    this.showLegend = true,
    this.fixed100 = false,
    this.valueFormat,
    this.axisFormat,
  });

  final List<String> labels;
  final List<LineSeriesData> series;
  final double height;
  final bool fill;
  final bool showLegend;
  final bool fixed100;
  final String Function(double)? valueFormat;
  final String Function(double)? axisFormat;

  @override
  Widget build(BuildContext context) {
    final String Function(double) nilai =
        valueFormat ?? (double v) => formatNumber(v.round());
    final String Function(double) sumbuY = axisFormat ?? formatRingkas;

    double maxValue = 0;
    for (final LineSeriesData s in series) {
      for (final double? v in s.values) {
        if (v != null && v > maxValue) maxValue = v;
      }
    }
    final double interval = fixed100 ? 20 : niceInterval(maxValue);
    final double maxY = fixed100
        ? (maxValue > 100 ? (maxValue / 20).ceil() * 20.0 : 100)
        : (maxValue <= 0
              ? interval * 4
              : ((maxValue * 1.1) / interval).ceil() * interval);
    final Color muted = AppTheme.textSecondary(context);
    final double maxX = labels.length < 2 ? 1 : (labels.length - 1).toDouble();

    final Widget grafik = SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: maxX,
          minY: 0,
          maxY: maxY,
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (List<LineBarSpot> spots) {
                return spots.map((LineBarSpot s) {
                  final String nama = s.barIndex < series.length
                      ? series[s.barIndex].label
                      : '';
                  final int i = s.x.toInt();
                  final String waktu = i >= 0 && i < labels.length
                      ? labels[i]
                      : '';
                  return LineTooltipItem(
                    '$nama\n$waktu: ${nilai(s.y)}',
                    const TextStyle(
                      color: Colors.white,
                      fontSize: AppTheme.fontKeterangan,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                }).toList();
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
                getTitlesWidget: (double value, TitleMeta meta) => Text(
                  sumbuY(value),
                  style: TextStyle(color: muted, fontSize: AppTheme.fontSumbu),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: 1,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final int i = value.toInt();
                  if (value != i.toDouble() || i < 0 || i >= labels.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        color: muted,
                        fontSize: AppTheme.fontMikro,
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
            getDrawingHorizontalLine: (double value) =>
                FlLine(color: AppTheme.border(context), strokeWidth: 0.5),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: <LineChartBarData>[
            for (final LineSeriesData s in series)
              LineChartBarData(
                spots: <FlSpot>[
                  for (int i = 0; i < labels.length; i++)
                    if (i < s.values.length && s.values[i] != null)
                      FlSpot(i.toDouble(), s.values[i]!)
                    else
                      FlSpot.nullSpot,
                ],
                isCurved: true,
                curveSmoothness: 0.25,
                color: s.color,
                barWidth: 2.5,
                dotData: FlDotData(
                  show: true,
                  getDotPainter:
                      (
                        FlSpot spot,
                        double percent,
                        LineChartBarData bar,
                        int i,
                      ) => FlDotCirclePainter(
                        radius: 3,
                        color: Colors.white,
                        strokeWidth: 2,
                        strokeColor: s.color,
                      ),
                ),
                belowBarData: BarAreaData(
                  show: fill,
                  color: s.color.withValues(alpha: 0.12),
                ),
              ),
          ],
        ),
      ),
    );

    if (!showLegend) return grafik;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        grafik,
        const SizedBox(height: 12),
        // Deret bisa banyak (provinsi): legenda digulir di kotak sendiri.
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 110),
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              children: <Widget>[
                for (final LineSeriesData s in series)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: s.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                          s.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppTheme.textSecondary(context),
                            fontSize: AppTheme.fontSumbu,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}