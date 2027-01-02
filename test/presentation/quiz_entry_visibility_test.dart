import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/data/datasources/remote_config_service.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/utils/quiz_entry_visibility.dart';
import 'package:wolof_quran/presentation/widgets/home_actions_grid.dart';
import 'package:wolof_quran/service_locator.dart';

/// Opens the quiz, whatever is asked.
class _OpenGist extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) =>
      handler.resolve(
        Response<String>(
          requestOptions: options,
          statusCode: 200,
          data: '{"quiz_enabled": true}',
        ),
      );
}

void main() {
  late RemoteConfigService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    service = RemoteConfigService(
      dio: Dio()..interceptors.add(_OpenGist()),
      prefs: await SharedPreferences.getInstance(),
    );
    locator.registerSingleton<RemoteConfigService>(service);
  });

  tearDown(() => locator.unregister<RemoteConfigService>());

  testWidgets('a home already drawn follows a config that comes late', (
    tester,
  ) async {
    // The switch itself is read: a debug build always shows the quiz.
    await tester.pumpWidget(
      MaterialApp(
        home: QuizEntryVisibilityBuilder(
          builder: (_, _) => Text(service.quizEnabled ? 'quiz' : 'no quiz'),
        ),
      ),
    );
    expect(find.text('no quiz'), findsOneWidget);

    await tester.runAsync(service.init);
    await tester.pump();
    expect(find.text('quiz'), findsOneWidget);
  });

  testWidgets('the home menu follows the switch', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: HomeActionsGrid()),
      ),
    );
    expect(find.byType(QuizEntryVisibilityBuilder), findsOneWidget);
  });
}
