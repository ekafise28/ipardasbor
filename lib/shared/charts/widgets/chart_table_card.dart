import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/dashboard_detail_page.dart'
    show DashboardDetailPage;
import 'package:ipardasbor/shared/charts/models/rank_data.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show salinKeClipboard;
import 'package:ipardasbor/shared/widgets/app_sheet.dart' show showTitledSheet;

/// Kartu grafik dashboard: judul, grafik, tombol perbesar, lalu tabel data
/// dengan tombol "Salin ke Excel".
///
/// [chart] dipanggil dengan true saat tampilan diperbesar. [kosong] true =
/// grafik diganti pesan "tidak ada data" (tabel tetap tampil).
class ChartTableCard extends StatelessWidget {
  const ChartTableCard({
    super.key,
    required this.title,
    required this.kosong,
    required this.chart,
    required this.headers,
    required this.rows,
    this.kicker,
    this.columnWidths = const <double>[84],
    this.firstWidth,
    this.note = 'Data sesuai filter aktif',
    this.tableTitle,
    this.copyRows,
    this.valueColor,
    this.dataset,
  });

  final String? kicker;
  final String title;
  final bool kosong;
  final Widget Function(bool besar) chart;

  final List<String> headers;
  final List<List<String>> rows;

  /// Lebar kolom ke-2 dan seterusnya. Kolom pertama mengisi sisa ruang,
  /// kecuali [firstWidth] diisi (tabel lebar tetap, bisa digeser mendatar).
  final List<double> columnWidths;
  final double? firstWidth;

  /// Keterangan di atas tabel. Bila [tableTitle] diisi, [note] menjadi
  /// baris kecil di bawahnya.
  final String note;
  final String? tableTitle;

  /// Isi yang disalin bila berbeda dari [rows] (mis. angka mentah).
  final List<List<String>>? copyRows;

  /// Warna angka (kolom ke-2 dst). Null = warna teks biasa.
  final Color? valueColor;

  /// Diisi untuk data peringkat/komposisi: tombol di pojok membuka halaman
  /// rincian (grafik, tabel, bandingkan), menggantikan tampilan diperbesar.
  final RankDataset? dataset;

  bool get _adaRincian => dataset != null && !kosong;

  void _perbesar(BuildContext context) {
    if (_adaRincian) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DashboardDetailPage(dataset: dataset!),
        ),
      );
      return;
    }
    showTitledSheet<void>(
      context,
      title: title,
      builder: (BuildContext _) =>
          kosong ? const _PesanKosong(height: 300) : chart(true),
    );
  }

  String _tsv() {
    final StringBuffer b = StringBuffer(headers.join('\t'));
    for (final List<String> row in copyRows ?? rows) {
      b.write('\n${row.join('\t')}');
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        border: Border.all(color: AppTheme.border(context), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (kicker != null) ...<Widget>[
                      Text(
                        kicker!.toUpperCase(),
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: AppTheme.fontSumbu,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 3),
                    ],
                    Text(
                      title,
                      style: TextStyle(
                        color: AppTheme.textColor(context),
                        fontSize: AppTheme.fontJudulKartu,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: _adaRincian ? 'Lihat rincian' : 'Perbesar grafik',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _perbesar(context),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.border(context),
                        width: 0.5,
                      ),
                    ),
                    child: Icon(
                      _adaRincian
                          ? Icons.analytics_outlined
                          : Icons.open_in_full_rounded,
                      size: 16,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          kosong ? const _PesanKosong(height: 180) : chart(false),
          Container(
            margin: const EdgeInsets.only(top: 18),
            padding: const EdgeInsets.only(top: 16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppTheme.border(context), width: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            tableTitle ?? note,
                            style: TextStyle(
                              color: AppTheme.textColor(context),
                              fontSize: AppTheme.fontIsiKecil,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (tableTitle != null) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              note,
                              style: TextStyle(
                                color: AppTheme.textSecondary(context),
                                fontSize: AppTheme.fontSumbu,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () =>
                          salinKeClipboard(context, _tsv(), 'Tabel'),
                      icon: const Icon(Icons.content_paste_rounded, size: 15),
                      label: const Text('Salin ke Excel'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                SimpleGridTable(
                  headers: headers,
                  rows: rows,
                  columnWidths: columnWidths,
                  firstWidth: firstWidth,
                  valueColor: valueColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PesanKosong extends StatelessWidget {
  const _PesanKosong({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Center(
        child: Text(
          'Tidak ada data untuk filter ini.',
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: AppTheme.fontIsiKecil,
          ),
        ),
      ),
    );
  }
}

/// Tabel ringkas di dalam kartu (tinggi maksimal 230, bisa digulir).
/// Untuk tabel yang bisa diurutkan dan berhalaman, lihat DashboardDataTable.
class SimpleGridTable extends StatelessWidget {
  const SimpleGridTable({
    super.key,
    required this.headers,
    required this.rows,
    this.columnWidths = const <double>[84],
    this.firstWidth,
    this.valueColor,
  });

  final List<String> headers;
  final List<List<String>> rows;
  final List<double> columnWidths;
  final double? firstWidth;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final Color border = AppTheme.border(context);
    final bool tetap = firstWidth != null;

    double lebarKolom(int col) =>
        columnWidths[math.min(col - 1, columnWidths.length - 1)];

    Widget sel(int col, String text, TextStyle style) {
      final Text t = Text(
        text,
        style: style,
        textAlign: col == 0 ? TextAlign.start : TextAlign.end,
      );
      if (col == 0) {
        return tetap
            ? SizedBox(width: firstWidth, child: t)
            : Expanded(child: t);
      }
      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: SizedBox(width: lebarKolom(col), child: t),
      );
    }

    Widget baris(List<String> cells, TextStyle style, {TextStyle? angka}) {
      return Row(
        children: <Widget>[
          for (int c = 0; c < cells.length; c++)
            sel(c, cells[c], c > 0 && angka != null ? angka : style),
        ],
      );
    }

    final TextStyle styleHeader = TextStyle(
      color: AppTheme.textSecondary(context),
      fontSize: AppTheme.fontMikro,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
    );
    final TextStyle styleIsi = TextStyle(
      color: AppTheme.textColor(context),
      fontSize: AppTheme.fontKeterangan,
    );
    final TextStyle? styleAngka = valueColor == null
        ? null
        : styleIsi.copyWith(color: valueColor, fontWeight: FontWeight.w700);

    double lebarTetap = 0;
    if (tetap) {
      lebarTetap = firstWidth! + 22;
      for (int c = 1; c < headers.length; c++) {
        lebarTetap += lebarKolom(c) + 8;
      }
    }

    final Widget isi = ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 230),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            color: AppTheme.surfaceMuted(context),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            child: baris(
              headers.map((String h) => h.toUpperCase()).toList(),
              styleHeader,
            ),
          ),
          Flexible(
            child: rows.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(22),
                    child: Center(
                      child: Text(
                        'Tidak ada data untuk filter ini.',
                        style: TextStyle(
                          color: AppTheme.textSecondary(context),
                          fontSize: AppTheme.fontKeterangan,
                        ),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < rows.length; i++)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              border: i == rows.length - 1
                                  ? null
                                  : Border(
                                      bottom: BorderSide(
                                        color: border,
                                        width: 0.5,
                                      ),
                                    ),
                            ),
                            child: baris(rows[i], styleIsi, angka: styleAngka),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: border, width: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: tetap
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: lebarTetap, child: isi),
            )
          : isi,
    );
  }
}
