import 'package:flutter/cupertino.dart' show CupertinoSlidingSegmentedControl;
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/dashboard/widget/dashboard_data_table.dart';
import 'package:ipardasbor/shared/charts/rank_chart_view.dart';
import 'package:ipardasbor/shared/charts/rank_control_bar.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/rank_options.dart';
import 'package:ipardasbor/shared/charts/rank_processor.dart';

enum _Tab { grafik, tabel }

/// Halaman rincian satu kartu dashboard. Memakai data yang sudah dimuat,
/// tidak mengambil ulang dari server. Pengaturan tampilan hanya hidup selama
/// halaman terbuka (reset tiap dibuka).
class DashboardDetailPage extends StatefulWidget {
  const DashboardDetailPage({super.key, required this.dataset});

  final RankDataset dataset;

  @override
  State<DashboardDetailPage> createState() => _DashboardDetailPageState();
}

class _DashboardDetailPageState extends State<DashboardDetailPage> {
  late RankOptions _options = RankOptions.defaults(
    sebagian: widget.dataset.sebagian,
  );
  _Tab _tab = _Tab.grafik;

  Widget _toggleTab(BuildContext context) {
    Widget item(String label, IconData icon) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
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

    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<_Tab>(
        groupValue: _tab,
        backgroundColor: AppTheme.surfaceMuted(context),
        children: <_Tab, Widget>{
          _Tab.grafik: item('Grafik', Icons.bar_chart_rounded),
          _Tab.tabel: item('Tabel', Icons.table_rows_rounded),
        },
        onValueChanged: (_Tab? v) {
          if (v != null) setState(() => _tab = v);
        },
      ),
    );
  }

  Widget _isiTabel() {
    final RankDataset d = widget.dataset;

    List<List<String>> rows = d.rows;
    if (d.hasChart) {
      // Filter berlaku di tabel; batas jumlah item hanya untuk grafik.
      final RankResult hasil = processRank(
        d,
        _options.copyWith(clearLimit: true),
      );
      final Set<String> label = <String>{
        for (final RankRow r in hasil.rows) r.label,
      };
      rows = d.rows
          .where((List<String> r) => r.isNotEmpty && label.contains(r.first))
          .toList();
    }

    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Tidak ada data yang cocok dengan filter.',
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: AppTheme.fontIsi,
            ),
          ),
        ),
      );
    }

    return DashboardDataTable(
      embedded: true,
      title: d.title,
      columns: d.columns,
      rows: rows,
      columnColors: d.columnColors,
    );
  }

  @override
  Widget build(BuildContext context) {
    final RankDataset d = widget.dataset;
    final bool grafik = _tab == _Tab.grafik;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldColorDynamic(context),
      appBar: AppBar(title: Text(d.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          children: <Widget>[
            _toggleTab(context),
            const SizedBox(height: 12),
            RankControlBar(
              dataset: d,
              options: _options,
              grafik: grafik,
              onChanged: (RankOptions v) => setState(() => _options = v),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                color: AppTheme.surface(context),
                borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
                border: Border.all(color: AppTheme.border(context), width: 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    d.subtitle,
                    style: TextStyle(
                      color: AppTheme.textSecondary(context),
                      fontSize: AppTheme.fontIsiKecil,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  grafik
                      ? RankChartView(dataset: d, options: _options)
                      : _isiTabel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}