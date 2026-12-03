import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/chart_series.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart' show showInfoSheet;

/// Daftar baris berlatar batang untuk satu kartu grafik.
///
/// - [sebagian] false: nilai = jumlah seri ke-[fokusIndex], diurutkan dari
///   yang terbesar (mis. total pengawasan).
/// - [sebagian] true: nilai = persentase seri fokus terhadap jumlah semua
///   seri di baris itu, diurutkan dari yang terendah (mis. memiliki NIB).
///
/// Sentuh baris untuk rincian. Baris "Total" di bawah dihitung dari semua
/// wilayah, bukan hanya yang tampil.
class DashboardRowList extends StatelessWidget {
  const DashboardRowList({
    super.key,
    required this.data,
    this.fokusIndex = 0,
    this.sebagian = false,
    this.topN = 8,
    this.itemLabel = 'kabupaten/kota',
    this.onShowAll,
    this.ringkas = false,
  });

  final ChartSeriesData data;
  final int fokusIndex;
  final bool sebagian;
  final int topN;
  final String itemLabel;
  final VoidCallback? onShowAll;

  /// true = tampilan teaser di kartu: tanpa keterangan, tanpa "Lihat semua",
  /// dan barisnya tidak bisa disentuh (sentuhan jatuh ke kartu).
  final bool ringkas;

  double _v(BarSeries s, int i) => i < s.values.length ? s.values[i] : 0;

  double _jumlahBaris(int i) =>
      data.series.fold<double>(0, (double sum, BarSeries s) => sum + _v(s, i));

  double _jumlahSeri(BarSeries s) {
    double sum = 0;
    for (int i = 0; i < data.labels.length; i++) {
      sum += _v(s, i);
    }
    return sum;
  }

  String _persen(double rasio) => '${(rasio * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    if (data.labels.isEmpty ||
        data.series.isEmpty ||
        fokusIndex >= data.series.length) {
      return const SizedBox.shrink();
    }

    final BarSeries fokus = data.series[fokusIndex];

    double basis(int i) => sebagian ? _jumlahBaris(i) : _v(fokus, i);

    final List<int> ada = <int>[
      for (int i = 0; i < data.labels.length; i++)
        if (basis(i) > 0) i,
    ];
    if (ada.isEmpty) return const SizedBox.shrink();

    if (sebagian) {
      ada.sort((int a, int b) {
        final int c = (_v(fokus, a) / basis(a)).compareTo(
          _v(fokus, b) / basis(b),
        );
        return c != 0 ? c : basis(b).compareTo(basis(a));
      });
    } else {
      ada.sort((int a, int b) => _v(fokus, b).compareTo(_v(fokus, a)));
    }

    final List<int> tampil = ada.take(topN).toList();
    final double nilaiMaks = sebagian ? 1 : _v(fokus, tampil.first);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (!ringkas) ...<Widget>[
          Text(
            sebagian
                ? 'Warna menunjukkan bagian "${fokus.name}". Diurutkan dari '
                      'yang terendah, ${tampil.length} dari ${ada.length} '
                      '$itemLabel.'
                : '${tampil.length} dari ${ada.length} $itemLabel, '
                      'diurutkan dari yang terbanyak.',
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: AppTheme.fontIsiKecil,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
        ],
        for (final int i in tampil) ...<Widget>[
          _baris(context, i, fokus, nilaiMaks),
          const SizedBox(height: 6),
        ],
        if (!ringkas && onShowAll != null && ada.length > tampil.length)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onShowAll,
              icon: const Icon(Icons.table_rows_rounded, size: 16),
              label: Text('Lihat semua ${ada.length} $itemLabel'),
              style: TextButton.styleFrom(
                textStyle: const TextStyle(
                  fontSize: AppTheme.fontIsiKecil,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        const SizedBox(height: 6),
        Divider(height: 1, color: AppTheme.border(context)),
        const SizedBox(height: 10),
        _totalBaris(context, fokus),
      ],
    );
  }

  Widget _baris(BuildContext context, int i, BarSeries fokus, double maks) {
    final double nilai = _v(fokus, i);
    final double rasio = sebagian
        ? nilai / _jumlahBaris(i)
        : (maks <= 0 ? 0 : nilai / maks);
    final double isi = nilai > 0 && rasio < 0.02 ? 0.02 : rasio.clamp(0.0, 1.0);

    final String tulisan = sebagian
        ? _persen(rasio)
        : formatNumber(nilai.round());

    final Iterable<BarSeries> rincian = sebagian
        ? data.series
        : data.series.where((BarSeries s) => s != fokus);
    final String detail = rincian
        .map((BarSeries s) => '${s.name} ${formatNumber(_v(s, i).round())}')
        .join('  •  ');

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: ringkas ? null : () => _rincian(context, i),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: isi,
                heightFactor: 1,
                child: ColoredBox(color: fokus.color.withValues(alpha: 0.16)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          data.labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppTheme.textColor(context),
                            fontSize: AppTheme.fontIsi,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tulisan,
                        style: TextStyle(
                          color: AppTheme.textColor(context),
                          fontSize: AppTheme.fontIsi,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (detail.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: AppTheme.fontKeterangan,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _totalBaris(BuildContext context, BarSeries fokus) {
    final double semua = data.series.fold<double>(
      0,
      (double sum, BarSeries s) => sum + _jumlahSeri(s),
    );
    final double nilaiFokus = _jumlahSeri(fokus);

    final String tulisan = sebagian
        ? (semua <= 0 ? '0%' : _persen(nilaiFokus / semua))
        : formatNumber(nilaiFokus.round());

    final Iterable<BarSeries> rincian = sebagian
        ? data.series
        : data.series.where((BarSeries s) => s != fokus);
    final String detail = rincian
        .map(
          (BarSeries s) => '${s.name} ${formatNumber(_jumlahSeri(s).round())}',
        )
        .join('  •  ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    color: AppTheme.textColor(context),
                    fontSize: AppTheme.fontJudulKartu,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                tulisan,
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: AppTheme.fontJudulKartu,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (detail.isNotEmpty) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              detail,
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: AppTheme.fontKeterangan,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _rincian(BuildContext context, int i) {
    final double jumlah = _jumlahBaris(i);

    showInfoSheet<void>(
      context,
      builder: (BuildContext sheet) => <Widget>[
        Text(
          data.labels[i],
          style: TextStyle(
            fontSize: AppTheme.fontJudulHalaman,
            fontWeight: FontWeight.w700,
            color: AppTheme.textColor(sheet),
          ),
        ),
        const SizedBox(height: 14),
        for (final BarSeries s in data.series)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: <Widget>[
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: s.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.name,
                    style: TextStyle(
                      color: AppTheme.textColor(sheet),
                      fontSize: AppTheme.fontIsi,
                    ),
                  ),
                ),
                Text(
                  sebagian && jumlah > 0
                      ? '${formatNumber(_v(s, i).round())}  '
                            '(${_persen(_v(s, i) / jumlah)})'
                      : formatNumber(_v(s, i).round()),
                  style: TextStyle(
                    color: AppTheme.textColor(sheet),
                    fontSize: AppTheme.fontIsi,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
