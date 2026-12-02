import 'package:flutter/material.dart';
import 'package:ipardasbor/app/app_theme.dart';

import '../models/menu_data.dart';

class FeaturePlaceholderPage extends StatelessWidget {
  const FeaturePlaceholderPage({super.key, required this.menu});

  final MenuData menu;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          menu.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: menu.backgroundColor,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Icon(menu.icon, size: 48, color: menu.color),
              ),
              const SizedBox(height: 24),
              Text(
                menu.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textColor(context),
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${menu.description}. Fitur ini akan kita kembangkan '
                'pada tahap berikutnya.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textSecondary(context),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                label: const Text(
                  'Kembali ke Menu Utama',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
