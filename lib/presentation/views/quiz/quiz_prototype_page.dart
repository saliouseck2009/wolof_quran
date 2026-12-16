import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flutter/foundation.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../domain/usecases/quiz/prepare_quiz_content_usecase.dart';
import '../../../service_locator.dart';
import '../../cubits/quiz/quiz_prototype_cubit.dart';
import 'quiz_services.dart';
import 'daily_question_page.dart';
import 'quick_round_page.dart';
import 'recit_page.dart';
import 'recits_page.dart';
import 'revision_page.dart';

/// Developer page of the quiz prototype, reached with
/// `--dart-define=QUIZ_PROTOTYPE=true`. Not a design screen: its texts are
/// debug labels, not read from the `textes` pack (which may not be
/// installed yet when this page reports an error).
class QuizPrototypePage extends StatelessWidget {
  static const String routeName = '/quiz-prototype';

  /// Injected in tests; defaults to the registered use case.
  final PrepareQuizContentUseCase? prepareContent;

  /// Injected in tests; defaults to the registered services when any.
  final QuizServices? services;

  const QuizPrototypePage({super.key, this.prepareContent, this.services});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => QuizPrototypeCubit(
        prepareContent ?? locator<PrepareQuizContentUseCase>(),
      )..load(),
      child: _QuizPrototypeView(
        services:
            services ??
            (locator.isRegistered<QuizServices>()
                ? locator<QuizServices>()
                : null),
      ),
    );
  }
}

class _QuizPrototypeView extends StatelessWidget {
  final QuizServices? services;

  const _QuizPrototypeView({required this.services});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz (prototype)')),
      body: BlocBuilder<QuizPrototypeCubit, QuizPrototypeState>(
        builder: (context, state) {
          final readiness = state.readiness;
          if (state.isLoading || readiness == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: () => context.read<QuizPrototypeCubit>().load(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _ContentCard(readiness: readiness),
                const SizedBox(height: 16),
                if (readiness.summary != null && services != null) ...[
                  _ProgressCard(services: services!),
                  const SizedBox(height: 16),
                ],
                FilledButton.icon(
                  onPressed: () =>
                      context.read<QuizPrototypeCubit>().load(force: true),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Check for an update'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ContentCard extends StatelessWidget {
  final QuizContentReadiness readiness;

  const _ContentCard({required this.readiness});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = readiness.summary;
    final error = readiness.updateError;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quiz content', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (summary == null)
              const Text('No content installed.')
            else ...[
              _Row(label: 'Content version', value: summary.contentVersion),
              _Row(label: 'Stories', value: '${summary.recitCount}'),
              _Row(label: 'Rounds', value: '${summary.mancheCount}'),
              _Row(
                label: 'Questions',
                value:
                    '${summary.questionCount} '
                    '(${summary.usableQuestionCount} usable)',
              ),
              _Row(
                label: 'Source',
                value: readiness.installedNewVersion
                    ? 'downloaded now'
                    : error == null
                    ? 'installed, up to date'
                    : 'installed (offline copy)',
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                'Update failed: $error',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;

  const _Row({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Entries of the prototype: the story of Musa, the revision, and in debug
/// a clock shift and a reset to try the revision by hand.
class _ProgressCard extends StatefulWidget {
  final QuizServices services;

  const _ProgressCard({required this.services});

  @override
  State<_ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends State<_ProgressCard> {
  late Future<int> _due = _countDue();

  Future<int> _countDue() async => (await widget.services.progress.dueCards(
    widget.services.clock.today(),
  )).length;

  void _refresh() {
    setState(() {
      _due = _countDue();
    });
  }

  Future<void> _open(String routeName, Object? arguments) async {
    await Navigator.of(context).pushNamed(routeName, arguments: arguments);
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clock = widget.services.clock;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Progression', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Jour du quiz : ${clock.today()}'
              '${clock.debugDays == 0 ? '' : ' (+${clock.debugDays} j)'}',
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const ValueKey('open-musa'),
              onPressed: () =>
                  _open(RecitPage.routeName, const RecitArguments('musa')),
              child: const Text('Récit de Musa'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const ValueKey('open-daily'),
              onPressed: () => _open(DailyQuestionPage.routeName, null),
              child: const Text('Question du jour'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const ValueKey('open-recits'),
              onPressed: () => _open(RecitsPage.routeName, null),
              child: const Text('Récits du Coran'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const ValueKey('open-quick-round'),
              onPressed: () => _open(QuickRoundPage.routeName, null),
              child: const Text('Manche rapide'),
            ),
            const SizedBox(height: 8),
            FutureBuilder<int>(
              future: _due,
              builder: (context, snapshot) => OutlinedButton(
                key: const ValueKey('open-revision'),
                onPressed: () => _open(RevisionPage.routeName, null),
                child: Text('Révision (${snapshot.data ?? '…'} à revoir)'),
              ),
            ),
            if (kDebugMode) ...[
              const Divider(height: 24),
              OutlinedButton(
                key: const ValueKey('debug-next-day'),
                onPressed: () {
                  clock.advanceDebugDays();
                  _refresh();
                },
                child: const Text("Avancer d'un jour"),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const ValueKey('debug-clear'),
                onPressed: () async {
                  await widget.services.progress.clear();
                  clock.resetDebugDays();
                  _refresh();
                },
                child: const Text('Effacer la progression du quiz'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
