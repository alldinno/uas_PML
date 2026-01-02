import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ConnectivityStatus { online, offline }

final connectivityProvider = StreamProvider<ConnectivityStatus>((ref) async* {
  final connectivity = Connectivity();
  
  // 1. Ambil status awal (hasilnya berupa LIST)
  final List<ConnectivityResult> initialStatus = await connectivity.checkConnectivity();
  yield _getStatus(initialStatus);

  // 2. Pantau perubahan (hasilnya juga LIST)
  await for (final List<ConnectivityResult> status in connectivity.onConnectivityChanged) {
    yield _getStatus(status);
  }
});

// PERHATIKAN BAGIAN INI:
// Input harus 'List<ConnectivityResult>', BUKAN 'ConnectivityResult' saja.
ConnectivityStatus _getStatus(List<ConnectivityResult> result) {
  if (result.contains(ConnectivityResult.mobile) || 
      result.contains(ConnectivityResult.wifi) ||
      result.contains(ConnectivityResult.ethernet)) {
    return ConnectivityStatus.online;
  }
  return ConnectivityStatus.offline;
}