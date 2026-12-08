import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart' show AppTheme;
import 'package:ipardasbor/features/kumpulan_data/dashboard_pengawasan/dashboard_page.dart'
    show DashboardPage;
import 'package:ipardasbor/features/home/models/menu_data.dart';
import 'package:ipardasbor/features/home/widgets/menu_list_tile.dart';
import 'package:ipardasbor/features/kumpulan_data/industri_pariwisata/industri_pariwisata_page.dart'
    show IndustriPariwisataPage;
import 'package:ipardasbor/features/kumpulan_data/okupansi_akomodasi/okupansi_akomodasi_page.dart'
    show OkupansiAkomodasiPage;
import 'package:ipardasbor/features/kumpulan_data/profil_pasar_wisman/profil_pasar_wisman_page.dart'
    show ProfilPasarWismanPage;
import 'package:ipardasbor/features/kumpulan_data/wisatawan_mancanegara/wisatawan_mancanegara_page.dart'
    show WisatawanMancanegaraPage;
import 'package:ipardasbor/shared/widgets/list_parts.dart';

class _HubItem {
  const _HubItem(this.menu, this.builder);

  final MenuData menu;
  final WidgetBuilder builder;
}

class DashboardHubPage extends StatelessWidget {
  const DashboardHubPage({super.key});

  static final List<_HubItem> _items = [
    _HubItem(
      const MenuData(
        title: 'Ringkasan Statistik',
        description: 'Ringkasan statistik pengawasan',
        icon: Icons.bar_chart_rounded,
        color: AppTheme.menuDashboard,
        backgroundColor: AppTheme.menuDashboardBg,
      ),
      (_) => const DashboardPage(),
    ),
    _HubItem(
      const MenuData(
        title: 'Industri Pariwisata',
        description: 'Data usaha & industri pariwisata',
        icon: Icons.apartment_rounded,
        color: AppTheme.menuNonOss,
        backgroundColor: AppTheme.menuNonOssBg,
      ),
      (_) => const IndustriPariwisataPage(),
    ),
    _HubItem(
      const MenuData(
        title: 'Wisatawan Mancanegara',
        description: 'Kunjungan wisman',
        icon: Icons.flight_land_rounded,
        color: AppTheme.menuOta,
        backgroundColor: AppTheme.menuOtaBg,
      ),
      (_) => const WisatawanMancanegaraPage(),
    ),
    _HubItem(
      const MenuData(
        title: 'Profil Pasar Wisatawan Mancanegara',
        description: 'Profil pasar wisatawan mancanegara',
        icon: Icons.pie_chart_rounded,
        color: AppTheme.menuRiwayat,
        backgroundColor: AppTheme.menuRiwayatBg,
      ),
      (_) => const ProfilPasarWismanPage(),
    ),
    _HubItem(
      const MenuData(
        title: 'Okupansi Akomodasi',
        description: 'Tingkat hunian akomodasi',
        icon: Icons.hotel_rounded,
        color: AppTheme.menuSinkronisasi,
        backgroundColor: AppTheme.menuSinkronisasiBg,
      ),
      (_) => const OkupansiAkomodasiPage(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const TwoLineTitle(
          title: 'Dashboard',
          subtitle: 'Pilih Menu Dashboard',
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: <Widget>[
            InsetGroup(
              indent: InsetGroup.indentIkon,
              children: <Widget>[
                for (final _HubItem item in _items)
                  MenuListTile(
                    menu: item.menu,
                    badgeCount: 0,
                    onTap: () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute<void>(builder: item.builder)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
