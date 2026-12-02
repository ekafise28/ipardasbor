import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import '../../app/app_theme.dart';
import '../../shared/widgets/list_parts.dart';
import '../home/models/menu_data.dart';
import '../home/widgets/menu_list_tile.dart';
import 'services/biometric_service.dart';
import 'services/face_login_store.dart';

class KeamananPage extends StatefulWidget {
  const KeamananPage({super.key});

  @override
  State<KeamananPage> createState() => _KeamananPageState();
}

class _KeamananPageState extends State<KeamananPage> {
  final BiometricService _bio = BiometricService.instance;

  bool _loading = true;
  bool _faceEnabled = false;
  bool _hasFace = false;
  bool _hasAnyBiometric = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final Set<BiometricType> types = await _bio.types();
    final bool enabled = await _bio.isEnabled();
    if (!mounted) return;
    setState(() {
      // Face Unlock Samsung (2D) sering dilaporkan sebagai `weak`. Bila
      // sidik jari tidak terdaftar, weak/strong di sini kemungkinan besar
      // wajah.
      _hasFace =
          types.contains(BiometricType.face) ||
          types.contains(BiometricType.weak);
      _hasAnyBiometric = types.isNotEmpty;
      _faceEnabled = enabled && _hasFace;
      _loading = false;
    });
  }

  Future<void> _toggleFace(bool value) async {
    if (value) {
      final bool ok = await _bio.authenticate(
        'Verifikasi wajah untuk mengaktifkan Face Unlock',
        biometricOnly: true,
      );
      if (!ok || !mounted) return;
    }
    await _bio.setEnabled(value);
    // if (!value) await FaceLoginStore.instance.clear();
    if (!mounted) return;
    setState(() => _faceEnabled = value);
  }

  String get _faceInfo {
    if (_hasFace) return 'Buka aplikasi dengan wajah.';
    if (_hasAnyBiometric) {
      return 'Wajah tidak tersedia untuk aplikasi di HP ini.';
    }
    return 'Belum ada wajah terdaftar, atau HP membatasi Face Unlock '
        'untuk aplikasi lain. Cek Pengaturan HP > Biometrik.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const TwoLineTitle(
          title: 'Keamanan',
          subtitle: 'Pilih cara membuka aplikasi',
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator.adaptive())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: <Widget>[
                InsetGroup(
                  indent: InsetGroup.indentIkon,
                  children: <Widget>[
                    MenuListTile(
                      menu: MenuData(
                        title: 'Face Unlock',
                        description: _faceInfo,
                        icon: Icons.face_unlock_rounded,
                        color: AppTheme.menuKeamanan,
                        backgroundColor: AppTheme.menuKeamananBg,
                      ),
                      maxBarisKeterangan: 4,
                      trailing: Switch.adaptive(
                        value: _faceEnabled,
                        onChanged: _hasFace ? _toggleFace : null,
                      ),
                    ),
                    MenuListTile(
                      menu: const MenuData(
                        title: 'Sidik Jari',
                        description: 'Segera hadir.',
                        icon: Icons.fingerprint_rounded,
                        color: AppTheme.menuKeamanan,
                        backgroundColor: AppTheme.menuKeamananBg,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          TintChip(
                            label: 'SEGERA',
                            color: AppTheme.textSecondary(context),
                          ),
                          const SizedBox(width: 8),
                          const Switch.adaptive(value: false, onChanged: null),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
