import 'package:flutter/material.dart';

/// Background of the home cards: white on the light grey surface, a raised
/// container in dark mode.
Color homeCardColor(ColorScheme colorScheme) =>
    colorScheme.brightness == Brightness.dark
    ? colorScheme.surfaceContainerLow
    : Colors.white;

/// Accent for icons and figures drawn on a home card. The primary green is
/// too dark on the dark cards, so the lighter tertiary takes over there.
Color homeAccentColor(ColorScheme colorScheme) =>
    colorScheme.brightness == Brightness.dark
    ? colorScheme.tertiary
    : colorScheme.primary;

/// Text drawn on a light tint of [homeAccentColor] (chips, tonal buttons):
/// a shade darker in light mode, lighter in dark mode, to stay readable.
Color homeAccentInk(ColorScheme colorScheme) =>
    colorScheme.brightness == Brightness.dark
    ? Color.lerp(colorScheme.tertiary, Colors.white, 0.3)!
    : Color.lerp(colorScheme.primary, Colors.black, 0.2)!;

/// The gold of the palette, adjusted to be readable as text or icon on a
/// home card.
Color homeGoldInk(ColorScheme colorScheme) =>
    colorScheme.brightness == Brightness.dark
    ? Color.lerp(colorScheme.secondary, Colors.white, 0.35)!
    : Color.lerp(colorScheme.secondary, Colors.black, 0.35)!;

/// Secondary text and chevrons of the home cards.
Color homeMutedInk(ColorScheme colorScheme) =>
    Color.lerp(colorScheme.onSurface, colorScheme.surface, 0.27)!;

/// Light gold background of the entries that stand out (audio player,
/// question of the day).
Color homeGoldTint(ColorScheme colorScheme) =>
    colorScheme.secondary.withValues(alpha: 0.16);

/// Background of the "continue reading" card: the primary color, a shade
/// deeper so that white and gold read well on it.
Color homeHeroColor(ColorScheme colorScheme) => Color.lerp(
  colorScheme.primary,
  Colors.black,
  colorScheme.brightness == Brightness.dark ? 0.19 : 0.045,
)!;

/// Secondary text on [homeHeroColor].
Color homeHeroMutedInk(ColorScheme colorScheme) =>
    Color.lerp(colorScheme.onPrimary, colorScheme.primary, 0.18)!;

/// Gold of the Arabic name and of the progress on [homeHeroColor].
const Color homeHeroGold = Color(0xFFF2D27A);
