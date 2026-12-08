import 'dart:ui';

/// Jenis angka yang bisa dideteksi OCR, beserta aturannya.
enum OcrFieldType {
  nib(
    displayName: 'NIB',
    labelPattern: r'(?:NOMOR\s*)?INDUK\s*BERUSAHA|\bNIB\b',
    expectedLength: 13,
    minLength: 8,
    maxLength: 20,
    fallbackMinLength: 13,
    fallbackMaxLength: 13,
  ),
  nku(
    displayName: 'NKU',
    labelPattern: r'(?:NOMOR\s*)?KEGIATAN\s*USAHA|\bNKU\b',
    expectedLength: 21,
    minLength: 10,
    maxLength: 30,
    fallbackMinLength: 15,
    fallbackMaxLength: 30,
  ),
  kbli(
    displayName: 'KBLI',
    labelPattern: r'\bKBLI\b',
    expectedLength: 5,
    minLength: 5,
    maxLength: 5,
    fallbackMinLength: 5,
    fallbackMaxLength: 5,
  );

  const OcrFieldType({
    required this.displayName,
    required this.labelPattern,
    required this.expectedLength,
    required this.minLength,
    required this.maxLength,
    required this.fallbackMinLength,
    required this.fallbackMaxLength,
  });

  final String displayName;

  /// Pola label (tidak peka huruf besar/kecil) yang dicari di teks.
  final String labelPattern;

  /// Panjang yang lazim. Bukan syarat penolakan, hanya dasar peringatan
  /// dan peringkat.
  final int expectedLength;

  /// Batas panjang kandidat kalau ditemukan dekat label.
  final int minLength;
  final int maxLength;

  /// Batas panjang kandidat kalau label tidak ditemukan (lebih ketat).
  final int fallbackMinLength;
  final int fallbackMaxLength;

  RegExp get labelRegex => RegExp(labelPattern, caseSensitive: false);

  bool acceptsLength(int length, {required bool byLabel}) {
    if (byLabel) return length >= minLength && length <= maxLength;
    return length >= fallbackMinLength && length <= fallbackMaxLength;
  }
}

/// Satu baris teks asli dari ML Kit beserta kotaknya (dalam piksel gambar).
class OcrTextLine {
  const OcrTextLine({required this.text, required this.box});

  final String text;
  final Rect box;
}

/// Hasil baca satu gambar yang cukup untuk menggambar kotak yang bisa
/// di-tap, tanpa perlu menjalankan OCR dua kali.
///
/// [imageSize] adalah ukuran gambar setelah orientasi EXIF diterapkan,
/// sama dengan ruang koordinat [OcrTextLine.box].
class OcrRecognition {
  const OcrRecognition({
    required this.imagePath,
    required this.imageSize,
    required this.lines,
  });

  final String imagePath;
  final Size imageSize;
  final List<OcrTextLine> lines;

  bool get hasLines => lines.isNotEmpty;
}

enum OcrWarning {
  /// Jumlah digit berbeda dari yang lazim.
  unusualLength,

  /// KBLI tidak ada di daftar yang diizinkan.
  notInAllowedList,

  /// Ditemukan tanpa label di dekatnya.
  noLabel,
}

/// Satu kandidat nilai hasil OCR untuk satu jenis field.
class OcrResult {
  const OcrResult({
    required this.type,
    required this.value,
    required this.foundByLabel,
    this.warnings = const [],
  });

  final OcrFieldType type;
  final String value;
  final bool foundByLabel;
  final List<OcrWarning> warnings;

  int get digitCount => value.length;
  bool get hasWarning => warnings.isNotEmpty;

  /// Tanpa peringatan sama sekali. Hanya hasil "bersih" yang layak
  /// tercentang otomatis di bottom sheet.
  bool get isClean => warnings.isEmpty;

  List<String> get warningMessages => warnings.map((w) {
    switch (w) {
      case OcrWarning.unusualLength:
        return 'Jumlah digit tidak biasa ($digitCount digit, '
            'biasanya ${type.expectedLength}), periksa lagi.';
      case OcrWarning.notInAllowedList:
        return 'KBLI tidak ada dalam daftar yang diizinkan atau KBLI di luar bidang usaha.';
      case OcrWarning.noLabel:
        return 'Ditemukan tanpa label, pastikan ini benar.';
    }
  }).toList();

  @override
  String toString() =>
      'OcrResult(${type.displayName}: $value, label: $foundByLabel, $warnings)';
}
