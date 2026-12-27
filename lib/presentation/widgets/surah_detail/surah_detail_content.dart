import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/layout/content_constraint.dart';
import '../../cubits/audio_management_cubit.dart';
import '../../cubits/quran_settings_cubit.dart';
import '../../cubits/surah_detail_cubit.dart';
import '../../cubits/surah_mini_player_cubit.dart';
import '../go_to_verse_dialog.dart';
import 'surah_ayahs_list.dart';
import 'surah_basmala_widget.dart';
import 'surah_detail_app_bar.dart';

class SurahDetailContent extends StatefulWidget {
  final SurahDetailLoaded state;
  final int surahNumber;
  final int? initialAyahNumber;

  const SurahDetailContent({
    super.key,
    required this.state,
    required this.surahNumber,
    this.initialAyahNumber,
  });

  @override
  State<SurahDetailContent> createState() => _SurahDetailContentState();
}

class _SurahDetailContentState extends State<SurahDetailContent> {
  late final ScrollController _scrollController;
  late List<GlobalKey> _ayahKeys;
  bool _hasScrolledToInitialAyah = false;
  int _scrollRequest = 0;

  /// True once the header, and the go-to-verse field in it, has scrolled
  /// away: the bar then shows the go-to-verse icon instead.
  final ValueNotifier<bool> _headerCollapsed = ValueNotifier(false);
  static const double _collapsedOffset = 56;

  static const int _maxScrollAttempts = 12;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    _buildAyahKeys();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAudioManagement();
      _scrollToInitialAyahIfNeeded();
    });
  }

  @override
  void didUpdateWidget(covariant SurahDetailContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hasAyahCountChanged =
        widget.state.ayahs.length != oldWidget.state.ayahs.length;
    final hasSurahChanged =
        widget.state.surahNumber != oldWidget.state.surahNumber;
    if (hasAyahCountChanged || hasSurahChanged) {
      _buildAyahKeys();
      _hasScrolledToInitialAyah = false;
    }

    if (widget.initialAyahNumber != oldWidget.initialAyahNumber) {
      _hasScrolledToInitialAyah = false;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToInitialAyahIfNeeded();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _headerCollapsed.dispose();
    super.dispose();
  }

  void _onScroll() {
    _headerCollapsed.value = _scrollController.offset > _collapsedOffset;
  }

  void _buildAyahKeys() {
    _ayahKeys = List.generate(widget.state.ayahs.length, (_) => GlobalKey());
  }

  void _initializeAudioManagement() {
    final audioManagementCubit = context.read<AudioManagementCubit>();
    final currentState = audioManagementCubit.state;

    if (currentState is! AudioManagementLoaded) {
      audioManagementCubit.initialize();
    }

    final quranSettingsCubit = context.read<QuranSettingsCubit>();
    final quranSettingsState = quranSettingsCubit.state;

    final reciterId = quranSettingsState.selectedReciter?.id;
    if (reciterId != null) {
      context.read<SurahMiniPlayerCubit?>()?.prepareSurah(
        reciterId,
        widget.surahNumber,
      );
    }
    // Putting two voices together takes room and time: only to be heard.
    if (reciterId != null && !quranSettingsState.needsWolofOf(reciterId)) {
      audioManagementCubit.loadAyahAudios(reciterId, widget.surahNumber);
    }
  }

  void _scrollToInitialAyahIfNeeded() {
    if (_hasScrolledToInitialAyah || widget.initialAyahNumber == null) {
      return;
    }
    _hasScrolledToInitialAyah = true;
    _scrollToAyah(widget.initialAyahNumber!);
  }

  Future<void> _goToVerse() async {
    final verse = await showGoToVerseDialog(
      context,
      surahNumber: widget.surahNumber,
    );
    if (verse != null && mounted) _scrollToAyah(verse);
  }

  /// Brings [verseNumber] to the top of the screen. Verses far down the
  /// surah are not built yet, so the list is moved towards them first, from
  /// the positions of the verses that are built, until the verse exists.
  void _scrollToAyah(int verseNumber) {
    final index = verseNumber - 1;
    if (index < 0 || index >= _ayahKeys.length) return;
    _attemptScrollToAyah(index, 0, ++_scrollRequest);
  }

  void _attemptScrollToAyah(int index, int attempt, int request) {
    // A newer jump replaces this one.
    if (!mounted || request != _scrollRequest) return;

    if (!_scrollController.hasClients) {
      _scheduleRetry(index, attempt + 1, request);
      return;
    }

    final ayahContext = _ayahKeys[index].currentContext;
    if (ayahContext != null) {
      Scrollable.ensureVisible(
        ayahContext,
        duration: const Duration(milliseconds: 350),
        alignment: 0.08,
        curve: Curves.easeInOut,
      );
      return;
    }

    final position = _scrollController.position;
    final offset = _estimateOffsetOf(index);
    if (offset != null) {
      position.jumpTo(
        offset.clamp(position.minScrollExtent, position.maxScrollExtent),
      );
    }
    _scheduleRetry(index, attempt + 1, request);
  }

  /// Where verse [index] should start, extrapolated from the verses built
  /// around the current position.
  double? _estimateOffsetOf(int index) {
    int? first;
    int? last;
    double? firstOffset;
    double? lastOffset;
    double? lastHeight;
    for (var i = 0; i < _ayahKeys.length; i++) {
      final renderObject = _ayahKeys[i].currentContext?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.attached) continue;
      final viewport = RenderAbstractViewport.maybeOf(renderObject);
      if (viewport == null) continue;
      final offset = viewport.getOffsetToReveal(renderObject, 0).offset;
      first ??= i;
      firstOffset ??= offset;
      last = i;
      lastOffset = offset;
      lastHeight = renderObject.size.height;
    }

    final position = _scrollController.position;
    if (first == null) {
      return position.maxScrollExtent * index / _ayahKeys.length;
    }
    final averageHeight = last! > first
        ? (lastOffset! - firstOffset!) / (last - first)
        : lastHeight!;
    return index < first
        ? firstOffset! - (first - index) * averageHeight
        : lastOffset! + (index - last) * averageHeight;
  }

  void _scheduleRetry(int index, int nextAttempt, int request) {
    if (nextAttempt >= _maxScrollAttempts) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attemptScrollToAyah(index, nextAttempt, request);
    });
    // A jump far down the list needs a frame to lay out the verses there.
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _scrollController,
      thumbVisibility: true,
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          ValueListenableBuilder<bool>(
            valueListenable: _headerCollapsed,
            builder: (context, collapsed, _) => SurahDetailAppBar(
              state: widget.state,
              onGoToVerse: _goToVerse,
              isCollapsed: collapsed,
            ),
          ),
          if ((widget.surahNumber != 9 && widget.surahNumber != 1) &&
              (widget.state.displayMode == AyahDisplayMode.both ||
                  widget.state.displayMode == AyahDisplayMode.arabicOnly))
            const SliverContentConstraint(
              maxWidth: ContentWidths.reading,
              sliver: SurahBasmalaWidget(),
            ),
          // A readable column: verses are not stretched across a tablet.
          SliverContentConstraint(
            maxWidth: ContentWidths.reading,
            sliver: SurahAyahsList(
              surahNumber: widget.surahNumber,
              ayahs: widget.state.ayahs,
              translationSource: widget.state.translationSource,
              displayMode: widget.state.displayMode,
              ayahKeys: _ayahKeys,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 64)),
        ],
      ),
    );
  }
}
