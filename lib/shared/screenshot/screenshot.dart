import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:ipardasbor/app/app_navigator.dart';
import 'package:ipardasbor/shared/utils/pref_notifier.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show tampilkanPesan;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ScreenshotButtonController extends BoolPref {
  ScreenshotButtonController._();
  static final ScreenshotButtonController instance =
      ScreenshotButtonController._();

  @override
  String get prefsKey => 'screenshot_button_enabled';
}

class ScreenshotService {
  ScreenshotService._();

  static final GlobalKey rootKey = GlobalKey();

  static final List<GlobalKey> _pageKeys = [];
  static void register(GlobalKey k) => _pageKeys.add(k);
  static void unregister(GlobalKey k) => _pageKeys.remove(k);

  static bool capturing = false;

  /// Batas sisi terpanjang gambar (px). Naikkan ke 5000 kalau HP kuat,
  /// turunkan ke 3000 kalau masih macet.
  static const double _maxPx = 4096;
  static const double _maxRatio = 2.0; // sama seperti versi yang dulu berhasil

  static Future<void> capture({GlobalKey? target}) async {
    if (capturing) return;
    capturing = true;
    try {
      final ctx = AppNavigator.navigatorKey.currentContext;
      if (ctx != null) FocusScope.of(ctx).unfocus();
      await WidgetsBinding.instance.endOfFrame;

      final GlobalKey key =
          target ?? (_pageKeys.isNotEmpty ? _pageKeys.last : rootKey);
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderRepaintBoundary) {
        throw Exception('Halaman tidak bisa di-capture.');
      }

      final double ratio = (_maxPx / box.size.height).clamp(0.5, _maxRatio);

      final ui.Image image = await box.toImage(pixelRatio: ratio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) throw Exception('Gagal membuat gambar.');

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/ss_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(data.buffer.asUint8List());
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
    } catch (e) {
      final ctx = AppNavigator.navigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        tampilkanPesan(
          ctx,
          e.toString().replaceFirst('Exception: ', ''),
          sukses: false,
        );
      }
    } finally {
      capturing = false;
    }
  }
}

class FullPageCapture extends StatefulWidget {
  const FullPageCapture({super.key, required this.child});
  final Widget child;

  @override
  State<FullPageCapture> createState() => _FullPageCaptureState();
}

class _FullPageCaptureState extends State<FullPageCapture> {
  final GlobalKey _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    ScreenshotService.register(_key);
  }

  @override
  void dispose() {
    ScreenshotService.unregister(_key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: _key,
    child: ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: widget.child,
    ),
  );
}

class ScreenshotOverlay extends StatefulWidget {
  const ScreenshotOverlay({
    super.key,
    required this.child,
    this.enabled = true,
  });
  final Widget child;
  final bool enabled;

  @override
  State<ScreenshotOverlay> createState() => _ScreenshotOverlayState();
}

class _ScreenshotOverlayState extends State<ScreenshotOverlay> {
  static const double _s = 48; // ukuran tombol
  static const double _margin = 12; // jarak dari tepi saat menempel

  Offset? _pos;
  bool _busy = false;
  bool _dragging = false; // animasi mati saat digeser, hidup saat snap

  Future<void> _tap() async {
    setState(() => _busy = true);
    await ScreenshotService.capture();
    if (mounted) setState(() => _busy = false);
  }

  void _onPanUpdate(DragUpdateDetails d, Size size, EdgeInsets safe) {
    setState(() {
      _dragging = true;
      _pos = Offset(
        (_pos!.dx + d.delta.dx).clamp(0.0, size.width - _s),
        (_pos!.dy + d.delta.dy).clamp(
          safe.top,
          size.height - _s - safe.bottom - 56,
        ),
      );
    });
  }

  void _onPanEnd(Size size) {
    // tempel ke sisi kiri atau kanan, mana yang lebih dekat
    final bool keKiri = (_pos!.dx + _s / 2) < size.width / 2;
    setState(() {
      _dragging = false;
      _pos = Offset(keKiri ? _margin : size.width - _s - _margin, _pos!.dy);
    });
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final safe = mq.padding;

    _pos ??= Offset(size.width - _s - _margin, size.height * 0.6);

    return Stack(
      children: [
        RepaintBoundary(key: ScreenshotService.rootKey, child: widget.child),
        if (widget.enabled)
          AnimatedPositioned(
            duration: _dragging
                ? Duration.zero
                : const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            left: _pos!.dx,
            top: _pos!.dy,
            child: GestureDetector(
              onPanUpdate: (d) => _onPanUpdate(d, size, safe),
              onPanEnd: (_) => _onPanEnd(size),
              onPanCancel: () => _onPanEnd(size),
              child: Material(
                color: Colors.black.withValues(alpha: 0.55),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _busy ? null : _tap,
                  child: SizedBox(
                    width: _s,
                    height: _s,
                    child: _busy
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.screenshot_rounded,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
