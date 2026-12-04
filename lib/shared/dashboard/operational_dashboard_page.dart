import 'package:flutter/material.dart';
import 'package:ipardasbor/shared/dashboard/field_filter.dart';
import 'package:ipardasbor/shared/dashboard/operational_dashboard_controller.dart';
import 'package:ipardasbor/shared/dashboard/operational_filter_ui.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show tampilkanPesan;
import 'package:ipardasbor/shared/widgets/dashboard_parts.dart'
    show DashboardHero;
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
    _ctrl = OperationalDashboardController<D>(
      widget.spec,
      onError: _showError,
    )..start();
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
                        sheet
                            ? Icons.view_agenda_outlined
                            : Icons.tune_rounded,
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
                          builder: (BuildContext context, bool sheet, Widget? _) =>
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