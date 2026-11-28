import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

enum AppButtonStyle { primary, secondary, outlined }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.style = AppButtonStyle.primary,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final AppButtonStyle style;

  @override
  Widget build(BuildContext context) {
    final fg = style == AppButtonStyle.outlined ? AppColors.navy : Colors.white;
    final child = loading
        ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: fg))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 22), const SizedBox(width: 8)],
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          );
    final cb = loading ? null : onPressed;
    final Widget btn = switch (style) {
      AppButtonStyle.primary => ElevatedButton(onPressed: cb, child: child),
      AppButtonStyle.secondary => ElevatedButton(
          onPressed: cb,
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
          child: child),
      AppButtonStyle.outlined => OutlinedButton(onPressed: cb, child: child),
    };
    return SizedBox(width: double.infinity, child: btn);
  }
}
