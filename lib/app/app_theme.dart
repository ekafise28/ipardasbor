import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ipardasbor/shared/utils/pref_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme {
  AppTheme._();

  // Ganti ke 'Inter' setelah aset font didaftarkan di pubspec.yaml.
  static const String _fontFamily = 'Roboto';

  // ---- Warna dasar terang/gelap (token gaya iOS) ----
  static const Color _scaffoldTerang = Color(0xFFF2F2F7);
  static const Color _scaffoldGelap = Color(0xFF000000);
  static const Color _surfaceGelap = Color(0xFF1C1C1E);
  static const Color _teksTerang = Color(0xFF000000);
  static const Color _teks2Terang = Color(0xFF6C6C70);
  static const Color _teks2Gelap = Color(0xFF98989F);
  static const Color _mutedTerang = Color(0xFFEFEFF4);
  static const Color _mutedGelap = Color(0xFF2C2C2E);
  static const Color _borderTerang = Color(0xFFD1D1D6);
  static const Color _borderGelap = Color(0xFF38383A);
  static const Color _switchOnIos = Color(0xFF34C759);

  /// Radius standar kartu/grup (iOS memakai 10-12).
  static const double radiusKartu = 12;

  // ---- Brand ----
  static const Color primaryColor = Color(0xFF1565C0);
  static const Color primaryDark = Color(0xFF0D47A1);
  static const Color primaryLight = Color(0xFF2384DA);
  static const Color secondaryColor = Color(0xFF00A6A6);

  /// Satu-satunya cara memeriksa mode gelap. Jangan hitung ulang di halaman.
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color scaffoldColorDynamic(BuildContext context) =>
      isDark(context) ? _scaffoldGelap : _scaffoldTerang;

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, primaryColor, primaryLight],
  );

  // ---- Text ----
  static Color textColor(BuildContext context) =>
      isDark(context) ? Colors.white : _teksTerang; // heading

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? _teks2Gelap : _teks2Terang; // body text, ikon sekunder

  static const Color textMuted = Color(0xFF8E8E93); // caption, ikon redup
  static const Color textOnBrand = Colors.white;
  static const Color textOnBrandMuted = Color(
    0xFFDCEBFF,
  ); // greeting text on gradient
  static const Color textOnBrandBadge = Color(
    0xFFEAF4FF,
  ); // badge text/icon on gradient

  // ---- Skala teks ----
  static const double fontKeterangan = 11.5; // keterangan, label kecil
  static const double fontIsiKecil = 12.5; // isi kecil, subjudul
  static const double fontIsi = 13.5; // isi, nilai baris
  static const double fontJudulKartu = 15; // judul kartu/daftar
  static const double fontJudulHalaman = 18; // judul halaman/sheet
  static const double fontSumbu = 10; // label sumbu/legenda grafik saja
  static const double fontMikro = 9; // header tabel/label rapat di grafik

  // ---- Surfaces ----
  static Color surface(BuildContext context) =>
      isDark(context) ? _surfaceGelap : Colors.white; // kartu, dialog, sheet

  static Color surfaceMuted(BuildContext context) =>
      isDark(context) ? _mutedGelap : _mutedTerang;

  static Color border(BuildContext context) =>
      isDark(context) ? _borderGelap : _borderTerang;

  /// Latar kotak ikon berwarna: pastel [lightBackground] di mode terang,
  /// warna [color] transparan di mode gelap (supaya tidak ada kotak pastel
  /// terang yang mencolok).
  static Color tintBackground(
    BuildContext context,
    Color color,
    Color lightBackground,
  ) {
    return isDark(context) ? color.withValues(alpha: 0.18) : lightBackground;
  }

  /// Warna teks di atas latar tint tipis dari [warna]: digelapkan (terang)
  /// atau diterangkan (gelap) supaya kontrasnya terbaca.
  static Color tintForeground(BuildContext context, Color warna) {
    return Color.lerp(
      warna,
      isDark(context) ? Colors.white : Colors.black,
      0.35,
    )!;
  }

  // ---- Semantic ----
  static const Color danger = Color(0xFFD32F2F);
  static const Color dangerBackground = Color(0xFFFCE8E8);
  static const Color warning = Color(0xFFEF6C00);
  static const Color warningBackground = Color(0xFFFFF1E3);
  static const Color success = Color(0xFF2E7D32);
  static const Color successDark = Color(0xFF1B5E20);
  static const Color dangerDark = Color(0xFF8E1B1B);

  // ---- Semantic (dynamic) ----
  static Color warningSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF3A2A17) : warningBackground;

  static Color warningTitle(BuildContext context) =>
      isDark(context) ? const Color(0xFFFFCC80) : const Color(0xFF5D4037);

  static Color warningBody(BuildContext context) =>
      isDark(context) ? const Color(0xFFD7B98E) : const Color(0xFF795548);

  // ---- Setting ----
  static const Color menuTampilan = Color(0xFF5C6BC0);
  static const Color menuTampilanBg = Color(0xFFE8EAF6);

  static const Color menuNotifikasi = Color(0xFFF9A825);
  static const Color menuNotifikasiBg = Color(0xFFFFF8E1);

  static const Color menuKeamanan = Color(0xFF2E7D32);
  static const Color menuKeamananBg = Color(0xFFE8F5E9);

  static const Color menuTentang = Color(0xFF546E7A);
  static const Color menuTentangBg = Color(0xFFECEFF1);

  // ---- Menu category accents ----
  static const Color menuDashboard = primaryColor;
  static const Color menuDashboardBg = Color(0xFFE8F1FD);

  static const Color menuOss = primaryDark;
  static const Color menuOssBg = Color(0xFFE8F1FD);

  static const Color menuNonOss = secondaryColor;
  static const Color menuNonOssBg = Color(0xFFE2F5F1);

  static const Color menuOta = Color(0xFFD84315);
  static const Color menuOtaBg = Color(0xFFFBE9E7);

  static const Color menuRiwayat = warning;
  static const Color menuRiwayatBg = warningBackground;

  static const Color menuSinkronisasi = Color(0xFF0277BD);
  static const Color menuSinkronisasiBg = Color(0xFFE1F5FE);

  static const Color menuProfil = Color(0xFF455A64);
  static const Color menuProfilBg = Color(0xFFECEFF1);

  static const Color menuFoto = Color(0xFF7E57C2);
  static const Color menuFotoBg = Color(0xFFEDE7F6);

  // ---- Header form (OSS, Non-OSS) ----
  static const List<Color> formHeaderGradient = <Color>[
    Color(0xFF0B4E91),
    primaryColor,
  ];
  static const Color formHeaderText = Color(0xFFE7F2FF);

  // ---- Di atas latar gelap/gradien ----
  static const Color errorOnDark = Color(0xFFFF8A80);

  /// Warna chip jenis data (OSS / OTA / Non-OSS), dipakai kartu dan halaman
  /// detail Riwayat. Jenis yang tidak dikenal dianggap Non-OSS.
  static Color warnaJenis(String jenis) {
    switch (jenis.toUpperCase()) {
      case 'OSS':
        return menuOss;
      case 'OTA':
        return menuOta;
      default:
        return menuNonOss;
    }
  }

  /// Warna tingkat risiko, sama dengan web: Rendah hijau, Menengah Rendah
  /// oranye, Menengah Tinggi ungu, Tinggi merah. Null/tidak dikenal = abu-biru.
  static Color warnaRisiko(String? risiko) {
    switch (risiko?.trim().toLowerCase()) {
      case 'rendah':
        return const Color(0xFF4CAF50);
      case 'menengah rendah':
        return const Color(0xFFFF9800);
      case 'menengah tinggi':
        return const Color(0xFF9C27B0);
      case 'tinggi':
        return const Color(0xFFF44336);
      default:
        return const Color(0xFF90A4AE);
    }
  }

  // ---- Kategori sumber data (dashboard, grafik, peta) ----
  // Satu kategori = satu warna di semua tempat. Mengikuti warna menu di
  // Home: OSS biru, Non-OSS teal, OTA oranye. "Total" sengaja netral
  // (abu-biru) supaya tidak bentrok dengan warna kategori mana pun.
  static const Color categoryTotal = menuProfil;
  static const Color categoryTotalBg = menuProfilBg;

  static const Color categoryOss = primaryColor;
  static const Color categoryOssBg = menuDashboardBg;

  static const Color categoryNonOss = Color(0xFF00897B);
  static const Color categoryNonOssBg = Color(0xFFE2F5F1);

  static const Color categoryOta = menuOta;
  static const Color categoryOtaBg = menuOtaBg;

  // ---- Jawaban ya / tidak / tidak tahu (mis. kepemilikan NIB) ----
  // Bersifat semantik, bukan kategori, jadi memakai hijau/merah/kuning.
  static const Color answerYes = Color(0xFF16A66A);
  static const Color answerNo = Color(0xFFE05C6E);
  static const Color answerUnknown = Color(0xFFF2A93B);
  static const Color answerNone = Color(0xFFB6BEC9);

  // ---- Palet grafik multi-deret ----
  /// Warna deret grafik. Indeks berputar bila deret lebih dari 12. Nilainya
  /// sengaja literal (bukan alias warna merek) supaya palet grafik tidak
  /// ikut berubah saat warna merek diganti.
  static const List<Color> chartPalette = <Color>[
    Color(0xFF1565C0),
    Color(0xFFEF6C00),
    Color(0xFF2E7D32),
    Color(0xFF8E24AA),
    Color(0xFFD32F2F),
    Color(0xFF00ACC1),
    Color(0xFFF9A825),
    Color(0xFF6D4C41),
    Color(0xFFE91E63),
    Color(0xFF5C6BC0),
    Color(0xFF7CB342),
    Color(0xFF00897B),
  ];

  /// Warna deret ke-[index]. Deret nasional (INDONESIA) selalu abu-biru.
  static Color warnaDeret(int index, {bool nasional = false}) =>
      nasional ? menuProfil : chartPalette[index % chartPalette.length];

  /// Warna batang tunggal grafik (satu deret, tanpa palet).
  static const Color chartBar = primaryColor;

  /// Warna garis bila deret banyak (provinsi/pintu): hue dibagi rata,
  /// seperti di web. Dipakai di mana jumlah deret bisa melebihi 12.
  static Color warnaGarisBagiRata(int index, int total) {
    final double hue = (index * 360 / (total < 1 ? 1 : total)).roundToDouble();
    return HSLColor.fromAHSL(1, hue % 360, 0.78, 0.48).toColor();
  }

  /// Warna tingkat okupansi: merah di bawah 40, kuning 40-59, hijau 60 ke
  /// atas. Null = abu-abu (belum ada data).
  static Color warnaOkupansi(double? v) {
    if (v == null) return answerNone;
    if (v < 40) return answerNo;
    if (v < 60) return answerUnknown;
    return answerYes;
  }

  // ---- Jenis pintu masuk wisatawan mancanegara ----
  static const Color pintuUdara = primaryColor;
  static const Color pintuLaut = categoryNonOss;
  static const Color pintuDarat = warning;

  /// Warna jenis pintu masuk. Nama tak dikenal memakai warna netral.
  static Color warnaPintu(String pintu) {
    switch (pintu) {
      case 'Pintu Udara':
        return pintuUdara;
      case 'Pintu Laut':
        return pintuLaut;
      case 'Pintu Darat':
        return pintuDarat;
      default:
        return menuProfil;
    }
  }

  static IconData ikonPintu(String pintu) {
    switch (pintu) {
      case 'Pintu Udara':
        return Icons.flight_rounded;
      case 'Pintu Laut':
        return Icons.directions_boat_rounded;
      case 'Pintu Darat':
        return Icons.directions_bus_rounded;
      default:
        return Icons.login_rounded;
    }
  }

  // ---- Bayangan ----
  static const Color shadowCard = Color(
    0x0D17243A,
  ); // kartu tipis: dashboard, filter, grafik
  static const Color shadowForm = Color(0x0A152238); // kartu form
  static const Color shadowMap = Color(0x33000000); // kontrol di atas peta

  // ---- Gradien kartu KPI ----
  static const List<Color> kpiBiru = <Color>[
    Color(0xFF064A91),
    Color(0xFF0874BD),
  ];
  static const List<Color> kpiTeal = <Color>[
    Color(0xFF087A9E),
    Color(0xFF11A4BD),
  ];
  static const List<Color> kpiUngu = <Color>[
    Color(0xFF5450A3),
    Color(0xFF776CCC),
  ];
  static const List<Color> kpiAmber = <Color>[
    Color(0xFFB45309),
    Color(0xFFF59E0B),
  ];

  // ---- Hijau terang di atas latar gelap ----
  static const Color hijauMint = Color(0xFF68E7A7);
  static const Color hijauNeon = Color(0xFF7CFFB2);

  // ---- Amber / peringatan (dua saja) ----
  static const Color amber = Color(
    0xFFF59E0B,
  ); // isian, ikon, di atas latar gelap
  static const Color amberDark = Color(0xFFB45309); // teks/ikon di latar terang

  // ---- Status tegas (snackbar, sinkronisasi) ----
  static const Color successBright = Color(
    0xFF22C55E,
  ); // hijau terang (OCR, kategori)
  static const Color errorStrong = Color(0xFFC62828);
  static const Color warningStrong = Color(0xFFC2410C);
  static const Color neutralGrey = Color(0xFF6B7280);

  // ======================================================================
  // ThemeData
  // ======================================================================

  static ThemeData get lightTheme => _build(Brightness.light);
  static ThemeData get darkTheme => _build(Brightness.dark);

  /// Satu pembangun untuk kedua mode. `platform: iOS` memberi transisi dan
  /// swipe-back iOS, bounce scroll, handle teks iOS, dan varian `.adaptive`
  /// gaya Cupertino, walau aplikasi berjalan di Android.
  static ThemeData _build(Brightness brightness) {
    final bool dark = brightness == Brightness.dark;

    final Color scaffold = dark ? _scaffoldGelap : _scaffoldTerang;
    final Color surface = dark ? _surfaceGelap : Colors.white;
    final Color teks = dark ? Colors.white : _teksTerang;
    final Color teks2 = dark ? _teks2Gelap : _teks2Terang;
    final Color garis = dark ? _borderGelap : _borderTerang;
    final Color aksen = dark ? primaryLight : primaryColor;

    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: brightness,
      primary: aksen,
      secondary: secondaryColor,
      surface: surface,
    );

    final BorderRadius r10 = BorderRadius.circular(10);
    final BorderRadius rKartu = BorderRadius.circular(radiusKartu);

    OutlineInputBorder garisInput(Color warna, [double lebar = 0.8]) =>
        OutlineInputBorder(
          borderRadius: r10,
          borderSide: BorderSide(color: warna, width: lebar),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      platform: TargetPlatform.iOS,
      fontFamily: _fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      dividerColor: garis,
      // Tanpa riak Material; umpan balik sentuh mengikuti highlight halus.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: teks.withValues(alpha: 0.06),
      dividerTheme: DividerThemeData(color: garis, thickness: 0.5, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: teks,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: teks,
        ),
        shape: Border(bottom: BorderSide(color: garis, width: 0.5)),
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: rKartu,
          side: BorderSide(color: garis, width: 0.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        titleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: teks,
        ),
        contentTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: fontIsi,
          color: teks2,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: garis,
        dragHandleSize: const Size(36, 5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? _mutedGelap : const Color(0xFF1C1C1E),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 1,
        highlightElevation: 2,
        shape: CircleBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        labelStyle: TextStyle(color: teks2),
        hintStyle: const TextStyle(color: textMuted),
        border: garisInput(garis),
        enabledBorder: garisInput(garis),
        disabledBorder: garisInput(garis),
        focusedBorder: garisInput(aksen, 1.5),
        errorBorder: garisInput(danger),
        focusedErrorBorder: garisInput(danger, 1.5),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        side: BorderSide(color: garis, width: 0.8),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: fontIsiKecil,
          fontWeight: FontWeight.w600,
          color: teks,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll<Color>(Colors.white),
        trackColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> s) => s.contains(WidgetState.selected)
              ? _switchOnIos
              : (dark ? const Color(0xFF39393D) : const Color(0xFFE9E9EA)),
        ),
        trackOutlineColor: const WidgetStatePropertyAll<Color>(
          Colors.transparent,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: teks2, width: 1.2),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: rKartu),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: aksen),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: rKartu),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: rKartu),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: garis),
          shape: RoundedRectangleBorder(borderRadius: rKartu),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  /// Dipertahankan agar pemanggil lama (`Theme(data: AppTheme.formTheme(...))`)
  /// tetap jalan. Tema utama sudah memuat gaya kolom isian, jadi ini cukup
  /// mengembalikan tema aktif. Hapus bersama pemanggilnya di Batch 6b.
  static ThemeData formTheme(BuildContext context) => Theme.of(context);
}

/// Mengelola status mode gelap aplikasi dan menyimpannya secara lokal
/// agar pilihan pengguna tetap tersimpan setelah aplikasi ditutup.
class ThemeController extends PrefNotifier<ThemeMode> {
  ThemeController._() : super(ThemeMode.light);
  static final ThemeController instance = ThemeController._();

  // Kunci lama dipertahankan (tersimpan sebagai bool) supaya pilihan tema
  // pengguna yang sudah ada tetap terbaca.
  @override
  String get prefsKey => 'is_dark_mode';

  bool get isDarkMode => value == ThemeMode.dark;

  @override
  ThemeMode readFrom(SharedPreferences prefs) =>
      (prefs.getBool(prefsKey) ?? false) ? ThemeMode.dark : ThemeMode.light;

  @override
  Future<void> writeTo(SharedPreferences prefs, ThemeMode v) =>
      prefs.setBool(prefsKey, v == ThemeMode.dark);

  Future<void> loadSavedTheme() => loadSavedPreference();

  Future<void> setDarkMode(bool isDark) =>
      save(isDark ? ThemeMode.dark : ThemeMode.light);
}
