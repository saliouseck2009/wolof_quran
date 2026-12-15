import 'package:equatable/equatable.dart';

/// The three outcomes of an answer.
enum AnswerOutcome {
  /// Right, without any help.
  alone('alone'),

  /// Right after « Retirer une réponse » or « Voir le verset ».
  withHelp('with_help'),

  wrong('wrong');

  /// Name in the database.
  final String storageName;

  const AnswerOutcome(this.storageName);

  static AnswerOutcome fromStorage(String name) =>
      values.firstWhere((outcome) => outcome.storageName == name);

  /// The outcome of an answer, given whether it is right and the helps
  /// used on the question.
  static AnswerOutcome of({required bool correct, required HelpUsage help}) {
    if (!correct) return wrong;
    return help.any ? withHelp : alone;
  }

  bool get isCorrect => this != wrong;
}

/// Helps used on the question being answered. Saved in the game as soon
/// as they are used, so a resume does not forget them.
class HelpUsage extends Equatable {
  /// Index, in the displayed order, of the wrong answer removed.
  final int? removedChoice;

  final bool verseShown;

  const HelpUsage({this.removedChoice, this.verseShown = false});

  static const HelpUsage none = HelpUsage();

  bool get any => removedChoice != null || verseShown;

  HelpUsage withRemovedChoice(int index) =>
      HelpUsage(removedChoice: index, verseShown: verseShown);

  HelpUsage withVerseShown() =>
      HelpUsage(removedChoice: removedChoice, verseShown: true);

  Map<String, Object?> toJson() => {
    'removed_choice': removedChoice,
    'verse_shown': verseShown,
  };

  factory HelpUsage.fromJson(Map<String, dynamic>? json) => json == null
      ? none
      : HelpUsage(
          removedChoice: json['removed_choice'] as int?,
          verseShown: json['verse_shown'] == true,
        );

  @override
  List<Object?> get props => [removedChoice, verseShown];
}
