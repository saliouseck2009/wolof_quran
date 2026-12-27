/// What is heard in the audio of a reciter.
enum ReciterAudioContent { arabicAndWolof, wolof, arabic }

/// Entity representing a Quran reciter
class Reciter {
  final String id;
  final String name;
  final String arabicName;
  final bool isAvailable;
  final ReciterAudioContent audioContent;

  /// Whether the app knows where the Wolof begins in each verse, and so can
  /// play it without the recitation in Arabic.
  final bool canPlayWolofOnly;

  const Reciter({
    required this.id,
    required this.name,
    required this.arabicName,
    this.isAvailable = true,
    this.audioContent = ReciterAudioContent.arabicAndWolof,
    this.canPlayWolofOnly = false,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Reciter && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Reciter(id: $id, name: $name)';
}
