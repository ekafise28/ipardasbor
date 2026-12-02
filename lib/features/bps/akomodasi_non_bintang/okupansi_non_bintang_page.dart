import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/core/network/network_status.dart';
import 'package:ipardasbor/features/bps/akomodasi_non_bintang/models/okupansi_non_bintang_data.dart';
import 'package:ipardasbor/features/bps/akomodasi_non_bintang/models/okupansi_non_bintang_filter.dart';
import 'package:ipardasbor/features/bps/akomodasi_non_bintang/services/okupansi_non_bintang_service.dart';
import 'package:ipardasbor/features/bps/akomodasi_non_bintang/widgets/okupansi_non_bintang_card.dart';
import 'package:ipardasbor/features/bps/akomodasi_non_bintang/widgets/okupansi_non_bintang_chart.dart';
import 'package:ipardasbor/shared/pagination/paginated_list_controller.dart';
import 'package:ipardasbor/shared/pagination/pagination_bar.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show tampilkanPesan;
import 'package:ipardasbor/shared/widgets/app_banner.dart';
import 'package:ipardasbor/shared/widgets/list_filters.dart';
import 'package:ipardasbor/shared/widgets/list_parts.dart';
import 'package:ipardasbor/shared/widgets/page_states.dart';
import 'package:ipardasbor/shared/widgets/skeleton.dart'
    show DataProyekSkeleton;
import 'package:ipardasbor/shared/widgets/tahun_provinsi_filter_sheet.dart';

/// Okupansi Akomodasi Non-Bintang (padanan web /okupansinonbintang, menu BPS).
/// Satu halaman: grafik batang per provinsi dan tahun, lalu rincian berhalaman.
/// Default: tahun terbaru, semua provinsi.
class OkupansiNonBintangPage extends StatefulWidget {
  const OkupansiNonBintangPage({super.key});

  @override
  State<OkupansiNonBintangPage> createState() => _OkupansiNonBintangPageState();
}

class _OkupansiNonBintangPageState extends State<OkupansiNonBintangPage> {
  final OkupansiNonBintangService _service = OkupansiNonBintangService();
  final GlobalKey _kunciRincian = GlobalKey();

  late final PaginatedListController<OkupansiNonBintangRow> _ctrl;

  OkupansiNonBintangFilter _filter = const OkupansiNonBintangFilter();
  OkupansiNonBintangResult? _hasil;

  @override
  void initState() {
    super.initState();
    _ctrl = PaginatedListController<OkupansiNonBintangRow>(
      paged: true,
      fetchPage: _ambilHalaman,
      idOf: (OkupansiNonBintangRow e) => e.kunci,
      perPage: () => _filter.perPage,
      onLoaded: (PageChunk<OkupansiNonBintangRow> c) =>
          _hasil = c.meta! as OkupansiNonBintangResult,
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

  Future<PageChunk<OkupansiNonBintangRow>> _ambilHalaman(int page) async {
    final OkupansiNonBintangResult hasil = await _service.fetch(
      filter: _filter,
      page: page,
    );
    return PageChunk<OkupansiNonBintangRow>(
      items: hasil.items,
      currentPage: hasil.pagination.currentPage,
      hasNext: hasil.pagination.hasNextPage,
      total: hasil.pagination.total,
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

  void _ubahFilter(OkupansiNonBintangFilter baru) {
    setState(() => _filter = baru);
    _ctrl.reload();
  }

  Future<void> _bukaFilter() async {
    final FilterPilihan? p = await showTahunProvinsiFilterSheet(
      context,
      loadOptions: _service.fetchOptions,
      tahun: _filter.tahun,
      provinsi: _filter.provinsi,
      title: 'Filter Okupansi',
      subtitle: 'Tahun dan provinsi',
    );
    if (p == null) return;
    _ubahFilter(_filter.copyWith(tahun: p.tahun, provinsi: p.provinsi));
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
      message: 'Belum ada data okupansi untuk pilihan ini.',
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
        title: const TwoLineTitle(
          title: 'Okupansi Akomodasi Non-Bintang',
          subtitle: 'Per provinsi dan tahun',
        ),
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
        title: 'Data okupansi gagal dimuat',
        message: NetworkStatus.instance.value
            ? 'Tidak ada internet dan data untuk filter ini belum tersimpan. '
                  'Sambungkan internet, lalu coba lagi.'
            : _ctrl.error!,
        onRetry: _ctrl.reload,
      );
    }

    final OkupansiNonBintangResult? h = _hasil;
    if (h == null) return const SizedBox.shrink();

    return RefreshIndicator.adaptive(
      onRefresh: () => _ctrl.reload(showLoading: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        children: <Widget>[
          if (_filter.tahun.isEmpty && h.tahun.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(
                'Tahun terbaru: ${h.tahun.join(', ')}',
                style: TextStyle(
                  fontSize: AppTheme.fontIsiKecil,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OkupansiNonBintangChartCard(chart: h.chart),
          ),
          Padding(
            key: _kunciRincian,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Rincian Data',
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
            for (final OkupansiNonBintangRow item in _ctrl.items)
              OkupansiNonBintangCard(
                key: ValueKey<String>(item.kunci),
                item: item,
              ),
        ],
      ),
    );
  }
}
