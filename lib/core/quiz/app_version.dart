/// Compares two app versions such as `1.4.1` or `1.5.0+19`: negative when
/// [a] is older than [b], zero when equal, positive when newer. The build
/// number after `+` is ignored, missing parts count as 0 and a part that
/// is not a number counts as 0.
int compareAppVersions(String a, String b) {
  List<int> parts(String version) => version
      .split('+')
      .first
      .trim()
      .split('.')
      .map((part) => int.tryParse(part) ?? 0)
      .toList();
  final left = parts(a);
  final right = parts(b);
  final length = left.length > right.length ? left.length : right.length;
  for (var i = 0; i < length; i++) {
    final x = i < left.length ? left[i] : 0;
    final y = i < right.length ? right[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}
