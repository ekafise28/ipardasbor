import 'package:ipardasbor/shared/charts/chart_series.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/rank_options.dart';

/// Satu baris hasil: nilai semua seri untuk satu item.
class RankRow {
  const RankRow({
    required this.index,
    required this.label,
    required this.values,
  });

  final int index;
  final String label;

  /// Nilai per seri (semua seri, termasuk yang disembunyikan).
  final List<double> values;

  double get sum => values.fold<double>(0, (double a, double b) => a + b);

  /// Bagian seri [seri] terhadap jumlah semua seri di baris ini (0..1).
  double percent(int seri) {
    final double s = sum;
    return s <= 0 ? 0 : (values[seri] / s).clamp(0.0, 1.0).toDouble();
  }
}

class RankResult {
  const RankResult({
    required this.rows,
    required this.totalMatching,
    required this.totalAll,
    required this.visible,
    required this.focus,
  });

  /// Baris setelah disaring, diurutkan, dan dibatasi jumlahnya.
  final List<RankRow> rows;

  /// Jumlah baris yang lolos filter sebelum dibatasi.
  final int totalMatching;

  /// Jumlah seluruh item.
  final int totalAll;

  /// Indeks seri yang ditampilkan.
  final List<int> visible;

  /// Indeks seri fokus (dipakai mengurutkan dan mewarnai).
  final int focus;
}

/// Fungsi murni: dataset + opsi menjadi daftar baris. Tanpa request ulang.
RankResult processRank(RankDataset dataset, RankOptions options) {
  final List<BarSeries> series = dataset.data.series;
  final List<String> labels = dataset.data.labels;

  if (labels.isEmpty || series.isEmpty) {
    return const RankResult(
      rows: <RankRow>[],
      totalMatching: 0,
      totalAll: 0,
      visible: <int>[],
      focus: 0,
    );
  }

  List<int> visible = <int>[
    for (int i = 0; i < series.length; i++)
      if (!options.hiddenSeries.contains(i)) i,
  ];
  if (visible.isEmpty) {
    visible = <int>[for (int i = 0; i < series.length; i++) i];
  }

  final int focus = visible.contains(options.sortSeries)
      ? options.sortSeries
      : visible.first;

  final String q = options.query.trim().toLowerCase();
  final bool sebagian = dataset.sebagian;
  final bool persen = sebagian && options.sortBy == RankSortBy.persen;

  final List<RankRow> semua = <RankRow>[
    for (int i = 0; i < labels.length; i++)
      RankRow(
        index: i,
        label: labels[i],
        values: <double>[
          for (final BarSeries s in series)
            i < s.values.length ? s.values[i] : 0.0,
        ],
      ),
  ];

  final List<RankRow> cocok = semua.where((RankRow r) {
    if (q.isNotEmpty && !r.label.toLowerCase().contains(q)) return false;

    final double basis = sebagian ? r.sum : r.values[focus];
    if (options.hideZero && basis <= 0) return false;

    final double? min = options.minValue;
    if (min != null && r.values[focus] < min) return false;

    return true;
  }).toList();

  cocok.sort((RankRow a, RankRow b) {
    final int c;
    switch (options.sortBy) {
      case RankSortBy.nama:
        c = a.label.toLowerCase().compareTo(b.label.toLowerCase());
      case RankSortBy.persen:
        c = persen
            ? a.percent(focus).compareTo(b.percent(focus))
            : a.values[focus].compareTo(b.values[focus]);
      case RankSortBy.nilai:
        c = a.values[focus].compareTo(b.values[focus]);
    }
    if (c != 0) return options.ascending ? c : -c;
    return a.label.toLowerCase().compareTo(b.label.toLowerCase());
  });

  final int? lim = options.limit;
  final List<RankRow> tampil = (lim == null || lim >= cocok.length)
      ? cocok
      : cocok.sublist(0, lim);

  return RankResult(
    rows: tampil,
    totalMatching: cocok.length,
    totalAll: semua.length,
    visible: visible,
    focus: focus,
  );
}

/// Kalimat pendek tentang urutan aktif, mis. `"Total", terbesar dulu`.
String describeRankSort(
  RankDataset dataset,
  RankResult result,
  RankOptions options,
) {
  final bool asc = options.ascending;
  final List<BarSeries> series = dataset.data.series;
  final String nama = series.isEmpty ? '' : series[result.focus].name;

  switch (options.sortBy) {
    case RankSortBy.nama:
      return 'nama ${asc ? 'A-Z' : 'Z-A'}';
    case RankSortBy.persen:
      if (dataset.sebagian) {
        return 'persentase "$nama", ${asc ? 'terendah' : 'tertinggi'} dulu';
      }
      return '"$nama", ${asc ? 'terkecil' : 'terbesar'} dulu';
    case RankSortBy.nilai:
      return '"$nama", ${asc ? 'terkecil' : 'terbesar'} dulu';
  }
}