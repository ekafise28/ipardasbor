import 'package:ipardasbor/shared/charts/chart_series.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/rank_options.dart';

/// Batas item pada grafik.
const int kMaksItemGrafik = 15;

class RankRow {
  const RankRow({required this.label, required this.values});

  final String label;

  /// Nilai semua seri, termasuk yang disembunyikan.
  final List<double> values;
}

class RankResult {
  const RankResult({
    required this.rows,
    required this.totalMatching,
    required this.visible,
  });

  final List<RankRow> rows;
  final int totalMatching;
  final List<int> visible;
}

RankResult processRank(RankDataset dataset, RankOptions options, {int? batas}) {
  final List<BarSeries> series = dataset.data.series;
  final List<String> labels = dataset.data.labels;

  List<int> visible = <int>[
    for (int i = 0; i < series.length; i++)
      if (!options.hiddenSeries.contains(i)) i,
  ];
  if (visible.isEmpty) {
    visible = <int>[for (int i = 0; i < series.length; i++) i];
  }

  final List<BarSeries> tampak = <BarSeries>[
    for (final int i in visible) series[i],
  ];

  double jumlah(RankRow r) =>
      tampak.nilaiUrut(<double>[for (final int i in visible) r.values[i]]);

  final String q = options.query.trim().toLowerCase();

  final List<RankRow> cocok =
      <RankRow>[
        for (int i = 0; i < labels.length; i++)
          RankRow(
            label: labels[i],
            values: <double>[
              for (final BarSeries s in series)
                i < s.values.length ? s.values[i] : 0.0,
            ],
          ),
      ].where((RankRow r) {
        if (q.isNotEmpty && !r.label.toLowerCase().contains(q)) return false;
        if (options.pilihan.isNotEmpty && !options.pilihan.contains(r.label)) {
          return false;
        }
        return !(options.hideZero && jumlah(r) <= 0);
      }).toList();

  int nama(RankRow a, RankRow b) =>
      a.label.toLowerCase().compareTo(b.label.toLowerCase());

  cocok.sort((RankRow a, RankRow b) {
    final int c = switch (options.sort) {
      RankSort.terbesar => jumlah(b).compareTo(jumlah(a)),
      RankSort.terkecil => jumlah(a).compareTo(jumlah(b)),
      RankSort.az => nama(a, b),
      RankSort.za => nama(b, a),
    };
    return c != 0 ? c : nama(a, b);
  });

  final List<RankRow> tampil = batas == null || options.pilihan.isNotEmpty
      ? cocok
      : cocok.take(batas).toList();

  return RankResult(
    rows: tampil,
    totalMatching: cocok.length,
    visible: visible,
  );
}
