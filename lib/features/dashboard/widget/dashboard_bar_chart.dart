import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/dashboard/models/chart_series.dart';

class DashboardBarChart extends StatelessWidget {
  final String title;
  final String subtitle;
  final ChartSeriesData data;
  final double height;

  /// Kalau true, widget hanya menggambar legenda + grafik, tanpa kartu,
  /// judul, dan subjudul. Dipakai di dalam [DashboardChartTableCard] yang
  /// sudah punya kartu dan judul sendiri.
  final bool embedded;

  const DashboardBarChart({
    super.key,
    required this.title,
    required this.subtitle,
    required this.data,
    this.height = 280,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    if (data.labels.isEmpty || data.series.isEmpty) {
      return const SizedBox.shrink();
    }

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLegend(context),
        const SizedBox(height: 14),
        _buildChart(context),
      ],
    );

    if (embedded) return body;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        border: Border.all(color: AppTheme.border(context), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppTheme.textColor(context),
              fontSize: AppTheme.fontJudulKartu,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: AppTheme.fontIsiKecil,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          body,
        ],
      ),
    );
  }

  Widget _buildChart(BuildContext context) {
    final double maxY = data.series
        .expand((s) => s.values)
        .fold<double>(0, (prev, v) => v > prev ? v : prev);

    return SizedBox(
      height: height,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: (data.labels.length * 70).toDouble().clamp(
            300,
            double.infinity,
          ),
          child: BarChart(
            BarChartData(
              maxY: maxY == 0 ? 1 : maxY * 1.2,
              alignment: BarChartAlignment.spaceAround,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final String seriesName = data.series[rodIndex].name;
                    return BarTooltipItem(
                      '$seriesName: ${rod.toY.toInt()}',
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
                    reservedSize: 32,
                    getTitlesWidget: (value, meta) => Text(
                      value.toInt().toString(),
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: AppTheme.fontSumbu,
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 42,
                    getTitlesWidget: (value, meta) {
                      final int index = value.toInt();
                      if (index < 0 || index >= data.labels.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Transform.rotate(
                          angle: -0.4,
                          child: Text(
                            data.labels[index],
                            style: TextStyle(
                              color: AppTheme.textSecondary(context),
                              fontSize: AppTheme.fontMikro,
                            ),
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
                horizontalInterval: maxY == 0 ? 1 : maxY / 4,
                getDrawingHorizontalLine: (value) =>
                    FlLine(color: AppTheme.border(context), strokeWidth: 0.5),
              ),
              borderData: FlBorderData(show: false),
              barGroups: List.generate(data.labels.length, (index) {
                return BarChartGroupData(
                  x: index,
                  barsSpace: 4,
                  barRods: data.series.map((s) {
                    return BarChartRodData(
                      toY: index < s.values.length ? s.values[index] : 0,
                      color: s.color,
                      width: 12,
                      borderRadius: BorderRadius.circular(4),
                    );
                  }).toList(),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLegend(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: data.series.map((s) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: s.color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              s.name,
              style: TextStyle(
                color: AppTheme.textColor(context),
                fontSize: AppTheme.fontKeterangan,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}
