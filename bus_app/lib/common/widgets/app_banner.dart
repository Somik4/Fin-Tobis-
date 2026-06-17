import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Severity levels for [AppBanner]; drives icon and color.
enum AppBannerSeverity { info, success, warning, error }

/// A unified banner used across the app for inline status messages.
///
/// Replaces the previous ad-hoc `_ErrorBanner`, `_InfoBanner`, and inline
/// orange box implementations so every page has the same look + behavior.
class AppBanner extends StatelessWidget {
  final String message;
  final AppBannerSeverity severity;
  final IconData? icon;
  final VoidCallback? onDismiss;
  final EdgeInsetsGeometry? padding;

  const AppBanner({
    super.key,
    required this.message,
    this.severity = AppBannerSeverity.info,
    this.icon,
    this.onDismiss,
    this.padding,
  });

  Color get _color {
    switch (severity) {
      case AppBannerSeverity.success:
        return AppColors.success;
      case AppBannerSeverity.warning:
        return AppColors.warning;
      case AppBannerSeverity.error:
        return AppColors.error;
      case AppBannerSeverity.info:
        return AppColors.accent;
    }
  }

  IconData get _defaultIcon {
    switch (severity) {
      case AppBannerSeverity.success:
        return Icons.check_circle_rounded;
      case AppBannerSeverity.warning:
        return Icons.warning_amber_rounded;
      case AppBannerSeverity.error:
        return Icons.error_outline_rounded;
      case AppBannerSeverity.info:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? _defaultIcon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
                height: 1.4,
              ),
            ),
          ),
          if (onDismiss != null) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: onDismiss,
              borderRadius: BorderRadius.circular(AppRadius.xs),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(Icons.close_rounded, color: color, size: 18),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
