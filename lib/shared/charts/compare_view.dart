import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/chart_series.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart';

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
