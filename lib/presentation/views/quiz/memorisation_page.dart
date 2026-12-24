import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/memorisation.dart';
import '../../../domain/entities/quiz/quiz_audio_storage.dart';
import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/repositories/quiz/quiz_audio_storage_repository.dart';
import '../../../domain/repositories/quiz/quiz_settings_repository.dart';
import '../../../domain/usecases/quiz/memorisation_usecases.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'memorisation_game_page.dart';
import 'quiz_day_format.dart';
import 'quiz_juz_sheet.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// « Juz 30 », « Al-Mulk », « 3 sourates », « Tout le Coran ».
String memoZoneName(MemoZone zone, Map<int, String> names, QuizTexts texts) {
  final n = {'n': zone.numbers.length};
  final one = zone.numbers.length == 1 ? {'n': zone.numbers.single} : null;
  return switch (zone.kind) {
    MemoZoneKind.surah =>
      one == null
          ? texts.of(QuizTextKeys.memorisationZoneSouratesPlusieurs, n)
          : names[zone.numbers.single] ?? '',
    MemoZoneKind.juz =>
      one == null
          ? texts.of(QuizTextKeys.memorisationZoneJuzPlusieurs, n)
          : texts.of(QuizTextKeys.memorisationZoneJuz, one),
    MemoZoneKind.hizb =>
      one == null
          ? texts.of(QuizTextKeys.memorisationZoneHizbPlusieurs, n)
          : texts.of(QuizTextKeys.memorisationZoneHizb, one),
    MemoZoneKind.quarter =>
      one == null
          ? texts.of(QuizTextKeys.memorisationZoneQuartPlusieurs, n)
          : texts.of(QuizTextKeys.memorisationZoneQuart, one),
    MemoZoneKind.all => texts.of(QuizTextKeys.memorisationZoneTout),
  };
}

/// FunMemoZone: the zone to be tested on, the level and the size.
class MemorisationPage extends StatelessWidget {
  static const String routeName = '/quiz-memorisation';

  const MemorisationPage({super.key, this.services});

  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<
      (
        MemorisationOverview,
        QuizTexts,
        QuizRules,
        QuizAudioStorageRepository?,
        QuizAudioStorageState?,
      )
    >(
      reloadOnReturn: true,
      load: () async {
        final overview = await services.memorisation!.load();
        if (overview == null) {
          throw StateError('Memorisation pack unavailable');
        }
        final storage = await services.memorisation!.storage();
        return (
          overview,
          await services.textsRepository.texts(),
          await services.rules.rules(),
          storage,
          await storage?.state(),
        );
      },
      builder: (context, value, _) => _ZoneView(
        overview: value.$1,
        texts: value.$2,
        rules: value.$3,
        storage: value.$4,
        files: value.$5,
        settings: services.settings,
      ),
    );
  }
}

class _ZoneView extends StatefulWidget {
  const _ZoneView({
    required this.overview,
    required this.texts,
    required this.rules,
    required this.storage,
    required this.files,
    required this.settings,
  });

  final MemorisationOverview overview;
  final QuizTexts texts;
  final QuizRules rules;

  /// The recitation files, null when there are none.
  final QuizAudioStorageRepository? storage;
  final QuizAudioStorageState? files;
  final QuizSettingsRepository settings;

  @override
  State<_ZoneView> createState() => _ZoneViewState();
}

class _ZoneViewState extends State<_ZoneView> {
  late MemoZone _zone;
  late bool _traps;
  late int _count;

  /// What was chosen in each tab, found again on the way back to it.
  final _byKind = <MemoZoneKind, MemoZone>{};

  late MemoZoneSummary _summary;
  late int _possible;

  QuizAudioStorageState? _files;
  Timer? _progress;

  QuizTexts get _texts => widget.texts;
  MemoCatalog get _catalog => widget.overview.catalog;

  @override
  void initState() {
    super.initState();
    _setFiles(widget.files);
    final last = widget.overview.last;
    final counts = widget.rules.memorisationQuestionCounts;
    _traps = last?.traps ?? false;
    _count = last != null && counts.contains(last.requested)
        ? last.requested
        : counts.first;
    _select(last?.zone ?? const MemoZone(MemoZoneKind.juz, [30]));
  }

  @override
  void didUpdateWidget(_ZoneView old) {
    super.didUpdateWidget(old);
    if (!identical(old.files, widget.files)) _setFiles(widget.files);
  }

  @override
  void dispose() {
    _progress?.cancel();
    super.dispose();
  }

  void _setFiles(QuizAudioStorageState? files) {
    _files = files;
    _progress?.cancel();
    final moving =
        files?.juz.any((lot) => lot.pending && !lot.waitingWifi) ?? false;
    _progress = moving
        ? Timer(const Duration(seconds: 2), () => unawaited(_refreshFiles()))
        : null;
  }

  Future<void> _refreshFiles() async {
    final files = await widget.storage?.state();
    if (mounted) setState(() => _setFiles(files));
  }

  /// The juz whose recitation serves the whole zone, or null.
  QuizAudioLot? get _juz {
    final numbers = <int>{};
    for (final verse in _catalog.verses) {
      if (_zone.contains(verse)) numbers.add(verse.juz);
      if (numbers.length > 1) return null;
    }
    return numbers.isEmpty ? null : _files?.juzLot(numbers.single);
  }

  /// FunAudioJuz. True when the game can go on.
  Future<bool> _offerJuz(QuizAudioLot lot, {required bool atStart}) async {
    final files = _files!;
    final settings = await widget.settings.settings();
    if (!mounted) return false;
    if (atStart) {
      if (settings.offeredJuz.contains(lot.juz)) return true;
      await widget.settings.save(
        settings.copyWith(offeredJuz: {...settings.offeredJuz, lot.juz!}),
      );
      if (!mounted) return false;
    }
    final wifiOnly = settings.wifiOnly(widget.rules.audioWifiOnlyByDefault);
    final choice = await showQuizJuzSheet(
      context,
      lot: lot,
      storage: files,
      wifiOnly: wifiOnly,
      texts: _texts,
      atStart: atStart,
    );
    if (choice == QuizJuzChoice.download) {
      await widget.storage!.downloadJuz(lot.juz!, wifiOnly: wifiOnly);
      await _refreshFiles();
    }
    return choice != null;
  }

  void _select(MemoZone zone) {
    _zone = zone;
    _byKind[zone.kind] = zone;
    _summary = _catalog.summary(zone);
    _possible = MemoGenerator(_catalog).playable(zone).length;
  }

  void _toggle(int number) => setState(() {
    final numbers = _zone.numbers.toSet();
    if (!numbers.remove(number)) numbers.add(number);
    _select(MemoZone.of(_zone.kind, numbers));
  });

  bool get _chosen =>
      _zone.kind == MemoZoneKind.all || _zone.numbers.isNotEmpty;

  int get _size => _possible < _count ? _possible : _count;

  String _name(MemoZone zone) =>
      memoZoneName(zone, widget.overview.names, _texts);

  Future<void> _start() async {
    final running = widget.overview.inProgress;
    if (running != null) {
      final fresh = await showQuizSheet<bool>(
        context: context,
        builder: (_) =>
            _RunningSheet(title: _runningText(running), texts: _texts),
      );
      if (fresh == null || !mounted) return;
      if (!fresh) return _resume();
    }
    final juz = _zone.kind == MemoZoneKind.juz ? _juz : null;
    if (juz != null && !juz.complete && !juz.pending && _files!.online) {
      if (!await _offerJuz(juz, atStart: true)) return;
    }
    if (!mounted) return;
    await Navigator.of(context).pushNamed(
      MemorisationGamePage.routeName,
      arguments: MemorisationGameArguments(
        zone: _zone,
        count: _count,
        traps: _traps,
      ),
    );
  }

  Future<void> _resume() => Navigator.of(context).pushNamed(
    MemorisationGamePage.routeName,
    arguments: const MemorisationGameArguments.resume(),
  );

  String _runningText(QuizSession session) =>
      _texts.of(QuizTextKeys.memorisationEnCoursTexte, {
        'zone': _name(MemoGame.of(session).zone),
        'q': session.position + 1,
        'total': session.queue.length,
      });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final running = widget.overview.inProgress;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.ink,
        title: Text(
          _texts.of(QuizTextKeys.memorisationTitre),
          style: QuizTextStyles.poppins(
            size: 20,
            weight: FontWeight.w700,
            color: c.ink,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: QuizLayout.padding(
                context,
                const EdgeInsets.fromLTRB(20, 4, 20, 16),
                safeSides: true,
              ),
              children: [
                if (running != null) ...[
                  _RunningCard(
                    text: _runningText(running),
                    texts: _texts,
                    onTap: _resume,
                  ),
                  const SizedBox(height: 18),
                ],
                _Label(_texts.of(QuizTextKeys.memorisationOu)),
                _tabs(c),
                const SizedBox(height: 10),
                if (_zone.kind != MemoZoneKind.all)
                  _ZoneGrid(
                    key: ValueKey('memo-grid-${_zone.kind.id}'),
                    kind: _zone.kind,
                    selected: _zone.numbers.toSet(),
                    worked: widget.overview.worked(_zone.kind),
                    names: widget.overview.names,
                    label: (n) => _name(MemoZone(_zone.kind, [n])),
                    onTap: _toggle,
                  ),
                const SizedBox(height: 10),
                _summaryCard(c),
                if (_chosen && _files != null) ...[
                  const SizedBox(height: 10),
                  _recitation(c),
                ],
                if (_chosen && _possible < MemoGenerator.smallZone) ...[
                  const SizedBox(height: 10),
                  _smallZone(c),
                ],
                const SizedBox(height: 18),
                _Label(_texts.of(QuizTextKeys.memorisationNiveau)),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _Choice(
                          key: const ValueKey('memo-normal'),
                          title: _texts.of(QuizTextKeys.memorisationNormal),
                          text: _texts.of(QuizTextKeys.memorisationNormalTexte),
                          selected: !_traps,
                          onTap: () => setState(() => _traps = false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Choice(
                          key: const ValueKey('memo-traps'),
                          title: _texts.of(QuizTextKeys.memorisationPieges),
                          text: _texts.of(QuizTextKeys.memorisationPiegesTexte),
                          selected: _traps,
                          onTap: () => setState(() => _traps = true),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _Label(_texts.of(QuizTextKeys.memorisationNombre)),
                Row(
                  children: [
                    for (final (i, count)
                        in widget.rules.memorisationQuestionCounts.indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _Cell(
                          key: ValueKey('memo-count-$count'),
                          text: '$count',
                          selected: _count == count,
                          onTap: () => setState(() => _count = count),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: QuizColumn(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: SizedBox(
                width: double.infinity,
                child: QuizPrimaryButton(
                  key: const ValueKey('memo-start'),
                  label: !_chosen
                      ? _texts.of(QuizTextKeys.memorisationChoisir)
                      : _size == 1
                      ? _texts.of(QuizTextKeys.memorisationCommencerUne, {
                          'zone': _name(_zone),
                        })
                      : _texts.of(QuizTextKeys.memorisationCommencer, {
                          'zone': _name(_zone),
                          'n': _size == 0 ? _count : _size,
                        }),
                  onPressed: _chosen && _possible > 0 ? _start : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabs(QuizColors c) => LayoutBuilder(
    builder: (context, box) => Container(
      decoration: BoxDecoration(
        color: c.haloMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth - 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (kind, key) in [
                (MemoZoneKind.surah, QuizTextKeys.memorisationOngletSourates),
                (MemoZoneKind.juz, QuizTextKeys.memorisationOngletJuz),
                (MemoZoneKind.hizb, QuizTextKeys.memorisationOngletHizb),
                (MemoZoneKind.quarter, QuizTextKeys.memorisationOngletQuart),
                (MemoZoneKind.all, QuizTextKeys.memorisationOngletTout),
              ])
                Semantics(
                  button: true,
                  selected: _zone.kind == kind,
                  child: GestureDetector(
                    key: ValueKey('memo-tab-${kind.id}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(
                      () => _select(_byKind[kind] ?? MemoZone(kind, const [])),
                    ),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: 44,
                        minWidth: 52,
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: _zone.kind == kind ? c.tab : null,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Text(
                        _texts.of(key),
                        style: QuizTextStyles.poppins(
                          size: 13,
                          weight: FontWeight.w700,
                          color: _zone.kind == kind ? c.green : c.inkSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  /// « Juz 30 · 37 sourates · 564 versets », and how it went so far.
  Widget _summaryCard(QuizColors c) {
    final success = widget.overview.success(_zone);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            !_chosen
                ? _texts.of(QuizTextKeys.memorisationChoisir)
                : [
                    _name(_zone),
                    if (_zone.kind != MemoZoneKind.surah)
                      _summary.surahs == 1
                          ? _texts.of(
                              QuizTextKeys.memorisationResumeSouratesUne,
                            )
                          : _texts.of(QuizTextKeys.memorisationResumeSourates, {
                              'n': _summary.surahs,
                            }),
                    _texts.of(QuizTextKeys.memorisationResumeVersets, {
                      'n': _summary.verses,
                    }),
                  ].join(' · '),
            key: const ValueKey('memo-summary'),
            style: QuizTextStyles.poppins(
              size: 14,
              weight: FontWeight.w700,
              color: c.green,
            ),
          ),
          if (_chosen && success.seen > 0)
            Text(
              memoSuccessText(success, _summary.verses, _texts),
              style: QuizTextStyles.poppins(size: 13, color: c.inkSecondary),
            ),
          if (_zone.kind != MemoZoneKind.all &&
              widget.overview.lastAnswers.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: c.progressFill,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _texts.of(QuizTextKeys.memorisationDejaTravaille),
                    style: QuizTextStyles.poppins(
                      size: 12.5,
                      color: c.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Whose recitation, and the juz to download.
  Widget _recitation(QuizColors c) {
    final lot = _juz;
    final canDownload = lot != null && !lot.complete && !lot.pending;
    final n = {'n': lot?.juz ?? 0};
    final line = lot == null
        ? _texts.of(QuizTextKeys.memorisationRecitationEcoute)
        : lot.complete
        ? _texts.of(QuizTextKeys.memorisationRecitationPret, n)
        : lot.waitingWifi
        ? _texts.of(QuizTextKeys.memorisationRecitationAttente, n)
        : lot.pending
        ? _texts.of(QuizTextKeys.memorisationRecitationEnCours, {
            ...n,
            'fait': quizMegabyteNumber(lot.cachedBytes, _texts.language),
            'total': quizMegabytes(_texts, lot.totalBytes),
          })
        : _texts.of(QuizTextKeys.memorisationRecitationATelecharger, {
            ...n,
            'taille': quizMegabytes(_texts, lot.totalBytes - lot.cachedBytes),
          });
    return Semantics(
      button: canDownload,
      child: InkWell(
        key: const ValueKey('memo-recitation'),
        borderRadius: BorderRadius.circular(18),
        onTap: canDownload ? () => _offerJuz(lot, atStart: false) : null,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Icon(Icons.headphones_rounded, color: c.green, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _texts.of(QuizTextKeys.memorisationRecitation, {
                        'recitateur': _texts.of(
                          QuizTextKeys.reglagesRecitateurDefaut,
                        ),
                      }),
                      style: QuizTextStyles.poppins(
                        size: 13.5,
                        weight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                    Text(
                      line,
                      style: QuizTextStyles.poppins(
                        size: 13,
                        color: c.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (canDownload)
                Icon(Icons.download_rounded, color: c.green, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  /// Under 5 questions: a wider zone, never imposed.
  Widget _smallZone(QuizColors c) {
    final wider = MemoGenerator(_catalog).widen(_zone);
    return Container(
      key: const ValueKey('memo-small'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: c.halo,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_possible == 0
                ? _texts.of(QuizTextKeys.memorisationAucune)
                : _possible == 1
                ? _texts.of(QuizTextKeys.memorisationPossiblesUne)
                : _texts.of(QuizTextKeys.memorisationPossibles, {'n': _possible})} '
            '${_texts.of(QuizTextKeys.memorisationElargir)}',
            style: QuizTextStyles.poppins(size: 13.5, color: c.onNotice),
          ),
          for (final zone in wider)
            QuizTextButton(
              key: ValueKey('memo-widen-${zone.kind.id}'),
              label: zone.kind == MemoZoneKind.surah
                  ? _texts.of(QuizTextKeys.memorisationElargirVoisines)
                  : zone.kind == MemoZoneKind.juz && zone.numbers.length == 1
                  ? _texts.of(QuizTextKeys.memorisationElargirJuz, {
                      'n': zone.numbers.single,
                    })
                  : _texts.of(QuizTextKeys.memorisationElargirZone, {
                      'zone': _name(zone),
                    }),
              color: c.green,
              onPressed: () => setState(() => _select(zone)),
            ),
        ],
      ),
    );
  }
}

/// « Réussite aux exercices : 85 % sur 120 versets vus, zone de 564 ».
String memoSuccessText(MemoSuccess success, int verses, QuizTexts texts) =>
    '${texts.of(QuizTextKeys.memorisationBilanReussite, {'p': success.percent})} '
    '${success.seen == 1 ? texts.of(QuizTextKeys.memorisationBilanVusUn, {'total': verses}) : texts.of(QuizTextKeys.memorisationBilanVus, {'vus': success.seen, 'total': verses})}';

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: QuizTextStyles.poppins(
        size: 14,
        color: QuizColors.of(context).inkSecondary,
      ),
    ),
  );
}

/// The numbers of a tab, in a box that scrolls on its own so the level and
/// the size stay near.
class _ZoneGrid extends StatefulWidget {
  const _ZoneGrid({
    super.key,
    required this.kind,
    required this.selected,
    required this.worked,
    required this.names,
    required this.label,
    required this.onTap,
  });

  final MemoZoneKind kind;
  final Set<int> selected;
  final Set<int> worked;
  final Map<int, String> names;
  final String Function(int number) label;
  final ValueChanged<int> onTap;

  @override
  State<_ZoneGrid> createState() => _ZoneGridState();
}

class _ZoneGridState extends State<_ZoneGrid> {
  static const double _gap = 8;
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final surahs = widget.kind == MemoZoneKind.surah;
    return LayoutBuilder(
      builder: (context, box) {
        final columns = surahs
            ? (box.maxWidth / (150 * scale)).floor().clamp(1, 3)
            : (box.maxWidth / (54 * scale.clamp(1, 1.6))).floor().clamp(3, 8);
        final height = (surahs ? 46.0 : 42.0) * scale.clamp(1.0, 2.0);
        final rows = (widget.kind.count / columns).ceil();
        // Half a row more shows that the box scrolls.
        final shown = rows <= 6 ? rows.toDouble() : 5.5;
        if (_scroll == null) {
          final first = widget.selected.isEmpty
              ? 1
              : widget.selected.reduce((a, b) => a < b ? a : b);
          final row = (first - 1) ~/ columns;
          final last = rows * (height + _gap) - shown * (height + _gap);
          _scroll = ScrollController(
            initialScrollOffset: ((row - 2) * (height + _gap)).clamp(
              0,
              last < 0 ? 0 : last,
            ),
          );
        }
        return SizedBox(
          height: shown * (height + _gap) - (rows <= 6 ? _gap : 0),
          child: Scrollbar(
            controller: _scroll,
            child: GridView.builder(
              controller: _scroll,
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisExtent: height,
                mainAxisSpacing: _gap,
                crossAxisSpacing: _gap,
              ),
              itemCount: widget.kind.count,
              itemBuilder: (context, i) {
                final number = i + 1;
                return _Cell(
                  key: ValueKey('memo-${widget.kind.id}-$number'),
                  text: surahs ? '$number. ${widget.names[number]}' : '$number',
                  label: widget.label(number),
                  start: surahs,
                  selected: widget.selected.contains(number),
                  worked: widget.worked.contains(number),
                  onTap: () => widget.onTap(number),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    super.key,
    required this.text,
    required this.selected,
    required this.onTap,
    this.worked = false,
    this.start = false,
    this.label,
  });

  final String text;
  final String? label;
  final bool selected;
  final bool worked;

  /// Aligned to the start: a name, not a number.
  final bool start;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label ?? text,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          alignment: start ? Alignment.centerLeft : Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: start ? 12 : 2),
          decoration: BoxDecoration(
            color: selected
                ? c.greenFill
                : worked
                ? c.progressFill
                : c.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: QuizTextStyles.poppins(
              size: 14,
              weight: FontWeight.w700,
              color: selected ? c.onFill : c.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.title,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: quizChoiceDecoration(c, selected: selected, radius: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: QuizTextStyles.poppins(
                  size: 15,
                  weight: FontWeight.w700,
                  color: selected ? c.green : c.ink,
                ),
              ),
              Text(
                text,
                style: QuizTextStyles.poppins(
                  size: 12.5,
                  color: c.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RunningCard extends StatelessWidget {
  const _RunningCard({
    required this.text,
    required this.texts,
    required this.onTap,
  });

  final String text;
  final QuizTexts texts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: c.greenLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            texts.of(QuizTextKeys.memorisationEnCoursTitre),
            style: QuizTextStyles.poppins(
              size: 15,
              weight: FontWeight.w700,
              color: c.greenInk,
            ),
          ),
          Text(
            text,
            style: QuizTextStyles.poppins(size: 13.5, color: c.inkBody),
          ),
          const SizedBox(height: 10),
          QuizPrimaryButton(
            key: const ValueKey('memo-resume'),
            label: texts.of(QuizTextKeys.memorisationReprendre),
            icon: Icons.play_arrow_rounded,
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}

/// A new game while another waits. Pops true for the new one, false to
/// resume.
class _RunningSheet extends StatelessWidget {
  const _RunningSheet({required this.title, required this.texts});

  final String title;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          texts.of(QuizTextKeys.memorisationEnCoursTitre),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 21,
            weight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 15,
            weight: FontWeight.w600,
            color: c.green,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          texts.of(QuizTextKeys.memorisationNouvelleTexte),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(size: 14, color: c.inkSecondary),
        ),
        const SizedBox(height: 16),
        QuizPrimaryButton(
          key: const ValueKey('memo-sheet-resume'),
          label: texts.of(QuizTextKeys.memorisationRetour),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        QuizTextButton(
          key: const ValueKey('memo-sheet-new'),
          label: texts.of(QuizTextKeys.memorisationNouvelle),
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
