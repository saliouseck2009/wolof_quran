import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/layout/content_constraint.dart';
import '../../cubits/audio_management_cubit.dart';
import '../../cubits/quran_settings_cubit.dart';
import '../../cubits/surah_detail_cubit.dart';
import '../../cubits/surah_mini_player_cubit.dart';
import '../../views/quiz/quiz_loading.dart' show ReloadOnReturn;
import '../go_to_verse_dialog.dart';
import 'surah_ayahs_list.dart';
import 'surah_basmala_widget.dart';
import 'surah_detail_app_bar.dart';
import 'verse_follow.dart';

class SurahDetailContent extends StatefulWidget {
  final SurahDetailLoaded state;
  final int surahNumber;
  final int? initialAyahNumber;
  final VerseFollow follow;

  /// Called once the page has settled on a verse, the one being read.
  /// `atEnd`: the end of the surah is on screen.
  final void Function(int ayahNumber, {required bool atEnd})? onAyahSettled;

  /// Goes to the list of surahs; null on a surah opened from elsewhere.
  final VoidCallback? onShowSurahs;

  const SurahDetailContent({
    super.key,
    required this.state,
    required this.surahNumber,
    this.initialAyahNumber,
    required this.follow,
    this.onAyahSettled,
    this.onShowSurahs,
  });

  @override
  State<SurahDetailContent> createState() => _SurahDetailContentState();
}

class _SurahDetailContentState extends State<SurahDetailContent>
    with ReloadOnReturn {
  late final ScrollController _scrollController;
  late List<GlobalKey> _ayahKeys;
  bool _hasScrolledToInitialAyah = false;
  int _scrollRequest = 0;

  /// Where the verses met since a jump began start, the end of the last one
  /// included: what is looked for lies between two of them.
  final SplayTreeMap<int, double> _known = SplayTreeMap();

  /// True once the header, and the go-to-verse field in it, has scrolled
  /// away: the bar then shows the go-to-verse icon instead.
  final ValueNotifier<bool> _headerCollapsed = ValueNotifier(false);
  static const double _collapsedOffset = 56;

  static const int _maxScrollAttempts = 12;

  /// Where a verse is brought: this share of the screen stays above it.
  static const double _gapAbove = 0.08;

  static const Duration _scrollTime = Duration(milliseconds: 350);

  /// Under the last verse: the player and the button above it stay there. Its
  /// open panel takes more than half of a small phone.
  double get _bottomSpace =>
      _isPanelOpen ? MediaQuery.sizeOf(context).height * 0.65 : 136;
  bool _isPanelOpen = false;

  /// Longer than the stops of someone looking for a verse.
  static const Duration _settleTime = Duration(seconds: 1);
  Timer? _settling;

  /// The verse last brought on screen because it is heard.
  int? _followed;

  /// The list moves under the finger, or because of it.
  bool _isMovedByHand = false;

  /// The followed verse was moved by hand, to be read further down.
  bool _isReadByHand = false;
  bool _keepsScreenOn = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _followed = widget.follow.target;
    widget.follow.addListener(_onFollow);
    _isPanelOpen = widget.follow.isPanelOpen;
    _lifecycle = AppLifecycleListener(onResume: _catchUp);
    _scrollController = ScrollController()..addListener(_onScroll);
    _buildAyahKeys();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAudioManagement();
      _followed == null ? _scrollToInitialAyahIfNeeded() : _showFollowed();
      _updateScreen();
      _settle();
    });
  }

  @override
  void didUpdateWidget(covariant SurahDetailContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hasVersesChanged =
        widget.state.ayahs.length != oldWidget.state.ayahs.length ||
        widget.state.surahNumber != oldWidget.state.surahNumber;
    if (hasVersesChanged) _buildAyahKeys();
    // The page is also built again when a menu opens over it: someone in the
    // middle of a verse stays there.
    if (!hasVersesChanged &&
        widget.state.displayMode == oldWidget.state.displayMode) {
      return;
    }

    _hasScrolledToInitialAyah = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _followed == null ? _scrollToInitialAyahIfNeeded() : _showFollowed();
    });
  }

  @override
  void dispose() {
    widget.follow.removeListener(_onFollow);
    _lifecycle.dispose();
    if (_keepsScreenOn) unawaited(_setScreen(false));
    _settling?.cancel();
    _scrollController.dispose();
    _headerCollapsed.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // The verse being heard
  // ---------------------------------------------------------------------------

  void _onFollow() {
    _updateScreen();
    if (widget.follow.isPanelOpen != _isPanelOpen) {
      setState(() => _isPanelOpen = widget.follow.isPanelOpen);
      // The last verses now have room to come above it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _catchUp();
      });
    }
    final target = widget.follow.target;
    if (target == _followed) return;
    _followed = target;
    _isReadByHand = false;
    _showFollowed();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateScreen();
  }

  @override
  void onReturn() => _catchUp();

  bool get _isOnTop => ModalRoute.of(context)?.isCurrent ?? true;

  /// Under another page nothing is laid out: [onReturn] catches up.
  void _showFollowed() {
    final verse = _followed;
    if (verse == null || !_isOnTop) return;
    verse == 0 ? _scrollToStart() : _scrollToAyah(verse);
  }

  /// A long verse read by hand stays where it is.
  void _catchUp() {
    if (!_isReadByHand) _showFollowed();
  }

  /// Someone reading along does not touch the screen: it would go off.
  void _updateScreen() {
    final follow = widget.follow;
    final isOn = follow.target != null && follow.isPlaying && _isOnTop;
    if (!isOn && !_keepsScreenOn) return;
    _keepsScreenOn = isOn;
    unawaited(_setScreen(isOn));
  }

  Future<void> _setScreen(bool isOn) async {
    try {
      await WakelockPlus.toggle(enable: isOn);
    } catch (_) {
      // The screen goes off as usual.
    }
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is UserScrollNotification &&
        notification.direction != ScrollDirection.idle) {
      _isMovedByHand = true;
      _isReadByHand = true;
      // A jump under way would fight with the finger.
      _scrollRequest++;
    }
    if (_isMovedByHand && _followed != null && !_isReadingFollowed()) {
      widget.follow.stop();
    }
    if (notification is ScrollEndNotification) {
      _isMovedByHand = false;
      _settle();
    }
    return false;
  }

  /// A long verse is scrolled by hand to be read to its end: it is still the
  /// one being followed as long as it crosses the upper third of the screen.
  bool _isReadingFollowed() {
    final index = _followed! - 1;
    final line =
        _scrollController.position.pixels +
        _scrollController.position.viewportDimension / 3;
    for (final ayah in _builtAyahs()) {
      if (ayah.index != index) continue;
      return ayah.offset < line && ayah.offset + ayah.height > line;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // The verse on screen
  // ---------------------------------------------------------------------------

  void _onScroll() {
    _headerCollapsed.value = _scrollController.offset > _collapsedOffset;
    _settling?.cancel();
  }

  void _settle() {
    _settling?.cancel();
    _settling = Timer(_settleTime, _reportAyah);
  }

  void _reportAyah() {
    final ayah = _ayahBeingRead();
    if (ayah == null) return;
    widget.onAyahSettled?.call(
      ayah,
      atEnd:
          _ayahKeys.last.currentContext != null &&
          _scrollController.position.extentAfter <= _bottomSpace,
    );
  }

  /// The verse at the top of the screen. The end of a verse whose next one
  /// already starts there is left out: a verse opened again has the end of
  /// the one before above it, and must stay the same one.
  int? _ayahBeingRead() {
    if (!_scrollController.hasClients) return null;
    final position = _scrollController.position;
    final top = position.pixels;
    ({int index, double offset, double height})? cut;
    for (final ayah in _builtAyahs()) {
      if (cut != null) {
        final near = top + position.viewportDimension * 2.5 * _gapAbove;
        return (ayah.offset <= near ? ayah : cut).index + 1;
      }
      if (ayah.offset >= top - 1) return ayah.index + 1;
      if (ayah.offset + ayah.height > top + 1) cut = ayah;
    }
    return cut == null ? null : cut.index + 1;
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
    if (verse == null || !mounted) return;
    widget.follow.stop();
    _scrollToAyah(verse);
  }

  /// Brings [verseNumber] to the top of the screen. Verses far down the
  /// surah are not built yet, so the list is moved towards them first, from
  /// the positions of the verses that are built, until the verse exists.
  void _scrollToAyah(int verseNumber) {
    final index = verseNumber - 1;
    if (index < 0 || index >= _ayahKeys.length) return;
    _isMovedByHand = false;
    _known.clear();
    _attemptScrollToAyah(index, 0, ++_scrollRequest);
  }

  void _scrollToStart() {
    if (!_scrollController.hasClients) return;
    _isMovedByHand = false;
    _scrollRequest++;
    final position = _scrollController.position;
    // From far down, every verse on the way would be laid out.
    if (_duration == Duration.zero ||
        position.pixels > position.viewportDimension * 3) {
      position.jumpTo(0);
    } else if (position.pixels > 0) {
      position.animateTo(0, duration: _duration, curve: Curves.easeInOut);
    }
  }

  Duration get _duration =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : _scrollTime;

  void _attemptScrollToAyah(int index, int attempt, int request) {
    // A newer jump replaces this one.
    if (!mounted || request != _scrollRequest) return;

    if (!_scrollController.hasClients) {
      _scheduleRetry(index, attempt + 1, request);
      return;
    }

    final ayahContext = _ayahKeys[index].currentContext;
    if (ayahContext != null) {
      final height = ayahContext.size?.height ?? 0;
      Scrollable.ensureVisible(
        ayahContext,
        duration: _duration,
        // Any share of a verse taller than the screen would hide its start.
        alignment: height < _scrollController.position.viewportDimension
            ? _gapAbove
            : 0,
        curve: Curves.easeInOut,
      );
      return;
    }

    final position = _scrollController.position;
    final last = _builtAyahs().lastOrNull;
    if (last != null && last.index == index - 1 && _duration > Duration.zero) {
      // Right after a long verse: it is reached without a jump.
      position
          .animateTo(
            last.offset + last.height - position.viewportDimension * _gapAbove,
            duration: _duration,
            curve: Curves.easeInOut,
          )
          // Not at once: without a new frame, it would be missing for ever.
          .then((_) => _scheduleRetry(index, attempt + 1, request));
      return;
    }
    position.jumpTo(
      _estimateOffsetOf(
        index,
      ).clamp(position.minScrollExtent, position.maxScrollExtent),
    );
    _scheduleRetry(index, attempt + 1, request);
  }

  /// The verses laid out around the current position, in their order, with
  /// the scroll offset that brings each one under the bar.
  Iterable<({int index, double offset, double height})> _builtAyahs() sync* {
    for (var i = 0; i < _ayahKeys.length; i++) {
      final renderObject = _ayahKeys[i].currentContext?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.attached) continue;
      final viewport = RenderAbstractViewport.maybeOf(renderObject);
      if (viewport == null) continue;
      yield (
        index: i,
        offset: viewport.getOffsetToReveal(renderObject, 0).offset,
        height: renderObject.size.height,
      );
    }
  }

  /// Where verse [index] should start. Each attempt narrows the search
  /// between the verses already met: the heights are so uneven that the ones
  /// on screen alone may lead from one side of it to the other for ever.
  double _estimateOffsetOf(int index) {
    for (final ayah in _builtAyahs()) {
      _known[ayah.index] = ayah.offset;
      _known[ayah.index + 1] = ayah.offset + ayah.height;
    }
    if (_known.isEmpty) {
      return _scrollController.position.maxScrollExtent *
          index /
          _ayahKeys.length;
    }
    var before = _known.lastKeyBefore(index + 1);
    var after = _known.firstKeyAfter(index);
    if (before == null || after == null) {
      // Beyond all of them: as if the others had their average height.
      before = _known.firstKey()!;
      after = _known.lastKey()!;
    }
    final height = (_known[after]! - _known[before]!) / (after - before);
    return _known[before]! + (index - before) * height;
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
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScrollNotification,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            ValueListenableBuilder<bool>(
              valueListenable: _headerCollapsed,
              builder: (context, collapsed, _) => SurahDetailAppBar(
                state: widget.state,
                onGoToVerse: _goToVerse,
                onShowSurahs: widget.onShowSurahs,
                onPlay: widget.follow.start,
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
                follow: widget.follow,
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: _bottomSpace)),
          ],
        ),
      ),
    );
  }
}
