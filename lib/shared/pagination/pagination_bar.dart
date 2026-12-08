import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart';

/// Bar paginasi di dasar layar: pilih jumlah per halaman, rentang data yang
/// tampil, dan tombol sebelumnya/berikutnya. Dipasang di
/// Scaffold.bottomNavigationBar supaya FAB otomatis berada di atasnya.
class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.perPage,
    required this.total,
    required this.onPageChanged,
    required this.onPerPageChanged,
    this.enabled = true,
  });

  static const List<int> opsi = <int>[10, 25, 50];

  final int currentPage;
  final int totalPages;
  final int perPage;
  final int total;
  final bool enabled;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPerPageChanged;

  Future<void> _pilihPerPage(BuildContext context) async {
    final int? n = await showOptionSheet<int>(
      context,
      title: 'Jumlah per halaman',
      selected: perPage,
      opsi: <OpsiSheet<int>>[
        for (final int o in opsi)
          OpsiSheet<int>(value: o, label: '$o per halaman'),
      ],
    );
    if (n != null && n != perPage) onPerPageChanged(n);
  }

  @override
  Widget build(BuildContext context) {
    final bool adaSebelum = enabled && currentPage > 1;
    final bool adaBerikut = enabled && currentPage < totalPages;

    final int awal = total == 0 ? 0 : (currentPage - 1) * perPage + 1;
    final int akhir = math.min(currentPage * perPage, total);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        border: Border(top: BorderSide(color: AppTheme.border(context))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
          child: Row(
            children: <Widget>[
              Opacity(
                opacity: enabled ? 1 : 0.5,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: enabled ? () => _pilihPerPage(context) : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceMuted(context),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          '$perPage',
                          style: const TextStyle(
                            fontSize: AppTheme.fontIsi,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.unfold_more_rounded,
                          size: 16,
                          color: AppTheme.textSecondary(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '$awal–$akhir dari $total',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppTheme.fontIsi,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Halaman $currentPage dari $totalPages',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppTheme.fontKeterangan,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Sebelumnya',
                style: IconButton.styleFrom(minimumSize: const Size(40, 40)),
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: adaSebelum
                    ? () => onPageChanged(currentPage - 1)
                    : null,
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Berikutnya',
                style: IconButton.styleFrom(minimumSize: const Size(40, 40)),
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: adaBerikut
                    ? () => onPageChanged(currentPage + 1)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Perilaku gulir untuk halaman daftar: tombol "kembali ke atas" yang
/// muncul setelah digulir cukup jauh, dan pemicu muat berikutnya saat
/// mendekati ujung bawah.
///
/// Pemakaian: panggil [initBackToTop] di initState dan [disposeBackToTop]
/// di dispose, pasang [scroll] ke ListView (`controller: scroll`), isi
/// [onNearBottom], lalu pakai [buildBackToTopFab] sebagai
/// floatingActionButton.
mixin BackToTopMixin<T extends StatefulWidget> on State<T> {
  final ScrollController scroll = ScrollController();

  bool _showBackToTop = false;

  static const double _jarakTampil = 400;
  static const double _jarakDekatBawah = 200;

  /// Dipanggil berulang saat gulir sudah dekat ujung bawah. Halaman
  /// bertanggung jawab mengabaikan panggilan yang tidak perlu (sedang
  /// memuat, sudah habis, dan sebagainya).
  void onNearBottom();

  void initBackToTop() => scroll.addListener(_onScrollInternal);

  void disposeBackToTop() => scroll.dispose();

  /// Menyembunyikan tombol tanpa setState; panggil di dalam setState
  /// halaman (mis. saat daftar diganti skeleton dan posisi kembali ke 0).
  void hideBackToTop() => _showBackToTop = false;

  void jumpKeAtas() {
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void scrollKeAtas() {
    if (!scroll.hasClients) return;
    scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
    );
  }

  /// Tombol "kembali ke atas", atau null kalau belum perlu tampil.
  /// [enabled] false menyembunyikannya walau sudah digulir jauh (mis. saat
  /// daftar kosong atau error).
  FloatingActionButton? buildBackToTopFab({bool enabled = true}) {
    if (!_showBackToTop || !enabled) return null;
    return FloatingActionButton.small(
      onPressed: scrollKeAtas,
      backgroundColor: AppTheme.primaryColor,
      foregroundColor: Colors.white,
      tooltip: 'Kembali ke atas',
      child: const Icon(Icons.keyboard_arrow_up_rounded),
    );
  }

  void _onScrollInternal() {
    if (!scroll.hasClients) return;
    final ScrollPosition pos = scroll.position;

    final bool perluTampil = pos.pixels > _jarakTampil;
    if (perluTampil != _showBackToTop) {
      setState(() => _showBackToTop = perluTampil);
    }

    if (pos.pixels >= pos.maxScrollExtent - _jarakDekatBawah) {
      onNearBottom();
    }
  }
}
