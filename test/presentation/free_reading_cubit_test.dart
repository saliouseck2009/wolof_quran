import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/presentation/cubits/free_reading_cubit.dart';

import '../support/fake_free_reading_repository.dart';

void main() {
  var today = const LocalDate(2026, 12, 24);
  late FakeFreeReadingRepository repository;
  late FreeReadingCubit cubit;

  setUp(() {
    today = const LocalDate(2026, 12, 24);
    repository = FakeFreeReadingRepository();
    cubit = FreeReadingCubit(repository: repository, today: () => today);
  });
  tearDown(() => cubit.close());

  test('starts from what was read earlier today', () async {
    await repository.add(today, page: 7);
    await repository.add(today.addDays(-1), page: 8);
    await cubit.load();
    expect((cubit.isCounted(7), cubit.isCounted(8)), (true, false));
  });

  test('after midnight, the same page counts again', () async {
    await cubit.addPage(7, active: const Duration(seconds: 40));
    expect(cubit.isCounted(7), isTrue);

    today = today.addDays(1);
    expect(cubit.isCounted(7), isFalse);
    await cubit.addPage(7);
    expect(cubit.isCounted(7), isTrue);
    expect(repository.stored.length, 2);
    expect(
      repository.stored[today.addDays(-1)]!.active,
      const Duration(seconds: 40),
    );
  });

  test('a database that fails never breaks the reader', () async {
    repository.broken = true;
    await cubit.load();
    await cubit.addPage(7);
    await cubit.addTime(const Duration(seconds: 5));
    await cubit.removePage(7);
    expect(cubit.isCounted(7), isFalse);
  });

  test('a write that ends after the cubit is closed is kept', () async {
    final write = cubit.addPage(7);
    await cubit.close();
    await write;
    expect(repository.stored[today]!.pages, {7});
  });
}
