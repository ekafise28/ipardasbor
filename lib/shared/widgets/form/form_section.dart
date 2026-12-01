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
