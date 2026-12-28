import 'dart:io';

import 'package:wolof_quran/core/utils/mp3_joint.dart';
import 'package:wolof_quran/core/utils/mp3_sound.dart';

/// Puts our Wolof after a verse with the very code of the app, for
/// `preparer.py coller`: a recitation, its Wolof, the file to make and the
/// `wolofGain`, as many times as needed.
void main(List<String> args) {
  for (var i = 0; i < args.length; i += 4) {
    final recitation = Mp3Sound.read(File(args[i]).readAsBytesSync());
    final wolof = Mp3Sound.read(File(args[i + 1]).readAsBytesSync());
    if (!Mp3Joint.canJoin(recitation, wolof) &&
        recitation.format != wolof.format) {
      throw FormatException('${args[i]}: ${recitation.format}');
    }
    File(args[i + 2]).writeAsBytesSync(
      Mp3Joint.canJoin(recitation, wolof)
          ? Mp3Joint.join(recitation, wolof, gain: int.parse(args[i + 3]))
          : [...recitation.bytes, ...wolof.bytes],
    );
  }
}
