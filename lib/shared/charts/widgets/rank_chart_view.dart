import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/models/chart_series.dart';
import 'package:ipardasbor/shared/charts/models/rank_data.dart';
import 'package:ipardasbor/shared/charts/widgets/rank_widgets.dart';
import 'package:ipardasbor/shared/charts/widgets/simple_charts.dart';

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
        if (dataset.komposisi) ...<Widget>[
          const SizedBox(height: 10),
          Divider(height: 1, color: AppTheme.border(context)),
          const SizedBox(height: 10),
          RankTotal(
            judul: 'Total semua ${dataset.itemLabel}',
            series: series,
            nilai: totalSemua,
          ),
        ],
      ],
    );
  }

  Widget _isi(BuildContext context, RankResult result, List<BarSeries> series) {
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
          (double m, RankRow r) => math.max(m, series.nilaiSkala(nilai(r))),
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
                                  series[k].fmt(nilai(r)[k]),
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

String _pendek(String s, int maks) =>
    s.length <= maks ? s : '${s.substring(0, maks - 1)}…';

/// Batang vertikal berkelompok atau bertumpuk. Ketuk batang untuk
/// menampilkan rinciannya di kartu bawah.
class RankBarGraph extends StatefulWidget {
  const RankBarGraph({
    super.key,
    required this.dataset,
    required this.result,
    required this.stacked,
  });

  final RankDataset dataset;
  final RankResult result;
  final bool stacked;

  @override
  State<RankBarGraph> createState() => _RankBarGraphState();
}

class _RankBarGraphState extends State<RankBarGraph> {
  static const double _tinggi = 300;

  /// Disimpan sebagai nama agar tetap benar saat urutan berubah.
  String? _terpilih;

  @override
  Widget build(BuildContext context) {
    final List<BarSeries> all = widget.dataset.data.series;
    final List<RankRow> rows = widget.result.rows;
    final List<int> visible = widget.result.visible;
    final bool stacked = widget.stacked;
    final List<BarSeries> series = <BarSeries>[
      for (final int i in visible) all[i],
    ];

    List<double> nilai(RankRow r) => <double>[
      for (final int i in visible) r.values[i],
    ];

    double maks = 0;
    for (final RankRow r in rows) {
      final List<double> v = nilai(r);
      maks = math.max(
        maks,
        stacked
            ? v.fold<double>(0, (double a, double b) => a + b)
            : v.fold<double>(0, math.max),
      );
    }
    // Jarak sumbu selalu bilangan bulat agar angka tidak berulang.
    final double interval = math.max(1, (maks * 1.1 / 4).ceilToDouble());
    final double maxY = interval * math.max(1, (maks * 1.1 / interval).ceil());

    final double lebarBatang = stacked ? 20 : 11;
    final double lebarGrup = stacked
        ? lebarBatang
        : visible.length * lebarBatang + (visible.length - 1) * 3;
    final double slot = math.max(lebarGrup + 28, 60);

    final int pilih = rows.indexWhere((RankRow r) => r.label == _terpilih);

    final BackgroundBarChartRodData areaSentuh = BackgroundBarChartRodData(
      show: true,
      toY: maxY,
      color: Colors.transparent,
    );

    BarChartGroupData grup(int g, RankRow r) {
      Color warna(Color c) =>
          pilih < 0 || pilih == g ? c : c.withValues(alpha: 0.35);
      final List<double> v = nilai(r);

      if (stacked) {
        double dari = 0;
        final List<BarChartRodStackItem> item = <BarChartRodStackItem>[];
        for (int k = 0; k < series.length; k++) {
          item.add(
            BarChartRodStackItem(dari, dari + v[k], warna(series[k].color)),
          );
          dari += v[k];
        }
        return BarChartGroupData(
          x: g,
          barRods: <BarChartRodData>[
            BarChartRodData(
              toY: dari,
              width: lebarBatang,
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(4),
              rodStackItems: item,
              backDrawRodData: areaSentuh,
            ),
          ],
        );
      }

      return BarChartGroupData(
        x: g,
        barsSpace: 3,
        barRods: <BarChartRodData>[
          for (int k = 0; k < series.length; k++)
            BarChartRodData(
              toY: v[k],
              color: warna(series[k].color),
              width: lebarBatang,
              borderRadius: BorderRadius.circular(4),
              backDrawRodData: areaSentuh,
            ),
        ],
      );
    }

    final TextStyle sumbu = TextStyle(
      color: AppTheme.textSecondary(context),
      fontSize: AppTheme.fontSumbu,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ChartLegend(series: series),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: math.max(c.maxWidth, rows.length * slot),
                height: _tinggi,
                child: BarChart(
                  BarChartData(
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    barTouchData: BarTouchData(
                      handleBuiltInTouches: false,
                      allowTouchBarBackDraw: true,
                      touchCallback: (FlTouchEvent e, BarTouchResponse? res) {
                        if (e is! FlTapUpEvent) return;
                        final int? g = res?.spot?.touchedBarGroupIndex;
                        if (g == null || g < 0 || g >= rows.length) return;
                        //sentuh batang yang sama sekali lagi untuk melepas
                        setState(() {
                          final String label = rows[g].label;
                          _terpilih = _terpilih == label ? null : label;
                        });
                      },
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
                          getTitlesWidget: (double value, TitleMeta meta) =>
                              Text(series.first.fmt(value), style: sumbu),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 70,
                          getTitlesWidget: (double value, TitleMeta meta) {
                            final int i = value.toInt();
                            if (i < 0 || i >= rows.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Transform.rotate(
                                angle: -0.6,
                                child: Text(
                                  _pendek(rows[i].label, 14),
                                  style: sumbu.copyWith(
                                    fontSize: AppTheme.fontMikro + 1,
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
                      horizontalInterval: interval,
                      getDrawingHorizontalLine: (double v) => FlLine(
                        color: AppTheme.border(context),
                        strokeWidth: 0.5,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: <BarChartGroupData>[
                      for (int g = 0; g < rows.length; g++) grup(g, rows[g]),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        if (pilih < 0)
          Text(
            'Ketuk batang untuk melihat rincian.',
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: AppTheme.fontKeterangan,
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surface(context),
              borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: RankDetail(
              label: rows[pilih].label,
              series: series,
              nilai: nilai(rows[pilih]),
            ),
          ),
      ],
    );
  }
}

/// Donat komposisi. Satu kategori tampil: satu irisan per item. Beberapa
/// kategori: satu irisan per kategori, dijumlahkan dari item yang lolos.
class RankDonut extends StatelessWidget {
  const RankDonut({super.key, required this.dataset, required this.result});

  final RankDataset dataset;
  final RankResult result;

  Widget _kosong(BuildContext context) {
    return Center(
      child: Text(
        'Tidak ada nilai untuk ditampilkan.',
        style: TextStyle(
          color: AppTheme.textSecondary(context),
          fontSize: AppTheme.fontIsi,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (result.visible.length == 1) {
      final int k = result.visible.first;
      final List<RankRow> ada = <RankRow>[
        for (final RankRow r in result.rows)
          if (r.values[k] > 0) r,
      ];
      if (ada.isEmpty) return _kosong(context);

      return DonutChart(
        labels: <String>[for (final RankRow r in ada) r.label],
        values: <double>[for (final RankRow r in ada) r.values[k]],
      );
    }

    final List<BarSeries> series = <BarSeries>[
      for (final int i in result.visible) dataset.data.series[i],
    ];
    final List<double> nilai = <double>[
      for (final int i in result.visible)
        result.rows.fold<double>(0, (double a, RankRow r) => a + r.values[i]),
    ];
    final double total = nilai.fold<double>(0, (double a, double b) => a + b);

    if (total <= 0) return _kosong(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ChartLegend(series: series),
        const SizedBox(height: 12),
        SizedBox(
          height: 230,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 64,
                  sections: <PieChartSectionData>[
                    for (int k = 0; k < series.length; k++)
                      if (nilai[k] > 0)
                        PieChartSectionData(
                          value: nilai[k],
                          color: series[k].color,
                          radius: 40,
                          title:
                              '${(nilai[k] / total * 100).toStringAsFixed(1)}%',
                          titleStyle: const TextStyle(
                            color: Colors.white,
                            fontSize: AppTheme.fontKeterangan,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    series.first.fmt(total),
                    style: TextStyle(
                      color: AppTheme.textColor(context),
                      fontSize: AppTheme.fontJudulHalaman,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Total',
                    style: TextStyle(
                      color: AppTheme.textSecondary(context),
                      fontSize: AppTheme.fontKeterangan,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
