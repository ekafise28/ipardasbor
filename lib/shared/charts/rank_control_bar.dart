import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/charts/chart_series.dart';
import 'package:ipardasbor/shared/charts/rank_dataset.dart';
import 'package:ipardasbor/shared/charts/rank_options.dart';
import 'package:ipardasbor/shared/charts/rank_processor.dart';
import 'package:ipardasbor/shared/widgets/app_sheet.dart';
import 'package:ipardasbor/shared/widgets/list_filters.dart';

/// [grafik] false (tab Tabel): hanya pencarian dan sembunyikan nol.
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

  RankOptions get _bersih => grafik
      ? options.clearFilters()
      : options.copyWith(query: '', hideZero: false);

  Future<void> _openSheet(BuildContext context) {
    return showAppSheet<void>(
      context,
      transparan: true,
      builder: (BuildContext sheet) => _RankSheet(
        dataset: dataset,
        initial: options,
        grafik: grafik,
        onApply: (RankOptions v) {
          Navigator.of(sheet).pop();
          onChanged(v);
        },
        onReset: () {
          Navigator.of(sheet).pop();
          onChanged(grafik ? RankOptions(shape: options.shape) : _bersih);
        },
      ),
    );
  }

  List<FilterChipData> _chips() {
    final RankOptions o = options;
    final List<BarSeries> series = dataset.data.series;

    return <FilterChipData>[
      if (o.query.trim().isNotEmpty)
        FilterChipData(
          icon: Icons.search_rounded,
          label: '"${o.query.trim()}"',
          onRemove: () => onChanged(o.copyWith(query: '')),
        ),
      if (o.hideZero)
        FilterChipData(
          icon: Icons.filter_alt_off_rounded,
          label: 'Tanpa nol',
          onRemove: () => onChanged(o.copyWith(hideZero: false)),
        ),
      if (grafik && o.pilihan.isNotEmpty)
        FilterChipData(
          icon: Icons.checklist_rounded,
          label: '${o.pilihan.length} dipilih',
          onRemove: () => onChanged(o.copyWith(pilihan: <String>{})),
        ),
      if (grafik && o.hiddenSeries.isNotEmpty)
        FilterChipData(
          icon: Icons.layers_rounded,
          label: <String>[
            for (int i = 0; i < series.length; i++)
              if (!o.hiddenSeries.contains(i)) series[i].name,
          ].join(', '),
          onRemove: () => onChanged(o.copyWith(hiddenSeries: <int>{})),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final List<FilterChipData> chips = _chips();
    final String tombol = grafik ? 'Urutkan' : 'Filter';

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
                        onResetAll: () => onChanged(_bersih),
                      ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: () => _openSheet(context),
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Text(
                  chips.isEmpty ? tombol : '$tombol (${chips.length})',
                ),
              ),
            ],
          ),
          if (grafik) ...<Widget>[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (final RankChartShape s in RankChartShape.values)
                    if ((dataset.data.series.length > 1 &&
                            dataset.data.series.bolehDijumlah) ||
                        (s != RankChartShape.donat &&
                            s != RankChartShape.tumpuk))
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          showCheckmark: false,
                          avatar: Icon(s.icon, size: 16),
                          label: Text(s.label),
                          selected: options.shape == s,
                          onSelected: (_) =>
                              onChanged(options.copyWith(shape: s)),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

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

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  Future<void> _pilihItem() async {
    final List<String>? hasil = await showMultiSelectSheet(
      context,
      title: 'Pilih ${widget.dataset.itemLabel}',
      selected: _draft.pilihan.toList(),
      maksPilih: kMaksItemGrafik,
      hintCari: 'Cari ${widget.dataset.itemLabel}...',
      opsi: <OpsiPilihan>[
        for (final String l in widget.dataset.data.labels) OpsiPilihan(l, l),
      ],
    );
    if (hasil == null || !mounted) return;
    setState(() => _draft = _draft.copyWith(pilihan: hasil.toSet()));
  }

  @override
  Widget build(BuildContext context) {
    final List<BarSeries> series = widget.dataset.data.series;
    final String item = widget.dataset.itemLabel;
    final bool grafik = widget.grafik;

    final int aktif = <bool>[
      _draft.query.trim().isNotEmpty,
      _draft.hideZero,
      grafik && _draft.pilihan.isNotEmpty,
      grafik && _draft.hiddenSeries.isNotEmpty,
    ].where((bool b) => b).length;

    return FilterSheetFrame(
      title: grafik ? 'Urutkan & Filter' : 'Filter',
      subtitle: 'Berlaku untuk data periode yang sedang aktif.',
      icon: Icons.tune_rounded,
      activeCount: aktif,
      onReset: widget.onReset,
      onApply: () => widget.onApply(_draft),
      children: <Widget>[
        FilterSection(
          label: 'Cari $item',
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
        if (grafik) ...<Widget>[
          FilterSection(
            label: 'Urutkan',
            child: FilterChoiceGroup(
              semuaLabel: null,
              columns: 2,
              options: <FilterChoice>[
                for (final RankSort s in RankSort.values)
                  FilterChoice(value: s.name, label: s.label),
              ],
              selected: <String>[_draft.sort.name],
              onChanged: (List<String> v) {
                if (v.isEmpty) return;
                setState(
                  () => _draft = _draft.copyWith(
                    sort: RankSort.values.byName(v.first),
                  ),
                );
              },
            ),
          ),
          if (widget.dataset.data.labels.length > kMaksItemGrafik)
            FilterSection(
              label: 'Item di grafik',
              hint: 'maks $kMaksItemGrafik',
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _pilihItem,
                  icon: const Icon(Icons.checklist_rounded, size: 18),
                  label: Text(
                    _draft.pilihan.isEmpty
                        ? 'Otomatis $kMaksItemGrafik teratas'
                        : '${_draft.pilihan.length} $item dipilih',
                  ),
                ),
              ),
            ),
          if (series.length > 1)
            FilterSection(
              label: 'Kategori ditampilkan',
              child: FilterChoiceGroup(
                multi: true,
                semuaLabel: null,
                options: <FilterChoice>[
                  for (int i = 0; i < series.length; i++)
                    FilterChoice(
                      value: '$i',
                      label: series[i].name,
                      color: series[i].color,
                    ),
                ],
                selected: <String>[
                  for (int i = 0; i < series.length; i++)
                    if (!_draft.hiddenSeries.contains(i)) '$i',
                ],
                onChanged: (List<String> v) {
                  if (v.isEmpty) return; // minimal satu tetap tampil
                  setState(
                    () => _draft = _draft.copyWith(
                      hiddenSeries: <int>{
                        for (int i = 0; i < series.length; i++)
                          if (!v.contains('$i')) i,
                      },
                    ),
                  );
                },
              ),
            ),
        ],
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
