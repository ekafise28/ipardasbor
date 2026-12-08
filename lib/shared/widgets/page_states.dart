import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/core/cache/cache_status.dart';
import 'package:ipardasbor/core/network/network_status.dart';

/// Isi yang selalu bisa ditarik (pull-to-refresh) dan minimal setinggi
/// area yang tersedia. Dipakai untuk state error di dalam RefreshIndicator,
/// karena RefreshIndicator butuh anak yang bisa di-scroll.
class ScrollableFill extends StatelessWidget {
  const ScrollableFill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: child,
          ),
        );
      },
    );
  }
}

/// Tampilan daftar kosong. Letakkan sebagai item di dalam ListView.
///
/// Tombol aksi hanya muncul kalau [actionLabel] dan [onAction] diisi,
/// misalnya "Hapus semua filter" saat kosong karena filter.
class EmptyListState extends StatelessWidget {
  const EmptyListState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.actionIcon = Icons.filter_alt_off_rounded,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final IconData actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final bool adaAksi = actionLabel != null && onAction != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 32),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 56, color: AppTheme.textSecondary(context)),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppTheme.fontJudulKartu,
              fontWeight: FontWeight.w700,
              color: AppTheme.textColor(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppTheme.fontIsi,
              height: 1.4,
              color: AppTheme.textSecondary(context),
            ),
          ),
          if (adaAksi) ...<Widget>[
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: onAction,
              icon: Icon(actionIcon, size: 18),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Footer infinite scroll: spinner saat memuat, atau pesan + tombol
/// "Coba lagi" kalau halaman berikutnya gagal dimuat.
class LoadMoreFooter extends StatelessWidget {
  const LoadMoreFooter({
    super.key,
    required this.gagal,
    required this.onCobaLagi,
    this.pesan,
  });

  final bool gagal;
  final String? pesan;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    if (!gagal) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 12, 32, 12),
      child: Column(
        children: <Widget>[
          Text(
            pesan ?? 'Gagal memuat data berikutnya.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppTheme.fontIsiKecil,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: onCobaLagi,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}

/// Tampilan error koneksi/gagal-muat yang konsisten dipakai di berbagai
/// halaman (Dashboard, Riwayat, Profil, dll).
///
/// [title] boleh disesuaikan per halaman (mis. "Dashboard gagal dimuat"),
/// dengan default generik "Gagal memuat data" kalau tidak diisi.
/// [onRetry] cukup [VoidCallback] - pemanggil membungkus proses async-nya
/// sendiri lewat closure, mis. `onRetry: () => _muatUlang()`.
class ConnectionErrorState extends StatelessWidget {
  const ConnectionErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.title = 'Gagal memuat data',
    this.icon = Icons.cloud_off_rounded,
    this.isRetrying = false,
  });

  final String title;
  final String message;
  final IconData icon;
  final VoidCallback onRetry;

  /// Saat true, tombol menampilkan spinner kecil dan dinonaktifkan.
  /// Opsional - banyak pemanggil langsung mengganti seluruh body ke state
  /// loading penuh saat retry ditekan, sehingga spinner ini mungkin tidak
  /// sempat terlihat lama. Tetap disediakan untuk kasus yang butuh.
  final bool isRetrying;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: AppTheme.danger.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppTheme.danger, size: 39),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textColor(context),
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: isRetrying ? null : onRetry,
              icon: isRetrying
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded),
              label: Text(isRetrying ? 'Memuat...' : 'Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

enum BannerTone { warning, info, success }

enum BannerLayout { strip, card }

/// Komponen banner dasar. Strip = garis tipis, card = kartu dengan ikon bulat.
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.tone,
    required this.message,
    this.title,
    this.icon = Icons.info_outline_rounded,
    this.layout = BannerLayout.card,
    this.actionLabel,
    this.onAction,
  });

  final BannerTone tone;
  final String message;
  final String? title;
  final IconData icon;
  final BannerLayout layout;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final bool isDark = AppTheme.isDark(context);

    final (
      Color accent,
      Color surface,
      Color titleColor,
      Color bodyColor,
    ) = switch (tone) {
      BannerTone.success => (
        AppTheme.success,
        AppTheme.success.withValues(alpha: 0.10),
        AppTheme.tintForeground(context, AppTheme.success),
        AppTheme.tintForeground(context, AppTheme.success),
      ),
      BannerTone.warning => (
        AppTheme.warning,
        AppTheme.warningSurface(context),
        AppTheme.warningTitle(context),
        AppTheme.warningBody(context),
      ),
      BannerTone.info => (
        isDark ? AppTheme.primaryLight : AppTheme.primaryColor,
        isDark ? const Color(0xFF16263A) : AppTheme.menuDashboardBg,
        AppTheme.textColor(context),
        AppTheme.textSecondary(context),
      ),
    };

    if (layout == BannerLayout.strip) {
      return Container(
        width: double.infinity,
        color: surface,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        child: Row(
          children: [
            Icon(icon, size: 15, color: accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: AppTheme.fontIsiKecil,
                  fontWeight: FontWeight.w600,
                  color: titleColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: AppTheme.fontIsi,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  message,
                  style: TextStyle(
                    color: title != null ? bodyColor : titleColor,
                    fontSize: title != null ? 11.5 : 12.5,
                    height: 1.25,
                    fontWeight: title != null
                        ? FontWeight.w400
                        : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: accent,
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(
                actionLabel!,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

/// Strip tipis, hanya tampil saat data berasal dari cache.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DateTime?>(
      valueListenable: CacheStatus.instance,
      builder: (_, DateTime? waktu, _) {
        if (waktu == null) return const SizedBox.shrink();
        return AppBanner(
          tone: BannerTone.warning,
          layout: BannerLayout.strip,
          icon: Icons.cloud_off_rounded,
          message:
              'Mode offline · data per ${DateFormat('dd MMM, HH:mm').format(waktu)}',
        );
      },
    );
  }
}

/// Kotak info, hanya tampil saat tidak ada jaringan.
class OfflineNotice extends StatelessWidget {
  const OfflineNotice({super.key, this.pesan = NetworkGuard.pesanVerifikasi});
  final String pesan;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: NetworkStatus.instance,
      builder: (_, bool offline, _) {
        if (!offline) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: AppBanner(
            tone: BannerTone.warning,
            icon: Icons.cloud_off_rounded,
            message: pesan,
          ),
        );
      },
    );
  }
}
