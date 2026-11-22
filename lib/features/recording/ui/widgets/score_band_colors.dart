import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/features/recording/models/retelling_result.dart';
import 'package:flutter/material.dart';

/// The one place a score band turns into a colour, so the results screen and
/// the history list can never drift apart.
Color bandColor(BuildContext context, ScoreBand band) {
  final palette = context.palette;
  return switch (band) {
    ScoreBand.strong => palette.successText,
    ScoreBand.fair => palette.warningText,
    ScoreBand.weak => palette.errorText,
  };
}

/// The tint behind a band's badge, which differs between light and dark.
Color bandBackground(BuildContext context, ScoreBand band) {
  final palette = context.palette;
  return switch (band) {
    ScoreBand.strong => palette.successLight,
    ScoreBand.fair => palette.warningLight,
    ScoreBand.weak => palette.errorLight,
  };
}
