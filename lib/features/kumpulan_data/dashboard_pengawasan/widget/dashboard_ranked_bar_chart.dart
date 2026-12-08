import 'dart:math' as math show max;

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/models/chart_series.dart';
import 'package:ipardasbor/shared/charts/widgets/rank_widgets.dart';

/// Daftar item teratas menurut total. [ringkas] = teaser di kartu.
class DashboardRowList extends StatelessWidget {
  const DashboardRowList({
    super.key,
    required this.data,
    this.topN = 8,
    this.itemLabel = 'kabupaten/kota',
    this.onShowAll,
    this.ringkas = false,
  });

  final ChartSeriesData data;
  final int topN;
  final String itemLabel;
  final VoidCallback? onShowAll;
  final bool ringkas;

  List<double> _nilai(int i) => <double>[
    for (final BarSeries s in data.series)
      i < s.values.length ? s.values[i] : 0.0,
  ];

  double _total(int i) => data.series.nilaiUrut(_nilai(i));

  @override
  Widget build(BuildContext context) {
    final List<int> ada = <int>[
      for (int i = 0; i < data.labels.length; i++)
        if (_total(i) > 0) i,
    ]..sort((int a, int b) => _total(b).compareTo(_total(a)));
    if (ada.isEmpty) return const SizedBox.shrink();

    final List<int> tampil = ada.take(topN).toList();
    final double maks = tampil
        .map((int i) => data.series.nilaiSkala(_nilai(i)))
        .reduce(math.max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ChartLegend(series: data.series),
        const SizedBox(height: 8),
        for (final int i in tampil)
          RankItemTile(
            label: data.labels[i],
            series: data.series,
            nilai: _nilai(i),
            maks: maks,
            onTap: ringkas
                ? null
                : () => showRankDetail(
                    context,
                    label: data.labels[i],
                    series: data.series,
                    nilai: _nilai(i),
                  ),
          ),
        if (!ringkas && onShowAll != null && ada.length > tampil.length)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onShowAll,
              child: Text('Lihat semua ${ada.length} $itemLabel'),
            ),
          ),
        const SizedBox(height: 6),
        Divider(height: 1, color: AppTheme.border(context)),
        const SizedBox(height: 10),
        RankTotal(
          judul: 'Total semua $itemLabel',
          series: data.series,
          nilai: <double>[
            for (final BarSeries s in data.series)
              s.values.fold<double>(0, (double a, double b) => a + b),
          ],
        ),
      ],
    );
  }
}
