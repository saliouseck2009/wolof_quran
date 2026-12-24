import 'package:flutter/foundation.dart';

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
