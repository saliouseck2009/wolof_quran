import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:wolof_quran/core/services/reminder_audio.dart';
import 'package:wolof_quran/core/services/tafsir_verse_player.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/reminders/reminder_card.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_rules_repository.dart';
import 'package:wolof_quran/domain/repositories/reminder_repository.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/views/reminders/reminder_services.dart';

class FakeReminderRepository implements ReminderRepository {
  FakeReminderRepository({
    this.reminders = const [],
    this.invocations = const [],
    Set<String>? kept,
  }) : kept = kept ?? {};

  final List<ReminderCard> reminders;
  final List<ReminderCard> invocations;
  final Set<String> kept;
  final viewed = <String, ReminderKind>{};
  final keptKinds = <String, ReminderKind>{};

  @override
  Future<ReminderCard?> dailyReminder({
    required String localDate,
    required String locale,
  }) async => reminders.isEmpty ? null : reminders.first;

  @override
  Future<List<ReminderCard>> feed({
    required String localDate,
    required String locale,
    required ReminderKind kind,
  }) async => kind == ReminderKind.invocation ? invocations : reminders;

  @override
  Future<List<ReminderCard>> favorites({required String locale}) async => [
    for (final card in [...invocations, ...reminders])
      if (kept.contains(card.id)) card,
  ];

  @override
  Future<bool> isKept(String id) async => kept.contains(id);

  @override
  Future<void> markViewed(
    String id,
    DateTime at, {
    ReminderKind kind = ReminderKind.reminder,
  }) async => viewed[id] = kind;

  @override
  Future<void> setKept(
    String id,
    DateTime? at, {
    ReminderKind kind = ReminderKind.reminder,
  }) async {
    keptKinds[id] = kind;
    at == null ? kept.remove(id) : kept.add(id);
  }
}

class FakeReminderRules implements QuizRulesRepository {
  FakeReminderRules({this.invocations = true, this.languages = const ['fr']});

  final bool invocations;
  final List<String> languages;

  @override
  Future<QuizRules> rules() async => QuizRules(
    reviewStepsDays: const [1],
    errorReturnStep: 1,
    hintKeepsStep: true,
    stars: const {},
    games: {
      'rappels': QuizGameRule(active: true, languages: languages),
      'invocations': QuizGameRule(active: invocations),
    },
    activeWaves: const {1},
  );
}

class FakeReminderAudio implements ReminderAudio {
  FakeReminderAudio({this.recitationOk = true, this.tafsirDownloaded = true});

  bool recitationOk;
  bool tafsirDownloaded;
  final recitations = <String>[];
  var stops = 0;
  final _playing = ValueNotifier<String?>(null);

  @override
  ValueListenable<String?> get playing => _playing;

  @override
  final ValueNotifier<double> heard = ValueNotifier(0);

  @override
  Future<bool> playRecitation(String key, int surah, int start, int end) async {
    recitations.add('$surah:$start-$end');
    if (!recitationOk) return false;
    _playing.value = 'recitation:$key';
    return true;
  }

  @override
  Future<TafsirVerseFile?> tafsirFile(int surah, int ayah) async =>
      tafsirDownloaded
      ? (path: '/t/$surah-$ayah.mp3', duration: const Duration(seconds: 64))
      : null;

  @override
  Future<bool> playTafsir(int surah, int ayah) async => tafsirDownloaded;

  @override
  Future<void> stop() async {
    stops++;
    _playing.value = null;
  }
}

ReminderServices fakeReminderServices({
  FakeReminderRepository? repository,
  FakeReminderRules? rules,
  FakeReminderAudio? audio,
  Future<bool> Function(BuildContext, int, Set<int>)? offerTafsirDownload,
}) => ReminderServices(
  repository: repository ?? FakeReminderRepository(),
  rules: rules ?? FakeReminderRules(),
  audio: audio ?? FakeReminderAudio(),
  today: () => '2026-12-19',
  offerTafsirDownload: offerTafsirDownload ?? (_, _, _) async => false,
);

/// The app around a reminder screen, in [locale], optionally narrow and
/// with large text.
Widget reminderApp(Widget home, {String locale = 'fr', double textScale = 1}) =>
    MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    );

const reminder945 = ReminderCard(
  id: 'r-094-005',
  kind: ReminderKind.reminder,
  surah: 94,
  startAyah: 5,
  endAyah: 6,
  theme: 'esperance_et_reconfort',
  type: 'espérance',
  title: 'La facilité avec la difficulté',
  arabic: 'فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا ﴿٥﴾ إِنَّ مَعَ ٱلْعُسْرِ يُسْرًا ﴿٦﴾',
  translation: 'A côté de la difficulté est, certes, une facilité !',
);

const reminder2152 = ReminderCard(
  id: 'r-002-152',
  kind: ReminderKind.reminder,
  surah: 2,
  startAyah: 152,
  endAyah: 152,
  theme: 'gratitude',
  title: 'Souvenez-vous de Moi',
  arabic: 'فَٱذْكُرُونِىٓ أَذْكُرْكُمْ',
  translation: 'Souvenez-vous de Moi donc, Je Me souviendrai de vous.',
);

const invocation723 = ReminderCard(
  id: 'd-007-023',
  kind: ReminderKind.invocation,
  surah: 7,
  startAyah: 23,
  endAyah: 23,
  theme: 'pardon_et_misericorde',
  title: 'Reconnaître sa faute',
  arabic: 'رَبَّنَا ظَلَمْنَآ أَنفُسَنَا',
  translation: 'Ô notre Seigneur ! Nous avons fait du tort à nous-mêmes.',
  who: 'Adam et son épouse',
  fullArabic: 'قَالَا رَبَّنَا ظَلَمْنَآ أَنفُسَنَا',
  fullTranslation: 'Tous deux dirent : « Ô notre Seigneur ! »',
  otherReferences: ['23:39'],
);

const invocation2286 = ReminderCard(
  id: 'd-002-286',
  kind: ReminderKind.invocation,
  surah: 2,
  startAyah: 286,
  endAyah: 286,
  theme: 'pardon_et_misericorde',
  title: 'Ne nous charge pas',
  arabic: 'رَبَّنَا لَا تُؤَاخِذْنَآ',
  translation: 'Seigneur, ne nous châtie pas.',
  who: 'les croyants',
  fullArabic: 'رَبَّنَا لَا تُؤَاخِذْنَآ',
  fullTranslation: 'Seigneur, ne nous châtie pas.',
);

/// The longest reminder of the real content (most Arabic words), in
/// French.
ReminderCard longestReminder() {
  final rows =
      (jsonDecode(File('docs/quiz/rappels/rappels_v2.json').readAsStringSync())
              as List)
          .cast<Map<String, dynamic>>();
  rows.sort(
    (a, b) =>
        (b['nb_mots_arabes'] as int).compareTo(a['nb_mots_arabes'] as int),
  );
  final row = rows.first;
  return ReminderCard(
    id: row['id'] as String,
    kind: ReminderKind.reminder,
    surah: row['sourate'] as int,
    startAyah: row['verset_debut'] as int,
    endAyah: row['verset_fin'] as int,
    theme: row['theme'] as String,
    title: row['titre'] as String,
    arabic: row['ar'] as String,
    translation: row['fr'] as String,
  );
}
