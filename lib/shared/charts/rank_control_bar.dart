import 'package:flutter/cupertino.dart' show CupertinoSlidingSegmentedControl;
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/chart_series.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/rank_options.dart';
import 'package:ipardasbor/shared/utils/formatters.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart';
import 'package:ipardasbor/shared/widgets/list_filters.dart';

/// Bar kontrol halaman rincian: chip filter aktif, tombol "Urutkan & Filter",
/// dan (tab Grafik) pilihan bentuk grafik.
///
/// [grafik] false (tab Tabel): sheet hanya menampilkan filter, tanpa urutan,
/// batas jumlah item, dan bentuk grafik; tabel punya urutan sendiri lewat
/// header kolom.
class RankControlBar extends StatelessWidget {
  const RankControlBar({
    super.key,
    required this.dataset,
    required this.options,
    required this.onChanged,
    this.grafik = true,
  });

  final RankDataset dataset;
  final RankOptions options;
  final ValueChanged<RankOptions> onChanged;
  final bool grafik;

  Future<void> _openSheet(BuildContext context) {
    return showAppSheet<void>(
      context,
      transparan: true,
      builder: (BuildContext sheetContext) {
        return _RankSheet(
          dataset: dataset,
          initial: options,
          grafik: grafik,
          onApply: (RankOptions v) {
            Navigator.of(sheetContext).pop();
            onChanged(v);
          },
          onReset: () {
            Navigator.of(sheetContext).pop();
            onChanged(
              RankOptions.defaults(
                sebagian: dataset.sebagian,
              ).copyWith(shape: options.shape),
            );
          },
        );
      },
    );
  }

  List<FilterChipData> _chips() {
    final RankOptions o = options;
    final List<BarSeries> series = dataset.data.series;
    final List<FilterChipData> chips = <FilterChipData>[];

    if (o.query.trim().isNotEmpty) {
      chips.add(
        FilterChipData(
          icon: Icons.search_rounded,
          label: '"${o.query.trim()}"',
          onRemove: () => onChanged(o.copyWith(query: '')),
        ),
      );
    }

    final double? min = o.minValue;
    if (min != null) {
      chips.add(
        FilterChipData(
          icon: Icons.vertical_align_top_rounded,
          label: '≥ ${formatNumber(min.round())}',
          onRemove: () => onChanged(o.copyWith(clearMinValue: true)),
        ),
      );
    }

    if (o.hideZero) {
      chips.add(
        FilterChipData(
          icon: Icons.filter_alt_off_rounded,
          label: 'Tanpa nol',
          onRemove: () => onChanged(o.copyWith(hideZero: false)),
        ),
      );
    }

    if (o.hiddenSeries.isNotEmpty) {
      final String nama = <String>[
        for (int i = 0; i < series.length; i++)
          if (!o.hiddenSeries.contains(i)) series[i].name,
      ].join(', ');
      chips.add(
        FilterChipData(
          icon: Icons.layers_rounded,
          label: nama.isEmpty ? 'Seri' : nama,
          onRemove: () => onChanged(o.copyWith(hiddenSeries: <int>{})),
        ),
      );
    }

    if (grafik && o.limit != null) {
      chips.add(
        FilterChipData(
          icon: Icons.format_list_numbered_rounded,
          label: 'Top ${o.limit}',
          onRemove: () => onChanged(o.copyWith(clearLimit: true)),
        ),
      );
    }

    return chips;
  }

  @override
  Widget build(BuildContext context) {
    final List<FilterChipData> chips = _chips();
    final int aktif = chips.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 9, 9, 9),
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
                        padding: EdgeInsets.zero,
                        onResetAll: () => onChanged(options.clearFilters()),
                      ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: () => _openSheet(context),
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Text(
                  grafik
                      ? (aktif > 0 ? 'Urutkan ($aktif)' : 'Urutkan')
                      : (aktif > 0 ? 'Filter ($aktif)' : 'Filter'),
                ),
              ),
            ],
          ),
          if (grafik) ...<Widget>[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: CupertinoSlidingSegmentedControl<RankChartShape>(
                groupValue: options.shape,
                backgroundColor: AppTheme.surfaceMuted(context),
                children: <RankChartShape, Widget>{
                  for (final RankChartShape s in RankChartShape.values)
                    s: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            s.icon,
                            size: 16,
                            color: AppTheme.textColor(context),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            s.label,
                            style: TextStyle(
                              color: AppTheme.textColor(context),
                              fontSize: AppTheme.fontIsiKecil,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                },
                onValueChanged: (RankChartShape? v) {
                  if (v != null) onChanged(options.copyWith(shape: v));
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Isi bottom sheet: urutan (hanya tab Grafik) dan semua filter.
class _RankSheet extends StatefulWidget {
  const _RankSheet({
    required this.dataset,
    required this.initial,
    required this.grafik,
    required this.onApply,
    required this.onReset,
  });

  final RankDataset dataset;
  final RankOptions initial;
  final bool grafik;
  final ValueChanged<RankOptions> onApply;
  final VoidCallback onReset;

  @override
  State<_RankSheet> createState() => _RankSheetState();
}

class _RankSheetState extends State<_RankSheet> {
  late RankOptions _draft = widget.initial;
  late final TextEditingController _cari = TextEditingController(
    text: widget.initial.query,
  );

  static const List<int> _opsiMin = <int>[5, 10, 50, 100];
  static const List<int> _opsiLimit = <int>[5, 10, 25];

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  bool get _sebagian => widget.dataset.sebagian;
  List<BarSeries> get _series => widget.dataset.data.series;

  void _pilihKunci(String v) {
    setState(() {
      if (v == 'nama') {
        _draft = _draft.copyWith(sortBy: RankSortBy.nama, ascending: true);
        return;
      }
      final bool dariNama = _draft.sortBy == RankSortBy.nama;
      _draft = _draft.copyWith(
        sortSeries: int.parse(v.substring(1)),
        sortBy: dariNama
            ? (_sebagian ? RankSortBy.persen : RankSortBy.nilai)
            : _draft.sortBy,
        ascending: dariNama ? _sebagian : _draft.ascending,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool urutNama = _draft.sortBy == RankSortBy.nama;
    final String fokusNama = _series.isEmpty
        ? ''
        : _series[_draft.sortSeries.clamp(0, _series.length - 1)].name;

    return FilterSheetFrame(
      title: widget.grafik ? 'Urutkan & Filter' : 'Filter',
      subtitle: 'Berlaku untuk data periode yang sedang aktif.',
      icon: Icons.tune_rounded,
      activeCount: _draft.activeFilterCount,
      onReset: widget.onReset,
      onApply: () => widget.onApply(_draft),
      children: <Widget>[
        FilterSection(
          label: 'Cari ${widget.dataset.itemLabel}',
          child: TextField(
            controller: _cari,
            onChanged: (String v) =>
                setState(() => _draft = _draft.copyWith(query: v)),
            decoration: const InputDecoration(
              hintText: 'Ketik nama...',
              isDense: true,
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        if (widget.grafik) ...<Widget>[
          FilterSection(
            label: 'Urutkan menurut',
            child: FilterChoiceGroup(
              semuaLabel: null,
              options: <FilterChoice>[
                for (int i = 0; i < _series.length; i++)
                  FilterChoice(
                    value: 's$i',
                    label: _series[i].name,
                    color: _series[i].color,
                  ),
                const FilterChoice(value: 'nama', label: 'Nama (A-Z)'),
              ],
              selected: <String>[urutNama ? 'nama' : 's${_draft.sortSeries}'],
              onChanged: (List<String> v) {
                if (v.isNotEmpty) _pilihKunci(v.first);
              },
            ),
          ),
          if (_sebagian && !urutNama)
            FilterSection(
              label: 'Ukuran',
              hint: '"$fokusNama"',
              child: FilterChoiceGroup(
                semuaLabel: null,
                columns: 2,
                options: const <FilterChoice>[
                  FilterChoice(value: 'nilai', label: 'Jumlah'),
                  FilterChoice(value: 'persen', label: 'Persentase'),
                ],
                selected: <String>[_draft.sortBy.name],
                onChanged: (List<String> v) {
                  if (v.isEmpty) return;
                  setState(
                    () => _draft = _draft.copyWith(
                      sortBy: v.first == 'persen'
                          ? RankSortBy.persen
                          : RankSortBy.nilai,
                    ),
                  );
                },
              ),
            ),
          FilterSection(
            label: 'Arah urutan',
            child: FilterChoiceGroup(
              semuaLabel: null,
              columns: 2,
              options: <FilterChoice>[
                FilterChoice(
                  value: 'desc',
                  label: urutNama ? 'Z → A' : 'Terbesar dulu',
                ),
                FilterChoice(
                  value: 'asc',
                  label: urutNama ? 'A → Z' : 'Terkecil dulu',
                ),
              ],
              selected: <String>[_draft.ascending ? 'asc' : 'desc'],
              onChanged: (List<String> v) {
                if (v.isEmpty) return;
                setState(
                  () => _draft = _draft.copyWith(ascending: v.first == 'asc'),
                );
              },
            ),
          ),
        ],
        FilterSection(
          label: 'Nilai minimum',
          hint: 'pada "$fokusNama"',
          child: FilterChoiceGroup(
            options: <FilterChoice>[
              for (final int m in _opsiMin)
                FilterChoice(value: '$m', label: '≥ $m'),
            ],
            selected: <String>[
              if (_draft.minValue != null) '${_draft.minValue!.round()}',
            ],
            onChanged: (List<String> v) {
              setState(() {
                _draft = v.isEmpty
                    ? _draft.copyWith(clearMinValue: true)
                    : _draft.copyWith(minValue: double.parse(v.first));
              });
            },
          ),
        ),
        if (widget.grafik)
          FilterSection(
            label: 'Jumlah item grafik',
            child: FilterChoiceGroup(
              options: <FilterChoice>[
                for (final int n in _opsiLimit)
                  FilterChoice(value: '$n', label: 'Top $n'),
              ],
              selected: <String>[if (_draft.limit != null) '${_draft.limit}'],
              onChanged: (List<String> v) {
                setState(() {
                  _draft = v.isEmpty
                      ? _draft.copyWith(clearLimit: true)
                      : _draft.copyWith(limit: int.parse(v.first));
                });
              },
            ),
          ),
        if (_series.length > 1)
          FilterSection(
            label: 'Seri ditampilkan',
            child: FilterChoiceGroup(
              multi: true,
              semuaLabel: null,
              options: <FilterChoice>[
                for (int i = 0; i < _series.length; i++)
                  FilterChoice(
                    value: '$i',
                    label: _series[i].name,
                    color: _series[i].color,
                  ),
              ],
              selected: <String>[
                for (int i = 0; i < _series.length; i++)
                  if (!_draft.hiddenSeries.contains(i)) '$i',
              ],
              onChanged: (List<String> v) {
                if (v.isEmpty) return; // minimal satu seri tetap tampil
                final Set<int> tampil = v.map(int.parse).toSet();
                setState(
                  () => _draft = _draft.copyWith(
                    hiddenSeries: <int>{
                      for (int i = 0; i < _series.length; i++)
                        if (!tampil.contains(i)) i,
                    },
                  ),
                );
              },
            ),
          ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(
            'Sembunyikan nilai nol',
            style: TextStyle(
              color: AppTheme.textColor(context),
              fontSize: AppTheme.fontIsi,
              fontWeight: FontWeight.w600,
            ),
          ),
          value: _draft.hideZero,
          onChanged: (bool v) =>
              setState(() => _draft = _draft.copyWith(hideZero: v)),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}