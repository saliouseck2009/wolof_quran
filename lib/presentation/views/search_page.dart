import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/config/theme/readable_inks.dart';
import '../../core/layout/breakpoints.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cubits/search_cubit.dart';
import '../cubits/bookmark_cubit.dart' as bookmark_cubit;
import '../widgets/bookmarks_tab.dart';
import '../widgets/app_search_bar.dart';
import '../widgets/search/search_error_state.dart';
import '../widgets/search/search_initial_state.dart';
import '../widgets/search/search_results_list.dart';
import '../../service_locator.dart';
import '../../domain/repositories/bookmark_repository.dart';
import '../widgets/app_loader.dart';
import '../widgets/seasonal/night_sky.dart';

class SearchPage extends StatelessWidget {
  static const String routeName = "/search";
  final int initialTab;

  const SearchPage({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => SearchCubit()),
        BlocProvider(
          create: (context) =>
              bookmark_cubit.BookmarkCubit(locator<BookmarkRepository>())
                ..loadBookmarks(),
        ),
      ],
      child: SearchView(initialTab: initialTab),
    );
  }
}

class SearchView extends StatefulWidget {
  final int initialTab;

  const SearchView({super.key, this.initialTab = 0});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab.clamp(0, 1).toInt();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _performSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      context.read<SearchCubit>().clearSearch();
      return;
    }
    context.read<SearchCubit>().searchWords(trimmed);
    FocusScope.of(context).unfocus();
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<SearchCubit>().clearSearch();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    // A bar at the bottom on phones, a rail on the side once the window
    // is wide enough for it not to squeeze the content.
    final useRail = WindowSizeClass.of(context).isWide;
    final tabs = IndexedStack(
      index: _currentIndex,
      children: [_buildSearchTab(localizations, colorScheme), BookmarksTab()],
    );

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: useRail
          ? Row(
              children: [
                // The header colour runs across the status bar, above the
                // rail too, so the system icons sit on a single colour.
                DecoratedBox(
                  decoration: seasonalSky(
                    context,
                    BoxDecoration(
                      color: colorScheme.brightness == Brightness.dark
                          ? colorScheme.surface
                          : colorScheme.primary,
                    ),
                  ),
                  child: SafeArea(
                    right: false,
                    bottom: false,
                    child: NavigationRail(
                      selectedIndex: _currentIndex,
                      backgroundColor: colorScheme.surfaceContainer,
                      indicatorColor: colorScheme.primary.withValues(
                        alpha: 0.1,
                      ),
                      labelType: NavigationRailLabelType.all,
                      groupAlignment: -0.85,
                      onDestinationSelected: _selectTab,
                      destinations: [
                        NavigationRailDestination(
                          icon: const Icon(Icons.search_outlined),
                          selectedIcon: Icon(
                            Icons.search,
                            color: colorScheme.primaryInk,
                          ),
                          label: Text(localizations.search),
                        ),
                        NavigationRailDestination(
                          icon: const Icon(Icons.bookmark_outline),
                          selectedIcon: Icon(
                            Icons.bookmark,
                            color: colorScheme.primaryInk,
                          ),
                          label: Text(localizations.bookmarks),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: tabs),
              ],
            )
          : tabs,
      bottomNavigationBar: useRail
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainer,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                child: NavigationBar(
                  selectedIndex: _currentIndex,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  indicatorColor: colorScheme.primary.withValues(alpha: 0.1),
                  height: 64,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  onDestinationSelected: _selectTab,
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.search_outlined),
                      selectedIcon: Icon(
                        Icons.search,
                        color: colorScheme.primaryInk,
                      ),
                      label: localizations.search,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.bookmark_outline),
                      selectedIcon: Icon(
                        Icons.bookmark,
                        color: colorScheme.primaryInk,
                      ),
                      label: localizations.bookmarks,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  void _selectTab(int index) {
    setState(() {
      _currentIndex = index;
    });
    if (index != 0) {
      _searchFocusNode.unfocus();
    }
  }

  Widget _buildSearchTab(
    AppLocalizations localizations,
    ColorScheme colorScheme,
  ) {
    final searchState = context.watch<SearchCubit>().state;
    final hasActiveFilter =
        _searchController.text.isNotEmpty ||
        (searchState is SearchLoaded && searchState.searchQuery.isNotEmpty);

    return Column(
      children: [
        _SearchHeader(
          colorScheme: colorScheme,
          localizations: localizations,
          searchBarBuilder: (isCollapsed) => _buildSearchBar(
            localizations: localizations,
            isInAppBar: isCollapsed,
            hasActiveFilter: hasActiveFilter,
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: BlocBuilder<SearchCubit, SearchState>(
              builder: (context, state) {
                if (state is SearchInitial) {
                  return const SearchInitialStateView();
                }

                if (state is SearchLoading) {
                  return const Center(child: AppLoader());
                }

                if (state is SearchError) {
                  return SearchErrorStateView(message: state.message);
                }

                if (state is SearchLoaded) {
                  return SearchResultsList(state: state);
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar({
    required AppLocalizations localizations,
    required bool isInAppBar,
    required bool hasActiveFilter,
  }) {
    return AppSearchBar(
      controller: _searchController,
      focusNode: _searchFocusNode,
      hintText: localizations.enterWordsToSearch,
      isInAppBar: isInAppBar,
      hasActiveFilter: hasActiveFilter,
      onSubmitted: _performSearch,
      onSearch: () => _performSearch(_searchController.text),
      onClear: _clearSearch,
      onChanged: (_) => setState(() {}),
    );
  }
}

class _SearchHeader extends StatelessWidget {
  const _SearchHeader({
    required this.colorScheme,
    required this.localizations,
    required this.searchBarBuilder,
  });

  final ColorScheme colorScheme;
  final AppLocalizations localizations;
  final Widget Function(bool isCollapsed) searchBarBuilder;

  Color get _background => colorScheme.brightness == Brightness.dark
      ? colorScheme.surface
      : colorScheme.primary;

  /// This header stands in for an app bar, so it sets the status bar icons
  /// the way an app bar does: the style of the theme when it forces one,
  /// otherwise the icons that read on the header color.
  @override
  Widget build(BuildContext context) {
    final onDarkHeader =
        ThemeData.estimateBrightnessForColor(_background) == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          Theme.of(context).appBarTheme.systemOverlayStyle ??
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarBrightness: onDarkHeader
                ? Brightness.dark
                : Brightness.light,
            statusBarIconBrightness: onDarkHeader
                ? Brightness.light
                : Brightness.dark,
          ),
      child: _buildHeader(context),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: seasonalSky(context, BoxDecoration(color: _background)),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    localizations.explorer,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onPrimary,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
            // Centred over the results column on wide windows.
            Center(
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: ContentWidths.reading,
                ),
                padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                child: searchBarBuilder(false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
