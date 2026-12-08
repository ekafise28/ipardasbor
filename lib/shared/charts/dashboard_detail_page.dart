import 'package:flutter/cupertino.dart' show CupertinoSlidingSegmentedControl;
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/compare_view.dart';
import 'package:ipardasbor/shared/charts/dashboard_data_table.dart';
import 'package:ipardasbor/shared/charts/rank_chart_view.dart';
import 'package:ipardasbor/shared/charts/rank_control_bar.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/rank_options.dart';
import 'package:ipardasbor/shared/charts/rank_processor.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show salinKeClipboard;

enum _Tab { grafik, tabel, bandingkan }

/// Teks yang disalin: kolom dipisah tab supaya rapi saat ditempel ke Excel.
String _tsv(List<String> kolom, List<List<String>> baris) {
  final StringBuffer b = StringBuffer(kolom.join('\t'));
  for (final List<String> row in baris) {
    b.write('\n${row.join('\t')}');
  }
  return b.toString();
}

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
  late RankOptions _options = widget.dataset.opsiAwal;

  _Tab _tab = _Tab.grafik;

  /// Item yang dibandingkan (maks [kMaksBanding]); reset tiap halaman dibuka.
  List<String> _banding = <String>[];

  bool get _bisaBanding => widget.dataset.data.labels.length >= kMinBanding;

  void _pilihTab(_Tab t) {
    if (t == _Tab.bandingkan) {
      if (!_bisaBanding) return;
      if (_banding.isEmpty) {
        // Awal: dua item teratas menurut urutan yang sedang aktif.
        final RankResult r = processRank(widget.dataset, _options);
        _banding = <String>[
          for (final RankRow row in r.rows.take(kMinBanding)) row.label,
        ];
      }
    }
    setState(() => _tab = t);
  }

  Widget _toggleTab(BuildContext context) {
    Widget item(String label, IconData icon, {bool nonaktif = false}) =>
        Opacity(
          opacity: nonaktif ? 0.4 : 1,
          child: Padding(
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
          _Tab.bandingkan: item(
            'Bandingkan',
            Icons.compare_arrows_rounded,
            nonaktif: !_bisaBanding,
          ),
        },
        onValueChanged: (_Tab? v) {
          if (v != null) _pilihTab(v);
        },
      ),
    );
  }

  Widget _isiTabel() {
    final RankDataset d = widget.dataset;

    List<List<String>> rows = d.rows;
    if (d.hasChart) {
      // Filter berlaku di tabel; batas jumlah item hanya untuk grafik.
      final RankResult hasil = processRank(d, _options.untukTabel());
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () =>
                salinKeClipboard(context, _tsv(d.columns, rows), 'Tabel'),
            icon: const Icon(Icons.content_paste_rounded, size: 15),
            label: const Text('Salin ke Excel'),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
          ),
        ),
        DashboardDataTable(
          embedded: true,
          title: d.title,
          columns: d.columns,
          rows: rows,
          columnColors: d.columnColors,
          columnFormats: d.columnFormats,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final RankDataset d = widget.dataset;
    final bool grafik = _tab == _Tab.grafik;
    final bool banding = _tab == _Tab.bandingkan;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldColorDynamic(context),
      appBar: AppBar(title: Text(d.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          children: <Widget>[
            _toggleTab(context),
            if (!_bisaBanding) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                'Bandingkan aktif bila ada minimal $kMinBanding '
                '${d.itemLabel}.',
                style: TextStyle(
                  color: AppTheme.textSecondary(context),
                  fontSize: AppTheme.fontKeterangan,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (!banding) ...<Widget>[
              RankControlBar(
                dataset: d,
                options: _options,
                grafik: grafik,
                onChanged: (RankOptions v) => setState(() => _options = v),
              ),
              const SizedBox(height: 12),
            ],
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
                  if (banding)
                    CompareView(
                      dataset: d,
                      selected: _banding,
                      onChanged: (List<String> v) =>
                          setState(() => _banding = v),
                    )
                  else if (grafik)
                    RankChartView(dataset: d, options: _options)
                  else
                    _isiTabel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}