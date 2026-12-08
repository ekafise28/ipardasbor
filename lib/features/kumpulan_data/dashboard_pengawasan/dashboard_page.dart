import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart' show AppTheme;
import 'package:ipardasbor/core/api/api_exception.dart';
import 'package:ipardasbor/features/kumpulan_data/dashboard_pengawasan/models/dashboard_data.dart';
import 'package:ipardasbor/features/kumpulan_data/dashboard_pengawasan/models/dashboard_map_model.dart';
import 'package:ipardasbor/features/kumpulan_data/dashboard_pengawasan/services/dashboard_service.dart';
import 'package:ipardasbor/features/kumpulan_data/dashboard_pengawasan/widget/dashboard_chart_table_card.dart';
import 'package:ipardasbor/features/kumpulan_data/dashboard_pengawasan/widget/dashboard_filter_panel.dart'
    show DashboardFilterValues, DashboardFilterPanel;
import 'package:ipardasbor/features/kumpulan_data/dashboard_pengawasan/widget/dashboard_map_section.dart';
import 'package:ipardasbor/features/kumpulan_data/dashboard_pengawasan/widget/dashboard_ranked_bar_chart.dart';
import 'package:ipardasbor/features/pengawasan/non_oss/offline/non_oss_queue_store.dart';
import 'package:ipardasbor/shared/charts/models/chart_series.dart';
import 'package:ipardasbor/shared/utils/json_parse.dart' show asInt;
import 'package:ipardasbor/shared/widgets/page_states.dart';
import 'package:ipardasbor/core/constants/bidang_usaha_constants.dart';
import 'package:ipardasbor/features/kumpulan_data/dashboard_pengawasan/models/dashboard_insight.dart';
import 'package:ipardasbor/shared/widgets/animation.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart';
import 'package:ipardasbor/shared/widgets/list_parts.dart' show TwoLineTitle;
import 'package:ipardasbor/shared/widgets/skeleton.dart';
import 'package:ipardasbor/shared/charts/dashboard_detail_page.dart';
import 'package:ipardasbor/shared/charts/models/rank_data.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with SingleTickerProviderStateMixin {
  final DashboardService _dashboardService = DashboardService();

  late final AnimationController _entrance;

  String get _labelBidang =>
      BidangUsahaOpsi.namaDari(_filterValues.bidangUsaha) ?? 'Usaha Pariwisata';

  DashboardData? _dashboard;
  bool _isLoading = true;
  String? _errorMessage;

  String? _selectedProvince;

  // Jumlah draft Non-OSS di perangkat (tidak ada di server).
  int _localDraftCount = 0;

  DashboardFilterValues _filterValues = DashboardFilterValues.empty;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _loadDashboard();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _loadDashboard({bool showLoading = true}) async {
    if (!mounted) return;

    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final DashboardData result = await _dashboardService
          .getDashboard(
            bidangUsaha: _filterValues.bidangUsaha,
            province: _selectedProvince,
            includeMap: true,
            startDate: _filterValues.startDateApiFormat,
            endDate: _filterValues.endDateApiFormat,
            districtId: _filterValues.districtId,
            dataSource: _filterValues.dataSource,
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw TimeoutException(
                'Server tidak memberikan respons dalam waktu 10 detik.',
              );
            },
          );

      if (!mounted) return;

      // Draft hanya ada di perangkat, jadi dihitung setelah data server ada.
      final int localDraft = await _hitungDraftLokal(result);
      if (!mounted) return;

      final bool isFirstData = _dashboard == null;

      setState(() {
        _dashboard = result;
        _localDraftCount = localDraft;
        _selectedProvince = result.province.slug;
        _isLoading = false;
        _errorMessage = null;
      });

      if (isFirstData) _entrance.forward(from: 0);
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda, '
            'kemudian tekan tombol Coba Lagi.';
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.message.isNotEmpty
            ? error.message
            : 'Server tidak dapat memproses permintaan dashboard.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            'Koneksi ke server gagal. Pastikan internet aktif dan server '
            'dapat diakses.';
      });
    }
  }

  /// Draft hanya ada di SQLite perangkat (tidak dikirim ke server), jadi
  /// dihitung terpisah lalu digabung di tampilan. Kegagalan membaca database
  /// lokal tidak boleh membuat dashboard gagal dimuat.
  Future<int> _hitungDraftLokal(DashboardData data) async {
    // Draft berasal dari form Non-OSS saja.
    final String? sumber = _filterValues.dataSource;
    if (sumber != null && sumber.isNotEmpty && sumber != 'NON OSS') return 0;

    try {
      return await NonOssQueueStore.instance.countDraftsForDashboard(
        provinceId: data.province.id,
        districtId: _filterValues.districtId,
        bidangUsaha: _filterValues.bidangUsaha,
        startDate: _filterValues.startDateApiFormat,
        endDate: _filterValues.endDateApiFormat,
      );
    } catch (_) {
      return 0;
    }
  }

  Future<void> _refreshDashboard() async {
    await _loadDashboard(showLoading: false);
  }

  Future<void> _changeProvince(String province) async {
    if (_selectedProvince == province) return;

    setState(() {
      _selectedProvince = province;
      // Kabupaten milik provinsi lama tidak berlaku di provinsi baru.
      _filterValues = _filterValues.copyWith(clearDistrictId: true);
      _isLoading = true;
      _errorMessage = null;
    });

    await _loadDashboard(showLoading: false);
  }

  void _applyFilters(DashboardFilterValues values) {
    setState(() => _filterValues = values);
    _loadDashboard(); // showLoading: true (default)
  }

  void _resetFilters() {
    setState(() => _filterValues = DashboardFilterValues.empty);
    _loadDashboard(); // showLoading: true (default)
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColorDynamic(context),
      appBar: AppBar(
        title: const TwoLineTitle(
          title: 'Dashboard',
          subtitle: 'Ringkasan Pengawasan Pariwisata',
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _isLoading ? null : () => _loadDashboard(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: Stack(
                children: [
                  _buildBody(),
                  // Penanda tipis saat data sedang diperbarui (filter/muat ulang)
                  // sementara data lama masih tampil.
                  if (_isLoading && _dashboard != null)
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(minHeight: 3),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardContent() {
    if (_isLoading && _dashboard == null) {
      return const DashboardSkeleton();
    }

    if (_errorMessage != null && _dashboard == null) {
      return ConnectionErrorState(
        title: 'Dashboard gagal dimuat',
        message: _errorMessage!,
        isRetrying: _isLoading,
        onRetry: () => _loadDashboard(showLoading: true),
      );
    }

    final DashboardData? dashboard = _dashboard;

    if (dashboard == null) {
      return ConnectionErrorState(
        title: 'Dashboard gagal dimuat',
        message: 'Data dashboard tidak tersedia.',
        isRetrying: _isLoading,
        onRetry: () => _loadDashboard(showLoading: true),
      );
    }

    final points = parseMapPoints(dashboard.map.points);
    final config = MapConfigData.fromJson(dashboard.map.configuration);
    final List<DashboardInsight> insights = buildDashboardInsights(dashboard);

    // Urutan animasi masuk: tiap blok mendapat indeks berikutnya.
    int order = 0;
    Widget staggered(Widget child) {
      return StaggeredEntrance(
        animation: _entrance,
        index: order++,
        step: 0.06,
        child: child,
      );
    }

    final ChartSeriesData districtChart = ChartSeriesData.fromDynamic(
      dashboard.charts.district,
      seriesConfig: const [
        MapEntry('oss', AppTheme.categoryOss),
        MapEntry('non_oss', AppTheme.categoryNonOss),
      ],
      seriesLabelOverride: const {'oss': 'OSS', 'non_oss': 'Non OSS'},
    );

    final ChartSeriesData nibChart = ChartSeriesData.fromDynamic(
      dashboard.charts.district,
      seriesConfig: const [
        MapEntry('nib_ya', AppTheme.answerYes),
        MapEntry('nib_tidak', AppTheme.answerNo),
        MapEntry('nib_tidak_tahu', AppTheme.answerUnknown),
      ],
      seriesLabelOverride: const {
        'nib_ya': 'Memiliki NIB',
        'nib_tidak': 'Tidak Memiliki',
        'nib_tidak_tahu': 'Tidak Tahu',
      },
    );

    final ChartSeriesData otaChart = ChartSeriesData.fromDynamic(
      dashboard.charts.district,
      seriesConfig: const [
        MapEntry('ota_ya', AppTheme.categoryOta),
        MapEntry('ota_tidak', AppTheme.answerNone),
      ],
      seriesLabelOverride: const {
        'ota_ya': 'Terdaftar OTA',
        'ota_tidak': 'Tidak Terdaftar',
      },
    );

    final ChartSeriesData produkChart = ChartSeriesData.fromDynamic(
      dashboard.charts.productType,
      seriesConfig: const [
        MapEntry('oss', AppTheme.categoryOss),
        MapEntry('non_oss', AppTheme.categoryNonOss),
      ],
      seriesLabelOverride: const {
        'total': 'Total',
        'oss': 'OSS',
        'non_oss': 'Non OSS',
      },
    );

    final ChartSeriesData platformChart = ChartSeriesData.fromDynamic(
      dashboard.charts.platform,
      seriesConfig: const [
        MapEntry('jumlah_usaha', AppTheme.categoryOta),
        MapEntry('jumlah_listing', AppTheme.categoryOss),
      ],
      seriesLabelOverride: const {
        'jumlah_usaha': 'Jumlah Usaha',
        'jumlah_listing': 'Jumlah Listing',
      },
      bisaDijumlah: false,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        staggered(_buildKpiHeader(dashboard)),
        const SizedBox(height: 16),

        // Filter Dashboard (ringkas: chip filter aktif + bottom sheet)
        // =================================================
        staggered(
          DashboardFilterPanel(
            districtOptions: dashboard.filterOptions.districts,
            dataSourceOptions: dashboard.filterOptions.dataSources,
            initialValues: _filterValues,
            isLoading: _isLoading,
            onApply: _applyFilters,
            onReset: _resetFilters,
          ),
        ),

        if (insights.isNotEmpty) ...[
          const SizedBox(height: 22),
          staggered(_buildInsightsPanel(insights)),
        ],

        const SizedBox(height: 22),
        staggered(_buildRingkasan(dashboard)),

        // SEBARAN PENGAWASAN PER KABUPATEN/KOTA (Top 10 | tabel lengkap)
        // ============================================================
        const SizedBox(height: 24),
        staggered(
          _ringkas(
            DashboardChartTableCard(
              title: 'Sebaran Pengawasan per Kabupaten/Kota',
              subtitle: 'Perbandingan data OSS, Non OSS, dan total pengawasan.',
              chartData: districtChart,
              chartBuilder: (context, showTable) =>
                  DashboardRowList(data: districtChart, onShowAll: showTable),
              columns: const ['Kabupaten', 'OSS', 'Non OSS', 'Total'],
              columnColors: const [
                null,
                AppTheme.categoryOss,
                AppTheme.categoryNonOss,
                AppTheme.categoryTotal,
              ],
              rows: dashboard.districtRecap.map((row) {
                return [
                  row['nama_kabupaten']?.toString() ?? '-',
                  row['oss']?.toString() ?? '0',
                  row['non_oss']?.toString() ?? '0',
                  row['total']?.toString() ?? '0',
                ];
              }).toList(),
            ),
          ),
        ),

        // LEGALITAS NIB (grafik | tabel)
        // ============================================================
        const SizedBox(height: 16),
        staggered(
          _ringkas(
            DashboardChartTableCard(
              title: 'Legalitas NIB $_labelBidang',
              subtitle: 'Kepemilikan NIB berdasarkan Kabupaten/Kota.',
              chartData: nibChart,
              chartBuilder: (context, showTable) =>
                  DashboardRowList(data: nibChart, onShowAll: showTable),
              columns: const [
                'Kabupaten',
                'Memiliki NIB',
                'Tidak Memiliki',
                'Tidak Tahu',
                'Total',
              ],
              columnColors: const [
                null,
                AppTheme.answerYes,
                AppTheme.answerNo,
                AppTheme.answerUnknown,
                AppTheme.categoryTotal,
              ],
              rows: dashboard.districtRecap.map((row) {
                return [
                  row['nama_kabupaten']?.toString() ?? '-',
                  row['nib_ya']?.toString() ?? '0',
                  row['nib_tidak']?.toString() ?? '0',
                  row['nib_tidak_tahu']?.toString() ?? '0',
                  row['total']?.toString() ?? '0',
                ];
              }).toList(),
            ),
          ),
        ),

        // STATUS PENDAFTARAN PLATFORM OTA (grafik | tabel)
        // ============================================================
        const SizedBox(height: 16),
        staggered(
          _ringkas(
            DashboardChartTableCard(
              title: 'Status Pendaftaran Platform OTA',
              subtitle: 'Perbandingan usaha terdaftar dan tidak terdaftar OTA.',
              chartData: otaChart,
              chartBuilder: (context, showTable) =>
                  DashboardRowList(data: otaChart, onShowAll: showTable),
              columns: const [
                'Kabupaten',
                'Terdaftar OTA',
                'Tidak Terdaftar',
                'Total',
              ],
              columnColors: const [
                null,
                AppTheme.categoryOta,
                AppTheme.answerNone,
                AppTheme.categoryTotal,
              ],
              rows: dashboard.districtRecap.map((row) {
                return [
                  row['nama_kabupaten']?.toString() ?? '-',
                  row['ota_ya']?.toString() ?? '0',
                  row['ota_tidak']?.toString() ?? '0',
                  row['total']?.toString() ?? '0',
                ];
              }).toList(),
            ),
          ),
        ),

        // SEBARAN PLATFORM OTA (grafik | tabel)
        // ============================================================
        if (platformChart.labels.isNotEmpty) ...[
          const SizedBox(height: 16),
          staggered(
            _ringkas(
              DashboardChartTableCard(
                title: 'Sebaran Platform OTA',
                subtitle: 'Jumlah usaha dan listing pada setiap platform.',
                chartData: platformChart,
                columns: const ['Platform', 'Jumlah Usaha', 'Jumlah Listing'],
                columnColors: const [
                  null,
                  AppTheme.categoryOta,
                  AppTheme.categoryOss,
                ],
                rows: dashboard.platformRecap.map((row) {
                  return [
                    row['nama_platform']?.toString() ?? '-',
                    row['jumlah_usaha']?.toString() ?? '0',
                    row['jumlah_listing']?.toString() ?? '0',
                  ];
                }).toList(),
              ),
              itemLabel: 'platform',
            ),
          ),
        ],

        // JENIS PRODUK (grafik | tabel)
        // ============================================================
        const SizedBox(height: 16),
        staggered(
          _ringkas(
            DashboardChartTableCard(
              title: 'Jenis Produk',
              subtitle: 'Komposisi jenis produk berdasarkan sumber data.',
              chartData: produkChart,
              chartBuilder: (context, showTable) => DashboardRowList(
                data: produkChart,
                itemLabel: 'jenis produk',
                onShowAll: showTable,
              ),
              columns: const ['Jenis Produk', 'OSS', 'Non OSS', 'Total'],
              columnColors: const [
                null,
                AppTheme.categoryOss,
                AppTheme.categoryNonOss,
                AppTheme.categoryTotal,
              ],
              rows: dashboard.productTypeRecap.map((row) {
                return [
                  row['jenis_produk']?.toString() ?? '-',
                  row['oss']?.toString() ?? '0',
                  row['non_oss']?.toString() ?? '0',
                  row['total']?.toString() ?? '0',
                ];
              }).toList(),
            ),
            itemLabel: 'jenis produk',
          ),
        ),

        if (_errorMessage != null) ...[
          const SizedBox(height: 18),
          _buildRefreshWarning(),
        ],
        if (dashboard.map.displayed && points.isNotEmpty)
          const SizedBox(height: 48),
        DashboardMapSection(points: points, config: config),
      ],
    );
  }

  /// Mengubah kartu grafik lengkap menjadi kartu ringkas. Sentuh kartu untuk
  /// membuka [kartu] utuh di halaman rinci.
  Widget _ringkas(
    DashboardChartTableCard kartu, {
    String itemLabel = 'kabupaten/kota',
  }) {
    return _KartuRingkas(
      title: kartu.title,
      subtitle: kartu.subtitle,
      preview: DashboardRowList(
        data: kartu.chartData,
        itemLabel: itemLabel,
        topN: 3,
        ringkas: true,
      ),
      dataset: RankDataset(
        title: kartu.title,
        subtitle: kartu.subtitle,
        data: kartu.chartData,
        columns: kartu.columns,
        rows: kartu.rows,
        columnColors: kartu.columnColors,
        itemLabel: itemLabel,
      ),
    );
  }

  Widget _buildBody() {
    return RefreshIndicator.adaptive(
      onRefresh: _refreshDashboard,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double contentWidth = constraints.maxWidth >= 1100
              ? 1080
              : constraints.maxWidth;

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: contentWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_buildDashboardContent()],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Header KPI: Total Pengawasan sebagai angka utama, cincin persentase
  /// verifikasi selesai, jumlah selesai/draft, periode, dan pilihan provinsi.
  Widget _buildKpiHeader(DashboardData dashboard) {
    final DashboardSummary summary = dashboard.summary;

    // Draft lokal belum ada di server, jadi ditambahkan ke total dan Draft.
    final int totalDenganDraft = summary.total + _localDraftCount;
    final int draftTotal = summary.draft + _localDraftCount;
    final double persenSelesai = totalDenganDraft <= 0
        ? 0.0
        : (summary.completed * 100 / totalDenganDraft)
              .clamp(0.0, 100.0)
              .toDouble();

    final List<ProvinceOption> provinces = dashboard.filterOptions.provinces;
    final List<DistrictOption> districts = dashboard.filterOptions.districts;
    // Terisi hanya kalau akses user terkunci ke satu kabupaten/kota.
    final String? kabupatenTerkunci = districts.length == 1
        ? districts.first.name
        : null;

    final bool provinceExists = provinces.any(
      (item) => item.slug == _selectedProvince,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.analytics_rounded,
                          color: Colors.white.withValues(alpha: 0.86),
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Total Pengawasan',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.86),
                            fontSize: AppTheme.fontIsi,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: CountUpText(
                        value: totalDenganDraft,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                          height: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dashboard.province.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (kabupatenTerkunci != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          kabupatenTerkunci,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: AppTheme.fontIsiKecil,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _RingGauge(percentage: persenSelesai),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _KpiPill(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Selesai',
                  value: summary.completed,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiPill(
                  icon: Icons.edit_note_rounded,
                  label: 'Draft',
                  value: draftTotal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_rounded,
                  color: Colors.white,
                  size: 19,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    dashboard.period.label.isEmpty
                        ? 'Semua periode'
                        : dashboard.period.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: AppTheme.fontIsi,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (provinces.isNotEmpty) ...[
            const SizedBox(height: 14),
            PickerFormField<String>(
              label: 'Pilih Provinsi',
              value: provinceExists ? _selectedProvince : null,
              options: <(String, String)>[
                for (final item in provinces) (item.slug, item.name),
              ],
              enabled: !_isLoading,
              onChanged: (String? value) {
                if (value != null) _changeProvince(value);
              },
              valueStyle: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                labelText: 'Pilih Provinsi',
                labelStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: AppTheme.fontIsi,
                ),
                prefixIcon: const Icon(
                  Icons.location_on_outlined,
                  color: Colors.white,
                  size: 20,
                ),
                suffixIcon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: Colors.white,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.13),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInsightsPanel(List<DashboardInsight> insights) {
    return _DashboardPanel(
      title: 'Sorotan',
      subtitle: 'Temuan otomatis dari data pada periode terpilih.',
      icon: Icons.insights_rounded,
      iconColor: AppTheme.primaryColor,
      child: Column(
        children: [
          for (int i = 0; i < insights.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: 14),
              Divider(height: 1, color: AppTheme.border(context)),
              const SizedBox(height: 14),
            ],
            _InsightTile(insight: insights[i]),
          ],
        ],
      ),
    );
  }

  /// Satu kartu: proporsi OSS/Non-OSS dan dua indikator kepatuhan (NIB, OTA).
  /// Total pengawasan dan verifikasi selesai sudah ada di header.
  Widget _buildRingkasan(DashboardData dashboard) {
    final DashboardSummary s = dashboard.summary;
    final int dasar = s.oss + s.nonOss;

    int nibYa = 0;
    int nibTotal = 0;
    int otaYa = 0;
    int otaTotal = 0;
    for (final Map<String, dynamic> row in dashboard.districtRecap) {
      final int ya = asInt(row['nib_ya']);
      nibYa += ya;
      nibTotal += ya + asInt(row['nib_tidak']) + asInt(row['nib_tidak_tahu']);
      final int oya = asInt(row['ota_ya']);
      otaYa += oya;
      otaTotal += oya + asInt(row['ota_tidak']);
    }

    return _DashboardPanel(
      title: 'Ringkasan',
      subtitle: 'Sumber data dan tingkat kepatuhan pada periode terpilih.',
      icon: Icons.donut_large_rounded,
      iconColor: AppTheme.categoryTotal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (dasar > 0) ...<Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 10,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (s.oss > 0)
                      Expanded(
                        flex: s.oss,
                        child: const ColoredBox(color: AppTheme.categoryOss),
                      ),
                    if (s.nonOss > 0)
                      Expanded(
                        flex: s.nonOss,
                        child: const ColoredBox(color: AppTheme.categoryNonOss),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          _CompositionRow(
            label: 'OSS',
            value: s.oss,
            percentage: _percentage(s.oss, dasar),
            color: AppTheme.categoryOss,
          ),
          const SizedBox(height: 12),
          _CompositionRow(
            label: 'Non-OSS',
            value: s.nonOss,
            percentage: _percentage(s.nonOss, dasar),
            color: AppTheme.categoryNonOss,
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: AppTheme.border(context)),
          const SizedBox(height: 18),
          _IndikatorRow(
            label: 'Memiliki NIB',
            nilai: nibYa,
            total: nibTotal,
            color: AppTheme.answerYes,
          ),
          const SizedBox(height: 16),
          _IndikatorRow(
            label: 'Terdaftar di platform OTA',
            nilai: otaYa,
            total: otaTotal,
            color: AppTheme.categoryOta,
          ),
        ],
      ),
    );
  }

  Widget _buildRefreshWarning() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppTheme.warning),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              'Data terbaru gagal dimuat. Data sebelumnya masih ditampilkan.',
              style: TextStyle(
                color: AppTheme.tintForeground(context, AppTheme.warning),
                fontSize: AppTheme.fontIsi,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _percentage(int value, int total) {
    if (total <= 0) return 0;

    return (value / total * 100).clamp(0, 100).toDouble();
  }
}

// ======================================================================
// Header KPI
// ======================================================================

/// Cincin persentase verifikasi selesai di header.
class _RingGauge extends StatelessWidget {
  const _RingGauge({required this.percentage});

  final double percentage;

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.of(context).disableAnimations;

    return Semantics(
      label: 'Verifikasi selesai ${percentage.toStringAsFixed(1)} persen',
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: 0,
            end: (percentage / 100).clamp(0.0, 1.0),
          ),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return SizedBox(
              width: 94,
              height: 94,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(94, 94),
                    painter: _RingGaugePainter(value),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(value * 100).round()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        'Selesai',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RingGaugePainter extends CustomPainter {
  _RingGaugePainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const double stroke = 9;
    final Offset center = size.center(Offset.zero);
    final double radius = size.width / 2 - stroke / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withValues(alpha: 0.18),
    );

    if (progress <= 0) return;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = AppTheme.hijauNeon,
    );
  }

  @override
  bool shouldRepaint(_RingGaugePainter old) => old.progress != progress;
}

class _KpiPill extends StatelessWidget {
  const _KpiPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.86),
                fontSize: AppTheme.fontIsiKecil,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          CountUpText(
            value: value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// Sorotan
// ======================================================================

class _InsightTile extends StatelessWidget {
  const _InsightTile({required this.insight});

  final DashboardInsight insight;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: insight.color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(insight.icon, color: insight.color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                insight.title,
                style: TextStyle(
                  color: AppTheme.textSecondary(context),
                  fontSize: AppTheme.fontIsiKecil,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                insight.body,
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ======================================================================
// Kartu & panel
// ======================================================================

class _DashboardPanel extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Widget child;

  const _DashboardPanel({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        border: Border.all(color: AppTheme.border(context), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: AppTheme.textColor(context),
                        fontSize: AppTheme.fontJudulKartu,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: AppTheme.fontIsiKecil,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _CompositionRow extends StatelessWidget {
  final String label;
  final int value;
  final double percentage;
  final Color color;

  const _CompositionRow({
    required this.label,
    required this.value,
    required this.percentage,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final double safePercentage = percentage.clamp(0, 100).toDouble();

    return Row(
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: AppTheme.textColor(context),
              fontSize: AppTheme.fontIsi,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          formatNumber(value),
          style: TextStyle(
            color: AppTheme.textColor(context),
            fontSize: AppTheme.fontIsi,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 58,
          child: Text(
            '${safePercentage.toStringAsFixed(1)}%',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: color,
              fontSize: AppTheme.fontIsiKecil,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Satu indikator kepatuhan: persentase, batang tipis, dan angka asli.
class _IndikatorRow extends StatelessWidget {
  const _IndikatorRow({
    required this.label,
    required this.nilai,
    required this.total,
    required this.color,
  });

  final String label;
  final int nilai;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final double rasio = total <= 0 ? 0 : (nilai / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: AppTheme.fontIsi,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${(rasio * 100).round()}%',
              style: TextStyle(
                color: AppTheme.tintForeground(context, color),
                fontSize: AppTheme.fontJudulKartu,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 8,
            width: double.infinity,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: ColoredBox(color: AppTheme.surfaceMuted(context)),
                ),
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: rasio,
                    heightFactor: 1,
                    child: ColoredBox(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${formatNumber(nilai)} dari ${formatNumber(total)} usaha',
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: AppTheme.fontKeterangan,
          ),
        ),
      ],
    );
  }
}

/// Kartu ringkas: judul, teaser, dan petunjuk "Lihat rincian". Sentuh di
/// mana saja pada kartu untuk membuka [detail] di halaman sendiri.
class _KartuRingkas extends StatelessWidget {
  const _KartuRingkas({
    required this.title,
    required this.subtitle,
    required this.preview,
    required this.dataset,
  });

  final String title;
  final String subtitle;
  final Widget preview;
  final RankDataset dataset;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface(context),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        side: BorderSide(color: AppTheme.border(context), width: 0.5),
      ),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DashboardDetailPage(dataset: dataset),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: AppTheme.fontJudulKartu,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  color: AppTheme.textSecondary(context),
                  fontSize: AppTheme.fontIsiKecil,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              preview,
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'Lihat rincian',
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: AppTheme.fontIsiKecil,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppTheme.primaryColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
