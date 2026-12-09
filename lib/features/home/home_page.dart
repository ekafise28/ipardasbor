import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons, CupertinoTabBar;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:ipardasbor/features/kumpulan_data/bps/akomodasi_bintang/okupansi_bintang_page.dart'
    show OkupansiBintangPage;
import 'package:ipardasbor/features/kumpulan_data/bps/akomodasi_non_bintang/okupansi_non_bintang_page.dart'
    show OkupansiNonBintangPage;
import 'package:ipardasbor/features/kumpulan_data/bps/wisatawan_mancanegara/wisman_bps_page.dart';
import 'package:ipardasbor/features/kumpulan_data/bps/wisatawan_nusantara/wisnus_bps_page.dart';
import 'package:ipardasbor/features/home/widgets/count_badge.dart';
import 'package:ipardasbor/features/home/widgets/menu_icon_box.dart';
import 'package:ipardasbor/features/kumpulan_data/hotel/data_hotel/data_hotel_page.dart'
    show DataHotelPage;
import 'package:ipardasbor/features/kumpulan_data/ipar_data/data_proyek_page.dart';
import 'package:ipardasbor/features/pengawasan/non_oss/offline/non_oss_queue_store.dart';
import 'package:ipardasbor/features/kumpulan_data/hotel/okupansi_hotel/okupansi_hotel_page.dart'
    show OkupansiHotelPage;
import 'package:ipardasbor/features/pengawasan/pilih_bidang_page.dart';
import 'package:ipardasbor/features/update/app_update_dialog.dart';
import 'package:ipardasbor/shared/region/region_data.dart';
import 'package:ipardasbor/features/pengawasan/ota/baseline_ota_page.dart';
import 'package:ipardasbor/features/notifications/notification_page.dart';
import 'package:ipardasbor/features/notifications/services/notification_service.dart';
import 'package:ipardasbor/shared/widgets/animation.dart';
import 'package:ipardasbor/shared/widgets/list_parts.dart';
import '../kumpulan_data/dashboard_pengawasan/dashboard_hub_page.dart';
import '../../app/app_theme.dart';
import '../kumpulan_data/peta_industri/peta_industri_page.dart';

import '../sinkronisasi/sync_page.dart';
import '../pengawasan/riwayat/riwayat_page.dart';

import 'models/menu_data.dart';
import 'pages/feature_placeholder_page.dart';
import '../settings/settings_page.dart';

import 'widgets/menu_list_tile.dart';
import 'widgets/status_banner.dart';
import 'widgets/welcome_card.dart';

import '../../core/api/api_client.dart';
import '../pengawasan/non_oss/services/non_oss_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  int _tab = 0;

  /// Tab yang pernah dibuka. Tab baru dibangun saat pertama dipilih (lazy).
  final Set<int> _dibuka = <int>{0};

  /// Dinaikkan tiap masuk tab Sinkron supaya antrean dimuat ulang.
  int _syncKunci = 0;

  late final ApiClient _api;
  late final NonOssService _nonOssService;
  final NonOssQueueStore _database = NonOssQueueStore.instance;

  // Animasi masuk bertahap (kartu sambutan + menu).
  late final AnimationController _entrance;

  ServerConnectionStatus _serverStatus = ServerConnectionStatus.checking;
  int _offlineCount = 0;
  int _unreadNotifications = 0;

  @override
  void initState() {
    super.initState();
    WilayahAksesService.instance.refresh(); // tanpa await, berjalan di latar
    _api = ApiClient.shared;
    _nonOssService = NonOssService(_api);

    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _refreshSyncStatus();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) cekPembaruanOtomatis(context);
    });
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  bool _jenisProdukSegar = false;
  bool _sedangMenyegarkan = false;

  /// Unduh jenis produk semua bidang sekali per pembukaan aplikasi.
  /// Kalau gagal, dicoba lagi pada refresh berikutnya.
  Future<void> _segarkanJenisProduk() async {
    if (_jenisProdukSegar || _sedangMenyegarkan) return;
    _sedangMenyegarkan = true;
    try {
      _jenisProdukSegar = await _nonOssService.segarkanSemuaJenisProduk();
    } finally {
      _sedangMenyegarkan = false;
    }
  }

  /// ... Dipanggil saat halaman dibuka, saat pull-to-refresh, dan setelah
  /// kembali dari halaman lain yang mungkin mengubah antrean (mis.
  /// Sinkronisasi, form Non-OSS).
  Future<void> _refreshSyncStatus() async {
    final bool online = await _nonOssService.isServerAvailable();
    if (online) unawaited(_segarkanJenisProduk());
    final int count = await _database.countUnsynced();
    final int unread = await NotificationService.instance.countUnread();

    if (!mounted) return;
    setState(() {
      _serverStatus = online
          ? ServerConnectionStatus.online
          : ServerConnectionStatus.offline;
      _offlineCount = count;
      _unreadNotifications = unread;
    });
  }

  // ---- Definisi menu ----
  static const MenuData _mDashboard = MenuData(
    title: 'Dashboard',
    description: 'Kumpulan menu dashboard',
    icon: Icons.bar_chart_rounded,
    color: AppTheme.menuDashboard,
    backgroundColor: AppTheme.menuDashboardBg,
  );

  static const MenuData _mPetaIndustri = MenuData(
    title: 'Peta Industri',
    description: 'Sebaran usaha pariwisata per provinsi',
    icon: Icons.map_rounded,
    color: AppTheme.menuNonOss,
    backgroundColor: AppTheme.menuNonOssBg,
  );

  static const MenuData _mDataProyek = MenuData(
    title: 'IPAR DATA',
    description: 'Penelusuran data proyek BKPM',
    icon: Icons.manage_search_rounded,
    color: AppTheme.menuNonOss,
    backgroundColor: AppTheme.menuNonOssBg,
  );

  static const MenuData _mDataHotel = MenuData(
    title: 'Data Hotel',
    description: 'Hotel, karyawan, dan kapasitas',
    icon: Icons.hotel_rounded,
    color: AppTheme.menuTampilan,
    backgroundColor: AppTheme.menuTampilanBg,
  );

  static const MenuData _mOkupansiHotel = MenuData(
    title: 'Okupansi Hotel',
    description: 'Tingkat okupansi per provinsi dan hotel',
    icon: Icons.analytics_outlined,
    color: AppTheme.menuKeamanan,
    backgroundColor: AppTheme.menuKeamananBg,
  );

  static const MenuData _mOkupansiBintang = MenuData(
    title: 'Okupansi Bintang',
    description: 'Okupansi akomodasi bintang (BPS)',
    icon: Icons.hotel_class_rounded,
    color: AppTheme.menuOta,
    backgroundColor: AppTheme.menuOtaBg,
  );

  static const MenuData _mOkupansiNonBintang = MenuData(
    title: 'Okupansi Non-Bintang',
    description: 'Okupansi akomodasi non-bintang (BPS)',
    icon: Icons.home_work_rounded,
    color: AppTheme.menuOta,
    backgroundColor: AppTheme.menuOtaBg,
  );

  static const MenuData _mWismanBps = MenuData(
    title: 'Wisatawan Mancanegara',
    description: 'Kunjungan wisman per pintu masuk (BPS)',
    icon: Icons.flight_land_rounded,
    color: AppTheme.menuOta,
    backgroundColor: AppTheme.menuOtaBg,
  );

  static const MenuData _mWisnusBps = MenuData(
    title: 'Wisatawan Nusantara',
    description: 'Perjalanan wisnus per provinsi (BPS)',
    icon: Icons.luggage_rounded,
    color: AppTheme.menuOta,
    backgroundColor: AppTheme.menuOtaBg,
  );

  static const MenuData _mOss = MenuData(
    title: 'Validasi OSS',
    description: 'Verifikasi proyek dan usaha OSS',
    icon: Icons.fact_check_outlined,
    color: AppTheme.menuOss,
    backgroundColor: AppTheme.menuOssBg,
  );

  static const MenuData _mNonOss = MenuData(
    title: 'Pengawasan Non-OSS',
    description: 'Pencatatan usaha di luar OSS',
    icon: Icons.domain_add_outlined,
    color: AppTheme.menuNonOss,
    backgroundColor: AppTheme.menuNonOssBg,
  );

  static const MenuData _mOta = MenuData(
    title: 'Pengawasan OTA',
    description: 'Verifikasi usaha dari platform OTA',
    icon: Icons.travel_explore_rounded,
    color: AppTheme.menuOta,
    backgroundColor: AppTheme.menuOtaBg,
  );

  static const MenuData _mRiwayat = MenuData(
    title: 'Riwayat',
    description: 'Data pengawasan yang telah dilakukan',
    icon: Icons.history_rounded,
    color: AppTheme.menuRiwayat,
    backgroundColor: AppTheme.menuRiwayatBg,
  );

  static const List<MenuData> _pengawasan = <MenuData>[
    _mOss,
    _mNonOss,
    _mOta,
    _mRiwayat,
  ];

  /// Tujuan tiap menu. Judul menu yang tidak terdaftar membuka placeholder.
  static final Map<String, WidgetBuilder> _tujuan = <String, WidgetBuilder>{
    'Dashboard': (_) => const DashboardHubPage(),
    'Peta Industri': (_) => const PetaIndustriPage(),
    'IPAR DATA': (_) => const DataProyekPage(),
    'Data Hotel': (_) => const DataHotelPage(),
    'Okupansi Hotel': (_) => const OkupansiHotelPage(),
    'Okupansi Bintang': (_) => const OkupansiBintangPage(),
    'Okupansi Non-Bintang': (_) => const OkupansiNonBintangPage(),
    'Wisatawan Mancanegara': (_) => const WismanBpsPage(),
    'Wisatawan Nusantara': (_) => const WisnusBpsPage(),
    'Validasi OSS': (_) => const PilihBidangPage(),
    'Pengawasan Non-OSS': (_) =>
        const PilihBidangPage(tujuan: TujuanBidang.nonOss),
    'Pengawasan OTA': (_) => const BaselineOtaPage(),
    'Riwayat': (_) => const RiwayatPage(),
  };

  // Menu Fitur
  Future<void> _openMenu(BuildContext context, MenuData menu) async {
    final WidgetBuilder? tujuan = _tujuan[menu.title];
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: tujuan ?? (_) => FeaturePlaceholderPage(menu: menu),
      ),
    );
    await _refreshSyncStatus();
  }

  void _openSync() => _pilihTab(2);

  void _pilihTab(int i) {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    setState(() {
      _tab = i;
      _dibuka.add(i);
      if (i == 2) _syncKunci++;
    });
    _refreshSyncStatus();
  }

  Future<void> _openNotifications(BuildContext context) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const NotificationPage()));
    await _refreshSyncStatus();
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> halaman = <Widget>[
      _buildBeranda(context),
      _DataTab(onOpen: (MenuData menu) => _openMenu(context, menu)),
      KeyedSubtree(key: ValueKey<int>(_syncKunci), child: const SyncPage()),
      const SettingsPage(),
    ];

    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (bool didPop, Object? hasil) {
        if (!didPop) _pilihTab(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: <Widget>[
            for (int i = 0; i < halaman.length; i++)
              _dibuka.contains(i) ? halaman[i] : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: CupertinoTabBar(
          currentIndex: _tab,
          onTap: _pilihTab,
          backgroundColor: AppTheme.surface(context),
          activeColor: Theme.of(context).colorScheme.primary,
          inactiveColor: AppTheme.textMuted,
          border: Border(
            top: BorderSide(color: AppTheme.border(context), width: 0.5),
          ),
          items: <BottomNavigationBarItem>[
            const BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.house),
              activeIcon: Icon(CupertinoIcons.house_fill),
              label: 'Beranda',
            ),
            const BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.square_grid_2x2),
              activeIcon: Icon(CupertinoIcons.square_grid_2x2_fill),
              label: 'Data',
            ),
            BottomNavigationBarItem(
              icon: _TabIkon(CupertinoIcons.arrow_2_circlepath, _offlineCount),
              label: 'Sinkron',
            ),
            const BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.person_crop_circle),
              activeIcon: Icon(CupertinoIcons.person_crop_circle_fill),
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBeranda(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: SafeArea(
        top: false,
        child: RefreshIndicator.adaptive(
          onRefresh: _refreshSyncStatus,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    StaggeredEntrance(
                      animation: _entrance,
                      index: 0,
                      child: WelcomeCard(
                        serverStatus: _serverStatus,
                        offlineCount: _offlineCount,
                        onTapSyncStatus: _openSync,
                      ),
                    ),
                    StatusBanner(
                      serverStatus: _serverStatus,
                      offlineCount: _offlineCount,
                      onTap: _openSync,
                    ),
                    StaggeredEntrance(
                      animation: _entrance,
                      index: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const SectionLabel('Pengawasan'),
                          _buildPengawasan(context),
                        ],
                      ),
                    ),
                    StaggeredEntrance(
                      animation: _entrance,
                      index: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const SectionLabel('Pintasan'),
                          InsetGroup(
                            indent: InsetGroup.indentIkon,
                            children: <Widget>[
                              for (final MenuData m in <MenuData>[
                                _mDashboard,
                                _mPetaIndustri,
                              ])
                                MenuListTile(
                                  menu: m,
                                  onTap: () => _openMenu(context, m),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Kartu Pengawasan 2 kolom. Tinggi tiap baris mengikuti kartu tertinggi,
  /// jadi aman untuk font scale besar.
  Widget _buildPengawasan(BuildContext context) {
    final List<Widget> baris = <Widget>[];
    for (int i = 0; i < _pengawasan.length; i += 2) {
      if (i > 0) baris.add(const SizedBox(height: 12));
      baris.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (
                int j = i;
                j < i + 2 && j < _pengawasan.length;
                j++
              ) ...<Widget>[
                if (j > i) const SizedBox(width: 12),
                Expanded(
                  child: _PengawasanKartu(
                    menu: _pengawasan[j],
                    onTap: () => _openMenu(context, _pengawasan[j]),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: baris);
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      centerTitle: false,
      toolbarHeight: 68,
      titleSpacing: 16,
      title: Row(
        children: [
          _AppLogo(),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'I-PAR Mobile',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.textColor(context),
                    fontSize: AppTheme.fontJudulHalaman,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Sistem Pengawasan Pariwisata',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.textSecondary(context),
                    fontSize: AppTheme.fontSumbu,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        _AppBarAction(
          tooltip: 'Notifikasi',
          icon: Icons.notifications_none_rounded,
          badgeCount: _unreadNotifications,
          onPressed: () => _openNotifications(context),
        ),
        const SizedBox(width: 10),
      ],
    );
  }
}

// ======================================================================
// Pendukung
// ======================================================================

class _MenuGroup {
  const _MenuGroup(this.title, this.items);

  final String title;
  final List<MenuData> items;
}

class _AppLogo extends StatelessWidget {
  const _AppLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 41,
      height: 41,
      decoration: BoxDecoration(
        gradient: AppTheme.brandGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.location_on_rounded,
        color: Colors.white,
        size: 25,
      ),
    );
  }
}

class _AppBarAction extends StatelessWidget {
  const _AppBarAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.badgeCount = 0,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 3),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.surfaceMuted(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 21, color: AppTheme.textColor(context)),
            ),
            if (badgeCount > 0)
              Positioned(
                right: -2,
                top: -2,
                child: IgnorePointer(child: CountBadge(count: badgeCount)),
              ),
          ],
        ),
      ),
    );
  }
}

class _DataTab extends StatelessWidget {
  const _DataTab({required this.onOpen});

  final ValueChanged<MenuData> onOpen;

  static const List<_MenuGroup> _grup = <_MenuGroup>[
    _MenuGroup('Analisis', <MenuData>[
      _HomePageState._mDashboard,
      _HomePageState._mPetaIndustri,
    ]),
    _MenuGroup('Data Usaha', <MenuData>[
      _HomePageState._mDataProyek,
      _HomePageState._mDataHotel,
      _HomePageState._mOkupansiHotel,
    ]),
    _MenuGroup('Statistik BPS', <MenuData>[
      _HomePageState._mOkupansiBintang,
      _HomePageState._mOkupansiNonBintang,
      _HomePageState._mWismanBps,
      _HomePageState._mWisnusBps,
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data')),
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            sliver: SliverList.list(
              children: <Widget>[
                for (final _MenuGroup g in _grup) ...<Widget>[
                  SectionLabel(g.title),
                  InsetGroup(
                    indent: InsetGroup.indentIkon,
                    children: <Widget>[
                      for (final MenuData m in g.items)
                        MenuListTile(menu: m, onTap: () => onOpen(m)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ikon tab dengan badge angka (dipakai tab Sinkron).
class _TabIkon extends StatelessWidget {
  const _TabIkon(this.icon, this.badge);

  final IconData icon;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Icon(icon),
        if (badge > 0)
          Positioned(
            top: -4,
            right: -10,
            child: IgnorePointer(child: CountBadge(count: badge)),
          ),
      ],
    );
  }
}

class _PengawasanKartu extends StatelessWidget {
  const _PengawasanKartu({required this.menu, required this.onTap});

  final MenuData menu;
  final VoidCallback onTap;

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
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              MenuIconBox(menu: menu, size: 38),
              const SizedBox(height: 12),
              Text(
                menu.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: AppTheme.fontIsi,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                menu.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppTheme.textSecondary(context),
                  fontSize: AppTheme.fontKeterangan,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
