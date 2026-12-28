import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/contact.dart';
import '../../core/config/theme/readable_inks.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_constraint.dart';
import '../../core/services/app_info_service.dart';
import '../../core/utils/constants/constants.dart';
import '../../data/datasources/audio_catalog_data_source.dart';
import '../../domain/entities/audio_catalog.dart';
import '../../service_locator.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/snackbar.dart';
import '../widgets/seasonal/night_sky.dart';

class AboutPage extends StatefulWidget {
  static const String routeName = '/about';

  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  static const String _quranSourceUrl =
      'https://tanzil.net/docs/tanzil_project';
  // static const String _audioManifestUrl =
  //     'https://github.com/saliouseck2009/algo-practice/raw/refs/heads/main/availability.json';

  late final Future<String> _appVersionFuture;
  final Future<AudioCatalog>? _catalog =
      locator.isRegistered<AudioCatalogDataSource>()
      ? locator<AudioCatalogDataSource>().load()
      : null;

  @override
  void initState() {
    super.initState();
    _appVersionFuture = AppInfoService.getAppVersionLabel();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          localizations.about,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: colorScheme.onPrimary,
            fontSize: 18,
          ),
        ),
        backgroundColor: colorScheme.brightness == Brightness.dark
            ? colorScheme.surface
            : colorScheme.primary,
        flexibleSpace: const SeasonalSky(),
        iconTheme: IconThemeData(color: colorScheme.onPrimary),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: FutureBuilder<String>(
        future: _appVersionFuture,
        builder: (context, snapshot) {
          final appVersion = snapshot.data ?? '--';

          return SingleChildScrollView(
            padding: centredPadding(
              context,
              const EdgeInsets.all(16),
              maxWidth: ContentWidths.reading,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeaderCard(
                  appName: localizations.appTitle,
                  versionLabel: localizations.appVersion(appVersion),
                  description: localizations.aboutDescription,
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: localizations.aboutContentSourcesTitle,
                  children: [
                    _SourceRow(
                      label: localizations.quranTextSourceTitle,
                      value: "package: quran -> TANZIL \n$_quranSourceUrl",
                      onCopy: () => _copyValue(
                        context,
                        localizations,
                        _quranSourceUrl,
                        localizations.quranTextSourceTitle,
                      ),
                    ),
                    // const SizedBox(height: 12),
                    // _SourceRow(
                    //   label: localizations.audioManifestSourceTitle,
                    //   value: _audioManifestUrl,
                    //   onCopy: () => _copyValue(
                    //     context,
                    //     localizations,
                    //     _audioManifestUrl,
                    //     localizations.audioManifestSourceTitle,
                    //   ),
                    // ),
                    const SizedBox(height: 12),
                    _SourceRow(
                      label: localizations.tafsirAudioSourceTitle,
                      value: localizations.tafsirAudioSourceDetails,
                      onCopy: null,
                    ),
                    FutureBuilder<AudioCatalog>(
                      future: _catalog,
                      builder: (context, snapshot) {
                        final voices = [
                          for (final archive
                              in snapshot.data?.archives ??
                                  const <AudioArchive>[])
                            if (archive.isFoundation && !archive.isWithdrawn)
                              archive.name,
                        ];
                        if (voices.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _SourceRow(
                            label: localizations.recitationSourceTitle,
                            value:
                                '${voices.join(', ')}\n'
                                '${Constants.quranFoundationCredit}',
                            onCopy: null,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: localizations.aboutContactTitle,
                  children: [
                    _SourceRow(
                      label: localizations.contactEmailLabel,
                      value: contactEmail,
                      onCopy: () => _copyValue(
                        context,
                        localizations,
                        contactEmail,
                        localizations.contactEmailLabel,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _copyValue(
    BuildContext context,
    AppLocalizations localizations,
    String value,
    String label,
  ) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) {
      CustomSnackbar.showSnackbar(
        context,
        localizations.copiedToClipboard,
        duration: 2,
      );
    }
  }
}

class _HeaderCard extends StatelessWidget {
  final String appName;
  final String versionLabel;
  final String description;

  const _HeaderCard({
    required this.appName,
    required this.versionLabel,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.brightness == Brightness.dark
            ? colorScheme.surfaceContainer
            : colorScheme.onPrimary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.menu_book_rounded,
                  color: colorScheme.primaryInk,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appName,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      versionLabel,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            description,
            style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.brightness == Brightness.dark
            ? colorScheme.surfaceContainer
            : colorScheme.onPrimary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.primaryInk,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onCopy;

  const _SourceRow({
    required this.label,
    required this.value,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final localizations = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        // border: Border.all(
        //   color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        // ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (onCopy != null) ...[
            const SizedBox(width: 8),
            IconButton(
              onPressed: onCopy,
              tooltip: localizations.copyLabel,
              icon: Icon(Icons.copy_rounded, color: colorScheme.primaryInk),
            ),
          ],
        ],
      ),
    );
  }
}
