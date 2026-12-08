import 'dart:math' as math;
import 'package:flutter/cupertino.dart' show CupertinoSlidingSegmentedControl;
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/models/chart_series.dart';
import 'package:ipardasbor/shared/charts/widgets/dashboard_data_table.dart';
import 'package:ipardasbor/shared/charts/widgets/rank_chart_view.dart';
import 'package:ipardasbor/shared/charts/widgets/rank_control_bar.dart';
import 'package:ipardasbor/shared/charts/models/rank_data.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show salinKeClipboard;
import 'package:ipardasbor/shared/widgets/app_sheet.dart';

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

const int kMaksBanding = 3;
const int kMinBanding = 2;

class CompareView extends StatelessWidget {
  const CompareView({
    super.key,
    required this.dataset,
    required this.selected,
    required this.onChanged,
  });

  final RankDataset dataset;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  Future<void> _pilih(BuildContext context) async {
    final List<String>? hasil = await showMultiSelectSheet(
      context,
      title: 'Pilih ${dataset.itemLabel}',
      selected: selected,
      maksPilih: kMaksBanding,
      hintCari: 'Cari ${dataset.itemLabel}...',
      opsi: <OpsiPilihan>[
        for (final String l in dataset.data.labels) OpsiPilihan(l, l),
      ],
    );
    if (hasil != null) onChanged(hasil);
  }

  List<double> _nilai(String label) {
    final int i = dataset.data.labels.indexOf(label);
    return <double>[
      for (final BarSeries s in dataset.data.series)
        i >= 0 && i < s.values.length ? s.values[i] : 0.0,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final List<BarSeries> series = dataset.data.series;
    final List<String> item = <String>[
      for (final String l in selected)
        if (dataset.data.labels.contains(l)) l,
    ];
    final List<List<double>> nilai = <List<double>>[
      for (final String l in item) _nilai(l),
    ];
    final List<double> total = <double>[
      for (final List<double> v in nilai)
        v.fold<double>(0, (double a, double b) => a + b),
    ];

    // Semua kategori memakai satu skala; Total punya skala sendiri.
    final double maksKategori = nilai.fold<double>(
      0,
      (double m, List<double> v) => v.fold<double>(m, math.max),
    );
    final double maksTotal = total.fold<double>(0, math.max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _pilih(context),
            icon: const Icon(Icons.checklist_rounded, size: 18),
            label: Text(
              'Pilih ${dataset.itemLabel} (${item.length}/$kMaksBanding)',
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (item.length < kMinBanding)
          Center(
            child: Text(
              'Pilih minimal $kMinBanding ${dataset.itemLabel}.',
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: AppTheme.fontIsi,
              ),
            ),
          )
        else ...<Widget>[
          for (int s = 0; s < series.length; s++)
            _grup(
              context,
              series[s].name,
              item,
              <double>[for (final List<double> v in nilai) v[s]],
              maksKategori,
              series[s].fmt,
            ),
          if (series.length > 1 && series.bolehDijumlah) ...<Widget>[
            Divider(height: 1, color: AppTheme.border(context)),
            const SizedBox(height: 14),
            _grup(
              context,
              'Total',
              item,
              total,
              maksTotal,
              (double v) => formatNumber(v.round()),
            ),
          ],
        ],
      ],
    );
  }

  /// Satu kategori: satu batang mendatar per item. Warna menandai item.
  Widget _grup(
    BuildContext context,
    String judul,
    List<String> item,
    List<double> nilai,
    double maks,
    ValueFormat fmt,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            judul,
            style: TextStyle(
              color: AppTheme.textColor(context),
              fontSize: AppTheme.fontJudulKartu,
              fontWeight: FontWeight.w700,
            ),
          ),
          for (int j = 0; j < item.length; j++)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          item[j],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppTheme.textSecondary(context),
                            fontSize: AppTheme.fontIsiKecil,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        fmt(nilai[j]),
                        style: TextStyle(
                          color: AppTheme.textColor(context),
                          fontSize: AppTheme.fontIsi,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: maks <= 0 ? 0 : nilai[j] / maks,
                      minHeight: 10,
                      color: AppTheme.warnaDeret(j),
                      backgroundColor: AppTheme.surfaceMuted(context),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
