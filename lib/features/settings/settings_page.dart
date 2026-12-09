import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/core/api/api_client.dart';
import 'package:ipardasbor/features/authentication/models/auth_user.dart';
import 'package:ipardasbor/features/authentication/services/auth_service.dart';
import 'package:ipardasbor/features/home/models/menu_data.dart';
import 'package:ipardasbor/features/home/pages/feature_placeholder_page.dart';
import 'package:ipardasbor/features/home/widgets/menu_list_tile.dart';
import 'package:ipardasbor/features/keamanan/keamanan_page.dart';
import 'package:ipardasbor/features/pengawasan/non_oss/offline/auto_sync_controller.dart';
import 'package:ipardasbor/features/pengawasan/non_oss/offline/non_oss_queue_store.dart';
import 'package:ipardasbor/features/pengawasan/non_oss/offline/sync_service.dart';
import 'package:ipardasbor/features/pengawasan/non_oss/services/non_oss_service.dart';
import 'package:ipardasbor/features/profile/pages/kelola_akun_page.dart';
import 'package:ipardasbor/features/profile/profile_page.dart' show ProfilePage;
import 'package:ipardasbor/features/profile/services/profile_service.dart';
import 'package:ipardasbor/features/settings/pages/data_offline_page.dart';
import 'package:ipardasbor/features/settings/widgets/profile_preview_card.dart';
import 'package:ipardasbor/features/update/app_update_dialog.dart';
import 'package:ipardasbor/shared/region/region_data.dart';
import 'package:ipardasbor/features/notifications/pages/notification_settings_page.dart';
import 'package:ipardasbor/shared/screenshot/screenshot.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart';
import 'package:ipardasbor/shared/widgets/list_parts.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final ProfileService _profileService = ProfileService();
  late Future<AuthUser> _profileFuture;

  // List Menu preferensi yang ditampilkan di halaman pengaturan.
  static const List<MenuData> _preferenceMenus = [
    MenuData(
      title: 'Notifikasi',
      description: 'Atur preferensi notifikasi aplikasi',
      icon: Icons.notifications_none_rounded,
      color: AppTheme.menuNotifikasi,
      backgroundColor: AppTheme.menuNotifikasiBg,
    ),
    MenuData(
      title: 'Data Offline',
      description: 'Cache, batas ukuran, dan hapus data offline',
      icon: Icons.cloud_download_outlined,
      color: AppTheme.menuSinkronisasi,
      backgroundColor: AppTheme.menuSinkronisasiBg,
    ),
    MenuData(
      title: 'Keamanan',
      description: 'Kelola Face Unlock dan Sidik Jari',
      icon: Icons.security_rounded,
      color: AppTheme.menuKeamanan,
      backgroundColor: AppTheme.menuKeamananBg,
    ),
  ];

  // Menu "Tentang Aplikasi" yang ditampilkan di halaman pengaturan.
  static const MenuData _aboutMenu = MenuData(
    title: 'Tentang Aplikasi',
    description: 'Versi aplikasi, kebijakan, dan bantuan',
    icon: Icons.info_outline_rounded,
    color: AppTheme.menuTentang,
    backgroundColor: AppTheme.menuTentangBg,
  );

  static const MenuData _akunMenu = MenuData(
    title: 'Kelola Akun',
    description: 'Atur akun dan keamanan',
    icon: Icons.manage_accounts_outlined,
    color: AppTheme.menuProfil,
    backgroundColor: AppTheme.menuProfilBg,
  );

  /// Satu baris pengaturan berisi Switch. Dipakai tiga pengaturan di bawah.
  Widget _switchTile({
    required String title,
    required String keterangan,
    required IconData icon,
    required Color color,
    required Color latar,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return MenuListTile(
      menu: MenuData(
        title: title,
        description: keterangan,
        icon: icon,
        color: color,
        backgroundColor: latar,
      ),
      trailing: Switch.adaptive(value: value, onChanged: onChanged),
    );
  }

  Widget _buildScreenshotTile() {
    return ValueListenableBuilder<bool>(
      valueListenable: ScreenshotButtonController.instance,
      builder: (context, aktif, _) => _switchTile(
        title: 'Tombol Screenshot (Alpha)',
        keterangan: aktif
            ? 'Tombol mengambang tampil di semua halaman'
            : 'Tombol screenshot disembunyikan',
        icon: Icons.screenshot_rounded,
        color: AppTheme.menuTampilan,
        latar: AppTheme.menuTampilanBg,
        value: aktif,
        onChanged: (v) => ScreenshotButtonController.instance.setEnabled(v),
      ),
    );
  }

  Widget _buildDarkModeTile() {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, themeMode, _) {
        final bool isDark = themeMode == ThemeMode.dark;
        return _switchTile(
          title: 'Mode Tampilan (Alpha)',
          keterangan: isDark ? 'Mode gelap aktif' : 'Mode terang aktif',
          icon: isDark ? Icons.dark_mode_rounded : Icons.dark_mode_outlined,
          color: AppTheme.menuTampilan,
          latar: AppTheme.menuTampilanBg,
          value: isDark,
          onChanged: (v) => ThemeController.instance.setDarkMode(v),
        );
      },
    );
  }

  Widget _buildAutoSyncTile() {
    return ValueListenableBuilder<bool>(
      valueListenable: AutoSyncController.instance,
      builder: (context, isAuto, _) => _switchTile(
        title: 'Sinkronisasi Otomatis (Alpha)',
        keterangan: isAuto
            ? 'Data terkirim otomatis saat ada internet'
            : 'Data hanya terkirim saat Anda menekan Sync',
        icon: isAuto ? Icons.sync_rounded : Icons.sync_disabled_rounded,
        color: AppTheme.menuSinkronisasi,
        latar: AppTheme.menuSinkronisasiBg,
        value: isAuto,
        onChanged: (value) async {
          await AutoSyncController.instance.setEnabled(value);

          // Kalau baru saja dinyalakan, coba sync sekali di tempat
          // supaya data PENDING yang sudah menumpuk tidak perlu
          // menunggu app dibuka ulang / koneksi berubah dulu.
          if (value) {
            final NonOssSyncService syncService = NonOssSyncService(
              remote: NonOssService(ApiClient.shared),
            );
            unawaited(syncService.syncWaiting().catchError((_) {}));
          }
        },
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _profileFuture = _profileService.getProfile();
  }

  @override
  void dispose() {
    _profileService.dispose();
    super.dispose();
  }

  // Navigasi ke halaman menu yang dipilih.
  void _openMenu(MenuData menu) {
    if (menu.title == 'Notifikasi') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const NotificationSettingsPage(),
        ),
      );
      return;
    }
    if (menu.title == 'Data Offline') {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const DataOfflinePage()));
      return;
    }
    if (menu.title == 'Keamanan') {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const KeamananPage()));
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FeaturePlaceholderPage(menu: menu),
      ),
    );
  }

  // Navigasi ke halaman profil pengguna.
  void _openProfile() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ProfilePage()));
  }

  void _openKelolaAkun() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const KelolaAkunPage()));
  }

  // Menampilkan dialog konfirmasi untuk keluar dari akun.
  Future<void> _logout(BuildContext context) async {
    // Data offline TIDAK dihapus saat logout (tersimpan per akun dan muncul
    // lagi saat akun ini masuk), tapi petugas perlu tahu bahwa data itu
    // belum sampai ke server.
    final int belumTerkirim = await NonOssQueueStore.instance.countUnsynced();
    if (!context.mounted) return;

    final bool? keluar = await showAppAlert<bool>(
      context,
      title: 'Keluar dari akun?',
      message: belumTerkirim > 0
          ? '$belumTerkirim data belum terkirim ke server. Data tetap '
                'tersimpan di perangkat ini dan hanya bisa dilihat '
                'akun ini saat masuk kembali.'
          : 'Anda perlu masuk kembali untuk mengakses aplikasi. Data offline '
                'tetap tersimpan terenkripsi di perangkat ini.',
      dismissible: true,
      aksi: const <AlertAksi<bool>>[
        AlertAksi<bool>(label: 'Batal', value: false),
        AlertAksi<bool>(label: 'Keluar', value: true, destruktif: true),
      ],
    );
    if (keluar != true || !context.mounted) return;

    await WilayahAksesService.instance.clear();
    await AuthService().logout();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
        (Route<dynamic> route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: FutureBuilder<AuthUser>(
        future: _profileFuture,
        builder: (context, snapshot) {
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                sliver: SliverList.list(
                  children: <Widget>[
                    ProfilePreviewCard(
                      user: snapshot.data,
                      isLoading:
                          snapshot.connectionState == ConnectionState.waiting,
                      onTap: _openProfile,
                    ),
                    const SectionLabel('Akun'),
                    InsetGroup(
                      indent: InsetGroup.indentIkon,
                      children: <Widget>[
                        MenuListTile(menu: _akunMenu, onTap: _openKelolaAkun),
                      ],
                    ),
                    const SectionLabel('Preferensi'),
                    InsetGroup(
                      indent: InsetGroup.indentIkon,
                      children: <Widget>[
                        _buildDarkModeTile(),
                        _buildAutoSyncTile(),
                        _buildScreenshotTile(),
                        for (final MenuData menu in _preferenceMenus)
                          MenuListTile(
                            menu: menu,
                            onTap: () => _openMenu(menu),
                          ),
                      ],
                    ),
                    const SectionLabel('Lainnya'),
                    InsetGroup(
                      indent: InsetGroup.indentIkon,
                      children: <Widget>[
                        MenuListTile(
                          menu: const MenuData(
                            title: 'Cek Pembaruan',
                            description: 'Periksa versi aplikasi terbaru',
                            icon: Icons.system_update_rounded,
                            color: AppTheme.menuSinkronisasi,
                            backgroundColor: AppTheme.menuSinkronisasiBg,
                          ),
                          onTap: () => cekPembaruanManual(context),
                        ),
                        MenuListTile(
                          menu: _aboutMenu,
                          onTap: () => _openMenu(_aboutMenu),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    InsetGroup(
                      children: <Widget>[
                        InsetActionRow(
                          label: 'Keluar',
                          destruktif: true,
                          onTap: () => _logout(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
