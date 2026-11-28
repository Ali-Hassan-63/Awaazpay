import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class AwaazLogo extends StatelessWidget {
  const AwaazLogo({super.key, this.size = 96, this.light = true});
  final double size;
  final bool light;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [AppColors.teal, Color(0xFF39D0C4)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          boxShadow: [BoxShadow(color: AppColors.teal.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 8))],
        ),
        child: Icon(Icons.graphic_eq_rounded, color: Colors.white, size: size * 0.55),
      );
}
