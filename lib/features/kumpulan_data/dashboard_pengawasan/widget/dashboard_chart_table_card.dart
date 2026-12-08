import 'package:flutter/cupertino.dart' show CupertinoSlidingSegmentedControl;
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/models/chart_series.dart';
import 'package:ipardasbor/features/kumpulan_data/dashboard_pengawasan/widget/dashboard_bar_chart.dart';
import 'package:ipardasbor/shared/charts/widgets/dashboard_data_table.dart';

/// Satu kartu per topik: judul + toggle **Grafik | Tabel**.
///
/// - Kalau hanya salah satu (grafik/tabel) yang punya data, toggle tidak
///   ditampilkan dan konten yang ada langsung dipakai.
/// - Kalau keduanya kosong, widget tidak menggambar apa-apa.
/// - [chartBuilder] (opsional) menggantikan grafik batang vertikal bawaan,
///   mis. dengan peringkat Top N. Callback kedua yang diterimanya akan
///   memindahkan kartu ke tampilan tabel ("Lihat semua").
class DashboardChartTableCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final ChartSeriesData chartData;
  final List<String> columns;
  final List<List<String>> rows;
  final double chartHeight;

  /// Warna batang mini di tabel per kolom (lihat [DashboardDataTable]).
  final List<Color?>? columnColors;

  final Widget Function(BuildContext context, VoidCallback showTable)?
  chartBuilder;

  const DashboardChartTableCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.chartData,
    required this.columns,
    required this.rows,
    this.chartHeight = 280,
    this.columnColors,
    this.chartBuilder,
  });

  @override
  State<DashboardChartTableCard> createState() =>
      _DashboardChartTableCardState();
}

class _DashboardChartTableCardState extends State<DashboardChartTableCard> {
  bool _showTable = false;

  @override
  Widget build(BuildContext context) {
    final bool hasChart =
        widget.chartData.labels.isNotEmpty &&
        widget.chartData.series.isNotEmpty;
    final bool hasTable = widget.rows.isNotEmpty;

    if (!hasChart && !hasTable) return const SizedBox.shrink();

    final bool showTable = hasTable && (!hasChart || _showTable);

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
            widget.title,
            style: TextStyle(
              color: AppTheme.textColor(context),
              fontSize: AppTheme.fontJudulKartu,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            widget.subtitle,
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: AppTheme.fontIsiKecil,
              height: 1.35,
            ),
          ),
          if (hasChart && hasTable) ...[
            const SizedBox(height: 12),
            _ViewToggle(
              showTable: showTable,
              onChanged: (value) => setState(() => _showTable = value),
            ),
          ],
          const SizedBox(height: 14),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              child: KeyedSubtree(
                key: ValueKey<bool>(showTable),
                child: showTable ? _buildTable() : _buildChart(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTable() {
    return DashboardDataTable(
      embedded: true,
      title: widget.title,
      columns: widget.columns,
      rows: widget.rows,
      columnColors: widget.columnColors,
    );
  }

  Widget _buildChart(BuildContext context) {
    final Widget Function(BuildContext, VoidCallback)? builder =
        widget.chartBuilder;

    if (builder != null) {
      return builder(context, () => setState(() => _showTable = true));
    }

    return DashboardBarChart(
      embedded: true,
      title: widget.title,
      subtitle: widget.subtitle,
      data: widget.chartData,
      height: widget.chartHeight,
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.showTable, required this.onChanged});

  final bool showTable;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget item(String label, IconData icon) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppTheme.textColor(context)),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: AppTheme.textColor(context),
              fontSize: AppTheme.fontIsiKecil,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return CupertinoSlidingSegmentedControl<bool>(
      groupValue: showTable,
      backgroundColor: AppTheme.surfaceMuted(context),
      children: <bool, Widget>{
        false: item('Grafik', Icons.bar_chart_rounded),
        true: item('Tabel', Icons.table_rows_rounded),
      },
      onValueChanged: (bool? v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
