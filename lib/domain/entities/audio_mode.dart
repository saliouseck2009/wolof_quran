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

/// The voices of Quran Foundation, which we may not prepare.
const _foundationVoices = {
  'husary',
  'minshawi',
  'abdulbasit',
  'alafasy',
  'sudais',
  'shuraym',
};

/// The same Wolof, prepared for a voice whose sound has half the samples of
/// ours: two files are only put end to end when they have as many. Made by
/// `docs/quiz/recitateurs/preparer.py`, and never offered as a reciter. The
/// others follow [wolofArchiveId], see `Mp3Joint`.
const _wolofSeries = {'husary': '$wolofArchiveId-22k'};

/// Every archive that may hold the Wolof alone.
final Set<String> wolofArchiveIds = {wolofArchiveId, ..._wolofSeries.values};

/// The Wolof that goes with this reciter.
String wolofArchiveFor(String reciterId) =>
    _wolofSeries[reciterId] ?? wolofArchiveId;

/// Whether this voice comes from Quran Foundation: the phone takes each verse
/// from their site, and their terms say how long it may stay. See
/// `docs/quiz/PROPOSITION-QURAN-FOUNDATION.md`.
bool isFoundationVoice(String reciterId) =>
    _foundationVoices.contains(reciterId);

bool isWolofArchive(String archiveId) => wolofArchiveIds.contains(archiveId);

/// Whether this reciter only recites: his Wolof is another archive, downloaded
/// with him even when he is heard alone, so that it is there if it is wanted.
bool hasWolofApart(String reciterId) =>
    reciterId != imamSarrId && !isWolofArchive(reciterId);

/// Whether this reciter needs [wolofArchiveFor] to be heard in this mode.
bool needsWolofArchive(String reciterId, AudioMode mode) =>
    mode == AudioMode.arabicAndWolof && hasWolofApart(reciterId);

/// What must be on the phone to hear this reciter in this mode.
List<String> archivesFor(String reciterId, AudioMode mode) => [
  reciterId,
  if (needsWolofArchive(reciterId, mode)) wolofArchiveFor(reciterId),
];
