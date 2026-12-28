import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/config/theme/readable_inks.dart';
import '../../../core/layout/adaptive_list.dart';
import '../../../core/layout/content_constraint.dart';
import '../../../domain/entities/reciter.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../blocs/reciter_chapters_bloc.dart';
import '../../cubits/audio_availability_cubit.dart';
import '../../cubits/audio_download_queue_cubit.dart';
import '../../cubits/quran_settings_cubit.dart';
import '../../utils/audio_error_formatter.dart';
import '../snackbar.dart';
import 'chapter_card.dart';
import 'reciter_chapters_summary.dart';
import '../app_loader.dart';

class ReciterChaptersContent extends StatelessWidget {
  final Reciter reciter;
  final Color accentGreen;
  final Color darkSurfaceHigh;
  final Color darkSurface;

  const ReciterChaptersContent({
    super.key,
    required this.reciter,
    required this.accentGreen,
    required this.darkSurfaceHigh,
    required this.darkSurface,
  });

  String _getSurahDisplayName(int surahNumber, quran.Translation? translation) {
    final arabicName = quran.getSurahNameArabic(surahNumber);
    if (translation != null) {
      final translatedName = QuranSettingsCubit.getSurahNameInTranslation(
        surahNumber,
        translation,
      );
      return '$arabicName - $translatedName';
    }
    return '$arabicName - ${quran.getSurahNameEnglish(surahNumber)}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localizations = AppLocalizations.of(context)!;

    return BlocBuilder<ReciterChaptersBloc, ReciterChaptersState>(
      builder: (context, state) {
        final textTheme = Theme.of(context).textTheme;
        if (state is ReciterChaptersLoading) {
          return SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: Center(
              child: AppLoader(color: Theme.of(context).colorScheme.primaryInk),
            ),
          );
        }

        if (state is ReciterChaptersError) {
          return SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Theme.of(context).colorScheme.errorInk,
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    formatAudioError(state.message, localizations),
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        if (state is ReciterChaptersLoaded) {
          final translation = context
              .read<QuranSettingsCubit>()
              .currentTranslation;

          final withWolof = context
              .watch<QuranSettingsCubit>()
              .state
              .downloadsWolofOf(reciter.id);

          return MultiBlocListener(
            listeners: [
              BlocListener<AudioDownloadQueueCubit, AudioDownloadQueueState>(
                listenWhen: (previous, current) =>
                    previous.taskCountForReciter(
                      reciter.id,
                      withWolof: withWolof,
                    ) !=
                    current.taskCountForReciter(
                      reciter.id,
                      withWolof: withWolof,
                    ),
                listener: (context, _) {
                  context.read<ReciterChaptersBloc>().add(
                    RefreshDownloadedSurahs(reciter.id),
                  );
                },
              ),
              BlocListener<AudioDownloadQueueCubit, AudioDownloadQueueState>(
                listenWhen: (previous, current) =>
                    previous.completionVersion != current.completionVersion,
                listener: (context, queueState) {
                  final task = queueState.completedSurahOf(
                    reciter.id,
                    withWolof: withWolof,
                  );
                  if (task == null) return;
                  CustomSnackbar.showSnackbar(
                    context,
                    localizations.downloadedSuccessfully(
                      _getSurahDisplayName(task.surahNumber, translation),
                    ),
                    duration: 2,
                  );
                },
              ),
              BlocListener<AudioDownloadQueueCubit, AudioDownloadQueueState>(
                listenWhen: (previous, current) =>
                    previous.failureVersion != current.failureVersion,
                listener: (context, queueState) {
                  // Heard in Arabic only, a surah does not need its Wolof.
                  final task = queueState.failedSurahOf(
                    reciter.id,
                    withWolof: context
                        .read<QuranSettingsCubit>()
                        .state
                        .needsWolofOf(reciter.id),
                  );
                  if (task == null) return;
                  final formattedError = formatAudioError(
                    task.error ?? localizations.downloadFailed,
                    localizations,
                  );
                  CustomSnackbar.showSnackbar(
                    context,
                    localizations.downloadFailedWithError(formattedError),
                    duration: 4,
                  );
                },
              ),
            ],
            child: BlocBuilder<AudioAvailabilityCubit, AudioAvailabilityState>(
              builder: (context, availabilityState) {
                final snapshot = availabilityState.snapshotForReciter(
                  reciter.id,
                );
                final remoteAvailableSet = snapshot?.availableSurahs.toSet();
                final hasAvailabilityData = snapshot != null;

                return _buildChaptersList(
                  context,
                  isDark,
                  state,
                  translation,
                  localizations,
                  remoteAvailableSet,
                  hasAvailabilityData,
                );
              },
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildChaptersList(
    BuildContext context,
    bool isDark,
    ReciterChaptersLoaded state,
    quran.Translation? translation,
    AppLocalizations localizations,
    Set<int>? remoteAvailableSet,
    bool hasAvailabilityData,
  ) {
    return Column(
      children: [
        // Lines up with the list below, which is capped and centred.
        LayoutBuilder(
          builder: (context, constraints) => Padding(
            padding: EdgeInsets.symmetric(
              horizontal:
                  contentSidePadding(constraints.maxWidth, margin: 16) - 16,
            ),
            child: ReciterChaptersSummary(
              downloadedCount: state.downloadedSurahNumbers.length,
              accentColor: accentGreen,
              isDark: isDark,
            ),
          ),
        ),
        AdaptiveListView(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 48),
          maxColumns: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 114,
          itemBuilder: (context, index) {
            final surahNumber = index + 1;
            final isDownloaded = state.isSurahDownloaded(surahNumber);
            final isAvailableRemotely =
                !reciter.isClosed &&
                (!hasAvailabilityData ||
                    (remoteAvailableSet?.contains(surahNumber) ?? false));

            return ChapterCard(
              reciter: reciter,
              surahNumber: surahNumber,
              translation: translation,
              isDownloaded: isDownloaded,
              isAvailableRemotely: isAvailableRemotely,
              getSurahDisplayName: (number) =>
                  _getSurahDisplayName(number, translation),
              localizations: localizations,
              onDownloadComplete: () {
                context.read<ReciterChaptersBloc>().add(
                  RefreshDownloadedSurahs(reciter.id),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
