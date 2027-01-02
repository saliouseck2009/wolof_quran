import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/quiz/quiz_config.dart';
import '../../data/datasources/remote_config_service.dart';
import '../../service_locator.dart';

/// Whether the app home shows the ways into the quiz: from the remote switch
/// (`quiz_enabled`), always in debug builds or with `QUIZ_PROTOTYPE`.
bool isQuizEntryVisible() {
  if (kDebugMode || quizPrototypeEnabled) return true;
  try {
    return locator<RemoteConfigService>().quizEnabled;
  } catch (_) {
    return false;
  }
}

/// Builds with [isQuizEntryVisible], again each time the remote config changes
/// it: on a new install the config comes after the home is drawn.
class QuizEntryVisibilityBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, bool visible) builder;

  const QuizEntryVisibilityBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<void>(
      stream: locator.isRegistered<RemoteConfigService>()
          ? locator<RemoteConfigService>().quizEnabledChanges
          : null,
      builder: (context, _) => builder(context, isQuizEntryVisible()),
    );
  }
}
