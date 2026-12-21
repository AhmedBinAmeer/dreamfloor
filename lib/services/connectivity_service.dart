import 'package:connectivity_plus/connectivity_plus.dart';

/// Tells the app whether the phone has a network (Wi-Fi, mobile data, ...).
/// It cannot tell whether that network really reaches the internet.
class ConnectivityService {
  final Connectivity _connectivity = Connectivity();

  Future<bool> isOnline() async {
    return _hasNetwork(await _connectivity.checkConnectivity());
  }

  /// A Stream: a new value arrives every time the network changes.
  Stream<bool> get onlineChanges =>
      _connectivity.onConnectivityChanged.map(_hasNetwork);

  // The plugin gives a list, because a phone can have several networks.
  bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }
}
