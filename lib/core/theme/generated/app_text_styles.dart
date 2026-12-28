// GENERATED from design/tokens.json by tool/generate_theme.dart.
// Do not edit. Change the token, then run: dart run tool/generate_theme.dart

import 'package:flutter/painting.dart';

/// The named text styles, and nothing between them.
///
/// Styles in the `sans` family name no font, so the phone uses its own:
/// SF on iPhone, Roboto on Android. None sets a colour; the theme does.
abstract final class AppTextStyles {
  /// The name on the launch and Welcome screens. Always lowercase.
  static const TextStyle wordmarkLg = TextStyle(
    fontFamily: 'Bricolage Grotesque',
    fontSize: 56,
    height: 1,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.68,
    fontVariations: [
      FontVariation('wght', 800),
      FontVariation('opsz', 56),
    ],
  );

  /// The name beside the mark in the Home top bar. Always lowercase.
  static const TextStyle wordmarkSm = TextStyle(
    fontFamily: 'Bricolage Grotesque',
    fontSize: 20,
    height: 1,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    fontVariations: [
      FontVariation('wght', 800),
      FontVariation('opsz', 20),
    ],
  );

  /// The greeting on the birthday card and the envelope: “Happy birthday,
  /// Priya”. Never longer than three short lines.
  static const TextStyle display = TextStyle(
    fontFamily: 'Bricolage Grotesque',
    fontSize: 56,
    height: 1,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.68,
    fontVariations: [
      FontVariation('wght', 800),
      FontVariation('opsz', 56),
    ],
  );

  /// Title of a tab root: Home, Events, Crew, Money.
  static const TextStyle largeTitle = TextStyle(
    fontSize: 34,
    height: 1.2059,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.68,
  );

  /// Title of a pushed screen or an onboarding step.
  static const TextStyle title1 = TextStyle(
    fontSize: 28,
    height: 1.2143,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.56,
  );

  /// Section heading on a screen; the event name in the Up next card; empty and
  /// error state headings.
  static const TextStyle title2 = TextStyle(
    fontSize: 20,
    height: 1.25,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  /// Card headings, bar titles and back labels, large button labels.
  static const TextStyle headline = TextStyle(
    fontSize: 17,
    height: 1.2941,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  /// Default reading text; the title of a settings row.
  static const TextStyle body = TextStyle(
    fontSize: 16,
    height: 1.375,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  /// Title of a list row or event card; a typed value in a text field.
  static const TextStyle bodyStrong = TextStyle(
    fontSize: 16,
    height: 1.375,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  /// Supporting text under a title; toast text; empty state body.
  static const TextStyle callout = TextStyle(
    fontSize: 15,
    height: 1.3333,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  /// Medium button labels, segmented labels, text links.
  static const TextStyle calloutStrong = TextStyle(
    fontSize: 15,
    height: 1.3333,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  /// Meta line under a row title; helper text under a field.
  static const TextStyle footnote = TextStyle(
    fontSize: 13,
    height: 1.3846,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  /// Small button labels, chips with an icon, a floated field label.
  static const TextStyle label = TextStyle(
    fontSize: 13,
    height: 1.3846,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  /// Label above a list group. Set in uppercase.
  static const TextStyle overline = TextStyle(
    fontSize: 13,
    height: 1.3846,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.52,
  );

  /// Fine print: legal line, timestamps.
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    height: 1.3333,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  /// Compact chips and count badges.
  static const TextStyle captionStrong = TextStyle(
    fontSize: 12,
    height: 1.3333,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  /// Tab bar labels; the month or weekday in a date tile, in uppercase.
  static const TextStyle micro = TextStyle(
    fontSize: 10,
    height: 1.2,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.4,
  );

  /// The amount being entered or settled.
  static const TextStyle amount = TextStyle(
    fontSize: 48,
    height: 1.0833,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.44,
  );

  /// Day number in the large date tile.
  static const TextStyle dateDayLg = TextStyle(
    fontSize: 24,
    height: 1,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  );

  /// Day number in the standard date tile.
  static const TextStyle dateDay = TextStyle(
    fontSize: 20,
    height: 1,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  );
}
