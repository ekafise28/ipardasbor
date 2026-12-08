import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/gps/location_service.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show tampilkanPesan;
import 'package:ipardasbor/shared/widgets/app_sheet.dart';
import 'package:latlong2/latlong.dart';

/// Mixin berbagi untuk alur pengambilan lokasi GPS di form lapangan
/// (dipakai oleh Non-OSS dan OSS).
///
/// Menyediakan:
/// - state GPS (`gpsLoading`, `gpsStatus`, `gpsCountdown`, `gpsSource`,
///   `gpsSavedAt`) yang langsung cocok dipakai oleh widget `LocationPicker`.
/// - alur lengkap: cek layanan lokasi aktif -> tawarkan aktifkan lewat
///   Settings -> tunggu app resume -> coba GPS -> fallback ke koordinat
///   cadangan dengan konfirmasi.
///
/// Pemakaian di halaman form:
/// ```dart
/// class _MyFormPageState extends State<MyFormPage>
///     with WidgetsBindingObserver, GpsCaptureMixin<MyFormPage> {
///   @override
///   void initState() {
///     super.initState();
///     initGpsCapture();
///   }
///
///   @override
///   void dispose() {
///     disposeGpsCapture();
///     super.dispose();
///   }
///
///   Future<void> _gps() => ambilLokasiGps(
///     onBerhasil: (hasil) => setState(() {
///       _data.latitude = hasil.position.latitude.toStringAsFixed(8);
///       _data.longitude = hasil.position.longitude.toStringAsFixed(8);
///     }),
///   );
/// }
/// ```

mixin GpsCaptureMixin<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  final LocationService _gpsLocation = LocationService();

  bool gpsLoading = false;
  LocationFetchStatus? gpsStatus;
  int? gpsCountdown;
  LocationSource? gpsSource;
  DateTime? gpsSavedAt;

  /*
  Dipakai untuk menunggu app benar-benar kembali ke foreground (resumed)
  setelah user pergi ke halaman Settings lokasi. `openLocationSettings()`
  hanya melempar Intent dan langsung return, TIDAK menunggu user kembali,
  jadi tanpa ini pengecekan `isLocationServiceEnabled()` akan dijalankan
  terlalu dini (masih membaca status lama).
  */
  Completer<void>? _resumeCompleter;

  /// Panggil di `initState()` halaman pemakai.
  void initGpsCapture() {
    WidgetsBinding.instance.addObserver(this);
  }

  /// Panggil di `dispose()` halaman pemakai (sebelum `super.dispose()`).
  void disposeGpsCapture() {
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _resumeCompleter?.complete();
      _resumeCompleter = null;
    }
  }

  Future<void> _tungguAppResume({
    Duration timeout = const Duration(seconds: 30),
  }) {
    final Completer<void> completer = Completer<void>();
    _resumeCompleter = completer;

    return completer.future.timeout(
      timeout,
      onTimeout: () {
        if (_resumeCompleter == completer) {
          _resumeCompleter = null;
        }
      },
    );
  }

  /// Alur utama pengambilan lokasi.
  ///
  /// Memanggil [onBerhasil] dengan koordinat hasil (baik dari GPS langsung
  /// maupun cadangan) kalau berhasil. Kalau gagal total, memanggil
  /// [onError]; kalau tidak diberikan, dipakai penanganan default berupa
  /// SnackBar merah.
  Future<void> ambilLokasiGps({
    required void Function(LocationResult hasil) onBerhasil,
    void Function(Object error)? onError,
  }) async {
    if (!mounted) return;

    bool layananAktif = await _gpsLocation.isLocationServiceEnabled();
    if (!mounted) return;

    if (!layananAktif) {
      final bool? aktifkan = await _tanyaAktifkanLokasi();
      if (!mounted) return;

      if (aktifkan == true) {
        await _gpsLocation.openLocationSettings();
        if (!mounted) return;

        // Menunggu user BENAR-BENAR kembali ke app dari halaman Settings,
        // bukan langsung cek status setelah openLocationSettings() return
        // (Future itu selesai duluan sebelum user sempat apa-apa).
        await _tungguAppResume();
        if (!mounted) return;

        layananAktif = await _gpsLocation.isLocationServiceEnabled();
        if (!mounted) return;
      }

      if (!layananAktif) {
        await _pakaiCadanganDenganKonfirmasi(
          onBerhasil: onBerhasil,
          onError: onError,
        );
        return;
      }

      // Kalau layananAktif berubah jadi true, lanjut ke proses normal
      // di bawah seperti biasa.
    }

    setState(() {
      gpsLoading = true;
      gpsStatus = null;
      gpsCountdown = null;
    });

    try {
      final LocationResult? hasil = await _gpsLocation.current(
        onStatus: (LocationFetchStatus status) {
          if (!mounted) return;
          setState(() => gpsStatus = status);
        },
        onCountdown: (int sisaDetik) {
          if (!mounted) return;
          setState(() => gpsCountdown = sisaDetik);
        },
      );

      if (!mounted) return;

      if (hasil == null) {
        (onError ?? _defaultError)(
          Exception(
            'GPS tidak tersedia dan belum ada koordinat tersimpan sebelumnya.',
          ),
        );
        return;
      }

      setState(() {
        gpsSource = hasil.source;
        gpsSavedAt = hasil.savedAt;
      });
      onBerhasil(hasil);
    } catch (e) {
      if (mounted) (onError ?? _defaultError)(e);
    } finally {
      if (mounted) setState(() => gpsLoading = false);
    }
  }

  /// Dipanggil hanya ketika layanan lokasi diketahui nonaktif (baik user
  /// pilih "Batal" di dialog aktivasi, maupun sudah ke Settings tapi masih
  /// nonaktif). Mengecek dulu apakah ada cadangan SEBELUM menampilkan
  /// konfirmasi pemakaiannya - supaya tidak menanyakan sesuatu yang
  /// cadangannya sendiri kosong.
  Future<void> _pakaiCadanganDenganKonfirmasi({
    required void Function(LocationResult hasil) onBerhasil,
    void Function(Object error)? onError,
  }) async {
    final LocationResult? cadangan = await _gpsLocation.peekCadangan();
    if (!mounted) return;

    if (cadangan == null) {
      (onError ?? _defaultError)(
        Exception(
          'GPS tidak tersedia dan belum ada koordinat tersimpan sebelumnya.',
        ),
      );
      return;
    }

    final bool? gunakan = await _tanyaGunakanCadangan(cadangan.savedAt);
    if (!mounted) return;

    if (gunakan != true) {
      // Batal: sesuai kesepakatan, tidak ada pesan apa pun.
      return;
    }

    setState(() {
      gpsSource = cadangan.source;
      gpsSavedAt = cadangan.savedAt;
    });
    onBerhasil(cadangan);
  }

  void _defaultError(Object e) {
    if (!mounted) return;
    tampilkanPesan(
      context,
      e.toString().replaceFirst('Exception: ', ''),
      sukses: false,
    );
  }

  Future<bool?> _tanyaAktifkanLokasi() {
    return showAppAlert<bool>(
      context,
      title: 'Aktifkan Lokasi?',
      message:
          'Layanan lokasi (GPS) di perangkat ini sedang nonaktif. '
          'Aktifkan untuk mendapatkan koordinat yang akurat.',
      aksi: const <AlertAksi<bool>>[
        AlertAksi<bool>(label: 'Batal', value: false),
        AlertAksi<bool>(label: 'Aktifkan', value: true, utama: true),
      ],
    );
  }

  Future<bool?> _tanyaGunakanCadangan(DateTime? savedAt) {
    final String waktu = savedAt != null
        ? DateFormat('dd MMM yyyy, HH:mm').format(savedAt)
        : 'waktu tidak diketahui';

    return showAppAlert<bool>(
      context,
      title: 'Gunakan Koordinat Cadangan?',
      message:
          'Lokasi GPS tidak aktif. Gunakan koordinat tersimpan terakhir '
          'pada $waktu? Koordinat ini bukan posisi Anda saat ini.',
      aksi: const <AlertAksi<bool>>[
        AlertAksi<bool>(label: 'Batal', value: false),
        AlertAksi<bool>(label: 'Gunakan', value: true, utama: true),
      ],
    );
  }
}

class LocationPicker extends StatelessWidget {
  const LocationPicker({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.loading,
    required this.onGetLocation,
    this.status,
    this.sisaDetik,
    this.source,
    this.savedAt,
  });

  final String latitude;
  final String longitude;
  final bool loading;
  final VoidCallback onGetLocation;

  /// Tahapan proses saat ini (null kalau tidak sedang loading).
  final LocationFetchStatus? status;

  /// Sisa detik hitung mundur saat mencari sinyal GPS (null kalau tidak
  /// dalam tahap menunggu sinyal).
  final int? sisaDetik;

  final LocationSource? source;
  final DateTime? savedAt;

  @override
  Widget build(BuildContext context) {
    final lat = double.tryParse(latitude);
    final lng = double.tryParse(longitude);
    final hasLocation = lat != null && lng != null;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: hasLocation
                ? AppTheme.success.withValues(alpha: 0.12)
                : AppTheme.surfaceMuted(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasLocation
                  ? AppTheme.success.withValues(alpha: 0.35)
                  : AppTheme.border(context),
            ),
          ),
          child: Row(
            children: [
              Icon(
                hasLocation ? Icons.check_circle : Icons.location_searching,
                color: hasLocation
                    ? AppTheme.success
                    : AppTheme.textSecondary(context),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _pesanStatus(hasLocation),
                  style: TextStyle(
                    color: AppTheme.textSecondary(context),
                    fontSize: AppTheme.fontIsiKecil,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (loading && status == LocationFetchStatus.mencariSinyalGps)
                _CountdownBadge(sisaDetik: sisaDetik ?? 0),
            ],
          ),
        ),
        if (hasLocation) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Coordinate(label: 'Latitude', value: latitude),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Coordinate(label: 'Longitude', value: longitude),
              ),
            ],
          ),
          if (source != null && source != LocationSource.gpsLangsung) ...[
            const SizedBox(height: 8),
            _SumberBadge(source: source!, savedAt: savedAt),
          ],
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 190,
              child: FlutterMap(
                key: ValueKey('$latitude,$longitude'),
                options: MapOptions(
                  initialCenter: LatLng(lat, lng),
                  initialZoom: 16,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'id.go.kemenpar.ipardasbor',
                    errorTileCallback: (tile, error, stackTrace) {
                      // Sengaja diabaikan: kegagalan memuat tile peta saat
                      // offline adalah kondisi normal, bukan bug. Tanpa
                      // callback ini, exception-nya "lolos" sebagai
                      // unhandled error dan bikin debugger pause di VS Code.
                    },
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(lat, lng),
                        width: 50,
                        height: 50,
                        child: const Icon(
                          Icons.location_pin,
                          color: AppTheme.danger,
                          size: 46,
                        ),
                      ),
                    ],
                  ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution('OpenStreetMap contributors'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            onPressed: loading ? null : onGetLocation,
            icon: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.my_location_rounded, color: Colors.white),
            label: Text(
              _labelTombol(hasLocation),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  String _pesanStatus(bool hasLocation) {
    if (!loading) {
      return hasLocation
          ? 'Koordinat lokasi berhasil diperoleh.'
          : 'Koordinat GPS belum diambil.';
    }

    switch (status) {
      case LocationFetchStatus.memintaIzin:
        return 'Memeriksa izin lokasi...';
      case LocationFetchStatus.mencariSinyalGps:
        return 'Mencari sinyal GPS...';
      case LocationFetchStatus.memakaiLokasiTersimpanTanpaInternet:
        return 'Tidak ada internet, memakai lokasi tersimpan terakhir...';
      case LocationFetchStatus.memakaiLokasiTersimpanSinyalLemah:
        return 'Sinyal GPS lemah, memakai lokasi tersimpan terakhir...';
      case LocationFetchStatus.gagalTanpaCadangan:
        return 'GPS tidak tersedia dan tidak ada lokasi tersimpan.';
      case LocationFetchStatus.berhasil:
      case null:
        return 'Mengambil lokasi...';
    }
  }

  String _labelTombol(bool hasLocation) {
    if (!loading) {
      return hasLocation ? 'Perbarui Lokasi GPS' : 'Ambil Lokasi GPS';
    }

    if (status == LocationFetchStatus.memakaiLokasiTersimpanTanpaInternet ||
        status == LocationFetchStatus.memakaiLokasiTersimpanSinyalLemah) {
      return 'Memakai lokasi tersimpan...';
    }

    return 'Sedang mengambil lokasi...';
  }
}

class _CountdownBadge extends StatelessWidget {
  const _CountdownBadge({required this.sisaDetik});

  final int sisaDetik;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.success.withValues(alpha: 0.35)),
      ),
      child: Text(
        '${sisaDetik}s',
        style: const TextStyle(
          fontSize: AppTheme.fontIsiKecil,
          fontWeight: FontWeight.w700,
          color: AppTheme.success,
        ),
      ),
    );
  }
}

class _Coordinate extends StatelessWidget {
  const _Coordinate({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppTheme.textColor(context),
              fontSize: AppTheme.fontIsiKecil,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SumberBadge extends StatelessWidget {
  const _SumberBadge({required this.source, this.savedAt});

  final LocationSource source;
  final DateTime? savedAt;

  @override
  Widget build(BuildContext context) {
    final Color warna;
    final String pesan;

    switch (source) {
      case LocationSource.tersimpanTanpaInternet:
        warna = AppTheme.amber;
        pesan =
            'Perangkat sedang offline - koordinat ini dari lokasi tersimpan terakhir, bukan posisi saat ini.';
        break;
      case LocationSource.tersimpanSinyalLemah:
        warna = AppTheme.neutralGrey;
        pesan =
            'Sinyal GPS lemah - koordinat ini dari lokasi tersimpan terakhir, bukan posisi saat ini.';
        break;
      case LocationSource.cacheManual:
        warna = AppTheme.amber;
        final waktu = savedAt != null
            ? DateFormat('dd MMM yyyy, HH:mm').format(savedAt!)
            : 'waktu tidak diketahui';
        pesan =
            'GPS dan lokasi tersimpan sistem tidak tersedia - memakai koordinat cadangan aplikasi dari $waktu, bukan posisi saat ini.';
        break;
      case LocationSource.gpsLangsung:
        warna = AppTheme.neutralGrey;
        pesan = '';
        break;
      case LocationSource.tersimpanLayananNonaktif:
        warna = AppTheme.amber;
        pesan =
            'Layanan lokasi nonaktif - koordinat ini dari lokasi tersimpan '
            'sistem, bukan posisi saat ini.';
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: warna.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 15, color: warna),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              pesan,
              style: TextStyle(
                fontSize: AppTheme.fontKeterangan,
                fontWeight: FontWeight.w600,
                color: warna,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
