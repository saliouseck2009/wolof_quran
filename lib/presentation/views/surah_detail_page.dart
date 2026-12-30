import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wolof_quran/domain/repositories/bookmark_repository.dart';

import '../../core/config/theme/readable_inks.dart';
import '../../data/repositories/surah_place_repository.dart';
import '../../domain/entities/surah_place.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cubits/bookmark_cubit.dart';
import '../cubits/surah_detail_cubit.dart';
import '../cubits/surah_mini_player_cubit.dart';
import '../widgets/audio/global_mini_player_shell.dart';
import '../widgets/surah_detail/surah_detail_content.dart';
import '../widgets/surah_detail/verse_follow.dart';
import '../widgets/surah_detail/verse_follow_button.dart';
import '../../service_locator.dart';
import '../widgets/app_loader.dart';
import '../widgets/snackbar.dart';

class SurahDetailPage extends StatelessWidget {
  static const String routeName = "/surah-detail";
  final int surahNumber;
  final int? initialAyahNumber;

  /// Opened from the list of surahs, which is the page under it: the place
  /// where the reading stops is kept for the next time.
  final bool fromSurahList;

  /// Opened where the reading had stopped: a message says so.
  final bool resumed;

  const SurahDetailPage({
    super.key,
    required this.surahNumber,
    this.initialAyahNumber,
    this.fromSurahList = false,
    this.resumed = false,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => SurahDetailCubit()..loadSurah(surahNumber),
        ),
        BlocProvider(
          create: (context) =>
              BookmarkCubit(locator<BookmarkRepository>())..loadBookmarks(),
        ),
      ],
      child: SurahDetailView(
        surahNumber: surahNumber,
        initialAyahNumber: initialAyahNumber,
        fromSurahList: fromSurahList,
        resumed: resumed,
      ),
    );
  }
}

class SurahDetailView extends StatefulWidget {
  final int surahNumber;
  final int? initialAyahNumber;
  final bool fromSurahList;
  final bool resumed;

  const SurahDetailView({
    super.key,
    required this.surahNumber,
    this.initialAyahNumber,
    this.fromSurahList = false,
    this.resumed = false,
  });

  @override
  State<SurahDetailView> createState() => _SurahDetailViewState();
}

class _SurahDetailViewState extends State<SurahDetailView> {
  /// A surah closed before this was opened by mistake, or for a look: the
  /// place kept before stays.
  static const Duration _readingStarts = Duration(seconds: 10);

  final SurahPlaceRepository _places = SurahPlaceRepository();
  Timer? _opening;
  bool _isReading = false;

  /// Where the surah opens, then the verse on screen: it comes back there
  /// when it is loaded again, with another translation. Null at its start.
  int? _ayah;
  SurahPlace? _place;
  bool _atEnd = false;

  /// Kept here: the content is built anew when the surah is loaded again.
  late final VerseFollow _follow;

  @override
  void initState() {
    super.initState();
    final player = context.read<SurahMiniPlayerCubit?>();
    // Nobody asked for a verse: the one being heard comes first.
    final isPlayed = VerseFollow.isPlayed(widget.surahNumber, player);
    final opensOnHeard =
        isPlayed && (widget.resumed || widget.initialAyahNumber == null);
    _follow = VerseFollow(
      surah: widget.surahNumber,
      player: player,
      isOn: opensOnHeard,
      isStopped: isPlayed && !opensOnHeard,
      onHeardToEnd: () {
        _atEnd = true;
        _keepPlace();
      },
    );
    if (!opensOnHeard) _ayah = widget.initialAyahNumber;
    if (widget.fromSurahList) _waitForReading();
    if (widget.resumed && !opensOnHeard) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        CustomSnackbar.showSnackbar(
          context,
          AppLocalizations.of(
            context,
          )!.resumedAtVerse(widget.initialAyahNumber ?? 1),
          duration: 3,
        );
      });
    }
  }

  @override
  void dispose() {
    _opening?.cancel();
    _follow.dispose();
    super.dispose();
  }

  void _waitForReading() {
    _opening = Timer(_readingStarts, () {
      // Another page over it, or the app put away: not read yet.
      if (!_isOnScreen) return _waitForReading();
      _isReading = true;
      _keepPlace();
    });
  }

  bool get _isOnScreen =>
      (ModalRoute.of(context)?.isCurrent ?? true) &&
      switch (WidgetsBinding.instance.lifecycleState) {
        null || AppLifecycleState.resumed => true,
        _ => false,
      };

  void _onAyahSettled(int ayah, {required bool atEnd}) {
    _ayah = ayah == 1 ? null : ayah;
    _place = SurahPlace(widget.surahNumber, ayah);
    _atEnd = atEnd;
    _keepPlace();
  }

  void _keepPlace() {
    final place = _place;
    if (!_isReading || place == null) return;
    _atEnd ? _places.clear() : _places.save(place);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GlobalMiniPlayerShell(
      beside: VerseFollowButton(follow: _follow),
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        body: BlocBuilder<SurahDetailCubit, SurahDetailState>(
          builder: (context, state) {
            if (state is SurahDetailLoading) {
              return const SurahDetailLoadingWidget();
            }

            if (state is SurahDetailError) {
              return SurahDetailErrorWidget(
                message: state.message,
                onRetry: () => context.read<SurahDetailCubit>().loadSurah(
                  widget.surahNumber,
                ),
              );
            }

            if (state is! SurahDetailLoaded) {
              return const SizedBox.shrink();
            }

            return SurahDetailContent(
              state: state,
              surahNumber: widget.surahNumber,
              initialAyahNumber: _ayah,
              follow: _follow,
              onAyahSettled: _onAyahSettled,
              onShowSurahs: widget.fromSurahList
                  ? () => Navigator.maybePop(context)
                  : null,
            );
          },
        ),
      ),
    );
  }
}

class SurahDetailLoadingWidget extends StatelessWidget {
  const SurahDetailLoadingWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: AppLoader());
  }
}

class SurahDetailErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const SurahDetailErrorWidget({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Theme.of(context).colorScheme.errorInk,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.errorInk,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            child: Text(localizations.tryAgain),
          ),
        ],
      ),
    );
  }
}
