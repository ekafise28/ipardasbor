import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/features/home/models/menu_data.dart';
import 'package:ipardasbor/features/home/widgets/menu_list_tile.dart';
import 'package:ipardasbor/features/notifications/services/notification_local_service.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart';
import 'package:ipardasbor/shared/widgets/list_parts.dart';

import '../models/notification_item.dart';
import '../services/notification_category_preferences.dart';
import '../services/notification_retention_controller.dart';
import '../services/notification_service.dart';
import '../services/notification_statusbar_controller.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  static const Map<int, String> _retentionOptions = {
    7: '1 Minggu',
    14: '2 Minggu',
    30: '1 Bulan',
  };

  static const Map<NotificationType, (String, String)> _categoryLabels = {
    NotificationType.syncFailed: (
      'Gagal Sinkronisasi',
      'Data gagal terkirim ke server',
    ),
    NotificationType.syncSuccess: (
      'Sinkronisasi Berhasil',
      'Ringkasan data yang berhasil terkirim',
    ),
    NotificationType.waitingTooLong: (
      'Data Menunggu Lama',
      'Data belum terkirim lebih dari 24 jam',
    ),
    NotificationType.draftLingering: (
      'Draft Menggantung',
      'Draft belum dilanjutkan lebih dari 3 hari',
    ),
  };

  /// Baris pengaturan notifikasi: ikon solid warna notifikasi.
  MenuData _menu(String judul, String keterangan, IconData icon) => MenuData(
    title: judul,
    description: keterangan,
    icon: icon,
    color: AppTheme.menuNotifikasi,
    backgroundColor: AppTheme.menuNotifikasiBg,
  );

  Future<void> _pilihMasaSimpan(int days) async {
    final int? v = await showOptionSheet<int>(
      context,
      title: 'Simpan Notifikasi Selama',
      selected: days,
      opsi: <OpsiSheet<int>>[
        for (final MapEntry<int, String> e in _retentionOptions.entries)
          OpsiSheet<int>(value: e.key, label: e.value),
      ],
    );
    if (v != null) NotificationRetentionController.instance.setDays(v);
  }

  Future<void> _hapusSemua() async {
    final bool konfirmasi = await showConfirmSheet(
      context,
      title: 'Hapus semua notifikasi?',
      message: const Text(
        'Seluruh notifikasi di perangkat ini akan dihapus permanen.',
      ),
      confirmLabel: 'Hapus',
    );

    if (konfirmasi) {
      await NotificationService.instance.deleteAll();
      if (mounted) {
        tampilkanPesan(
          context,
          'Semua notifikasi telah dihapus.',
          sukses: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        children: [
          const SectionLabel('Masa Simpan'),
          InsetGroup(
            indent: InsetGroup.indentIkon,
            children: [
              ValueListenableBuilder<int>(
                valueListenable: NotificationRetentionController.instance,
                builder: (context, days, _) => MenuListTile(
                  menu: _menu(
                    'Simpan Notifikasi Selama',
                    _retentionOptions[days] ?? '1 Bulan',
                    Icons.auto_delete_outlined,
                  ),
                  onTap: () => _pilihMasaSimpan(days),
                ),
              ),
            ],
          ),
          const SectionLabel('Notifikasi di Status Bar'),
          InsetGroup(
            indent: InsetGroup.indentIkon,
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: NotificationStatusBarController.instance,
                builder: (context, enabled, _) => MenuListTile(
                  menu: _menu(
                    'Tampilkan di Status Bar HP',
                    enabled
                        ? 'Aktif - izin akan diminta saat dibutuhkan'
                        : 'Nonaktif - notifikasi hanya tampil di dalam aplikasi',
                    enabled
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_off_outlined,
                  ),
                  trailing: Switch.adaptive(
                    value: enabled,
                    onChanged: (v) async {
                      if (v) {
                        final bool diizinkan = await NotificationLocalService
                            .instance
                            .requestPermission();
                        if (!diizinkan) {
                          if (context.mounted) {
                            tampilkanPesan(
                              context,
                              'Izin notifikasi ditolak. Aktifkan lewat pengaturan sistem HP.',
                            );
                          }
                          return;
                        }
                      } else {
                        await NotificationLocalService.instance
                            .cancelWaitingTooLongReminder();
                        await NotificationLocalService.instance
                            .cancelDraftLingeringReminder();
                      }
                      await NotificationStatusBarController.instance.setEnabled(
                        v,
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          const SectionLabel('Jenis Notifikasi'),
          ValueListenableBuilder<Set<NotificationType>>(
            valueListenable: NotificationCategoryPreferences.instance,
            builder: (context, disabled, _) => InsetGroup(
              indent: InsetGroup.indentIkon,
              children: [
                for (final entry in _categoryLabels.entries)
                  MenuListTile(
                    menu: _menu(
                      entry.value.$1,
                      entry.value.$2,
                      Icons.circle_notifications_outlined,
                    ),
                    trailing: Switch.adaptive(
                      value: !disabled.contains(entry.key),
                      onChanged: (v) => NotificationCategoryPreferences.instance
                          .setEnabled(entry.key, v),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          InsetGroup(
            children: [
              InsetActionRow(
                label: 'Hapus Semua Notifikasi',
                destruktif: true,
                onTap: _hapusSemua,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
