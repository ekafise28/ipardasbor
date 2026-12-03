import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/chart_series.dart';
import 'package:ipardasbor/shared/charts/rank_chart_graphics.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/rank_options.dart';
import 'package:ipardasbor/shared/charts/rank_processor.dart';
import 'package:ipardasbor/shared/charts/rank_widgets.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';

class RankChartView extends StatelessWidget {
  const RankChartView({
    super.key,
    required this.dataset,
    required this.options,
  });

  final RankDataset dataset;
  final RankOptions options;

  @override
  Widget build(BuildContext context) {
    if (!dataset.hasChart) {
      return const _Pesan('Data grafik tidak tersedia.');
    }

    // Donat menjumlahkan per kategori, jadi tidak perlu dibatasi.
    final RankResult result = processRank(
      dataset,
      options,
      batas: options.shape == RankChartShape.donat ? null : kMaksItemGrafik,
    );
    if (result.rows.isEmpty) {
      return const _Pesan('Tidak ada data yang cocok dengan filter.');
    }

    final List<BarSeries> series = <BarSeries>[
      for (final int i in result.visible) dataset.data.series[i],
    ];

    final List<double> totalSemua = <double>[
      for (final BarSeries s in series)
        s.values.fold<double>(0, (double a, double b) => a + b),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '${result.rows.length} dari ${dataset.data.labels.length} '
          '${dataset.itemLabel}. Urutan: ${options.sort.label}.',
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: AppTheme.fontIsiKecil,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        _isi(context, result, series),
        const SizedBox(height: 10),
        Divider(height: 1, color: AppTheme.border(context)),
        const SizedBox(height: 10),
        RankTotal(
          judul: 'Total semua ${dataset.itemLabel}',
          series: series,
          nilai: totalSemua,
        ),
      ],
    );
  }

  Widget _isi(
    BuildContext context,
    RankResult result,
    List<BarSeries> series,
  ) {
    List<double> nilai(RankRow r) => <double>[
      for (final int i in result.visible) r.values[i],
    ];

    void rincian(RankRow r) => showRankDetail(
      context,
      label: r.label,
      series: series,
      nilai: nilai(r),
    );

    switch (options.shape) {
      case RankChartShape.vertikal:
      case RankChartShape.tumpuk:
        return RankBarGraph(
          dataset: dataset,
          result: result,
          stacked: options.shape == RankChartShape.tumpuk,
        );
      case RankChartShape.donat:
        return RankDonut(dataset: dataset, result: result);
      case RankChartShape.daftar:
        final double maks = result.rows.fold<double>(
          0,
          (double m, RankRow r) => math.max(
            m,
            nilai(r).fold<double>(0, (double a, double b) => a + b),
          ),
        );
        return Column(
          children: <Widget>[
            for (final RankRow r in result.rows)
              RankItemTile(
                label: r.label,
                series: series,
                nilai: nilai(r),
                maks: maks,
                onTap: () => rincian(r),
              ),
          ],
        );
      case RankChartShape.horizontal:
        double maks = 1;
        for (final RankRow r in result.rows) {
          for (final double v in nilai(r)) {
            maks = math.max(maks, v);
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ChartLegend(series: series),
            const SizedBox(height: 10),
            for (final RankRow r in result.rows)
              InkWell(
                onTap: () => rincian(r),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        r.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.textColor(context),
                          fontSize: AppTheme.fontIsi,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (int k = 0; k < series.length; k++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: StackedBar(
                                  series: <BarSeries>[series[k]],
                                  nilai: <double>[nilai(r)[k]],
                                  maks: maks,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 56,
                                child: Text(
                                  formatNumber(nilai(r)[k].round()),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    color: AppTheme.textColor(context),
                                    fontSize: AppTheme.fontKeterangan,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
    }
  }
}

class _Pesan extends StatelessWidget {
  const _Pesan(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(
          teks,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: AppTheme.fontIsi,
          ),
        ),
      ),
    );
  }
}