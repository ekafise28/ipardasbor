import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/core/network/network_status.dart';
import 'package:ipardasbor/shared/pagination/pagination_bar.dart'
    show PaginationBar;
import 'package:ipardasbor/shared/pagination/pagination_info.dart';
import 'package:ipardasbor/shared/pagination/paginated_list_controller.dart';
import 'package:ipardasbor/shared/report/paged_report_service.dart';
import 'package:ipardasbor/shared/report/tahun_provinsi_filter.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show tampilkanPesan;
import 'package:ipardasbor/shared/widgets/app_banner.dart';
import 'package:ipardasbor/shared/widgets/list_filters.dart';
import 'package:ipardasbor/shared/widgets/list_parts.dart';
import 'package:ipardasbor/shared/widgets/page_states.dart';
import 'package:ipardasbor/shared/widgets/skeleton.dart'
    show DataProyekSkeleton;
import 'package:ipardasbor/shared/widgets/tahun_provinsi_filter_sheet.dart';

/// Catatan "Tahun terbaru: ..." di atas grafik, tampil hanya bila pengguna
/// belum memilih tahun dan server memakai tahun terbaru.
class TahunTerbaruNote extends StatelessWidget {
  const TahunTerbaruNote({
    super.key,
    required this.filter,
    required this.tahun,
  });

  final TahunProvinsiFilter filter;

  /// Tahun yang benar-benar dipakai server (dari meta hasil).
  final List<int> tahun;

  @override
  Widget build(BuildContext context) {
    if (filter.tahun.isNotEmpty || tahun.isEmpty) return const SizedBox.shrink();
    return Text(
      'Tahun terbaru: ${tahun.join(', ')}',
      style: TextStyle(
        fontSize: AppTheme.fontIsiKecil,
        color: AppTheme.textSecondary(context),
      ),
    );
  }
}

/// Kerangka halaman laporan BPS: filter di AppBar, chip filter aktif,
/// bagian atas (ringkasan/grafik) yang diisi [headers], lalu rincian
/// berhalaman berupa kartu dari [itemBuilder].
///
/// [I] = tipe satu baris rincian, [R] = tipe hasil satu halaman dari server.
class PagedReportPage<I, R> extends StatefulWidget {
  const PagedReportPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.filterTitle,
    required this.filterSubtitle,
    required this.sectionTitle,
    required this.emptyMessage,
    required this.service,
    required this.items,
    required this.pagination,
    required this.keyOf,
    required this.headers,
    required this.itemBuilder,
    this.errorTitle = 'Data gagal dimuat',
    this.initialFilter = const TahunProvinsiFilter(),
    this.tampilPintu = false,
    this.emptyReplacesPage = false,
  });

  final String title;
  final String subtitle;
  final String filterTitle;
  final String filterSubtitle;
  final String sectionTitle;
  final String emptyMessage;
  final String errorTitle;

  final PagedReportService<R> service;
  final List<I> Function(R hasil) items;
  final PaginationInfo Function(R hasil) pagination;
  final String Function(I item) keyOf;

  /// Widget di atas rincian (ringkasan, grafik). Halaman memberi jarak
  /// tepi dan jarak antarwidget.
  final List<Widget> Function(
    BuildContext context,
    R hasil,
    TahunProvinsiFilter filter,
  )
  headers;
  final Widget Function(I item) itemBuilder;

  final TahunProvinsiFilter initialFilter;

  /// true = sheet filter menampilkan Pintu Masuk.
  final bool tampilPintu;

  /// true = tanpa data sama sekali, seluruh halaman diganti keadaan kosong
  /// (bukan ringkasan/grafik bernilai nol).
  final bool emptyReplacesPage;

  @override
  State<PagedReportPage<I, R>> createState() => _PagedReportPageState<I, R>();
}

class _PagedReportPageState<I, R> extends State<PagedReportPage<I, R>> {
  final GlobalKey _kunciRincian = GlobalKey();

  late final PaginatedListController<I> _ctrl;
  late TahunProvinsiFilter _filter = widget.initialFilter;
  R? _hasil;

  @override
  void initState() {
    super.initState();
    _ctrl = PaginatedListController<I>(
      paged: true,
      fetchPage: _ambilHalaman,
      idOf: (I e) => widget.keyOf(e),
      perPage: () => _filter.perPage,
      onLoaded: (PageChunk<I> c) => _hasil = c.meta as R,
      onSilentError: _snack,
    )..addListener(_onCtrl);
    _ctrl.reload();
  }

  @override
  void dispose() {
    _ctrl
      ..removeListener(_onCtrl)
      ..dispose();
    super.dispose();
  }

  Future<PageChunk<I>> _ambilHalaman(int page) async {
    final R hasil = await widget.service.fetch(filter: _filter, page: page);
    final PaginationInfo p = widget.pagination(hasil);
    return PageChunk<I>(
      items: widget.items(hasil),
      currentPage: p.currentPage,
      hasNext: p.hasNextPage,
      total: p.total,
      meta: hasil,
    );
  }

  void _onCtrl() {
    if (!mounted) return;
    setState(() {});
  }

  void _snack(String pesan) {
    if (!mounted) return;
    tampilkanPesan(context, pesan);
  }

  void _keRincian() {
    final BuildContext? c = _kunciRincian.currentContext;
    if (c == null) return;
    Scrollable.ensureVisible(
      c,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  /* ---------- filter ---------- */

  void _ubahFilter(TahunProvinsiFilter baru) {
    setState(() => _filter = baru);
    _ctrl.reload();
  }

  Future<void> _bukaFilter() async {
    final FilterPilihan? p = await showTahunProvinsiFilterSheet(
      context,
      loadOptions: widget.service.fetchOptions,
      tahun: _filter.tahun,
      pintuMasuk: _filter.pintuMasuk,
      provinsi: _filter.provinsi,
      tampilPintu: widget.tampilPintu,
      title: widget.filterTitle,
      subtitle: widget.filterSubtitle,
    );
    if (p == null) return;
    _ubahFilter(
      _filter.copyWith(
        tahun: p.tahun,
        pintuMasuk: widget.tampilPintu ? p.pintuMasuk : null,
        provinsi: p.provinsi,
      ),
    );
  }

  List<FilterChipData> _chipFilterAktif() => <FilterChipData>[
    for (final int t in _filter.tahun)
      FilterChipData(
        label: 'Tahun $t',
        onRemove: () => _ubahFilter(
          _filter.copyWith(
            tahun: _filter.tahun.where((int e) => e != t).toList(),
          ),
        ),
      ),
    for (final String p in _filter.pintuMasuk)
      FilterChipData(
        label: p,
        onRemove: () => _ubahFilter(
          _filter.copyWith(
            pintuMasuk: _filter.pintuMasuk.where((String e) => e != p).toList(),
          ),
        ),
      ),
    for (final String p in _filter.provinsi)
      FilterChipData(
        label: p,
        onRemove: () => _ubahFilter(
          _filter.copyWith(
            provinsi: _filter.provinsi.where((String e) => e != p).toList(),
          ),
        ),
      ),
  ];

  /* ---------- tampilan ---------- */

  Widget? _buildPaginasi() {
    if (_ctrl.error != null || _ctrl.total == 0) return null;
    return PaginationBar(
      currentPage: _ctrl.currentPage,
      totalPages: _ctrl.totalPages,
      perPage: _filter.perPage,
      total: _ctrl.total,
      enabled: !_ctrl.loadingFirst,
      onPageChanged: (int n) {
        _ctrl.goToPage(n);
        WidgetsBinding.instance.addPostFrameCallback((_) => _keRincian());
      },
      onPerPageChanged: (int n) => _ubahFilter(_filter.copyWith(perPage: n)),
    );
  }

  Widget _buildKosong() {
    return EmptyListState(
      icon: Icons.inbox_outlined,
      title: 'Belum ada data',
      message: widget.emptyMessage,
      actionLabel: _filter.hasActiveFilter ? 'Kembali ke default' : null,
      onAction: _filter.hasActiveFilter
          ? () => _ubahFilter(_filter.reset())
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColorDynamic(context),
      bottomNavigationBar: _buildPaginasi(),
      appBar: AppBar(
        title: TwoLineTitle(title: widget.title, subtitle: widget.subtitle),
        actions: <Widget>[
          FilterAction(
            onPressed: _bukaFilter,
            activeCount: _filter.jumlahFilterSheet,
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          const OfflineBanner(),
          Builder(
            builder: (BuildContext context) {
              final List<FilterChipData> chips = _chipFilterAktif();
              if (chips.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ActiveFilterChips(
                  chips: chips,
                  onResetAll: () => _ubahFilter(_filter.reset()),
                ),
              );
            },
          ),
          if (_ctrl.loadingFirst && _hasil != null)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(child: _buildIsi(context)),
        ],
      ),
    );
  }

  Widget _buildIsi(BuildContext context) {
    if (_ctrl.loadingFirst && _hasil == null) {
      return const DataProyekSkeleton();
    }

    if (_ctrl.error != null) {
      return ConnectionErrorState(
        title: widget.errorTitle,
        message: NetworkStatus.instance.value
            ? 'Tidak ada internet dan data untuk filter ini belum tersimpan. '
                  'Sambungkan internet, lalu coba lagi.'
            : _ctrl.error!,
        onRetry: _ctrl.reload,
      );
    }

    final R? h = _hasil;
    if (h == null) return const SizedBox.shrink();

    if (widget.emptyReplacesPage && _ctrl.total == 0) {
      return RefreshIndicator.adaptive(
        onRefresh: () => _ctrl.reload(showLoading: false),
        child: ScrollableFill(child: _buildKosong()),
      );
    }

    final List<Widget> atas = widget.headers(context, h, _filter);

    return RefreshIndicator.adaptive(
      onRefresh: () => _ctrl.reload(showLoading: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        children: <Widget>[
          for (int i = 0; i < atas.length; i++)
            Padding(
              padding: EdgeInsets.fromLTRB(16, i == 0 ? 0 : 12, 16, 0),
              child: atas[i],
            ),
          Padding(
            key: _kunciRincian,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    widget.sectionTitle,
                    style: TextStyle(
                      fontSize: AppTheme.fontJudulKartu,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textColor(context),
                    ),
                  ),
                ),
                Text(
                  '${_ctrl.total} data',
                  style: TextStyle(
                    fontSize: AppTheme.fontIsiKecil,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          if (_ctrl.items.isEmpty)
            _buildKosong()
          else
            for (final I item in _ctrl.items) widget.itemBuilder(item),
        ],
      ),
    );
  }
}