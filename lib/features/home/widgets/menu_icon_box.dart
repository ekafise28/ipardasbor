import 'package:flutter/material.dart';
import 'package:ipardasbor/features/home/models/menu_data.dart';

/// Kotak ikon menu gaya iOS: persegi membulat berwarna solid dengan ikon
/// putih. Ukuran sudut dan ikon mengikuti [size].
class MenuIconBox extends StatelessWidget {
  const MenuIconBox({super.key, required this.menu, required this.size});

  final MenuData menu;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: menu.color,
        borderRadius: BorderRadius.circular(size * 0.26),
      ),
      child: Icon(menu.icon, color: Colors.white, size: size * 0.56),
    );
  }
}
