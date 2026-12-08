/// Titik masuk fitur OCR untuk kode di luar `shared/ocr/`.
///
/// Halaman form cukup `import 'package:ipardasbor/shared/ocr/ocr.dart';`.
/// File di dalam `shared/ocr/` sendiri tetap mengimpor satu sama lain
/// langsung (bukan lewat file ini) supaya tidak melingkar.
library;

// Alur yang dipanggil dari form.
export 'package:ipardasbor/shared/ocr/ocr_flows.dart' show runPaste, runOcrScan;

// Tipe yang dipakai pemanggil untuk menentukan target dan membaca hasil.
export 'package:ipardasbor/shared/ocr/ocr_models.dart';

// Widget siap pakai untuk field form.
export 'package:ipardasbor/shared/ocr/ocr_widgets.dart';

export 'package:ipardasbor/shared/ocr/ocr_parser.dart' show OcrPasteCleaner;
