import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Colours of the quiz screens: [light] is read from the design mockups
/// (`docs/quiz/maquettes/*.dc.html`), [dark] has the same roles on the dark
/// surfaces of the app. [QuizColors.of] follows the theme of the app.
///
/// One role, one use: a colour that is both a fill and a text cannot work in
/// both themes, hence [green] and [greenFill], [surface] and [onFill].
@immutable
class QuizColors {
  /// Screen background (cream).
  final Color background;

  /// Background of the home and of the story list (grey).
  final Color listBackground;

  /// Cards, answers and sheets. Never a text: on a coloured fill, use
  /// [onFill].
  final Color surface;

  /// Main text.
  final Color ink;

  /// Body text of the content and empty screens.
  final Color inkBody;

  /// Secondary text.
  final Color inkSecondary;

  /// Captions and hints.
  final Color inkMuted;

  /// Quiz green for texts, icons, outlines and progress bars. Filled with a
  /// text on it: [greenFill].
  final Color green;

  /// Green under an [onFill] text: buttons, badges.
  final Color greenFill;

  /// Light end of the green gradients, under white, gold and pale green
  /// texts.
  final Color greenHeader;

  /// Dark green of the headers and relief of the green buttons.
  final Color greenDark;

  /// Dark green texts, on [surface] or [greenLight].
  final Color greenInk;

  /// Relief of the « En cours » card.
  final Color greenShadow;

  /// Light green fills.
  final Color greenLight;

  /// Soft text on dark green.
  final Color onGreenSoft;

  /// A surah or a zone in progress, between not started and complete.
  final Color progressFill;

  /// The tile of the stories on the home.
  final Color storyTile;

  /// Answer border and relief shadow.
  final Color border;

  /// Empty progress segment.
  final Color track;

  /// Borders on the cream background.
  final Color warmBorder;

  /// Relief shadow of cream cards.
  final Color warmShadow;

  /// A day of the week with nothing done.
  final Color dayEmpty;

  /// Stars and badges.
  final Color gold;

  /// Gold buttons.
  final Color goldDeep;

  /// Relief of the gold buttons and pills.
  final Color goldShadow;

  /// Arabic names and gold on dark green.
  final Color goldSoft;

  /// Text on a gold fill. Elsewhere: [brownInk].
  final Color goldInk;

  /// Gold icons.
  final Color goldStroke;

  /// Fill of the « Formulée autrement » label.
  final Color goldPill;

  /// Top of the gold headers, which fade into [background].
  final Color goldHeader;

  /// Strong brown text, on the gold headers and the warm fills.
  final Color brownInk;

  /// Brown captions, on [surface] and the warm fills.
  final Color onGold;

  /// Cream fills: a verse, a card already done.
  final Color hintBackground;

  /// Relief of the cream cards.
  final Color hintBorder;

  /// Text on [hintBackground] and [revisionBand].
  final Color onHint;

  /// Neutral revision band (مراجعة).
  final Color revisionBand;

  /// Revision brown under an [onFill] text.
  final Color revisionHeader;

  /// Revision header gradient end, relief of the brown buttons.
  final Color revisionHeaderEnd;

  /// Right answer: outline, and fill under an [onFill] text.
  final Color success;

  /// Relief of [success], and its darker fill.
  final Color successDeep;

  /// Right answer and « Bravo » panel fill.
  final Color successBackground;

  /// Text of the « Bravo » panel.
  final Color onSuccess;

  /// Success figures on dark green.
  final Color successOnDark;

  /// A verse card with the right answer.
  final Color rightCard;

  /// Wrong answer: outline, and fill under an [onFill] text.
  final Color error;

  /// Relief of [error], and its darker fill.
  final Color errorDeep;

  /// Wrong answer and « Presque » panel fill.
  final Color errorBackground;

  /// Text of the « Presque » panel.
  final Color onError;

  /// A verse card with the wrong answer.
  final Color wrongCard;

  /// Red texts and icons out of a red fill: an error message, the last
  /// seconds, « Effacer ».
  final Color danger;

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

  /// Circle behind the icon of a page, and notices.
  final Color halo;

  /// Circle behind the icon of a page when something is missing.
  final Color haloMuted;

  /// The lives of a challenge.
  final Color heart;

  /// The chosen tab, on [haloMuted].
  final Color tab;

  /// Text of a notice on [halo].
  final Color onNotice;

  /// A main button that is not ready yet.
  final Color buttonWaiting;

  /// Colours of the story tiles (FunRecits) and of the two players of a
  /// duel, in turn: background and ink.
  final List<(Color, Color)> recitTiles;

  /// A medal still to win: edge, shadow of the edge, and the two ends of
  /// the gradient of its face.
  final (Color, Color, Color, Color) mutedCoin;

  /// Days of the calendar of Mes performances (FunPerfCal).
  final PracticeColors practice;

  /// A verse shown alone, like a page to leaf through.
  final VerseLeafColors leaf;

  const QuizColors({
    required this.background,
    required this.listBackground,
    required this.surface,
    required this.ink,
    required this.inkBody,
    required this.inkSecondary,
    required this.inkMuted,
    required this.green,
    required this.greenFill,
    required this.greenHeader,
    required this.greenDark,
    required this.greenInk,
    required this.greenShadow,
    required this.greenLight,
    required this.onGreenSoft,
    required this.progressFill,
    required this.storyTile,
    required this.border,
    required this.track,
    required this.warmBorder,
    required this.warmShadow,
    required this.dayEmpty,
    required this.gold,
    required this.goldDeep,
    required this.goldShadow,
    required this.goldSoft,
    required this.goldInk,
    required this.goldStroke,
    required this.goldPill,
    required this.goldHeader,
    required this.brownInk,
    required this.onGold,
    required this.hintBackground,
    required this.hintBorder,
    required this.onHint,
    required this.revisionBand,
    required this.revisionHeader,
    required this.revisionHeaderEnd,
    required this.success,
    required this.successDeep,
    required this.successBackground,
    required this.onSuccess,
    required this.successOnDark,
    required this.rightCard,
    required this.error,
    required this.errorDeep,
    required this.errorBackground,
    required this.onError,
    required this.wrongCard,
    required this.danger,
    required this.disabled,
    required this.onDisabled,
    required this.streak,
    required this.streakStroke,
    required this.streakBackground,
    required this.onStreak,
    required this.halo,
    required this.haloMuted,
    required this.heart,
    required this.tab,
    required this.onNotice,
    required this.buttonWaiting,
    required this.recitTiles,
    required this.mutedCoin,
    required this.practice,
    required this.leaf,
  });

  static const QuizColors light = QuizColors(
    background: Color(0xFFF7F4EC),
    listBackground: Color(0xFFF4F4F4),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF1C2B28),
    inkBody: Color(0xFF3E4A47),
    inkSecondary: Color(0xFF55605D),
    inkMuted: Color(0xFF6B7572),
    green: Color(0xFF00695F),
    greenFill: Color(0xFF00695F),
    greenHeader: Color(0xFF00695F),
    greenDark: Color(0xFF004D40),
    greenInk: Color(0xFF004D40),
    greenShadow: Color(0xFF00332B),
    greenLight: Color(0xFFDCEBE7),
    onGreenSoft: Color(0xFFCFE6E1),
    progressFill: Color(0xFFCFE7E0),
    storyTile: Color(0xFFD7EEE7),
    border: Color(0xFFDDE3E1),
    track: Color(0xFFE1E6E4),
    warmBorder: Color(0xFFE3DCC8),
    warmShadow: Color(0xFFE6E2D6),
    dayEmpty: Color(0xFFF1F3F2),
    gold: Color(0xFFF6D06A),
    goldDeep: Color(0xFFE8B83A),
    goldShadow: Color(0xFFB8861A),
    goldSoft: Color(0xFFF2D27A),
    goldInk: Color(0xFF3A2A08),
    goldStroke: Color(0xFFB8861A),
    goldPill: Color(0xFFFAE3A6),
    goldHeader: Color(0xFFF6D06A),
    brownInk: Color(0xFF3A2A08),
    onGold: Color(0xFF7A5F12),
    hintBackground: Color(0xFFFFF8E6),
    hintBorder: Color(0xFFE8D9B5),
    onHint: Color(0xFF5A4510),
    revisionBand: Color(0xFFF8EBC4),
    revisionHeader: Color(0xFF7A5F12),
    revisionHeaderEnd: Color(0xFF5A4510),
    success: Color(0xFF2E9E6A),
    successDeep: Color(0xFF1E7A50),
    successBackground: Color(0xFFDDF3E8),
    onSuccess: Color(0xFF1E7A50),
    successOnDark: Color(0xFF7FE0B5),
    rightCard: Color(0xFFF0FAF4),
    error: Color(0xFFD2553F),
    errorDeep: Color(0xFFA63A26),
    errorBackground: Color(0xFFFDE6E2),
    onError: Color(0xFFA63A26),
    wrongCard: Color(0xFFFFF4F2),
    danger: Color(0xFFC0402B),
    disabled: Color(0xFFEEF1F0),
    onDisabled: Color(0xFFA3ACA9),
    streak: Color(0xFFF6B34A),
    streakStroke: Color(0xFFE8763A),
    streakBackground: Color(0xFFFFF1DC),
    onStreak: Color(0xFFB5521E),
    halo: Color(0xFFFFF4D6),
    haloMuted: Color(0xFFECE8DC),
    heart: Color(0xFFD5453A),
    tab: Color(0xFFFFFFFF),
    onNotice: Color(0xFF4A3A10),
    buttonWaiting: Color(0xFFC9D6D2),
    recitTiles: [
      (Color(0xFFE3F1EC), Color(0xFF00695F)),
      (Color(0xFFF8EDCF), Color(0xFF7A5F12)),
      (Color(0xFFF6E7DC), Color(0xFF8A4B2A)),
      (Color(0xFFE2ECF5), Color(0xFF2F5F8A)),
    ],
    mutedCoin: (
      Color(0xFFDCD6C8),
      Color(0xFFC9C2B2),
      Color(0xFFF1EEE6),
      Color(0xFFE3DED2),
    ),
    practice: PracticeColors(
      both: Color(0xFF00695F),
      reading: Color(0xFF7FB8AC),
      quiz: Color(0xFFE8B83A),
      none: Color(0xFFEDE9DC),
    ),
    leaf: VerseLeafColors(
      paper: Color(0xFFFDFBF4),
      under: Color(0xFFECE4CD),
      bottom: Color(0xFFE4DABD),
      frame: Color(0xFFB79A4B),
      track: Color(0xFFDDDACD),
      wave: Color(0xFFCBD8D3),
    ),
  );

  static const QuizColors dark = QuizColors(
    background: Color(0xFF101612),
    listBackground: Color(0xFF101612),
    surface: Color(0xFF1E2A25),
    ink: Color(0xFFE6EBE5),
    inkBody: Color(0xFFCBD5D0),
    inkSecondary: Color(0xFFAEBAB5),
    inkMuted: Color(0xFF9AA7A2),
    green: Color(0xFF5FCBB8),
    greenFill: Color(0xFF00796B),
    greenHeader: Color(0xFF00594F),
    greenDark: Color(0xFF003D34),
    greenInk: Color(0xFFA6E5D8),
    greenShadow: Color(0xFF00261F),
    greenLight: Color(0xFF1C423A),
    onGreenSoft: Color(0xFFCFE6E1),
    progressFill: Color(0xFF1F4F45),
    storyTile: Color(0xFF17362E),
    border: Color(0xFF3B4A43),
    track: Color(0xFF394842),
    warmBorder: Color(0xFF44443A),
    warmShadow: Color(0xFF0A0E0C),
    dayEmpty: Color(0xFF2A3630),
    gold: Color(0xFFE9C25C),
    goldDeep: Color(0xFFD9AA38),
    goldShadow: Color(0xFF8A6412),
    goldSoft: Color(0xFFF2D27A),
    goldInk: Color(0xFF3A2A08),
    goldStroke: Color(0xFFD9A93F),
    goldPill: Color(0xFF4A3C14),
    goldHeader: Color(0xFF54400F),
    brownInk: Color(0xFFF6E3B0),
    onGold: Color(0xFFE6C670),
    hintBackground: Color(0xFF2C2715),
    hintBorder: Color(0xFF4D4220),
    onHint: Color(0xFFECD59B),
    revisionBand: Color(0xFF3A3115),
    revisionHeader: Color(0xFF7A5F12),
    revisionHeaderEnd: Color(0xFF4A390D),
    success: Color(0xFF23855A),
    successDeep: Color(0xFF16603F),
    successBackground: Color(0xFF17362A),
    onSuccess: Color(0xFF8FE3BC),
    successOnDark: Color(0xFF7FE0B5),
    rightCard: Color(0xFF162A21),
    error: Color(0xFFC74C37),
    errorDeep: Color(0xFF8A2F1F),
    errorBackground: Color(0xFF43221C),
    onError: Color(0xFFFFB8A8),
    wrongCard: Color(0xFF33201C),
    danger: Color(0xFFF39A87),
    disabled: Color(0xFF232E29),
    onDisabled: Color(0xFF8B9892),
    streak: Color(0xFFF6B34A),
    streakStroke: Color(0xFFF0843F),
    streakBackground: Color(0xFF40280F),
    onStreak: Color(0xFFFFBC8F),
    halo: Color(0xFF3A3013),
    haloMuted: Color(0xFF28332E),
    heart: Color(0xFFFF8073),
    tab: Color(0xFF1C423A),
    onNotice: Color(0xFFF0DDA8),
    buttonWaiting: Color(0xFF3A4B44),
    recitTiles: [
      (Color(0xFF17362E), Color(0xFF7FD8C7)),
      (Color(0xFF352C12), Color(0xFFE6C670)),
      (Color(0xFF3A281C), Color(0xFFEBB08E)),
      (Color(0xFF1B2D3D), Color(0xFF9CC7EC)),
    ],
    mutedCoin: (
      Color(0xFF46524C),
      Color(0xFF36413C),
      Color(0xFF2F3A35),
      Color(0xFF252F2A),
    ),
    practice: PracticeColors(
      both: Color(0xFF00796B),
      reading: Color(0xFF7FB8AC),
      quiz: Color(0xFFE8B83A),
      none: Color(0xFF303C36),
    ),
    leaf: VerseLeafColors(
      paper: Color(0xFF1E2A25),
      under: Color(0xFF2F3325),
      bottom: Color(0xFF3D3B26),
      frame: Color(0xFFB79A4B),
      track: Color(0xFF394842),
      wave: Color(0xFF3F5049),
    ),
  );

  /// Texts and icons on the coloured fills ([greenFill], [success],
  /// [error], [revisionHeader]), and veils on dark green.
  Color get onFill => const Color(0xFFFFFFFF);

  /// Text on the two pale days of [practice], in both themes.
  Color get onPractice => const Color(0xFF1C2B28);

  /// Second line of the « En cours » card.
  static const Color onGreenMuted = Color(0xFFD5ECE7);

  /// A mistake on dark green, in both themes.
  static const Color coral = Color(0xFFF2A07B);

  /// The name of a surah missed, on dark green.
  static const Color coralPale = Color(0xFFFDE6E2);

  /// The clock and the battery over [background].
  SystemUiOverlayStyle get statusBar =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? SystemUiOverlayStyle.light
      : SystemUiOverlayStyle.dark;

  static QuizColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// See [QuizColors.practice].
@immutable
class PracticeColors {
  final Color both;
  final Color reading;
  final Color quiz;
  final Color none;

  const PracticeColors({
    required this.both,
    required this.reading,
    required this.quiz,
    required this.none,
  });
}

/// See [QuizColors.leaf].
@immutable
class VerseLeafColors {
  final Color paper;

  /// The leaf just under, then the one below.
  final Color under;
  final Color bottom;

  /// The gold lines and stars around the verse.
  final Color frame;

  /// A verse not reached yet, on [QuizColors.background].
  final Color track;

  /// The part of a sound still to hear, on [QuizColors.background].
  final Color wave;

  const VerseLeafColors({
    required this.paper,
    required this.under,
    required this.bottom,
    required this.frame,
    required this.track,
    required this.wave,
  });
}
