import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  bool _isOnline = true;
  Timer? _connectionTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  bool get isOnline => _isOnline;

  Future<void> initialize() async {
    // Gunakan connectivity_plus untuk check koneksi real
    final connectivityResults = await Connectivity().checkConnectivity();
    _isOnline = !connectivityResults.contains(ConnectivityResult.none);
    
    print("🌐 Real connectivity status: $_isOnline");

    // Listen to connectivity changes
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      _isOnline = !results.contains(ConnectivityResult.none);
      print("🔄 Connectivity changed: $_isOnline");
    });
  }

  Future<void> _checkConnection() async {
    try {
      final connectivityResults = await Connectivity().checkConnectivity();
      _isOnline = !connectivityResults.contains(ConnectivityResult.none);
    } catch (e) {
      _isOnline = false;
    }
  }

  void dispose() {
    _connectionTimer?.cancel();
    _connectivitySubscription?.cancel();
  }
}
