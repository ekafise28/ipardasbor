import 'package:flutter/material.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart';

import '../../app/app_theme.dart';
import '../utils/formatters.dart';

/// Baris keterangan di atas daftar: "Provinsi · N data · M belum
/// diverifikasi". Bagian opsional hanya tampil kalau diisi.
class ListSummaryLine extends StatelessWidget {
  const ListSummaryLine({
    super.key,
    this.provinsi,
    required this.total,
    required this.satuan,
    this.belum,
    this.akhiran,
    this.catatan,
  });

  /// Null = baris hanya menampilkan jumlah (mis. halaman yang tidak
  /// dibatasi provinsi).
  final String? provinsi;
  final int total;

  /// Kata benda setelah angka total, mis. "usaha" atau "data".
  final String satuan;

  /// Jumlah yang belum diverifikasi, disorot oranye. Null = disembunyikan
  /// (mis. saat daftar sudah disaring per status).
  final int? belum;

  /// Teks tambahan di ujung baris, mis. "terdekat dulu".
  final String? akhiran;

  /// Catatan di baris kedua berwarna kuning tua, mis. info lokasi tersimpan.
  final String? catatan;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text.rich(
              TextSpan(
                text: provinsi == null
                    ? '${formatNumber(total)} $satuan'
                    : '$provinsi · ${formatNumber(total)} $satuan',
                children: <InlineSpan>[
                  if (belum != null)
                    TextSpan(
                      text: ' · ${formatNumber(belum!)} belum diverifikasi',
                      style: const TextStyle(
                        color: AppTheme.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (akhiran != null) TextSpan(text: ' · $akhiran'),
                ],
              ),
              style: TextStyle(
                fontSize: AppTheme.fontIsiKecil,
                color: AppTheme.textSecondary(context),
              ),
            ),
            if (catatan != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  catatan!,
                  style: const TextStyle(
                    fontSize: AppTheme.fontIsiKecil,
                    color: AppTheme.amber,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Chip dasar untuk semua label berlatar tint: jenis, status, platform,
/// badge, dan lencana nilai. Satu-satunya chip semacam ini di aplikasi.
///
/// - [icon] atau [titik]: penanda di depan teks (pilih salah satu).
/// - [garis]: tambah garis tepi tipis.
/// - [kotak]: sudut 6 (jenis, lencana nilai) alih-alih pil.
/// - [kapital]: huruf besar renggang (chip jenis).
/// - [maxBaris]: 1 = satu baris dengan elipsis, null = boleh turun baris.
///
/// Warna teks otomatis disesuaikan mode terang/gelap.
class TintChip extends StatelessWidget {
  const TintChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.titik = false,
    this.garis = false,
    this.kotak = false,
    this.kapital = false,
    this.maxBaris = 1,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool titik;
  final bool garis;
  final bool kotak;
  final bool kapital;
  final int? maxBaris;

  @override
  Widget build(BuildContext context) {
    final bool adaPenanda = titik || icon != null;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: kotak ? 3 : 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(kotak ? 6 : 20),
        border: garis ? Border.all(color: color.withValues(alpha: 0.35)) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (titik)
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            )
          else if (icon != null)
            Icon(icon, size: 13, color: color),
          if (adaPenanda) const SizedBox(width: 5),
          Flexible(
            child: Text(
              kapital ? label.toUpperCase() : label,
              maxLines: maxBaris,
              overflow: maxBaris == null ? null : TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppTheme.fontKeterangan,
                fontWeight: FontWeight.w700,
                letterSpacing: kapital ? 0.6 : null,
                color: AppTheme.tintForeground(context, color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DistanceBadge extends StatelessWidget {
  const DistanceBadge({super.key, required this.km});
  final double km;

  @override
  Widget build(BuildContext context) {
    return TintChip(
      label: formatJarak(km),
      color: AppTheme.primaryColor,
      icon: Icons.near_me_rounded,
    );
  }
}

/// Judul AppBar dua baris: judul tebal dan keterangan kecil di bawahnya.
class TwoLineTitle extends StatelessWidget {
  const TwoLineTitle({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            fontSize: AppTheme.fontJudulHalaman,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: AppTheme.fontKeterangan,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

/// Baris info berikon pada kartu daftar.
class ListInfoRow extends StatelessWidget {
  const ListInfoRow({
    super.key,
    required this.icon,
    required this.text,
    this.maxLines = 1,
    this.redup = false,
  });

  final IconData icon;
  final String text;
  final int maxLines;

  /// true = baris sekunder, warna lebih muted.
  final bool redup;

  @override
  Widget build(BuildContext context) {
    final Color warna = redup
        ? AppTheme.textMuted
        : AppTheme.textSecondary(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 15, color: warna),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppTheme.fontIsi,
                height: 1.3,
                color: warna,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kerangka kartu daftar: strip warna 4px di kiri, lalu isi dengan padding
/// standar. Dipakai kartu Riwayat dan OSS supaya sudut, border, margin, dan
/// strip statusnya hanya ada di satu tempat.
///
/// [onTap] null = kartu tidak bisa ditekan. [background] mengganti warna
/// latar kartu (mis. untuk menyorot kartu yang baru selesai diverifikasi).
class StripCard extends StatelessWidget {
  const StripCard({
    super.key,
    required this.stripColor,
    required this.child,
    this.onTap,
    this.background,
  });

  final Color stripColor;
  final Widget child;
  final VoidCallback? onTap;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: background ?? AppTheme.surface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        side: BorderSide(color: AppTheme.border(context), width: 0.5),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(width: 4, color: stripColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris judul kartu daftar: nama (maks. 2 baris) dan chip status di kanan.
class CardTitleRow extends StatelessWidget {
  const CardTitleRow({
    super.key,
    required this.title,
    required this.statusLabel,
    required this.statusColor,
    this.statusIcon,
  });

  final String title;
  final String statusLabel;
  final Color statusColor;
  final IconData? statusIcon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: AppTheme.fontJudulKartu,
              fontWeight: FontWeight.w700,
              height: 1.25,
              color: AppTheme.textColor(context),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          label: 'Status: $statusLabel',
          excludeSemantics: true,
          child: TintChip(
            label: statusLabel,
            color: statusColor,
            icon: statusIcon,
          ),
        ),
      ],
    );
  }
}

/// Kotak berlatar muted dengan sudut membulat, untuk mengelompokkan
/// beberapa baris info di dalam kartu (identitas, NIB/NKU, dsb).
class MutedPanel extends StatelessWidget {
  const MutedPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(10, 8, 10, 8),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: child,
    );
  }
}

/// Blok kecil berlatar tint berisi NIB dan NKU, masing-masing bisa disalin.
class KodeBlock extends StatelessWidget {
  const KodeBlock({super.key, required this.nib, required this.nku});

  final String nib;
  final String nku;

  @override
  Widget build(BuildContext context) {
    return MutedPanel(
      padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
      child: Column(
        children: <Widget>[
          KodeRow(label: 'NIB', value: nib),
          KodeRow(label: 'NKU', value: nku),
        ],
      ),
    );
  }
}

class KodeRow extends StatelessWidget {
  const KodeRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final bool kosong = value.isEmpty;

    return Row(
      children: <Widget>[
        SizedBox(
          width: 34,
          child: Text(
            label,
            style: TextStyle(
              fontSize: AppTheme.fontKeterangan,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ),
        Expanded(
          child: Text(
            kosong ? '-' : value,
            style: TextStyle(
              fontSize: AppTheme.fontIsi,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor(context),
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
        SizedBox(
          width: 32,
          height: 32,
          child: IconButton(
            padding: EdgeInsets.zero,
            iconSize: 17,
            tooltip: 'Salin $label',
            color: AppTheme.textSecondary(context),
            onPressed: kosong
                ? null
                : () => salinKeClipboard(context, value, label),
            icon: const Icon(Icons.copy_rounded),
          ),
        ),
      ],
    );
  }
}

/// Kelompok baris gaya iOS: satu kartu membulat berisi baris-baris yang
/// dipisah garis tipis. [indent] = jarak garis dari kiri (pakai
/// [indentIkon] untuk baris berikon 30px).
class InsetGroup extends StatelessWidget {
  const InsetGroup({super.key, required this.children, this.indent = 16});

  /// 16 padding + 30 ikon + 12 jarak.
  static const double indentIkon = 58;

  final List<Widget> children;
  final double indent;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface(context),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0)
              Divider(
                height: 0.5,
                thickness: 0.5,
                indent: indent,
                color: AppTheme.border(context),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Judul bagian di atas [InsetGroup] (huruf kapital kecil), atau catatan
/// di bawahnya bila [footer] true.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key, this.footer = false});

  final String label;
  final bool footer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: footer
          ? const EdgeInsets.fromLTRB(16, 8, 16, 0)
          : const EdgeInsets.fromLTRB(16, 22, 16, 6),
      child: Text(
        footer ? label : label.toUpperCase(),
        style: TextStyle(
          color: AppTheme.textSecondary(context),
          fontSize: footer ? AppTheme.fontIsiKecil : AppTheme.fontKeterangan,
          fontWeight: footer ? FontWeight.w400 : FontWeight.w600,
          letterSpacing: footer ? null : 0.3,
        ),
      ),
    );
  }
}

/// Baris aksi satu teks di tengah (Keluar, Hapus ...) di dalam
/// [InsetGroup]. [onTap] null = redup dan tidak bisa ditekan.
class InsetActionRow extends StatelessWidget {
  const InsetActionRow({
    super.key,
    required this.label,
    required this.onTap,
    this.destruktif = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool destruktif;

  @override
  Widget build(BuildContext context) {
    final Color warna = destruktif ? AppTheme.danger : AppTheme.primaryColor;

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: AppTheme.fontJudulKartu,
            fontWeight: FontWeight.w600,
            color: onTap == null ? AppTheme.textMuted : warna,
          ),
        ),
      ),
    );
  }
}
