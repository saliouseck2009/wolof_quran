import '../../entities/quiz/epreuve_catalog.dart';

abstract class EpreuveRepository {
  Future<EpreuveCatalog> catalog();
}
