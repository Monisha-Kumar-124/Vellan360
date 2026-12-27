import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Rounded status pill used for online/offline, live/cached, and demo data indicators.
class StatusBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;

  const StatusBadge({
    super.key,
    required this.label,
    required this.icon,
    this.backgroundColor = AppTheme.softMint,
    this.foregroundColor = AppTheme.primaryGreen,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foregroundColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Prominent disclaimer/notice banner for educational guidance, demo data, or offline states.
class NoticeBanner extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final Color accentColor;
  final Color backgroundColor;

  const NoticeBanner({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.accentColor = AppTheme.harvestGold,
    this.backgroundColor = AppTheme.softAmber,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textPrimary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Consistent section header with optional trailing action button.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

/// Clean icon mapper for supported crops.
IconData cropIconData(String key) {
  switch (key) {
    case 'grain':
    case 'paddy':
      return Icons.grain_rounded;
    case 'spa':
    case 'groundnut':
      return Icons.spa_rounded;
    case 'grass':
    case 'sugarcane':
      return Icons.grass_rounded;
    case 'cloud':
    case 'cotton':
      return Icons.cloud_rounded;
    case 'local_florist':
    case 'tomato':
      return Icons.local_florist_rounded;
    case 'park':
    case 'banana':
      return Icons.park_rounded;
    case 'eco':
    case 'maize':
      return Icons.eco_rounded;
    case 'forest':
    case 'coconut':
      return Icons.forest_rounded;
    default:
      return Icons.agriculture_rounded;
  }
}
