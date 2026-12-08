import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/widgets/line_chart.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/detail_cards.dart' show DetailCard;

/// Peringkat rata-rata okupansi (tertinggi ke terendah) dari deret yang
/// tampil di grafik. Skala batang 0-100%.
class OkupansiRankingCard extends StatefulWidget {
  const OkupansiRankingCard({
    super.key,
    required this.series,
    this.batasAwal = 8,
  });

  final List<MonthlySeries> series;
  final int batasAwal;

  @override
  State<OkupansiRankingCard> createState() => _OkupansiRankingCardState();
}

class _OkupansiRankingCardState extends State<OkupansiRankingCard> {
  bool _semua = false;

  @override
  Widget build(BuildContext context) {
    // Pertahankan warna yang sama dengan grafik: warna ikut posisi asli.
    final List<(int, MonthlySeries)> urut =
        <(int, MonthlySeries)>[
          for (int i = 0; i < widget.series.length; i++) (i, widget.series[i]),
        ]..sort(
          ((int, MonthlySeries) a, (int, MonthlySeries) b) =>
              b.$2.rataRata.compareTo(a.$2.rataRata),
        );

    final bool bisaLipat = urut.length > widget.batasAwal;
    final List<(int, MonthlySeries)> tampil = _semua || !bisaLipat
        ? urut
        : urut.take(widget.batasAwal).toList();

    return DetailCard(
      icon: Icons.leaderboard_rounded,
      title: 'Peringkat Rata-rata',
      count: urut.length,
      countSuffix: ' deret',
      child: urut.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Belum ada data.',
                  style: TextStyle(color: AppTheme.textSecondary(context)),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 8),
                for (int n = 0; n < tampil.length; n++)
                  _BarisPeringkat(
                    urutan: urut.indexOf(tampil[n]) + 1,
                    label: tampil[n].$2.label,
                    nilai: tampil[n].$2.rataRata,
                    warna: AppTheme.warnaDeret(
                      tampil[n].$1,
                      nasional: tampil[n].$2.nasional,
                    ),
                  ),
                if (bisaLipat)
                  Align(
                    alignment: Alignment.center,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _semua = !_semua),
                      icon: Icon(
                        _semua
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 20,
                      ),
                      label: Text(
                        _semua
                            ? 'Ringkas'
                            : 'Tampilkan semua (${formatNumber(urut.length)})',
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _BarisPeringkat extends StatelessWidget {
  const _BarisPeringkat({
    required this.urutan,
    required this.label,
    required this.nilai,
    required this.warna,
  });

  final int urutan;
  final String label;
  final double nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              SizedBox(
                width: 24,
                child: Text(
                  '$urutan',
                  style: TextStyle(
                    fontSize: AppTheme.fontIsiKecil,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTheme.fontIsi,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textColor(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatPersen(nilai, desimal: 2),
                style: TextStyle(
                  fontSize: AppTheme.fontIsi,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textColor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Container(
                height: 9,
                width: double.infinity,
                color: AppTheme.surfaceMuted(context),
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0,
                    end: (nilai / 100).clamp(0.0, 1.0),
                  ),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (BuildContext context, double f, _) =>
                      FractionallySizedBox(
                        widthFactor: nilai <= 0 ? 0 : f.clamp(0.02, 1.0),
                        child: Container(color: warna),
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
