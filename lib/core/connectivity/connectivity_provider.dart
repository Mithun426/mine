import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final connectivityProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  bool hasConnection(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  yield hasConnection(await connectivity.checkConnectivity());
  await for (final results in connectivity.onConnectivityChanged) {
    yield hasConnection(results);
  }
});
