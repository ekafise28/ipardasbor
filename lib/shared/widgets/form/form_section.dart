import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';

class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.number,
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
    this.hasError = false,
  });

  final int number;
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget child;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    const primary = AppTheme.primaryColor;
    final Color border = AppTheme.border(context);
    final Color surface = AppTheme.surface(context);
    final Color headerBg = AppTheme.surfaceMuted(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: hasError ? AppTheme.danger.withValues(alpha: 0.06) : surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        border: Border.all(
          color: hasError ? AppTheme.danger : border,
          width: hasError ? 1.5 : 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: headerBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppTheme.radiusKartu),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: hasError ? AppTheme.danger : primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$number',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                  ),
                  child: Icon(
                    icon,
                    color: hasError ? AppTheme.danger : primary,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                color: AppTheme.textColor(context),
                                fontSize: AppTheme.fontJudulKartu,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (hasError)
                            const Icon(
                              Icons.error_rounded,
                              color: AppTheme.danger,
                              size: 17,
                            ),
                        ],
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: AppTheme.textSecondary(context),
                            fontSize: AppTheme.fontKeterangan,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(14), child: child),
        ],
      ),
    );
  }
}

/// Pilihan 2-3 opsi bergaya iOS (segmented control) dengan label di atas.
class ChoiceField<T extends Object> extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> choices;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            color: AppTheme.textColor(context),
            fontSize: AppTheme.fontIsiKecil,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 9),
        SizedBox(
          width: double.infinity,
          child: CupertinoSlidingSegmentedControl<T>(
            groupValue: choices.containsKey(value) ? value : null,
            backgroundColor: AppTheme.surfaceMuted(context),
            children: <T, Widget>{
              for (final MapEntry<T, String> e in choices.entries)
                e.key: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    e.value,
                    style: TextStyle(
                      fontSize: AppTheme.fontIsiKecil,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textColor(context),
                    ),
                  ),
                ),
            },
            onValueChanged: (T? v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ],
    );
  }
}

/// Aturan kekuatan password (satu sumber untuk Kelola Akun dan Ubah Password).
List<(String, bool)> aturanPassword(String t) => <(String, bool)>[
  ('8-32 karakter', t.length >= 8 && t.length <= 32),
  ('1 huruf besar', RegExp(r'[A-Z]').hasMatch(t)),
  ('1 huruf kecil', RegExp(r'[a-z]').hasMatch(t)),
  ('1 angka', RegExp(r'[0-9]').hasMatch(t)),
  ('1 simbol', RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-+=\[\];]').hasMatch(t)),
  ('Tanpa spasi', t.isNotEmpty && !t.contains(' ')),
];

bool passwordKuat(String t) =>
    aturanPassword(t).every(((String, bool) r) => r.$2);

/// Kotak kekuatan password: label, enam batang, dan aturan yang belum terpenuhi.
class PasswordStrengthBox extends StatelessWidget {
  const PasswordStrengthBox({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final List<(String, bool)> rules = aturanPassword(password);
    final int met = rules.where(((String, bool) r) => r.$2).length;
    final bool kosong = password.isEmpty;
    final Color warna = kosong
        ? AppTheme.border(context)
        : met <= 2
        ? AppTheme.danger
        : met <= 4
        ? AppTheme.warning
        : AppTheme.success;
    final String label = kosong
        ? 'Belum diisi'
        : met <= 2
        ? 'Lemah'
        : met <= 4
        ? 'Sedang'
        : 'Kuat';
    final List<(String, bool)> belum = rules
        .where(((String, bool) r) => !r.$2)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        border: Border.all(color: AppTheme.border(context), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Kekuatan password',
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: AppTheme.fontIsiKecil,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: warna,
                  fontSize: AppTheme.fontIsiKecil,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              for (int i = 0; i < 6; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 6,
                    margin: EdgeInsets.only(right: i == 5 ? 0 : 4),
                    decoration: BoxDecoration(
                      color: (!kosong && i < met)
                          ? warna
                          : AppTheme.border(context),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (!kosong && belum.isEmpty)
            Row(
              children: <Widget>[
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppTheme.success,
                ),
                const SizedBox(width: 6),
                Text(
                  'Semua persyaratan terpenuhi',
                  style: TextStyle(
                    color: AppTheme.success,
                    fontSize: AppTheme.fontIsiKecil,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final (String, bool) r in belum)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.border(context)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.circle_outlined,
                          size: 12,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          r.$1,
                          style: TextStyle(
                            fontSize: AppTheme.fontKeterangan,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Baris kecil di bawah kolom konfirmasi: cocok / belum sama / petunjuk.
class PasswordMatchIndicator extends StatelessWidget {
  const PasswordMatchIndicator({
    super.key,
    required this.password,
    required this.confirm,
  });

  final String password;
  final String confirm;

  @override
  Widget build(BuildContext context) {
    final bool kosong = confirm.isEmpty;
    final bool cocok = confirm == password;
    final Color warna = kosong
        ? AppTheme.textMuted
        : (cocok ? AppTheme.success : AppTheme.danger);
    final IconData ikon = kosong
        ? Icons.info_outline_rounded
        : (cocok ? Icons.check_circle_rounded : Icons.cancel_rounded);
    final String teks = kosong
        ? 'Masukkan kembali password yang sama.'
        : (cocok ? 'Password cocok' : 'Password belum sama');

    return Row(
      children: <Widget>[
        Icon(ikon, size: 14, color: warna),
        const SizedBox(width: 6),
        Text(
          teks,
          style: TextStyle(
            color: warna,
            fontSize: AppTheme.fontKeterangan,
            fontWeight: kosong ? FontWeight.w400 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
