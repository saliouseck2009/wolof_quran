import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/app_version.dart';

void main() {
  test('compares app versions part by part, without the build number', () {
    expect(compareAppVersions('1.4.1', '1.5.0'), isNegative);
    expect(compareAppVersions('1.5.0+19', '1.5.0'), 0);
    expect(compareAppVersions('1.10.0', '1.9.9'), isPositive);
    expect(compareAppVersions('1.5', '1.5.0'), 0);
    expect(compareAppVersions('2.0.0', '1.99.99+1'), isPositive);
    expect(compareAppVersions('1.0.0', '0.0.0'), isPositive);
  });
}
