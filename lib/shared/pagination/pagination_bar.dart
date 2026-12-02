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
