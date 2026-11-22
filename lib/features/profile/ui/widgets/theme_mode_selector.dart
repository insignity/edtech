import 'package:edtech/core/services/theme/theme_service.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';

import '../../../../shared/extensions/extensions.dart';

/// "Appearance": light, dark, or whatever the phone is set to.
class ThemeModeSelector extends StatelessWidget {
  final ThemeService service;

  const ThemeModeSelector({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Appearance', style: context.text.titleMedium),
        const SizedBox(height: 10),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: service,
          builder: (context, mode, _) => SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Light'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Dark'),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined),
                  label: Text('System'),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (selection) =>
                  service.setMode(selection.first),
              style: ButtonStyle(
                side: WidgetStatePropertyAll(BorderSide(color: palette.border)),
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? palette.primaryLight
                      : palette.surface,
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? palette.primary
                      : palette.gray,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
