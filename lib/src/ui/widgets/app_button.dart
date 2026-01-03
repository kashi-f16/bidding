import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final bool filled;
  final double? height;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.color,
    this.filled = true,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    final bg = filled ? (color ?? AppTheme.primary) : Colors.transparent;
    final fg = filled ? Colors.white : (color ?? AppTheme.primary);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      height: height,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: filled
            ? null
            : Border.all(color: color ?? AppTheme.primary, width: 2),
        boxShadow: filled ? AppTheme.shadowMedium : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          onTap: onPressed,
          child: Center(
            child: Text(
              label,
              style: AppTheme.titleMedium.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
