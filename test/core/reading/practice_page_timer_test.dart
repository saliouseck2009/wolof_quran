import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/practice_page_timer.dart';

void main() {
  late List<int> read;
  late PracticePageTimer timer;

  setUp(() {
    read = [];
    timer = PracticePageTimer(onPageRead: read.add);
  });

  test('a page shown 5 seconds counts once', () {
    fakeAsync((async) {
      timer.onPageShown(10);
      async.elapse(const Duration(seconds: 4));
      expect(read, isEmpty);
      async.elapse(const Duration(seconds: 1));
      expect(read, [10]);
      async.elapse(const Duration(minutes: 1));
      expect(read, [10]);
    });
  });

  test('a page flipped past does not count', () {
    fakeAsync((async) {
      timer.onPageShown(10);
      async.elapse(const Duration(seconds: 2));
      timer.onPageShown(11);
      async.elapse(const Duration(seconds: 5));
      expect(read, [11]);
    });
  });

  test('hidden: the count stops and starts again from zero', () {
    fakeAsync((async) {
      timer.onPageShown(10);
      async.elapse(const Duration(seconds: 4));
      timer.setVisible(false);
      async.elapse(const Duration(minutes: 1));
      expect(read, isEmpty);
      timer.setVisible(true);
      async.elapse(const Duration(seconds: 4));
      expect(read, isEmpty);
      async.elapse(const Duration(seconds: 1));
      expect(read, [10]);
    });
  });

  test('a page counted is not counted again when shown again', () {
    fakeAsync((async) {
      timer.onPageShown(10);
      async.elapse(const Duration(seconds: 5));
      timer
        ..setVisible(false)
        ..setVisible(true);
      async.elapse(const Duration(seconds: 5));
      expect(read, [10]);
      timer.onPageShown(11);
      timer.onPageShown(10);
      async.elapse(const Duration(seconds: 5));
      expect(read, [10, 10], reason: 'coming back to a page is a new read');
    });
  });

  test('dispose cancels the count', () {
    fakeAsync((async) {
      timer.onPageShown(10);
      timer.dispose();
      async.elapse(const Duration(seconds: 10));
      expect(read, isEmpty);
    });
  });
}
