import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/monthly_series.dart';
import 'package:ipardasbor/shared/charts/series_line_chart.dart';
import 'package:ipardasbor/shared/utils/formatters.dart'
    show bulanSingkat, namaBulan;
import 'package:ipardasbor/shared/widgets/detail_cards.dart' show DetailCard;

export 'package:ipardasbor/shared/charts/series_line_chart.dart'
    show ChartScale;

/// Kartu grafik garis per bulan (Jan-Des) dari [MonthlySeries]: satu garis
/// per deret, ketuk legenda untuk menyembunyikan. Dipakai halaman BPS dan
/// hotel. Deret nasional digambar putus-putus dan berwarna abu-biru.
class MonthlyLineCard extends StatelessWidget {
  const MonthlyLineCard({
    super.key,
    required this.title,
    required this.series,
    this.icon = Icons.show_chart_rounded,
    this.scale = ChartScale.angka,
    this.emptyMessage = 'Belum ada data untuk pilihan ini.',
    this.seriesDipotong = false,
    this.totalSeries = 0,
    this.catatan,
  });

  final String title;
  final IconData icon;
  final List<MonthlySeries> series;
  final ChartScale scale;
  final String emptyMessage;
  final bool seriesDipotong;

  /// Jumlah deret (selain nasional) sebelum dipotong server.
  final int totalSeries;

  /// Catatan kecil di bawah legenda, mis. "2026: Jan–Jun".
  final String? catatan;

  @override
  Widget build(BuildContext context) {
    final int bukanNasional = series.where((MonthlySeries s) => !s.nasional).length;

    return DetailCard(
      icon: icon,
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 10),
          if (series.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  emptyMessage,
                  style: TextStyle(color: AppTheme.textSecondary(context)),
                ),
              ),
            )
          else
            SeriesLineChart(
              labels: bulanSingkat,
              tooltipLabels: namaBulan,
              scale: scale,
              series: <LineSeriesData>[
                for (int i = 0; i < series.length; i++)
                  LineSeriesData(
                    id: series[i].kunci,
                    label: series[i].label,
                    color: AppTheme.warnaDeret(i, nasional: series[i].nasional),
                    values: series[i].values,
                    dashed: series[i].nasional,
                  ),
              ],
              belowLegend: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (seriesDipotong)
                    _Catatan(
                      'Menampilkan $bukanNasional dari $totalSeries deret '
                      'teratas. Persempit filter untuk melihat yang lain.',
                    ),
                  if (catatan != null) _Catatan(catatan!),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Catatan extends StatelessWidget {
  const _Catatan(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        teks,
        style: TextStyle(
          fontSize: AppTheme.fontKeterangan,
          color: AppTheme.textSecondary(context),
        ),
      ),
    );
  }
}