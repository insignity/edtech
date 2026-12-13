import 'dart:ui';

import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class GlassNavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const GlassNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

/// A small floating capsule of frosted glass. Content scrolls underneath and
/// shows through the blur, so the Scaffold using it must set `extendBody`.
class GlassNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<GlassNavItem> items;

  /// One per item, so a tour can point at the tab.
  final List<GlobalKey>? itemKeys;

  const GlassNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.itemKeys,
  });

  static const double barHeight = 62;

  @override
  Widget build(BuildContext context) {
    // Sits close to the bottom edge, in the home-indicator gap.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final glass = context.palette.surface;
    final bottom = (MediaQuery.viewPaddingOf(context).bottom - 14).clamp(
      10.0,
      double.infinity,
    );

    return Padding(
      padding: EdgeInsets.only(top: 6, bottom: bottom),
      child: Center(
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(barHeight),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDeep.withValues(alpha: 0.16),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(barHeight),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                height: barHeight,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      glass.withValues(alpha: dark ? 0.82 : 0.78),
                      glass.withValues(alpha: dark ? 0.6 : 0.5),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(barHeight),
                  border: Border.all(
                    // A bright rim in light, a faint one in dark.
                    color: Colors.white.withValues(alpha: dark ? 0.1 : 0.85),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, item) in items.indexed)
                      _GlassNavButton(
                        key: itemKeys?[i],
                        item: item,
                        selected: i == currentIndex,
                        onTap: () {
                          if (i != currentIndex) {
                            HapticFeedback.selectionClick();
                          }
                          onTap(i);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassNavButton extends StatelessWidget {
  final GlassNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _GlassNavButton({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.palette.primary : context.palette.gray;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 76,
            height: GlassNavBar.barHeight - 10,
            decoration: BoxDecoration(
              color: selected
                  ? context.palette.primary.withValues(alpha: 0.16)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(GlassNavBar.barHeight),
            ),
            // An icon alone is a guess; the word under it is not.
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 22,
                  color: color,
                ),
                const SizedBox(height: 2),
                // Already announced by the Semantics label above.
                ExcludeSemantics(
                  child: Text(
                  item.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
