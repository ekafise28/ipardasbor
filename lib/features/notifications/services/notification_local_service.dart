import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Notifikasi status bar sungguhan (bukan cuma inbox di dalam aplikasi).
/// Dua jenis pemakaian:
/// - [showNow]: notifikasi langsung, dipanggil dari NotificationService
///   saat sebuah kejadian terjadi (gagal sync, dsb) DAN aplikasi sedang
///   berjalan. Tidak berfungsi kalau aplikasi benar-benar tertutup.
/// - [scheduleDailyReminder]/[cancelReminder]: alarm sistem, tetap jalan
///   walau aplikasi tertutup, tapi isinya statis saat dijadwalkan - wajib
///   dijadwalkan ULANG setiap kali datanya berubah (lihat pemanggilnya di
///   NotificationTriggers).
class NotificationLocalService {
  NotificationLocalService._();
  static final NotificationLocalService instance = NotificationLocalService._();

  static const String _channelId = 'ipar_notifications';
  static const String _channelName = 'Notifikasi IPAR';

  // ID tetap untuk 2 jenis pengingat terjadwal - dipakai ulang saat
  // reschedule (bukan ID acak), supaya jadwal lama otomatis tertimpa.
  static const int _idWaitingTooLong = 9001;
  static const int _idDraftLingering = 9002;

  static const String _channelUpdateProgres = 'ipar_update_progres';
  static const String _channelUpdateSelesai = 'ipar_update_selesai';
  static const int _idUpdate = 9100;
  static const String _payloadPasang = 'update_pasang';

  /// Diisi oleh dialog pembaruan; dipanggil saat notifikasi
  /// "Unduhan selesai" diketuk.
  VoidCallback? onUpdateTap;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _layananUnduhAktif = false;

  /// Zona Indonesia dipilih dari offset perangkat (WIB/WITA/WIT), tanpa
  /// paket tambahan. Tanpa ini tz.local = UTC dan pengingat "jam 9"
  /// berbunyi sekitar 16.00 WIB.
  static String _zonaIndonesia() {
    switch (DateTime.now().timeZoneOffset.inHours) {
      case 8:
        return 'Asia/Makassar';
      case 9:
        return 'Asia/Jayapura';
      default:
        return 'Asia/Jakarta';
    }
  }

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(_zonaIndonesia()));

    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings settings = InitializationSettings(
      android: androidInit,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (NotificationResponse r) {
        if (r.payload == _payloadPasang) onUpdateTap?.call();
      },
    );

    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: 'Pemberitahuan sinkronisasi dan draft pengawasan',
        importance: Importance.defaultImportance,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelUpdateProgres,
        'Progres pembaruan',
        description: 'Progres pengunduhan pembaruan aplikasi',
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelUpdateSelesai,
        'Pembaruan siap dipasang',
        description: 'Pemberitahuan unduhan pembaruan selesai',
        importance: Importance.defaultImportance,
      ),
    );

    _initialized = true;
  }

  /// Memulai foreground service supaya proses aplikasi tidak dimatikan
  /// sistem selama unduhan berjalan. Harus dipanggil saat aplikasi masih
  /// tampil di layar (mis. dari tombol Perbarui).
  Future<void> mulaiLayananUnduh({required String judul}) async {
    await init();
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    try {
      await android?.startForegroundService(
        id: _idUpdate,
        title: judul,
        body: 'Menyiapkan unduhan...',
        notificationDetails: const AndroidNotificationDetails(
          _channelUpdateProgres,
          'Progres pembaruan',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          onlyAlertOnce: true,
          showProgress: true,
          maxProgress: 100,
          indeterminate: true,
        ),
        foregroundServiceTypes: <AndroidServiceForegroundType>{
          AndroidServiceForegroundType.foregroundServiceTypeDataSync,
        },
      );
      _layananUnduhAktif = true;
    } catch (e) {
      // Unduhan tetap boleh jalan tanpa service; hanya kurang tahan di latar.
      debugPrint('Gagal memulai foreground service: $e');
    }
  }

  Future<void> hentikanLayananUnduh() async {
    if (!_layananUnduhAktif) return;
    _layananUnduhAktif = false;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.stopForegroundService();
    } catch (_) {}
  }

  /// Minta izin runtime (Android 13+). Return true kalau diizinkan.
  /// Di bawah Android 13, selalu true (tidak perlu izin).
  Future<bool> requestPermission() async {
    await init();
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    final bool? granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) return;

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
      );
    } catch (e) {
      // Notifikasi status bar bersifat pelengkap - kegagalan di sini
      // tidak boleh mengganggu alur utama aplikasi.
      debugPrint('Gagal menampilkan notifikasi status bar: $e');
    }
  }

  /// [persen] null berarti ukuran tidak diketahui (bar tak tentu).
  Future<void> tampilkanProgresUpdate({
    required String judul,
    required String isi,
    int? persen,
  }) async {
    await init();
    try {
      await _plugin.show(
        id: _idUpdate,
        title: judul,
        body: isi,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channelUpdateProgres,
            'Progres pembaruan',
            importance: Importance.low,
            priority: Priority.low,
            ongoing: true,
            autoCancel: false,
            onlyAlertOnce: true,
            showProgress: true,
            maxProgress: 100,
            progress: persen ?? 0,
            indeterminate: persen == null,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Gagal menampilkan progres pembaruan: $e');
    }
  }

  Future<void> tampilkanUpdateSelesai({required String versi}) async {
    await init();
    try {
      await _plugin.show(
        id: _idUpdate,
        title: 'Unduhan selesai',
        body: 'Pembaruan $versi siap. Ketuk untuk memasang.',
        payload: _payloadPasang,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelUpdateSelesai,
            'Pembaruan siap dipasang',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            autoCancel: true,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Gagal menampilkan notifikasi selesai: $e');
    }
  }

  Future<void> batalkanUpdate() async {
    await hentikanLayananUnduh();
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: _idUpdate);
    } catch (_) {}
  }

  Future<void> scheduleWaitingTooLongReminder({
    required int count,
    required int hour,
  }) => _scheduleDaily(
    id: _idWaitingTooLong,
    title: 'Data menunggu terkirim',
    body:
        '$count data belum terkirim lebih dari 24 jam. Buka Sinkronisasi untuk memeriksa.',
    hour: hour,
  );

  Future<void> scheduleDraftLingeringReminder({
    required int count,
    required int hour,
  }) => _scheduleDaily(
    id: _idDraftLingering,
    title: 'Draft belum diselesaikan',
    body: '$count draft belum dilanjutkan lebih dari 3 hari.',
    hour: hour,
  );

  Future<void> cancelWaitingTooLongReminder() =>
      _plugin.cancel(id: _idWaitingTooLong);
  Future<void> cancelDraftLingeringReminder() =>
      _plugin.cancel(id: _idDraftLingering);

  Future<void> _scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
  }) async {
    if (!_initialized) return;

    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Gagal menjadwalkan pengingat: $e');
    }
  }
}
