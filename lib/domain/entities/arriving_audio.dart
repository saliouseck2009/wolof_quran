import 'ayah_audio.dart';

/// Why the verses that are missing do not come.
enum FetchBlock {
  /// They come by themselves once the connection is back.
  offline,

  /// On mobile data, the person has to say yes first.
  mobileData,

  /// Not online, or not any more.
  unavailable,

  /// A voice that is no longer offered to be downloaded: only what is on the
  /// phone can be heard.
  closed,

  /// No room left on the phone.
  noSpace,

  /// What came was damaged, several times.
  failed,
}

class FetchException implements Exception {
  const FetchException(this.block, [this.cause]);

  final FetchBlock block;
  final Object? cause;

  @override
  String toString() =>
      'FetchException: ${block.name}${cause == null ? '' : ' ($cause)'}';
}

/// A surah, or some of its verses, that can be heard while the rest is still
/// being downloaded.
abstract class ArrivingAudio {
  /// Every verse to be heard, with the file it will be in.
  ///
  /// Only known after [start] when the archive has to come whole.
  Future<List<AyahAudio>> get verses;

  /// The verses whose files are all there, in the way they are heard. They
  /// may still have to be prepared: [arrivals] gives each when it is.
  bool isThere(int ayah);
  bool get isComplete;

  /// What there is to download, of every voice needed.
  int get missingBytes;

  /// Starts to download, without waiting for [arrivals] to be listened to.
  void start();

  /// Each verse once it can be played, those that were there included. The
  /// ones after the verse being heard come first.
  Stream<AyahAudio> get arrivals;

  /// The player waits for this verse.
  void need(int ayah);

  /// The verse being heard.
  void heard(int ayah);

  /// The answer about mobile data, for this surah.
  void answer({required bool accepts});

  /// Tries again after a [FetchBlock] that does not end by itself.
  void retry();

  FetchBlock? get block;
  Stream<FetchBlock?> get blocks;

  /// Each time something came: see [missingBytes].
  Stream<void> get progress;

  /// Completes with everything there, or fails with a [FetchException].
  Future<void> get done;

  /// The player left this surah: the download goes on, nothing is prepared
  /// any more.
  void leave();

  /// Stops the download too.
  void cancel();
}
