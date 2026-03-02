import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool isOutlined;
  final Color? backgroundColor;

  const AppBadge({
    super.key,
    required this.label,
    required this.color,
    this.isOutlined = false,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBgColor = backgroundColor ??
        (isOutlined ? Colors.transparent : color.withValues(alpha: 0.12));
        
    final effectiveBorderColor = isOutlined || backgroundColor == null
        ? color.withValues(alpha: 0.6)
        : (backgroundColor != null ? Colors.transparent : color.withValues(alpha: 0.2));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: effectiveBgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: effectiveBorderColor),
      ),
      child: Text(
        label,
        style: GoogleFonts.dmMono(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
