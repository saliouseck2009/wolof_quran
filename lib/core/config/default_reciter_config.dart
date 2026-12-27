import '../../domain/entities/audio_mode.dart';

/// The reciter of someone who has not chosen one yet, once the Quran and the
/// Wolof are separate recordings (`audio_separate`), read from the
/// `default_reciter` object of the remote config JSON (the same Gist as
/// `SupportConfig`):
///
/// ```json
/// "default_reciter": {"id": "basfar", "mode": "arabic_wolof"}
/// ```
///
/// - `mode` is `arabic_wolof` or `arabic`, and `wolof` for `imamsarr` only.
/// - Without the object, or with a reciter who is not offered: the first voice
///   of the catalogue. `imamsarr` is then his Wolof alone.
typedef DefaultReciterConfig = ({String id, AudioMode? mode});

DefaultReciterConfig? defaultReciterFromJson(Object? json) {
  if (json case {'id': final String id} when id.isNotEmpty) {
    return (id: id, mode: AudioMode.fromKey((json as Map)['mode']));
  }
  return null;
}
