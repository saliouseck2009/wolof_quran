import 'package:equatable/equatable.dart';

/// One surah of an archive, as it is online now.
typedef ArchivedSurah = ({int bytes, int version});

enum AudioArchiveContent { arabic, wolof }

/// The audio of one voice, cut in one zip per surah.
class AudioArchive extends Equatable {
  final String id;
  final String name;
  final String arabicName;
  final AudioArchiveContent content;

  /// The folder of its zips, `NNN.zip`.
  final String baseUrl;

  /// Whether a video with this voice may be shared. False unless the
  /// catalogue says yes: a video that is out cannot be taken back.
  final bool allowVideoExport;
  final Map<int, ArchivedSurah> surahs;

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
    this.allowVideoExport = false,
    this.isWithdrawn = false,
  });

  String urlOf(int surah) => '$baseUrl/${'$surah'.padLeft(3, '0')}.zip';

  AudioArchive withdrawn() => AudioArchive(
    id: id,
    name: name,
    arabicName: arabicName,
    content: content,
    baseUrl: baseUrl,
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
    allowVideoExport,
    surahs,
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

  @override
  List<Object?> get props => [isReceived, archives];
}
