import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/utils/foto_auth.dart';

const Color _tealAksi = Color(0xFF087F8C);

class PhotoPicker extends StatefulWidget {
  const PhotoPicker({
    super.key,
    required this.photos,
    required this.onChanged,
    this.existingUrls = const <String>[],
    this.onRemoveExisting,
  });

  final List<XFile> photos;
  final ValueChanged<List<XFile>> onChanged;

  /// Foto yang sudah tersimpan di server (mode edit). Ditampilkan lebih dulu.
  final List<String> existingUrls;

  /// Dipanggil dengan indeks di [existingUrls] saat foto lama dihapus.
  final ValueChanged<int>? onRemoveExisting;

  @override
  State<PhotoPicker> createState() => _PhotoPickerState();
}

class _PhotoPickerState extends State<PhotoPicker> {
  String? _token;
  bool _tokenSiap = false;
  final ImagePicker _picker = ImagePicker();
  int get _total => widget.existingUrls.length + widget.photos.length;

  @override
  void initState() {
    super.initState();
    _muatToken();
  }

  Future<void> _muatToken() async {
    final String? t = await FotoAuth.token();
    if (!mounted) return;
    setState(() {
      _token = t;
      _tokenSiap = true;
    });
  }

  Widget _fotoLama(String url) {
    // Tunggu token siap: NetworkImage dianggap sama walau header berbeda,
    // jadi kalau dimuat dulu tanpa header lalu gagal (401), rebuild tidak
    // mengulang permintaannya.
    if (!_tokenSiap) {
      return const ColoredBox(color: Color(0x11000000));
    }

    return Image.network(
      url,
      headers: FotoAuth.header(url, _token),
      fit: BoxFit.cover,
      errorBuilder: (BuildContext c, Object e, StackTrace? s) =>
          const ColoredBox(
            color: Color(0x11000000),
            child: Icon(Icons.broken_image_outlined),
          ),
    );
  }

  Future<void> _pick(ImageSource source) async {
    if (_total >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimal 5 foto dokumentasi.')),
      );
      return;
    }

    final XFile? file = await _picker.pickImage(
      source: source,
      imageQuality: 75,
      maxWidth: 1600,
    );

    if (file != null) {
      widget.onChanged([...widget.photos, file]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _PhotoButton(
                icon: Icons.camera_alt_rounded,
                label: 'Kamera',
                textColor: Colors.white,
                filled: true,
                onPressed: () => _pick(ImageSource.camera),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PhotoButton(
                icon: Icons.photo_library_rounded,
                label: 'Galeri',
                onPressed: () => _pick(ImageSource.gallery),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(
              Icons.info_outline,
              size: 16,
              color: AppTheme.textSecondary(context),
            ),
            const SizedBox(width: 6),
            Text(
              '$_total/5 foto dipilih · minimal 1 foto',
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: 12,
              ),
            ),
          ],
        ),
        if (_total > 0) ...[
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _total,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 9,
              mainAxisSpacing: 9,
              childAspectRatio: 0.9,
            ),
            itemBuilder: (_, int index) {
              final int jumlahLama = widget.existingUrls.length;
              final bool lama = index < jumlahLama;

              final Widget gambar = lama
                  ? _fotoLama(widget.existingUrls[index])
                  : Image.file(
                      File(widget.photos[index - jumlahLama].path),
                      fit: BoxFit.cover,
                    );

              return Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: gambar,
                  ),
                  Positioned(
                    right: 5,
                    top: 5,
                    child: Material(
                      color: const Color(0xCC172B3A),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          if (lama) {
                            widget.onRemoveExisting?.call(index);
                          } else {
                            final next = [...widget.photos]
                              ..removeAt(index - jumlahLama);
                            widget.onChanged(next);
                          }
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _PhotoButton extends StatelessWidget {
  const _PhotoButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.textColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool filled;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final Color warnaEfektif = textColor ?? (filled ? Colors.white : _tealAksi);

    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: warnaEfektif),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w700, color: warnaEfektif),
        ),
      ],
    );

    return SizedBox(
      height: 48,
      child: filled
          ? FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: _tealAksi,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: child,
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: _tealAksi,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: child,
            ),
    );
  }
}
