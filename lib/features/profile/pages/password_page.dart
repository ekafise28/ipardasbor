import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ipardasbor/app/app_theme.dart' show AppTheme;
import 'package:ipardasbor/core/api/api_exception.dart' show ApiException;
import 'package:ipardasbor/features/authentication/models/auth_user.dart';
import 'package:ipardasbor/features/profile/services/profile_service.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show tampilkanPesan;
import 'package:ipardasbor/shared/widgets/app_sheet.dart' show showConfirmSheet;
import 'package:ipardasbor/shared/widgets/form/form_section.dart'
    show passwordKuat, PasswordStrengthBox, PasswordMatchIndicator;

/// Halaman untuk mengubah password akun.
///
/// CATATAN INTEGRASI:
/// Endpoint pasti (URL, method, nama field payload) belum dikonfirmasi ke
/// backend Laravel. Path `ApiEndpoints.changePassword` di bawah ini masih
/// PLACEHOLDER - cek Network tab di web versi "Ubah Password" untuk
/// mendapatkan URL & payload yang sebenarnya, lalu sesuaikan:
///  1. Tambahkan konstanta path yang benar di `api_endpoints.dart`
///  2. Sesuaikan nama field body di `ProfileService.changePassword`
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key, required this.user});

  /// Data user yang sedang login, dipakai untuk menampilkan kotak
  /// "Akun Pengguna" seperti pada desain.
  final AuthUser user;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final ProfileService _profileService = ProfileService();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  static const int _maxPasswordLength = 32;

  bool get _confirmMatches =>
      _confirmController.text.isNotEmpty &&
      _confirmController.text == _passwordController.text;

  bool get _isPasswordValid => passwordKuat(_passwordController.text);

  bool get _canSubmit => _isPasswordValid && _confirmMatches && !_isSubmitting;

  String? get _submitHint {
    if (_isSubmitting || _canSubmit) return null;
    if (_passwordController.text.isEmpty) return null;
    if (!_isPasswordValid) return 'Lengkapi semua persyaratan password.';
    if (!_confirmMatches) return 'Konfirmasi password belum sama.';
    return null;
  }

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(() => setState(() {}));
    _confirmController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _profileService.dispose();
    super.dispose();
  }

  bool get _isDirty =>
      !_isSubmitting &&
      (_passwordController.text.isNotEmpty ||
          _confirmController.text.isNotEmpty);

  Future<void> _confirmDiscard() async {
    final bool keluar = await showConfirmSheet(
      context,
      title: 'Batalkan perubahan?',
      message: const Text('Password yang sudah Anda isi tidak akan disimpan.'),
      confirmLabel: 'Keluar',
      cancelLabel: 'Lanjut mengisi',
    );
    if (keluar && mounted) Navigator.pop(context);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      await _profileService.changePassword(
        password: _passwordController.text,
        passwordConfirmation: _confirmController.text,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      // Kalau server balas error validasi per-field (422), tampilkan pesan
      // paling spesifik yang tersedia; kalau tidak, pakai e.message.
      String? fieldError;
      final Map<String, dynamic>? errors = e.errors;
      if (errors != null && errors.isNotEmpty) {
        final dynamic firstValue = errors.values.first;
        fieldError = firstValue is List && firstValue.isNotEmpty
            ? firstValue.first.toString()
            : firstValue.toString();
      }
      tampilkanPesan(context, fieldError ?? e.message, sukses: false);
    } catch (e) {
      if (!mounted) return;
      tampilkanPesan(
        context,
        'Gagal mengubah password. Silakan coba lagi.',
        sukses: false,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        _confirmDiscard();
      },
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldColorDynamic(context),
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: const Text('Ubah Password'),
        ),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: AppTheme.surface(context),
            border: Border(top: BorderSide(color: AppTheme.border(context))),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_submitHint != null) ...[
                  Text(
                    _submitHint!,
                    style: TextStyle(
                      color: AppTheme.textSecondary(context),
                      fontSize: AppTheme.fontIsiKecil,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _canSubmit ? _submit : null,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 20,
                          ),
                    label: Text(
                      _isSubmitting ? 'Menyimpan...' : 'Simpan Password',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  // Keterangan singkat (pengganti header gradient)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                    child: Text(
                      'Gunakan kombinasi password yang kuat untuk menjaga keamanan akun.',
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: AppTheme.fontIsiKecil,
                        height: 1.4,
                      ),
                    ),
                  ),

                  // Kartu utama
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface(context),
                      borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
                      border: Border.all(
                        color: AppTheme.border(context),
                        width: 0.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildAccountTile(),
                        const SizedBox(height: 18),

                        // Password baru
                        _buildFieldLabel('Password Baru', required: true),
                        const SizedBox(height: 6),
                        TextFormField(
                          focusNode: _passwordFocus,
                          autofocus: true,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          onFieldSubmitted: (_) => _confirmFocus.requestFocus(),
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          inputFormatters: [
                            FilteringTextInputFormatter.deny(RegExp(r'\s')),
                            LengthLimitingTextInputFormatter(
                              _maxPasswordLength,
                            ),
                          ],
                          decoration: InputDecoration(
                            hintText: 'Masukkan password baru',
                            prefixIcon: const Icon(
                              Icons.lock_outline_rounded,
                              size: 20,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: AppTheme.textMuted,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password baru wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        // Kekuatan password
                        PasswordStrengthBox(password: _passwordController.text),
                        const SizedBox(height: 18),

                        // Konfirmasi password
                        _buildFieldLabel(
                          'Konfirmasi Password Baru',
                          required: true,
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          focusNode: _confirmFocus,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.newPassword],
                          onFieldSubmitted: (_) {
                            if (_canSubmit) _submit();
                          },
                          controller: _confirmController,
                          obscureText: _obscureConfirm,
                          inputFormatters: [
                            FilteringTextInputFormatter.deny(RegExp(r'\s')),
                            LengthLimitingTextInputFormatter(
                              _maxPasswordLength,
                            ),
                          ],
                          decoration: InputDecoration(
                            hintText: 'Masukkan kembali password baru',
                            prefixIcon: const Icon(
                              Icons.verified_user_outlined,
                              size: 20,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: AppTheme.textMuted,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Konfirmasi password wajib diisi';
                            }
                            if (value != _passwordController.text) {
                              return 'Password tidak sama';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 6),
                        PasswordMatchIndicator(
                          password: _passwordController.text,
                          confirm: _confirmController.text,
                        ),
                      ],
                    ),
                  ),

                  // Catatan keamanan (di luar kartu)
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          size: 15,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Gunakan password yang berbeda dari akun lain. Jangan '
                            'membagikan password kepada siapa pun, termasuk petugas '
                            'atau administrator aplikasi.',
                            style: TextStyle(
                              color: AppTheme.textSecondary(context),
                              fontSize: AppTheme.fontKeterangan,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String get _initials {
    final List<String> parts = widget.user.nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((String s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  Widget _buildAccountTile() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppTheme.primaryColor,
            child: Text(
              _initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: AppTheme.fontIsi,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.user.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.textColor(context),
                    fontSize: AppTheme.fontIsi,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (widget.user.kodeUser != null &&
                    widget.user.kodeUser!.isNotEmpty)
                  Text(
                    'Kode: ${widget.user.kodeUser}',
                    style: TextStyle(
                      color: AppTheme.textSecondary(context),
                      fontSize: AppTheme.fontKeterangan,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label, {bool required = false}) {
    return RichText(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: AppTheme.textColor(context),
          fontSize: AppTheme.fontIsi,
          fontWeight: FontWeight.w700,
        ),
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppTheme.danger),
            ),
        ],
      ),
    );
  }
}
