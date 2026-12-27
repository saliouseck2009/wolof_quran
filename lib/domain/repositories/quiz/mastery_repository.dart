import 'package:equatable/equatable.dart';

import '../../entities/quiz/mastery.dart';
import '../../entities/quiz/progress/knowledge_key.dart';

/// What is stored of a thing to know.
class MasteryRecord extends Equatable {
  final KnowledgeKey key;

  /// When it was first shown to the player, in UTC.
  final DateTime? discoveredAt;
  final MasteryState state;

  /// The last time something changed, in UTC.
  final DateTime updatedAt;

  const MasteryRecord({
    required this.key,
    required this.discoveredAt,
    required this.state,
    required this.updatedAt,
  });

  bool get discovered => discoveredAt != null;

  @override
  List<Object?> get props => [key, discoveredAt, state, updatedAt];
}

/// What the player masters. Only an answer changes a state, through
/// `QuizProgressRepository.recordAnswer`.
abstract class MasteryRepository {
  /// The verses of [surah] learned in this [way], by number.
  Future<Map<int, MasteryRecord>> verses(
    int surah, [
    MasteryWay way = MasteryWay.reading,
  ]);

  /// Every verse met so far in this [way], by surah then by number.
  Future<Map<int, Map<int, MasteryRecord>>> allVerses([
    MasteryWay way = MasteryWay.reading,
  ]);

  /// The way verses were learned in last; null before the first one.
  Future<MasteryWay?> lastWay();

  /// The numbers of the surahs, by surah.
  Future<Map<int, MasteryRecord>> numbers();

  /// [keys] were shown to the player.
  Future<void> discover(Iterable<KnowledgeKey> keys);

  /// When each surah medal was earned, the oldest first.
  Future<Map<int, DateTime>> medals();
}
