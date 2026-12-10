import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/core/api/foto_auth.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart';
import 'package:path/path.dart' as p show extension;

const Set<String> _extDiizinkan = <String>{'.jpg', '.jpeg', '.png', '.webp'};
const int _maksBytes = 5 * 1024 * 1024;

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
      errorBuilder: (BuildContext c, Object e, StackTrace? s) => ColoredBox(
        color: AppTheme.surfaceMuted(context),
        child: Icon(Icons.broken_image_outlined),
      ),
    );
  }

  Future<void> _pick(ImageSource source) async {
    if (_total >= 5) {
      tampilkanPesan(context, 'Maksimal 5 foto dokumentasi.');
      return;
    }

    final XFile? file = await _picker.pickImage(
      source: source,
      imageQuality: 75,
      maxWidth: 1600,
    );

    if (file == null) return;
    if (!mounted) return;

    if (!_extDiizinkan.contains(p.extension(file.path).toLowerCase())) {
      tampilkanPesan(context, 'Format foto harus JPG, PNG, atau WEBP.');
      return;
    }
    if (await file.length() > _maksBytes) {
      if (!mounted) return;
      tampilkanPesan(context, 'Ukuran foto maksimal 5 MB.');
      return;
    }

    widget.onChanged([...widget.photos, file]);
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
                fontSize: AppTheme.fontIsiKecil,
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
                    borderRadius: BorderRadius.circular(12),
                    child: gambar,
                  ),
                  Positioned(
                    right: 5,
                    top: 5,
                    child: Material(
                      color: const Color(0xA6000000),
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
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final Widget isi = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        Text(label),
      ],
    );

    return SizedBox(
      height: 48,
      child: filled
          ? FilledButton(onPressed: onPressed, child: isi)
          : OutlinedButton(onPressed: onPressed, child: isi),
    );
  }
}
