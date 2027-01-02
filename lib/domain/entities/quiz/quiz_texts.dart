import 'dart:developer';

import 'package:flutter/foundation.dart';

import 'quiz_text_keys.dart';

export 'quiz_text_keys.dart';

/// Interface texts of the quiz, from the `textes` pack, by section and key
/// (`question.bravo`). Variables are written `{name}`.
class QuizTexts {
  final Map<String, Map<String, String>> _sections;

  /// The language of the texts, for the dates and numbers put in them.
  final String language;

  const QuizTexts(this._sections, {this.language = 'fr'});

  /// Whether [n] goes with a singular: « 0 duel gagné » in French, but
  /// « 0 duels won » in English.
  bool isSingular(int n) => language == 'en' ? n == 1 : n < 2;

  static const QuizTexts empty = QuizTexts({});

  bool has(String section, String key) =>
      _sections[section]?.containsKey(key) ?? false;

  /// The text of [section].[key] with its variables replaced. A missing
  /// key returns `section.key` (visible on screen) and is logged in debug.
  String get(
    String section,
    String key, [
    Map<String, Object> variables = const {},
  ]) {
    final raw = _sections[section]?[key];
    if (raw == null) {
      _reportInDebug('missing text $section.$key');
      return '$section.$key';
    }
    final template = agreeWithName(raw, variables, language);
    return formatQuizText(
      template,
      variables,
      onMissing: (name) =>
          _reportInDebug('missing variable {$name} in $section.$key'),
    );
  }

  /// The text of [textKey], declared in `QuizTextKeys`. In debug, passing
  /// other variables than the declared ones is reported.
  String of(QuizTextKey textKey, [Map<String, Object> variables = const {}]) {
    assert(() {
      final passed = variables.keys.toSet();
      if (passed.length != textKey.variables.length ||
          !passed.containsAll(textKey.variables)) {
        _reportInDebug(
          'variables $passed passed to $textKey, '
          'which declares ${textKey.variables}',
        );
      }
      return true;
    }());
    return get(textKey.section, textKey.key, variables);
  }

  static void _reportInDebug(String message) {
    if (kDebugMode) log('QuizTexts: $message');
  }
}

/// The words before a name follow it, which a template cannot know.
///
/// - French: « de {prophete} » becomes « d’{prophete} » before a vowel
///   (« Récit d’Adam »), and « des », « avec les » or « sur les » before
///   « Gens de la caverne ».
/// - English: "of {prophete}" becomes "of the {prophete}" before "People of
///   the Cave".
///
/// Only a word followed directly by a variable is touched.
String agreeWithName(
  String template,
  Map<String, Object> variables,
  String language,
) {
  if (language == 'en') {
    return template.replaceAllMapped(
      RegExp(r'\b(of|on|with) \{(\w+)\}'),
      (match) => '${variables[match.group(2)!] ?? ''}'.startsWith('People ')
          ? '${match.group(1)} the {${match.group(2)}}'
          : match.group(0)!,
    );
  }
  final plural = template.replaceAllMapped(
    RegExp(r'\b(de|avec|sur) \{(\w+)\}'),
    (match) {
      if (!'${variables[match.group(2)!] ?? ''}'.startsWith('Gens ')) {
        return match.group(0)!;
      }
      final before = match.group(1)!;
      return '${before == 'de' ? 'des' : '$before les'} {${match.group(2)}}';
    },
  );
  return _elideBeforeVowel(plural, variables);
}

String _elideBeforeVowel(String template, Map<String, Object> variables) {
  return template.replaceAllMapped(RegExp(r'\b([dD])e \{(\w+)\}'), (match) {
    final value = '${variables[match.group(2)!] ?? ''}';
    final startsWithVowel = RegExp(
      r'^[AEIOUÂÀÉÈÊÎÔÛaeiouâàéèêîôû]',
    ).hasMatch(value);
    return startsWithVowel
        ? '${match.group(1)}’{${match.group(2)}}'
        : match.group(0)!;
  });
}

/// Replaces each `{name}` of [template] by `variables[name]`. A variable
/// without value stays as written and is passed to [onMissing].
String formatQuizText(
  String template,
  Map<String, Object> variables, {
  void Function(String name)? onMissing,
}) {
  return template.replaceAllMapped(RegExp(r'\{(\w+)\}'), (match) {
    final name = match.group(1)!;
    final value = variables[name];
    if (value == null) {
      onMissing?.call(name);
      return match.group(0)!;
    }
    return '$value';
  });
}
