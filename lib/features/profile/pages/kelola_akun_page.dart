import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ipardasbor/core/api/api_exception.dart';
import 'package:ipardasbor/features/profile/models/kelola_akun.dart';
import 'package:ipardasbor/features/profile/services/profile_service.dart';
import 'package:ipardasbor/shared/utils/ui_actions.dart' show tampilkanPesan;
import 'package:ipardasbor/shared/widgets/app_sheet.dart';

import 'package:ipardasbor/app/app_theme.dart';
import 'package:ipardasbor/shared/widgets/form/form_section.dart'
    show passwordKuat, PasswordStrengthBox, PasswordMatchIndicator;
import 'package:ipardasbor/shared/widgets/list_filters.dart'
    show StatusFilterBar, StatusFilterOption, ListSearchField;
import 'package:ipardasbor/shared/widgets/list_parts.dart'
    show TwoLineTitle, StripCard, TintChip;
import 'package:ipardasbor/shared/widgets/page_states.dart'
    show ConnectionErrorState;
import 'package:ipardasbor/shared/widgets/skeleton.dart'
    show KelolaAkunSkeleton;

class KelolaAkunPage extends StatefulWidget {
  const KelolaAkunPage({super.key});

  @override
  State<KelolaAkunPage> createState() => _KelolaAkunPageState();
}

class _KelolaAkunPageState extends State<KelolaAkunPage> {
  static const List<String> _filters = [
    'Semua',
    'Admin',
    'Operator',
    'Dinas',
    'Industri',
  ];

  final ProfileService _profileService = ProfileService();
  final Set<String> _selected = <String>{};
  final TextEditingController _searchCtrl = TextEditingController();

  List<KelolaAkunModel> _data = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _tanpaAkses = false;

  String _filter = 'Semua';
  String _query = '';

  // Paginasi lokal: 25 akun per halaman
  static const int _perPage = 25;
  int _page = 1;

  static const Color _merah = AppTheme.errorStrong;
  static final Color _merahBg = AppTheme.errorStrong.withValues(alpha: 0.12);

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _profileService.dispose();
    super.dispose();
  }

  Color _warnaRole(String role) => switch (role.toLowerCase()) {
    'admin' || 'administrator' => AppTheme.primaryColor,
    'operator' || 'editor' => AppTheme.amber,
    _ => AppTheme.neutralGrey,
  };

  Future<void> _fetchUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _tanpaAkses = false;
    });

    try {
      final users = await _profileService.getKelolaAkunList();
      if (!mounted) return;
      setState(() {
        _data = users;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _tanpaAkses = e.statusCode == 403;
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat data akun: $e';
        _isLoading = false;
      });
    }
  }

  List<KelolaAkunModel> get _filtered {
    final String q = _query.trim().toLowerCase();
    return _data.where((p) {
      final bool cocokRole =
          _filter == 'Semua' || p.role.toLowerCase() == _filter.toLowerCase();
      final bool cocokCari =
          q.isEmpty ||
          p.nama.toLowerCase().contains(q) ||
          p.kodeUser.toLowerCase().contains(q) ||
          p.email.toLowerCase().contains(q) ||
          p.role.toLowerCase().contains(q);
      return cocokRole && cocokCari;
    }).toList();
  }

  int _countFor(String filter) {
    if (filter == 'Semua') return _data.length;
    return _data
        .where((p) => p.role.toLowerCase() == filter.toLowerCase())
        .length;
  }

  int _totalHalaman(int total) {
    return total == 0 ? 1 : (total / _perPage).ceil();
  }

  void _toast(String message, {bool isError = false}) =>
      tampilkanPesan(context, message, sukses: !isError);

  void _toggleSelect(KelolaAkunModel p, bool? value) {
    setState(() {
      if (value == true) {
        _selected.add(p.kodeUser);
      } else {
        _selected.remove(p.kodeUser);
      }
    });
  }

  void _toggleSelectAll(bool? value) {
    setState(() {
      for (final KelolaAkunModel p in _filtered) {
        if (value == true) {
          _selected.add(p.kodeUser);
        } else {
          _selected.remove(p.kodeUser);
        }
      }
    });
  }

  Future<void> _confirmDelete(String title, List<String> kodeUsers) async {
    final bool ya = await showConfirmSheet(
      context,
      title: 'Konfirmasi Hapus',
      confirmLabel: 'Hapus Permanen',
      message: Text.rich(
        TextSpan(
          children: <InlineSpan>[
            const TextSpan(text: 'Apakah Anda yakin ingin menghapus '),
            TextSpan(
              text: title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.textColor(context),
              ),
            ),
            const TextSpan(text: '? Tindakan ini tidak dapat dibatalkan.'),
          ],
        ),
      ),
    );

    if (!ya || !mounted) return;

    try {
      for (final kode in kodeUsers) {
        await _profileService.deleteKelolaAkun(kode);
      }
      _toast('Data berhasil dihapus');
      _selected.removeAll(kodeUsers);
      _fetchUsers();
    } on ApiException catch (e) {
      _toast(e.message, isError: true);
    } catch (e) {
      _toast('Gagal menghapus data', isError: true);
    }
  }

  String _buatKodeUser() {
    final DateTime now = DateTime.now();
    final String tanggal =
        '${(now.year % 100).toString().padLeft(2, '0')}'
        '${(now.month.toString().padLeft(2, '0'))}'
        '${(now.day.toString().padLeft(2, '0'))}';
    const String karakter = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final Random acak = Random.secure();
    final String unik = List.generate(
      6,
      (_) => karakter[acak.nextInt(karakter.length)],
    ).join();
    return 'USR-$tanggal-$unik';
  }

  void _showFormModal({KelolaAkunModel? user}) {
    final isEdit = user != null;
    final formKey = GlobalKey<FormState>();

    final kodeCtrl = TextEditingController(
      text: user?.kodeUser ?? _buatKodeUser(),
    );
    final namaCtrl = TextEditingController(text: user?.nama ?? '');
    final emailCtrl = TextEditingController(text: user?.email ?? '');
    final passCtrl = TextEditingController();
    final jabatanCtrl = TextEditingController(text: user?.jabatan ?? '');
    final nohpCtrl = TextEditingController(text: user?.nohp ?? '');
    String selectedRole = user?.role ?? 'Operator';

    final confirmCtrl = TextEditingController();
    final passFocus = FocusNode();
    final confirmFocus = FocusNode();
    bool obscurePass = true;
    bool obscureConfirm = true;
    showAppSheet<void>(
      context,
      showDragHandle: true,
      builder: (BuildContext modalCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 16,
                top: 0,
                left: 16,
                right: 16,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEdit ? 'Edit Akun Pengguna' : 'Tambah Akun Baru',
                        style: TextStyle(
                          fontSize: AppTheme.fontJudulHalaman,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor(modalCtx),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: kodeCtrl,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Kode User',
                          helperText: isEdit
                              ? null
                              : 'Dibuat otomatis setelah disimpan',
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: namaCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap',
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: passCtrl,
                        focusNode: passFocus,
                        obscureText: obscurePass,
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'\s')),
                          LengthLimitingTextInputFormatter(32),
                        ],
                        decoration: InputDecoration(
                          labelText: isEdit
                              ? 'Password (Kosongkan jika tidak diubah)'
                              : 'Password',
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscurePass
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                            ),
                            onPressed: () =>
                                setModalState(() => obscurePass = !obscurePass),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return isEdit ? null : 'Wajib diisi';
                          }
                          // validator password:
                          if (!passwordKuat(v)) {
                            return 'Lengkapi semua persyaratan password';
                          }
                          return null;
                        },
                      ),
                      // Card kekuatan password: muncul saat kolom Password atau
                      // Konfirmasi diklik, dan tetap tampil selama password terisi.
                      ListenableBuilder(
                        listenable: Listenable.merge([
                          passCtrl,
                          confirmCtrl,
                          passFocus,
                          confirmFocus,
                        ]),
                        builder: (_, _) {
                          final bool tampil =
                              passFocus.hasFocus ||
                              confirmFocus.hasFocus ||
                              passCtrl.text.isNotEmpty;
                          return AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            alignment: Alignment.topCenter,
                            child: tampil
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: PasswordStrengthBox(
                                      password: passCtrl.text,
                                    ),
                                  )
                                : const SizedBox(width: double.infinity),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: confirmCtrl,
                        focusNode: confirmFocus,
                        obscureText: obscureConfirm,
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'\s')),
                          LengthLimitingTextInputFormatter(32),
                        ],
                        decoration: InputDecoration(
                          labelText: 'Konfirmasi Password',
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                            ),
                            onPressed: () => setModalState(
                              () => obscureConfirm = !obscureConfirm,
                            ),
                          ),
                        ),
                        validator: (v) {
                          if (passCtrl.text.isEmpty &&
                              (v == null || v.isEmpty)) {
                            return isEdit ? null : 'Wajib diisi';
                          }
                          if (v != passCtrl.text) return 'Password tidak sama';
                          return null;
                        },
                      ),
                      const SizedBox(height: 6),
                      ListenableBuilder(
                        listenable: Listenable.merge([passCtrl, confirmCtrl]),
                        builder: (_, _) => PasswordMatchIndicator(
                          password: passCtrl.text,
                          confirm: confirmCtrl.text,
                        ),
                      ),
                      const SizedBox(height: 12),
                      PickerFormField<String>(
                        label: 'Role / Peran',
                        value: selectedRole,
                        options: const <(String, String)>[
                          ('Admin', 'Admin'),
                          ('Operator', 'Operator'),
                          ('Dinas', 'Dinas'),
                          ('Industri', 'Industri'),
                        ],
                        onChanged: (String? val) {
                          if (val != null) {
                            setModalState(() => selectedRole = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: jabatanCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Jabatan (Opsional)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nohpCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'No. HP (Opsional)',
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: () async {
                            if (formKey.currentState!.validate()) {
                              final payload = {
                                'kode_user': kodeCtrl.text,
                                'nama': namaCtrl.text,
                                'email': emailCtrl.text,
                                'role': selectedRole,
                                if (passCtrl.text.isNotEmpty)
                                  'password': passCtrl.text,
                                if (jabatanCtrl.text.isNotEmpty)
                                  'jabatan': jabatanCtrl.text,
                                if (nohpCtrl.text.isNotEmpty)
                                  'nohp': nohpCtrl.text,
                              };

                              Navigator.pop(modalCtx);

                              try {
                                if (isEdit) {
                                  await _profileService.updateKelolaAkun(
                                    user.kodeUser,
                                    payload,
                                  );
                                  _toast('Akun berhasil diperbarui');
                                } else {
                                  await _profileService.createKelolaAkun(
                                    payload,
                                  );
                                  _toast('Akun berhasil ditambahkan');
                                }
                                _fetchUsers();
                              } on ApiException catch (e) {
                                _toast(e.message, isError: true);
                              } catch (e) {
                                _toast('Gagal menyimpan data', isError: true);
                              }
                            }
                          },
                          child: Text(
                            isEdit ? 'Simpan Perubahan' : 'Tambah Akun',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      // Ditunda: animasi tutup sheet masih berjalan saat future selesai,
      // dan field masih memakai controller sampai animasi itu usai.
      Future<void>.delayed(const Duration(milliseconds: 400), () {
        kodeCtrl.dispose();
        namaCtrl.dispose();
        emailCtrl.dispose();
        passCtrl.dispose();
        jabatanCtrl.dispose();
        nohpCtrl.dispose();
        confirmCtrl.dispose();
        passFocus.dispose();
        confirmFocus.dispose();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<KelolaAkunModel> list = _filtered;
    final int totalHalaman = _totalHalaman(list.length);
    if (_page > totalHalaman) _page = totalHalaman;
    final List<KelolaAkunModel> halaman = list
        .skip((_page - 1) * _perPage)
        .take(_perPage)
        .toList();

    return Scaffold(
      backgroundColor: AppTheme.scaffoldColorDynamic(context),
      appBar: AppBar(
        title: const TwoLineTitle(
          title: 'Kelola Akun',
          subtitle: 'Tambah, edit, dan hapus akun pengguna',
        ),
      ),
      body: _isLoading
          ? const KelolaAkunSkeleton()
          : _tanpaAkses
          ? _buildTanpaAkses()
          : _errorMessage != null
          ? ConnectionErrorState(
              title: 'Akun gagal dimuat',
              message: _errorMessage!,
              onRetry: _fetchUsers,
            )
          : RefreshIndicator.adaptive(
              onRefresh: _fetchUsers,
              child: Column(
                children: [
                  _buildControls(),
                  _buildBulkBar(list),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(top: 4, bottom: 96),
                      children: [
                        if (list.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: Text(
                                'Tidak ada pengguna ditemukan',
                                style: TextStyle(
                                  color: AppTheme.textSecondary(context),
                                ),
                              ),
                            ),
                          )
                        else
                          ...List.generate(
                            halaman.length,
                            (i) => _buildCard(
                              halaman[i],
                              (_page - 1) * _perPage + i + 1,
                            ),
                          ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: _buildPagination(list.length),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      floatingActionButton: (_isLoading || _tanpaAkses)
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showFormModal(),
              icon: const Icon(Icons.add),
              label: const Text(
                'Tambah Akun',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
    );
  }

  Widget _buildTanpaAkses() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 48,
              color: AppTheme.textSecondary(context),
            ),
            const SizedBox(height: 12),
            Text(
              'Anda tidak memiliki akses untuk melakukan proses ini',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTheme.fontIsi,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: ListSearchField(
            controller: _searchCtrl,
            hintText: 'Cari nama, kode user, atau role...',
            onChanged: (String v) => setState(() {
              _query = v;
              _page = 1;
            }),
            onSubmitted: (_) {},
            onClear: () {
              _searchCtrl.clear();
              setState(() {
                _query = '';
                _page = 1;
              });
            },
          ),
        ),
        StatusFilterBar(
          selected: _filter == 'Semua' ? null : _filter,
          onChanged: (String? v) => setState(() {
            _filter = v ?? 'Semua';
            _page = 1;
          }),
          options: <StatusFilterOption>[
            for (final String f in _filters)
              StatusFilterOption(
                value: f == 'Semua' ? null : f,
                label: '$f ${_countFor(f)}',
                color: AppTheme.primaryColor,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildBulkBar(List<KelolaAkunModel> list) {
    final int dipilih = _selected.length;
    final bool semuaDipilih =
        list.isNotEmpty && list.every((p) => _selected.contains(p.kodeUser));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.surface(context),
          borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
          border: Border.all(color: AppTheme.border(context), width: 0.5),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox.adaptive(
                value: semuaDipilih,
                onChanged: _toggleSelectAll,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${list.length}',
              style: TextStyle(
                fontSize: AppTheme.fontJudulKartu,
                fontWeight: FontWeight.w700,
                color: AppTheme.textColor(context),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'Akun',
              style: TextStyle(
                fontSize: AppTheme.fontKeterangan,
                color: AppTheme.textSecondary(context),
              ),
            ),
            const Spacer(),
            if (dipilih > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$dipilih Dipilih',
                  style: const TextStyle(
                    fontSize: AppTheme.fontKeterangan,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: _merahBg,
                  foregroundColor: _merah,
                ),
                onPressed: () => _confirmDelete(
                  '$dipilih item yang dipilih',
                  _selected.toList(),
                ),
                icon: const Icon(Icons.delete_outline, size: 18),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCard(KelolaAkunModel p, int nomor) {
    final Color warna = _warnaRole(p.role);

    return StripCard(
      stripColor: warna,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox.adaptive(
                      value: _selected.contains(p.kodeUser),
                      onChanged: (v) => _toggleSelect(p, v),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '#$nomor',
                    style: TextStyle(
                      fontSize: AppTheme.fontKeterangan,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                radius: 22,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.12),
                child: Text(
                  p.nama.isNotEmpty ? p.nama[0].toUpperCase() : 'U',
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w700,
                    fontSize: AppTheme.fontJudulKartu,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppTheme.fontJudulKartu,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textColor(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        TintChip(label: p.role.toUpperCase(), color: warna),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          '@${p.kodeUser}',
                          style: const TextStyle(
                            fontSize: AppTheme.fontKeterangan,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '•',
                            style: TextStyle(
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            p.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppTheme.fontKeterangan,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: AppTheme.surfaceMuted(context),
                  foregroundColor: AppTheme.textColor(context),
                ),
                onPressed: () => _showFormModal(user: p),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text(
                  'Edit',
                  style: TextStyle(fontSize: AppTheme.fontKeterangan),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: _merahBg,
                  foregroundColor: _merah,
                ),
                onPressed: () =>
                    _confirmDelete('${p.nama} (@${p.kodeUser})', [p.kodeUser]),
                icon: const Icon(Icons.delete_outline, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPagination(int total) {
    final int totalHalaman = _totalHalaman(total);
    final int awal = total == 0 ? 0 : (_page - 1) * _perPage + 1;
    final int akhir = _page * _perPage > total ? total : _page * _perPage;

    return Column(
      children: [
        Text('Menampilkan $awal-$akhir dari $total akun'),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: _page > 1 ? () => setState(() => _page--) : null,
              child: const Text('Sebelumnya'),
            ),
            Text(' Hal $_page dari $totalHalaman '),
            TextButton(
              onPressed: _page < totalHalaman
                  ? () => setState(() => _page++)
                  : null,
              child: const Text('Selanjutnya'),
            ),
          ],
        ),
      ],
    );
  }
}
