import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/quiz/prepare_quiz_content_usecase.dart';
import '../../../service_locator.dart';
import '../../cubits/quiz/quiz_prototype_cubit.dart';

/// Developer page of the quiz prototype, reached with
/// `--dart-define=QUIZ_PROTOTYPE=true`. Not a design screen: its texts are
/// debug labels, not read from the `textes` pack (which may not be
/// installed yet when this page reports an error).
class QuizPrototypePage extends StatelessWidget {
  static const String routeName = '/quiz-prototype';

  /// Injected in tests; defaults to the registered use case.
  final PrepareQuizContentUseCase? prepareContent;

  const QuizPrototypePage({super.key, this.prepareContent});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => QuizPrototypeCubit(
        prepareContent ?? locator<PrepareQuizContentUseCase>(),
      )..load(),
      child: const _QuizPrototypeView(),
    );
  }
}

class _QuizPrototypeView extends StatelessWidget {
  const _QuizPrototypeView();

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
                FilledButton.icon(
                  onPressed: () => context.read<QuizPrototypeCubit>().load(),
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
