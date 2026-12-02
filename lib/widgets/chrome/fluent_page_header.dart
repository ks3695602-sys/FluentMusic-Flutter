/*
 *     Copyright (C) 2026 jaypakash sahu
 *
 *     FluentMusic is free software: you can redistribute it and/or modify
 *     it under the terms of the GNU General Public License as published by
 *     the Free Software Foundation, either version 3 of the License, or
 *     (at your option) any later version.
 *
 *     FluentMusic is distributed in the hope that it will be useful,
 *     but WITHOUT ANY WARRANTY; without even the implied warranty of
 *     MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *     GNU General Public License for more details.
 *
 *     FluentMusic by jaypakash sahu
 *     https://github.com/ks3695602-sys/FluentMusic-Flutter
 */

import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:musify/services/settings_manager.dart';

/// One circular glass action in the shared page header.
@immutable
class FluentHeaderAction {
  const FluentHeaderAction({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
  });

  /// Usually a [Icon], but any compact widget works — for example initials
  /// inside the account orb.
  final Widget icon;
  final VoidCallback onPressed;
  final String semanticLabel;
}

/// The single large-title header used by Home, Explore, Library and Settings.
///
/// Expanded: the page title sits at the leading edge and the glass action
/// orbs sit at the trailing edge. Collapsed: the title becomes a centred
/// frosted pill while the orbs stay pinned at the top-right.
///
/// The delegate is deliberately free of page-specific logic so every
/// top-level tab keeps identical scroll physics and spacing. Put it in a
/// [SliverPersistentHeader] with `pinned: true`; the surrounding page must
/// already respect the top safe area.
class FluentPageHeaderDelegate extends SliverPersistentHeaderDelegate {
  const FluentPageHeaderDelegate({
    required this.title,
    required this.isDark,
    this.subtitle,
    this.actions = const [],
    this.expandedExtent = 102,
    this.expandedTitleSize = 34,
    this.horizontalInset = 20,
    this.showBarTint = true,
  });

  final String title;
  final String? subtitle;
  final bool isDark;
  final List<FluentHeaderAction> actions;
  final double expandedExtent;
  final double expandedTitleSize;
  final double horizontalInset;

  /// A faint surface wash that fades in behind the bar as it collapses. Pages
  /// whose scroll view already has horizontal padding can turn this off so
  /// the tint never exposes side strips.
  final bool showBarTint;

  static const double _minExtent = 60;
  static const double _actionSize = 44;
  static const double _pillHeight = 36;

  Color get _titleColor =>
      isDark ? CupertinoColors.white : const Color(0xFF1C1C1E);

  Color get _surface =>
      isDark ? const Color(0xFF000000) : const Color(0xFFF7F7FA);

  @override
  double get maxExtent => expandedExtent;

  @override
  double get minExtent => _minExtent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final t = (shrinkOffset / (expandedExtent - _minExtent)).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(t);
    final titleOpacity = (1 - t * 1.8).clamp(0.0, 1.0);
    final pillOpacity = ((t - 0.42) / 0.58).clamp(0.0, 1.0);
    final subtitle = this.subtitle;

    final actionsRow = _buildActions(context);
    final actionsBottom = ui.lerpDouble(
      14,
      (_minExtent - _actionSize) / 2,
      eased,
    )!;

    final content = ColoredBox(
      color: showBarTint
          ? _surface.withValues(alpha: 0.82 * eased)
          : const Color(0x00000000),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (subtitle == null)
            Positioned(
              left: horizontalInset,
              right: horizontalInset + _actionSize + 12,
              bottom: 18,
              child: Opacity(
                opacity: titleOpacity,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _titleColor,
                    fontSize: expandedTitleSize,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    height: 1.05,
                  ),
                ),
              ),
            )
          else
            Positioned(
              left: horizontalInset,
              right: horizontalInset + _actionSize + 12,
              bottom: 16,
              child: Opacity(
                opacity: titleOpacity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _titleColor,
                        fontSize: expandedTitleSize,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark
                            ? CupertinoColors.white.withValues(alpha: 0.62)
                            : const Color(0xFF636366),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // Collapsed centre pill. It is purely informational, so interaction
          // is suppressed while the glass still gives it the iOS 26 material.
          Positioned(
            left: horizontalInset + _actionSize + 12,
            right: horizontalInset + _actionSize + 12,
            bottom: (_minExtent - _pillHeight) / 2,
            child: IgnorePointer(
              child: Opacity(
                opacity: pillOpacity,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: IntrinsicWidth(
                      child: _GlassTitlePill(title: title, isDark: isDark),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: horizontalInset,
            bottom: actionsBottom,
            child: actionsRow,
          ),
        ],
      ),
    );

    if (t <= 0.01) return content;

    // The tint alone can look flat over bright artwork; a light blur only
    // exists while the header is actually collapsing, so the resting page pays
    // no backdrop-filter cost.
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14 * eased, sigmaY: 14 * eased),
        child: content,
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();
    return ValueListenableBuilder<String>(
      valueListenable: liquidGlassQualitySetting,
      builder: (context, qualityName, _) {
        final quality = parseGlassQuality(qualityName);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              GlassIconButton(
                icon: actions[i].icon,
                onPressed: actions[i].onPressed,
                semanticLabel: actions[i].semanticLabel,
                iconSize: 21,
                useOwnLayer: true,
                quality: quality,
              ),
            ],
          ],
        );
      },
    );
  }

  @override
  bool shouldRebuild(covariant FluentPageHeaderDelegate oldDelegate) {
    return oldDelegate.title != title ||
        oldDelegate.subtitle != subtitle ||
        oldDelegate.isDark != isDark ||
        oldDelegate.actions != actions ||
        oldDelegate.expandedExtent != expandedExtent ||
        oldDelegate.expandedTitleSize != expandedTitleSize ||
        oldDelegate.horizontalInset != horizontalInset ||
        oldDelegate.showBarTint != showBarTint;
  }
}

/// The collapsed frosted title capsule.
///
/// A [GlassButton] is used only because it is the package's lightweight
/// single-surface material; taps are swallowed by the parent [IgnorePointer],
/// and the press physics are neutralised so it reads as a static pill rather
/// than a control.
class _GlassTitlePill extends StatelessWidget {
  const _GlassTitlePill({required this.title, required this.isDark});

  final String title;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final color = isDark ? CupertinoColors.white : const Color(0xFF1C1C1E);
    return ValueListenableBuilder<String>(
      valueListenable: liquidGlassQualitySetting,
      builder: (context, qualityName, _) {
        return GlassButton.custom(
          onTap: () {},
          height: 36,
          interactionScale: 1,
          stretch: 0,
          anchorStretch: false,
          canRequestFocus: false,
          excludeFromSemantics: true,
          useOwnLayer: true,
          quality: parseGlassQuality(qualityName),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
          ),
        );
      },
    );
  }
}
