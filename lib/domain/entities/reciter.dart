import 'package:equatable/equatable.dart';

import 'audio_mode.dart';

/// Entity representing a Quran reciter
class Reciter extends Equatable {
  final String id;
  final String name;
  final String arabicName;

  /// False for a reciter taken out of the catalogue, who still has files on
  /// the phone: they can only be deleted.
  final bool isAvailable;

  /// Whether only what is on the phone can be heard: his voice is no longer
  /// offered to be downloaded.
  final bool isClosed;

  /// The ways to hear him, the usual one first.
  final List<AudioMode> modes;

  /// Whether a video with his voice may be shared.
  final bool allowVideoExport;

  const Reciter({
    required this.id,
    required this.name,
    required this.arabicName,
    this.isAvailable = true,
    this.isClosed = false,
    this.modes = const [AudioMode.arabicAndWolof],
    this.allowVideoExport = true,
  });

  @override
  List<Object?> get props => [
    id,
    name,
    arabicName,
    isAvailable,
    isClosed,
    modes,
    allowVideoExport,
  ];

  @override
  String toString() => 'Reciter(id: $id, name: $name)';
}
