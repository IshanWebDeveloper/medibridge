import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final onlineProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  final first = await connectivity.checkConnectivity();
  yield !first.contains(ConnectivityResult.none);
  yield* connectivity.onConnectivityChanged.map(
    (results) => !results.contains(ConnectivityResult.none),
  );
});
