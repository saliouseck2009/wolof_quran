import '../../entities/quiz/devine_catalog.dart';

abstract class DevineRepository {
  Future<DevineCatalog> catalog();
}
