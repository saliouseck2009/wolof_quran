import 'package:connectivity_plus/connectivity_plus.dart';

enum NetworkKind { wifi, mobile, offline }

/// How the phone is connected now, and each time it changes.
abstract class AudioNetwork {
  Future<NetworkKind> current();
  Stream<NetworkKind> get changes;
}

class DeviceAudioNetwork implements AudioNetwork {
  DeviceAudioNetwork([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<NetworkKind> current() async =>
      _kindOf(await _connectivity.checkConnectivity());

  @override
  Stream<NetworkKind> get changes =>
      _connectivity.onConnectivityChanged.map(_kindOf).distinct();

  static NetworkKind _kindOf(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet)) {
      return NetworkKind.wifi;
    }
    return results.every((result) => result == ConnectivityResult.none)
        ? NetworkKind.offline
        : NetworkKind.mobile;
  }
}
