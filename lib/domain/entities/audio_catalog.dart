import 'package:equatable/equatable.dart';

import 'audio_mode.dart';

/// One surah of an archive, as it is online now.
typedef ArchivedSurah = ({int bytes, int version});

enum AudioArchiveContent { arabic, wolof }

/// The audio of one voice: one zip per surah, or one file per verse on
/// another platform.
class AudioArchive extends Equatable {
  final String id;
  final String name;
  final String arabicName;
  final AudioArchiveContent content;

  /// The folder of its zips, `NNN.zip`, or of its lists of files, `NNN.json`.
  /// Empty for the voices of Quran Foundation, which have neither.
  final String baseUrl;

  /// Where each verse is when they are files of their own, with `{surah}` and
  /// `{ayah}` for their numbers in three digits. Null for zips.
  final String? verseUrl;

  /// Whether a video with this voice may be shared. False unless the
  /// catalogue says yes: a video that is out cannot be taken back.
  final bool allowVideoExport;
  final Map<int, ArchivedSurah> surahs;

  /// How much louder the Wolof must be to go with the recitation of a surah,
  /// in steps of 1.5 dB, for the voices we cannot prepare. See `Mp3Joint`.
  final Map<int, int> wolofGains;

  /// Taken out of the catalogue: no longer offered, but its files may still be
  /// on the phone.
  final bool isWithdrawn;

  const AudioArchive({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.content,
    required this.baseUrl,
    required this.surahs,
    this.verseUrl,
    this.wolofGains = const {},
    this.allowVideoExport = false,
    this.isWithdrawn = false,
  });

  /// See [isFoundationVoice].
  bool get isFoundation => isFoundationVoice(id);

  /// The zip of a surah, or the list of its files.
  String urlOf(int surah) =>
      '$baseUrl/${'$surah'.padLeft(3, '0')}.${verseUrl == null ? 'zip' : 'json'}';

  AudioArchive withdrawn() => AudioArchive(
    id: id,
    name: name,
    arabicName: arabicName,
    content: content,
    baseUrl: baseUrl,
    verseUrl: verseUrl,
    surahs: const {},
    isWithdrawn: true,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    arabicName,
    content,
    baseUrl,
    verseUrl,
    allowVideoExport,
    surahs,
    wolofGains,
    isWithdrawn,
  ];
}

/// The voices besides the recordings of Imam Sarr.
class AudioCatalog extends Equatable {
  /// Whether a valid list was ever received: before that, a reciter who is
  /// not here is unknown, not withdrawn.
  final bool isReceived;
  final List<AudioArchive> archives;

  const AudioCatalog({this.isReceived = false, this.archives = const []});

  AudioArchive? byId(String id) {
    for (final archive in archives) {
      if (archive.id == id) return archive;
    }
    return null;
  }

  /// What « Télécharger » takes with a surah of this reciter. His Wolof comes
  /// along even when he is heard alone, as long as it is online.
  List<String> archivesToDownload(String reciterId, AudioMode mode) {
    final heard = archivesFor(reciterId, mode);
    if (heard.length > 1 || !hasWolofApart(reciterId)) return heard;
    final wolof = byId(wolofArchiveFor(reciterId));
    return [...heard, if (wolof != null && !wolof.isWithdrawn) wolof.id];
  }

  @override
  List<Object?> get props => [isReceived, archives];
}
