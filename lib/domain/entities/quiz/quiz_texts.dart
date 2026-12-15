import 'dart:developer';

import 'package:flutter/foundation.dart';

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
    final template = _sections[section]?[key];
    if (template == null) {
      _reportInDebug('missing text $section.$key');
      return '$section.$key';
    }
    return formatQuizText(
      template,
      variables,
      onMissing: (name) =>
          _reportInDebug('missing variable {$name} in $section.$key'),
    );
  }

  static void _reportInDebug(String message) {
    if (kDebugMode) log('QuizTexts: $message');
  }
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
