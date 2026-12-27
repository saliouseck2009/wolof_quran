/// What is heard in the audio of a reciter, verse by verse.
enum AudioMode {
  /// The recitation, then its translation by Imam Sarr.
  arabicAndWolof('arabic_wolof'),

  /// The translation without the recitation.
  wolofOnly('wolof'),

  /// The recitation alone.
  arabicOnly('arabic');

  const AudioMode(this.key);

  /// Its name in the settings, the remote config and the statistics.
  final String key;

  static AudioMode? fromKey(Object? key) {
    for (final mode in values) {
      if (mode.key == key) return mode;
    }
    return null;
  }
}

/// His recordings hold the recitation and the Wolof in the same files.
const imamSarrId = 'imamsarr';

/// The Wolof of Imam Sarr alone, that the app puts after each verse of another
/// reciter. Downloaded and stored like a reciter, and offered as one to those
/// who never had the recordings of [imamSarrId].
const wolofArchiveId = 'wolof-imamsarr';

/// Whether this reciter needs [wolofArchiveId] to be heard in this mode.
bool needsWolofArchive(String reciterId, AudioMode mode) =>
    mode == AudioMode.arabicAndWolof &&
    reciterId != imamSarrId &&
    reciterId != wolofArchiveId;

/// What must be on the phone to hear this reciter in this mode.
List<String> archivesFor(String reciterId, AudioMode mode) => [
  reciterId,
  if (needsWolofArchive(reciterId, mode)) wolofArchiveId,
];
