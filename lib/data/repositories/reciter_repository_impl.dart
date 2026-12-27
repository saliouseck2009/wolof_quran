import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/reciter.dart';
import '../../domain/repositories/reciter_repository.dart';
import '../datasources/reciter_data_source.dart';

/// Implementation of ReciterRepository
class ReciterRepositoryImpl implements ReciterRepository {
  final ReciterDataSource localDataSource;

  ReciterRepositoryImpl(this.localDataSource);

  @override
  Future<List<Reciter>> getReciters() => localDataSource.getReciters();

  @override
  Future<Reciter?> getReciterById(String id) =>
      localDataSource.getReciterById(id);

  @override
  Future<Reciter?> getSelectedReciter() async => localDataSource.getReciterById(
    await localDataSource.getSelectedReciterId(),
  );

  @override
  Future<void> setSelectedReciter(String reciterId) =>
      localDataSource.setSelectedReciterId(reciterId);

  @override
  Future<String?> takeWithdrawnSelection() =>
      localDataSource.takeWithdrawnSelection();

  @override
  Future<AudioMode> modeOf(String reciterId) =>
      localDataSource.modeOf(reciterId);

  @override
  Future<void> setMode(String reciterId, AudioMode mode) =>
      localDataSource.setMode(reciterId, mode);

  @override
  Stream<void> get changes => localDataSource.changes;

  @override
  Future<String> imamId() => localDataSource.imamId();
}
