/// The audio the app fetched or made by itself. What the person chose with
/// « Télécharger » is never part of it.
abstract class AudioCacheRepository {
  /// The sizes offered in the settings, in megabytes.
  static const List<int> limits = [100, 300, 1000];

  int get limitMegabytes;

  /// A smaller size makes room at once.
  Future<void> setLimitMegabytes(int megabytes);

  Future<int> usedBytes();

  /// Deletes everything, apart from what is being heard or fetched.
  Future<void> clear();
}
