import 'package:flutter/widgets.dart';

/// The movements of the quiz, in one place: one style for every screen.
///
/// Lively on the buttons and the rewards, calm on the verses: a text of
/// the Quran only fades, whatever moves around it, but for the verses to leaf
/// through, which are cards: the whole card moves. Nothing that comes back
/// at each question lasts more than half a second, and a touch skips it.
abstract final class QuizMotion {
  /// A button goes down under the finger.
  static const Duration press = Duration(milliseconds: 90);

  /// Between the touch and the result.
  static const Duration suspense = Duration(milliseconds: 300);

  /// The same in the games whose result takes the place of the answers:
  /// [reveal] comes on top of it.
  static const Duration shortSuspense = Duration(milliseconds: 200);

  /// The answers show which was right, which was wrong.
  static const Duration reveal = Duration(milliseconds: 280);

  /// The result comes up from the bottom.
  static const Duration rise = Duration(milliseconds: 220);

  /// A title or a counter that jumps, a mark that is drawn.
  static const Duration pop = Duration(milliseconds: 320);

  /// One question leaves, the next one comes.
  static const Duration turn = Duration(milliseconds: 360);

  /// A card of the verses to leaf through goes, or comes back.
  static const Duration card = Duration(milliseconds: 420);

  /// What was touched opens until it is the page, then closes.
  static const Duration page = Duration(milliseconds: 320);
  static const Duration pageBack = Duration(milliseconds: 240);

  /// The part of [page] after which the page before a result is gone.
  static const double pageGone = 0.4;

  /// The blocks of a page come one after the other: [step] between two of
  /// them, [arrive] for each.
  static const Duration step = Duration(milliseconds: 45);
  static const Duration arrive = Duration(milliseconds: 260);

  /// A score goes up to its value, a bar fills.
  static const Duration count = Duration(milliseconds: 600);

  /// A new medal: the only one that takes its time, as it is rare.
  static const Duration medal = Duration(milliseconds: 2000);

  /// The only effect left with « Réduire les animations ».
  static const Duration fade = Duration(milliseconds: 150);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve leave = Curves.easeIn;

  /// Goes a little too far, then comes back.
  static const Curve bounce = Curves.easeOutBack;

  /// « Réduire les animations » of the phone: Android and iOS each have
  /// their own flag, and [MediaQuery] only knows the one of Android.
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .reduceMotion;
}
