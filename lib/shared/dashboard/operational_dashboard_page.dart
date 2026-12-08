import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/dashboard/dashboard_parts.dart'
    show DashboardHero;
import 'package:ipardasbor/shared/dashboard/operational_dashboard_controller.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show tampilkanPesan;
import 'package:ipardasbor/shared/widgets/app_sheet.dart';
import 'package:ipardasbor/shared/widgets/list_filters.dart'
    show ActiveFilterChips, FilterChipData;
import 'package:ipardasbor/shared/widgets/list_parts.dart' show TwoLineTitle;
import 'package:ipardasbor/shared/widgets/skeleton.dart' show KpiSkeleton;

/// TODO(filter-gaya): sementara kedua gaya filter dipertahankan supaya bisa
/// dibandingkan. Pilih salah satu, lalu hapus toggle ini, gaya yang tidak
/// dipilih, dan variabel ini. false = panel inline (web), true = chip + sheet.
final ValueNotifier<bool> kFilterGayaSheet = ValueNotifier<bool>(false);

/// Halaman dashboard operasional: hero, filter, KPI, lalu grafik. Isinya
/// ditentukan [spec] dan dua builder; pemuatan data dikelola controller.
class OperationalDashboardPage<D> extends StatefulWidget {
  const OperationalDashboardPage({
    super.key,
    required this.spec,
    required this.kpiBuilder,
    required this.chartsBuilder,
  });

  final OperationalDashboardSpec<D> spec;

  /// Dipanggil dengan null saat belum ada data (tampilkan "—").
  final Widget Function(D? data) kpiBuilder;
  final Widget Function(D? data, bool loading) chartsBuilder;

  @override
  State<OperationalDashboardPage<D>> createState() =>
      _OperationalDashboardPageState<D>();
}

class _OperationalDashboardPageState<D>
    extends State<OperationalDashboardPage<D>> {
  late final OperationalDashboardController<D> _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = OperationalDashboardController<D>(widget.spec, onError: _showError)
      ..start();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    tampilkanPesan(context, message, sukses: false);
  }

  Widget _filter(bool gayaSheet) {
    final OperationalDashboardSpec<D> s = widget.spec;

    if (gayaSheet) {
      return OperationalFilterBar(
        fields: s.fields,
        filter: _ctrl.filter,
        options: _ctrl.options,
        loading: _ctrl.loading,
        subtitle: s.filterSubtitle,
        onApply: _ctrl.apply,
        onReset: _ctrl.reset,
      );
    }
    return OperationalFilterPanel(
      fields: s.fields,
      filter: _ctrl.filter,
      options: _ctrl.options,
      loading: _ctrl.loading,
      subtitle: s.filterSubtitle,
      onChanged: _ctrl.setFilter,
      onApply: _ctrl.apply,
      onReset: _ctrl.reset,
    );
  }

  @override
  Widget build(BuildContext context) {
    final OperationalDashboardSpec<D> s = widget.spec;

    return ListenableBuilder(
      listenable: _ctrl,
      builder: (BuildContext context, Widget? _) {
        return Scaffold(
          appBar: AppBar(
            title: TwoLineTitle(title: s.title, subtitle: s.subtitle),
            actions: <Widget>[
              ValueListenableBuilder<bool>(
                valueListenable: kFilterGayaSheet,
                builder: (BuildContext context, bool sheet, Widget? _) =>
                    IconButton(
                      tooltip: sheet
                          ? 'Filter: chip + sheet (ketuk untuk panel)'
                          : 'Filter: panel (ketuk untuk chip + sheet)',
                      icon: Icon(
                        sheet ? Icons.view_agenda_outlined : Icons.tune_rounded,
                      ),
                      onPressed: () => kFilterGayaSheet.value = !sheet,
                    ),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: <Widget>[
                if (_ctrl.loading) const LinearProgressIndicator(minHeight: 3),
                Expanded(
                  child: RefreshIndicator.adaptive(
                    onRefresh: _ctrl.refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      children: <Widget>[
                        DashboardHero(
                          title: s.heroTitle,
                          description: s.heroDescription,
                          status: _ctrl.statusText,
                        ),
                        const SizedBox(height: 14),
                        ValueListenableBuilder<bool>(
                          valueListenable: kFilterGayaSheet,
                          builder:
                              (BuildContext context, bool sheet, Widget? _) =>
                                  _filter(sheet),
                        ),
                        const SizedBox(height: 14),
                        if (_ctrl.data == null && _ctrl.loading)
                          KpiSkeleton(count: s.kpiCount)
                        else
                          widget.kpiBuilder(_ctrl.data),
                        const SizedBox(height: 22),
                        widget.chartsBuilder(_ctrl.data, _ctrl.loading),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Gaya 1 (sama dengan web): panel di halaman dengan tombol Terapkan.
class OperationalFilterPanel extends StatelessWidget {
  const OperationalFilterPanel({
    super.key,
    required this.fields,
    required this.filter,
    required this.options,
    required this.loading,
    required this.subtitle,
    required this.onChanged,
    required this.onApply,
    required this.onReset,
  });

  final List<FilterField> fields;
  final FieldFilter filter;
  final FilterOptionsMap options;
  final bool loading;
  final String subtitle;
  final ValueChanged<FieldFilter> onChanged;
  final VoidCallback onApply;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        border: Border.all(color: AppTheme.border(context), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Filter Dashboard',
                      style: TextStyle(
                        color: AppTheme.textColor(context),
                        fontSize: AppTheme.fontJudulKartu,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: AppTheme.fontKeterangan,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: loading ? null : onReset,
                icon: const Icon(Icons.restart_alt_rounded, size: 17),
                label: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
              final double separuh = (c.maxWidth - 10) / 2;

              return Wrap(
                spacing: 10,
                runSpacing: 12,
                children: <Widget>[
                  for (final FilterField f in fields)
                    SizedBox(
                      width: f.fullWidth ? c.maxWidth : separuh,
                      child: MultiSelectField(
                        label: f.label,
                        options: f.opsi(options),
                        selected: filter.of(f.key),
                        onChanged: (List<String> v) =>
                            onChanged(filter.set(f.key, v)),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: loading ? null : onApply,
              icon: loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.filter_alt_rounded, size: 18),
              label: Text(loading ? 'Memuat...' : 'Terapkan Filter'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gaya 2 (seperti Dashboard utama): chip filter aktif + tombol Filter yang
/// membuka sheet. Perubahan langsung diterapkan.
class OperationalFilterBar extends StatelessWidget {
  const OperationalFilterBar({
    super.key,
    required this.fields,
    required this.filter,
    required this.options,
    required this.loading,
    required this.subtitle,
    required this.onApply,
    required this.onReset,
  });

  final List<FilterField> fields;
  final FieldFilter filter;
  final FilterOptionsMap options;
  final bool loading;
  final String subtitle;
  final ValueChanged<FieldFilter> onApply;
  final VoidCallback onReset;

  List<FilterChipData> _chips() => <FilterChipData>[
    for (final FilterField f in fields)
      for (final String v in filter.of(f.key))
        FilterChipData(
          label: f.chipLabel(v),
          onRemove: () => onApply(
            filter.set(
              f.key,
              filter.of(f.key).where((String e) => e != v).toList(),
            ),
          ),
        ),
  ];

  Future<void> _bukaSheet(BuildContext context) {
    return showAppSheet<void>(
      context,
      transparan: true,
      builder: (BuildContext sheet) => _FilterSheet(
        fields: fields,
        filter: filter,
        options: options,
        subtitle: subtitle,
        onApply: (FieldFilter f) {
          Navigator.of(sheet).pop();
          onApply(f);
        },
        onReset: () {
          Navigator.of(sheet).pop();
          onReset();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<FilterChipData> chips = _chips();
    final int aktif = filter.activeCount;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 9, 9, 9),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        border: Border.all(color: AppTheme.border(context), width: 0.5),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: chips.isEmpty
                ? Text(
                    'Semua data • tanpa filter',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textSecondary(context),
                      fontSize: AppTheme.fontIsiKecil,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : ActiveFilterChips(
                    chips: chips,
                    enabled: !loading,
                    padding: EdgeInsets.zero,
                    onResetAll: onReset,
                  ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonalIcon(
            onPressed: loading ? null : () => _bukaSheet(context),
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: Text(aktif > 0 ? 'Filter ($aktif)' : 'Filter'),
          ),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.fields,
    required this.filter,
    required this.options,
    required this.subtitle,
    required this.onApply,
    required this.onReset,
  });

  final List<FilterField> fields;
  final FieldFilter filter;
  final FilterOptionsMap options;
  final String subtitle;
  final ValueChanged<FieldFilter> onApply;
  final VoidCallback onReset;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late FieldFilter _draft = widget.filter;

  @override
  Widget build(BuildContext context) {
    return FilterSheetFrame(
      title: 'Filter Dashboard',
      subtitle: widget.subtitle,
      icon: Icons.tune_rounded,
      activeCount: _draft.activeCount,
      onReset: widget.onReset,
      onApply: () => widget.onApply(_draft),
      children: <Widget>[
        for (final FilterField f in widget.fields)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: MultiSelectField(
              label: f.label,
              options: f.opsi(widget.options),
              selected: _draft.of(f.key),
              onChanged: (List<String> v) =>
                  setState(() => _draft = _draft.set(f.key, v)),
            ),
          ),
      ],
    );
  }
}
