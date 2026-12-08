import 'dart:io';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show decodeImageFromList;
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ipardasbor/shared/ocr/ocr_models.dart';
import 'package:ipardasbor/shared/ocr/ocr_parser.dart';

enum OcrImageSource { gallery }

/// Error yang pesannya aman ditampilkan langsung ke pengguna.
class OcrException implements Exception {
  const OcrException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Keluaran satu kali scan: teks mentah (untuk debug), hasil parser, dan
/// [recognition] (posisi baris asli) untuk layar pilih manual dari gambar.
/// [recognition] null kalau ukuran gambar gagal dibaca.
class OcrScanResult {
  const OcrScanResult({
    required this.lines,
    required this.results,
    this.recognition,
  });

  final List<String> lines;
  final Map<OcrFieldType, List<OcrResult>> results;
  final OcrRecognition? recognition;

  bool get hasAnyResult => results.values.any((l) => l.isNotEmpty);
}

/// Membungkus image_picker + ML Kit. Tidak menyimpan gambar permanen;
/// file dari image_picker hanya file sementara di cache.
class OcrService {
  OcrService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Sisi terpanjang maksimal. Hanya memperkecil, tidak pernah memperbesar.
  static const double _maxImageSide = 2048;

  /// Pilih gambar lalu proses. Mengembalikan null kalau pengguna membatalkan.
  Future<OcrScanResult?> scan(
    OcrImageSource source, {
    Set<OcrFieldType>? targets,
    String bidang = 'akomodasi',
  }) async {
    final XFile? file = await pickImage(source);
    if (file == null) return null;
    return scanPath(file.path, targets: targets, bidang: bidang);
  }

  /// Jalankan OCR + parser untuk file yang sudah dipilih. OCR hanya jalan
  /// sekali; teks per baris asli ikut dikembalikan di [OcrScanResult.recognition].
  Future<OcrScanResult> scanPath(
    String path, {
    Set<OcrFieldType>? targets,
    String bidang = 'akomodasi',
  }) async {
    final RecognizedText text = await _recognize(path);
    final List<String> lines = ocrVisualRows(text);
    if (kDebugMode) debugPrint('OCR raw lines: $lines');

    final results = OcrParser.parse(lines, targets: targets, bidang: bidang);
    return OcrScanResult(
      lines: lines,
      results: results,
      recognition: await _buildRecognition(path, text),
    );
  }

  /// Buka kamera/galeri. Null kalau pengguna membatalkan.
  Future<XFile?> pickImage(OcrImageSource source) async {
    try {
      return await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _maxImageSide,
        maxHeight: _maxImageSide,
        imageQuality: 90,
      );
    } catch (e) {
      debugPrint('OCR gagal memilih gambar: $e');
      throw const OcrException('Tidak dapat membuka galeri.');
    }
  }

  /// Baca teks dari file gambar, dikembalikan per baris visual.
  Future<List<String>> readLines(String path) async {
    final RecognizedText text = await _recognize(path);
    final List<String> lines = ocrVisualRows(text);
    if (kDebugMode) debugPrint('OCR raw lines: $lines');
    return lines;
  }

  Future<RecognizedText> _recognize(String path) async {
    final TextRecognizer recognizer = TextRecognizer(
      script: TextRecognitionScript.latin,
    );
    try {
      return await recognizer.processImage(InputImage.fromFilePath(path));
    } catch (e) {
      debugPrint('OCR gagal membaca gambar: $e');
      throw const OcrException('Gagal membaca teks dari gambar.');
    } finally {
      await recognizer.close();
    }
  }

  /// Baris asli ML Kit (bukan baris gabungan) + ukuran gambar. Null kalau
  /// ukuran gambar tidak bisa dibaca; alur utama tidak boleh gagal karenanya.
  Future<OcrRecognition?> _buildRecognition(
    String path,
    RecognizedText text,
  ) async {
    try {
      final Uint8List bytes = await File(path).readAsBytes();
      final image = await decodeImageFromList(bytes);
      final Size size = Size(image.width.toDouble(), image.height.toDouble());
      image.dispose();

      final List<OcrTextLine> lines =
          [
            for (final block in text.blocks)
              for (final line in block.lines)
                if (line.text.trim().isNotEmpty)
                  OcrTextLine(text: line.text.trim(), box: line.boundingBox),
          ]..sort((a, b) {
            final int c = a.box.top.compareTo(b.box.top);
            return c != 0 ? c : a.box.left.compareTo(b.box.left);
          });

      return OcrRecognition(imagePath: path, imageSize: size, lines: lines);
    } catch (e) {
      debugPrint('OCR gagal menyiapkan data posisi: $e');
      return null;
    }
  }
}

/// Mengubah frame stream kamera menjadi [InputImage] untuk ML Kit.
///
/// Dipisah dari layar kamera karena ini bagian yang paling bergantung pada
/// platform (format piksel dan rotasi sensor). Kalau kotak/teks live
/// terbaca miring atau kosong di perangkat tertentu, periksa [_rotation]
/// lebih dulu.
class OcrFrameConverter {
  OcrFrameConverter._();

  /// Format stream yang diminta dari kamera. ML Kit di Android butuh NV21,
  /// di iOS BGRA8888.
  static ImageFormatGroup get streamFormat =>
      Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888;

  static const Map<DeviceOrientation, int> _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  /// Null kalau frame tidak bisa dipakai (format tidak didukung atau
  /// rotasi tidak diketahui). Pemanggil menganggap deteksi live tidak
  /// tersedia kalau ini terjadi terus-menerus.
  static InputImage? convert(
    CameraImage image,
    CameraDescription camera,
    DeviceOrientation deviceOrientation,
  ) {
    final InputImageRotation? rotation = _rotation(camera, deviceOrientation);
    if (rotation == null) return null;

    final InputImageFormat? format = InputImageFormatValue.fromRawValue(
      image.format.raw as int,
    );
    if (format == null) return null;
    if (Platform.isAndroid && format != InputImageFormat.nv21) return null;
    if (Platform.isIOS && format != InputImageFormat.bgra8888) return null;
    if (image.planes.length != 1) return null;

    final Plane plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  static InputImageRotation? _rotation(
    CameraDescription camera,
    DeviceOrientation deviceOrientation,
  ) {
    final int sensor = camera.sensorOrientation;
    if (Platform.isIOS) return InputImageRotationValue.fromRawValue(sensor);

    int? compensation = _orientations[deviceOrientation];
    if (compensation == null) return null;
    if (camera.lensDirection == CameraLensDirection.front) {
      compensation = (sensor + compensation) % 360;
    } else {
      compensation = (sensor - compensation + 360) % 360;
    }
    return InputImageRotationValue.fromRawValue(compensation);
  }
}

/// ML Kit sering memecah label dan nilainya jadi blok terpisah walau
/// sebaris di layar. Gabungkan baris yang sejajar secara vertikal supaya
/// aturan "label di baris yang sama" pada parser tetap berlaku.
///
/// Dipakai bersama oleh scan foto ([OcrService]) dan deteksi live, supaya
/// keduanya memberi parser masukan yang sama.
List<String> ocrVisualRows(RecognizedText text) {
  return ocrVisualRowsFromLines([
    for (final block in text.blocks) ...block.lines,
  ]);
}

/// Sama seperti [ocrVisualRows], tapi dari daftar baris yang sudah
/// disaring (misalnya hanya yang berada di dalam bingkai kamera).
List<String> ocrVisualRowsFromLines(List<TextLine> lines) {
  final List<TextLine> all = [...lines];
  all.sort((a, b) => a.boundingBox.top.compareTo(b.boundingBox.top));

  final List<List<TextLine>> rows = [];
  Rect? reference;
  for (final line in all) {
    final Rect box = line.boundingBox;
    final bool sameRow =
        rows.isNotEmpty &&
        reference != null &&
        box.center.dy >= reference.top &&
        box.center.dy <= reference.bottom;
    if (sameRow) {
      rows.last.add(line);
    } else {
      rows.add([line]);
      reference = box;
    }
  }

  return rows
      .map((row) {
        row.sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
        return row
            .map((l) => l.text.trim())
            .where((t) => t.isNotEmpty)
            .join(' ');
      })
      .where((t) => t.isNotEmpty)
      .toList();
}
