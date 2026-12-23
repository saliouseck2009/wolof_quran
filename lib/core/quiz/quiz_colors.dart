import 'package:flutter/material.dart';

/// Colours of the quiz screens, read from the design mockups
/// (`docs/quiz/maquettes/*.dc.html`).
///
/// The quiz is designed in light colours only. [QuizColors.of] falls back
/// to [QuizColors.light] when the theme does not register the extension, so
/// the app themes need no change and the quiz looks the same in dark mode.
@immutable
class QuizColors extends ThemeExtension<QuizColors> {
  /// Screen background (cream).
  final Color background;

  /// Cards, answers and sheets.
  final Color surface;

  /// Main text.
  final Color ink;

  /// Secondary text.
  final Color inkSecondary;

  /// Captions and hints.
  final Color inkMuted;

  /// Quiz green (the app primary is #006E62).
  final Color green;

  /// Dark green of the story header gradient.
  final Color greenDark;

  /// Light green fills.
  final Color greenLight;

  /// Soft text on dark green.
  final Color onGreenSoft;

  /// Answer border and relief shadow.
  final Color border;

  /// Empty progress segment.
  final Color track;

  /// Borders on the cream background.
  final Color warmBorder;

  /// Relief shadow of cream cards.
  final Color warmShadow;

  /// Stars and badges.
  final Color gold;

  /// Gold buttons and their relief.
  final Color goldDeep;

  /// Arabic names and gold on dark green.
  final Color goldSoft;

  /// Text on gold.
  final Color onGold;

  /// Dark text on gold circles.
  final Color goldInk;

  /// Outline of gold icons.
  final Color goldStroke;

  /// « Un coup de pouce ? » button fill.
  final Color hintBackground;

  /// « Un coup de pouce ? » border and relief.
  final Color hintBorder;

  /// « Un coup de pouce ? » text.
  final Color onHint;

  /// Neutral revision band (مراجعة).
  final Color revisionBand;

  /// Right answer.
  final Color success;

  /// Right answer and « Bravo » panel fill.
  final Color successBackground;

  /// Text of the « Bravo » panel.
  final Color onSuccess;

  /// Success figures on dark green.
  final Color successOnDark;

  /// Wrong answer.
  final Color error;

  /// Wrong answer and « Presque » panel fill.
  final Color errorBackground;

  /// Text of the « Presque » panel.
  final Color onError;

  /// Removed answer fill.
  final Color disabled;

  /// Removed answer text.
  final Color onDisabled;

  /// Streak flame fill.
  final Color streak;

  /// Streak flame outline.
  final Color streakStroke;

  /// Streak pill fill.
  final Color streakBackground;

  /// Streak pill text.
  final Color onStreak;

  /// Revision header gradient start.
  final Color revisionHeader;

  /// Revision header gradient end.
  final Color revisionHeaderEnd;

  /// « Écouter le tafsir » chip text.
  final Color referenceInk;

  /// Body text of the content and empty screens.
  final Color inkBody;

  /// Circle behind the icon of a page, and notices.
  final Color halo;

  /// Circle behind the icon of a page when something is missing.
  final Color haloMuted;

  /// A main button that is not ready yet.
  final Color buttonWaiting;

  /// Text of a notice on [halo].
  final Color onNotice;

  const QuizColors({
    required this.referenceInk,
    required this.inkBody,
    required this.halo,
    required this.haloMuted,
    required this.buttonWaiting,
    required this.onNotice,
    required this.revisionHeaderEnd,
    required this.revisionHeader,
    required this.onStreak,
    required this.streakBackground,
    required this.background,
    required this.surface,
    required this.ink,
    required this.inkSecondary,
    required this.inkMuted,
    required this.green,
    required this.greenDark,
    required this.greenLight,
    required this.onGreenSoft,
    required this.border,
    required this.track,
    required this.warmBorder,
    required this.warmShadow,
    required this.gold,
    required this.goldDeep,
    required this.goldSoft,
    required this.onGold,
    required this.goldInk,
    required this.goldStroke,
    required this.hintBackground,
    required this.hintBorder,
    required this.onHint,
    required this.revisionBand,
    required this.success,
    required this.successBackground,
    required this.onSuccess,
    required this.successOnDark,
    required this.error,
    required this.errorBackground,
    required this.onError,
    required this.disabled,
    required this.onDisabled,
    required this.streak,
    required this.streakStroke,
  });

  static const QuizColors light = QuizColors(
    referenceInk: Color(0xFF3A4A9E),
    revisionHeaderEnd: Color(0xFF5A4510),
    revisionHeader: Color(0xFF7A5F12),
    onStreak: Color(0xFFB5521E),
    streakBackground: Color(0xFFFFF1DC),
    background: Color(0xFFF7F4EC),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF1C2B28),
    inkSecondary: Color(0xFF55605D),
    inkMuted: Color(0xFF6B7572),
    green: Color(0xFF00695F),
    greenDark: Color(0xFF004D40),
    greenLight: Color(0xFFDCEBE7),
    onGreenSoft: Color(0xFFCFE6E1),
    border: Color(0xFFDDE3E1),
    track: Color(0xFFE1E6E4),
    warmBorder: Color(0xFFE3DCC8),
    warmShadow: Color(0xFFE6E2D6),
    gold: Color(0xFFF6D06A),
    goldDeep: Color(0xFFE8B83A),
    goldSoft: Color(0xFFF2D27A),
    onGold: Color(0xFF7A5F12),
    goldInk: Color(0xFF3A2A08),
    goldStroke: Color(0xFFB8861A),
    hintBackground: Color(0xFFFFF8E6),
    hintBorder: Color(0xFFE8D9B5),
    onHint: Color(0xFF5A4510),
    revisionBand: Color(0xFFF8EBC4),
    success: Color(0xFF2E9E6A),
    successBackground: Color(0xFFDDF3E8),
    onSuccess: Color(0xFF1E7A50),
    successOnDark: Color(0xFF7FE0B5),
    error: Color(0xFFD2553F),
    errorBackground: Color(0xFFFDE6E2),
    onError: Color(0xFFA63A26),
    disabled: Color(0xFFEEF1F0),
    onDisabled: Color(0xFFA3ACA9),
    streak: Color(0xFFF6B34A),
    streakStroke: Color(0xFFE8763A),
    inkBody: Color(0xFF3E4A47),
    halo: Color(0xFFFFF4D6),
    haloMuted: Color(0xFFECE8DC),
    buttonWaiting: Color(0xFFC9D6D2),
    onNotice: Color(0xFF4A3A10),
  );

  /// Tiles of the story list (FunRecits), in turn: background and ink.
  static const List<(Color, Color)> recitTiles = [
    (Color(0xFFE3F1EC), Color(0xFF00695F)),
    (Color(0xFFF8EDCF), Color(0xFF7A5F12)),
    (Color(0xFFF6E7DC), Color(0xFF8A4B2A)),
    (Color(0xFFE2ECF5), Color(0xFF2F5F8A)),
  ];

  /// Grey background of the story list.
  static const Color listBackground = Color(0xFFF4F4F4);

  /// Second line of the « En cours » card.
  static const Color onGreenMuted = Color(0xFFD5ECE7);

  /// Relief of the « En cours » card.
  static const Color greenShadow = Color(0xFF00332B);

  static QuizColors of(BuildContext context) =>
      Theme.of(context).extension<QuizColors>() ?? light;

  @override
  QuizColors copyWith({
    Color? referenceInk,
    Color? inkBody,
    Color? halo,
    Color? haloMuted,
    Color? buttonWaiting,
    Color? onNotice,
    Color? revisionHeaderEnd,
    Color? revisionHeader,
    Color? onStreak,
    Color? streakBackground,
    Color? background,
    Color? surface,
    Color? ink,
    Color? inkSecondary,
    Color? inkMuted,
    Color? green,
    Color? greenDark,
    Color? greenLight,
    Color? onGreenSoft,
    Color? border,
    Color? track,
    Color? warmBorder,
    Color? warmShadow,
    Color? gold,
    Color? goldDeep,
    Color? goldSoft,
    Color? onGold,
    Color? goldInk,
    Color? goldStroke,
    Color? hintBackground,
    Color? hintBorder,
    Color? onHint,
    Color? revisionBand,
    Color? success,
    Color? successBackground,
    Color? onSuccess,
    Color? successOnDark,
    Color? error,
    Color? errorBackground,
    Color? onError,
    Color? disabled,
    Color? onDisabled,
    Color? streak,
    Color? streakStroke,
  }) {
    return QuizColors(
      referenceInk: referenceInk ?? this.referenceInk,
      inkBody: inkBody ?? this.inkBody,
      halo: halo ?? this.halo,
      haloMuted: haloMuted ?? this.haloMuted,
      buttonWaiting: buttonWaiting ?? this.buttonWaiting,
      onNotice: onNotice ?? this.onNotice,
      revisionHeaderEnd: revisionHeaderEnd ?? this.revisionHeaderEnd,
      revisionHeader: revisionHeader ?? this.revisionHeader,
      onStreak: onStreak ?? this.onStreak,
      streakBackground: streakBackground ?? this.streakBackground,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      green: green ?? this.green,
      greenDark: greenDark ?? this.greenDark,
      greenLight: greenLight ?? this.greenLight,
      onGreenSoft: onGreenSoft ?? this.onGreenSoft,
      border: border ?? this.border,
      track: track ?? this.track,
      warmBorder: warmBorder ?? this.warmBorder,
      warmShadow: warmShadow ?? this.warmShadow,
      gold: gold ?? this.gold,
      goldDeep: goldDeep ?? this.goldDeep,
      goldSoft: goldSoft ?? this.goldSoft,
      onGold: onGold ?? this.onGold,
      goldInk: goldInk ?? this.goldInk,
      goldStroke: goldStroke ?? this.goldStroke,
      hintBackground: hintBackground ?? this.hintBackground,
      hintBorder: hintBorder ?? this.hintBorder,
      onHint: onHint ?? this.onHint,
      revisionBand: revisionBand ?? this.revisionBand,
      success: success ?? this.success,
      successBackground: successBackground ?? this.successBackground,
      onSuccess: onSuccess ?? this.onSuccess,
      successOnDark: successOnDark ?? this.successOnDark,
      error: error ?? this.error,
      errorBackground: errorBackground ?? this.errorBackground,
      onError: onError ?? this.onError,
      disabled: disabled ?? this.disabled,
      onDisabled: onDisabled ?? this.onDisabled,
      streak: streak ?? this.streak,
      streakStroke: streakStroke ?? this.streakStroke,
    );
  }

  @override
  QuizColors lerp(ThemeExtension<QuizColors>? other, double t) {
    if (other is! QuizColors) return this;
    return QuizColors(
      referenceInk: Color.lerp(referenceInk, other.referenceInk, t)!,
      inkBody: Color.lerp(inkBody, other.inkBody, t)!,
      halo: Color.lerp(halo, other.halo, t)!,
      haloMuted: Color.lerp(haloMuted, other.haloMuted, t)!,
      buttonWaiting: Color.lerp(buttonWaiting, other.buttonWaiting, t)!,
      onNotice: Color.lerp(onNotice, other.onNotice, t)!,
      revisionHeaderEnd: Color.lerp(
        revisionHeaderEnd,
        other.revisionHeaderEnd,
        t,
      )!,
      revisionHeader: Color.lerp(revisionHeader, other.revisionHeader, t)!,
      onStreak: Color.lerp(onStreak, other.onStreak, t)!,
      streakBackground: Color.lerp(
        streakBackground,
        other.streakBackground,
        t,
      )!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      green: Color.lerp(green, other.green, t)!,
      greenDark: Color.lerp(greenDark, other.greenDark, t)!,
      greenLight: Color.lerp(greenLight, other.greenLight, t)!,
      onGreenSoft: Color.lerp(onGreenSoft, other.onGreenSoft, t)!,
      border: Color.lerp(border, other.border, t)!,
      track: Color.lerp(track, other.track, t)!,
      warmBorder: Color.lerp(warmBorder, other.warmBorder, t)!,
      warmShadow: Color.lerp(warmShadow, other.warmShadow, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldDeep: Color.lerp(goldDeep, other.goldDeep, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      onGold: Color.lerp(onGold, other.onGold, t)!,
      goldInk: Color.lerp(goldInk, other.goldInk, t)!,
      goldStroke: Color.lerp(goldStroke, other.goldStroke, t)!,
      hintBackground: Color.lerp(hintBackground, other.hintBackground, t)!,
      hintBorder: Color.lerp(hintBorder, other.hintBorder, t)!,
      onHint: Color.lerp(onHint, other.onHint, t)!,
      revisionBand: Color.lerp(revisionBand, other.revisionBand, t)!,
      success: Color.lerp(success, other.success, t)!,
      successBackground: Color.lerp(
        successBackground,
        other.successBackground,
        t,
      )!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successOnDark: Color.lerp(successOnDark, other.successOnDark, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorBackground: Color.lerp(errorBackground, other.errorBackground, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
      onDisabled: Color.lerp(onDisabled, other.onDisabled, t)!,
      streak: Color.lerp(streak, other.streak, t)!,
      streakStroke: Color.lerp(streakStroke, other.streakStroke, t)!,
    );
  }
}
