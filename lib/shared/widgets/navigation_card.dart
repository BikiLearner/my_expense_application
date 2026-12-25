import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:expence_app/core/theme/app_color.dart';

enum NavigationCardLayout {
  row,
  column,
}

class NavigationCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? value;

  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;

  /// Optional additional content.
  final Widget? extra;

  /// Whether extra content is arranged horizontally or vertically.
  final NavigationCardLayout extraLayout;

  final VoidCallback onTap;

  // Customization
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? accentColor;
  final Color? titleColor;
  final Color? subtitleColor;
  final Color? valueColor;

  final double borderRadius;
  final double blur;
  final double padding;
  final double? width;

  final bool showArrow;
  final bool enableGlass;
  final bool showBorder;

  const NavigationCard({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.value,
    this.icon,
    this.leading,
    this.trailing,
    this.extra,
    this.extraLayout = NavigationCardLayout.row,
    this.backgroundColor,
    this.borderColor,
    this.accentColor,
    this.titleColor,
    this.subtitleColor,
    this.valueColor,
    this.borderRadius = 18,
    this.blur = 12,
    this.padding = 16,
    this.width,
    this.showArrow = true,
    this.enableGlass = true,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = accentColor ?? AppColor.primary;

    final Color foreground = titleColor ?? AppColor.textPrimary;

    final Color background =
        backgroundColor ?? AppColor.surface.withValues(alpha: 0.72);

    return SizedBox(
      width: width,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: enableGlass ? blur : 0,
            sigmaY: enableGlass ? blur : 0,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(borderRadius),
              child: Ink(
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(borderRadius),
                  border: showBorder
                      ? Border.all(
                    color: borderColor ??
                        AppColor.white.withValues(alpha: 0.10),
                    width: 1,
                  )
                      : null,
                ),
                child: Padding(
                  padding: EdgeInsets.all(padding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          if (leading != null)
                            leading!
                          else if (icon != null)
                            _buildIcon(icon!, accent),

                          if (leading != null || icon != null)
                            const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: foreground,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (subtitle != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    subtitle!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: subtitleColor ??
                                          AppColor.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          if (value != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              value!,
                              style: TextStyle(
                                color: valueColor ?? accent,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],

                          if (trailing != null) ...[
                            const SizedBox(width: 8),
                            trailing!,
                          ],

                          if (showArrow) ...[
                            const SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 15,
                              color: accent.withValues(alpha: 0.8),
                            ),
                          ],
                        ],
                      ),

                      if (extra != null) ...[
                        const SizedBox(height: 14),
                        if (extraLayout == NavigationCardLayout.row)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [Expanded(child: extra!)],
                          )
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [extra!],
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(IconData icon, Color accent) {
    return Container(
      height: 42,
      width: 42,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        color: accent,
        size: 21,
      ),
    );
  }
}