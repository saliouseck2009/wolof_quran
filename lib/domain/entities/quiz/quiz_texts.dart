import 'dart:developer';

import 'package:flutter/foundation.dart';

import 'quiz_text_keys.dart';

export 'quiz_text_keys.dart';

/// Interface texts of the quiz, from the `textes` pack, by section and key
/// (`question.bravo`). Variables are written `{name}`.
class QuizTexts {
  final Map<String, Map<String, String>> _sections;

  const QuizTexts(this._sections);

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
    final template = elideBeforeVowel(raw, variables);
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

/// French elision before a name that starts with a vowel: « de {prophete} »
/// becomes « d’{prophete} » when the name is Adam, Ibrahim, Ayyub… (« Récit
/// d’Adam », never « Récit de Adam »). Only « de » followed directly by a
/// variable is touched.
String elideBeforeVowel(String template, Map<String, Object> variables) {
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
