import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_features.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';

QuizRules _rules(
  Map<String, QuizGameRule> games, {
  Set<int> waves = const {1},
}) => QuizRules(
  reviewStepsDays: QuizRules.defaults.reviewStepsDays,
  errorReturnStep: QuizRules.defaults.errorReturnStep,
  hintKeepsStep: QuizRules.defaults.hintKeepsStep,
  stars: QuizRules.defaults.stars,
  games: games,
  activeWaves: waves,
);

void main() {
  group('QuizFeatures', () {
    test('default rules show the four games of the 1.5.0', () {
      expect(const QuizFeatures(QuizRules.defaults).available, {
        QuizFeature.dailyQuestion,
        QuizFeature.recits,
        QuizFeature.quickRound,
        QuizFeature.revision,
      });
    });

    test('Devine follows the wave; After Listening follows its own', () {
      final features = QuizFeatures(
        _rules(
          {
            'devine': const QuizGameRule(active: true, wave: 2),
            'apres_ecoute': const QuizGameRule(active: true, wave: 1),
            'recits': const QuizGameRule(active: true, wave: 1),
          },
          waves: {1, 2},
        ),
      );
      expect(features.isAvailable(QuizFeature.guessSurah), isTrue);
      expect(features.isAvailable(QuizFeature.afterListening), isTrue);
      expect(features.isAvailable(QuizFeature.recits), isTrue);
    });

    test('a capability needs the rules to switch it on in an open wave', () {
      final features = QuizFeatures(
        _rules({
          'recits': const QuizGameRule(active: false, wave: 1),
          'revision': const QuizGameRule(active: true, wave: 2),
          'question_du_jour': const QuizGameRule(active: true, wave: 1),
        }),
      );
      expect(features.available, {QuizFeature.dailyQuestion});
    });

    test('a future capability shows once the rules switch it on', () {
      final features = QuizFeatures(
        _rules(
          {'devine': const QuizGameRule(active: true, wave: 2)},
          waves: {1, 2},
        ),
        capabilities: {QuizFeature.guessSurah},
      );
      expect(features.isAvailable(QuizFeature.guessSurah), isTrue);
    });

    test('packs to install include Epreuve, Devine and audio', () {
      expect(QuizFeatures.requiredPackIds(), [
        'regles',
        'textes',
        'recits',
        'epreuve',
        'devine',
        'audio',
        'sourates',
        'memorisation',
        'rappels',
        'invocations',
      ]);
      expect(
        QuizFeatures.requiredPackIds(
          capabilities: {QuizFeature.recits, QuizFeature.guessSurah},
        ),
        ['regles', 'textes', 'recits', 'devine', 'audio'],
      );
    });

    test('every feature has its game in the regles source', () {
      final source =
          jsonDecode(File('docs/quiz/config/regles.json').readAsStringSync())
              as Map<String, dynamic>;
      final games = (source['jeux'] as Map<String, dynamic>).keys.toSet();
      for (final feature in QuizFeature.values) {
        expect(games, contains(feature.rulesId), reason: '$feature');
      }
    });
  });
}
