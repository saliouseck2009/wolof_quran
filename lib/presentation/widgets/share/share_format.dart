import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' as intl;

/// « 1:05 ».
String formatVideoLength(Duration duration) {
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '${duration.inMinutes}:$seconds';
}

/// The direction of a translation, whatever the language of the app: a French
/// text laid out from the right has its full stop on the wrong side.
TextDirection translationDirection(String text) =>
    intl.Bidi.detectRtlDirectionality(text)
    ? TextDirection.rtl
    : TextDirection.ltr;
