import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../services/api_service.dart';
import 'auth_provider.dart';

class LocationProvider with ChangeNotifier {
  AuthProvider? _authProvider;
  Timer? _timer;
  final ApiService _apiService = ApiService();

  // Default fallback (Cairo)
  final Position _defaultPosition = Position(
    latitude: 30.0444, longitude: 31.2357, timestamp: DateTime.now(),
    accuracy: 0, altitude: 0, heading: 0, speed: 0, speedAccuracy: 0,
    altitudeAccuracy: 0, headingAccuracy: 0,
  );

  Position? _currentPosition;
  String _status = "You are Offline";
  bool _isOnline = false;

  Position? get currentPosition => _currentPosition;
  String get status => _status;
  bool get isOnline => _isOnline;

  void updateAuth(AuthProvider auth) {
    _authProvider = auth;
    // Security: Stop tracking if user logs out
    if (!auth.isAuthenticated) {
      _isOnline = false;
      stopTracking();
    }
  }

  // --- MAIN TOGGLE BUTTON ACTION ---
  Future<void> toggleOnlineStatus() async {
    if (_isOnline) {
      // GOING OFFLINE
      _isOnline = false;
      _status = "You are Offline";
      stopTracking();
    } else {
      // GOING ONLINE
      _isOnline = true;
      _status = "Going Online...";
      notifyListeners();

      // 1. Send FCM Token immediately
      await _sendFCMTokenToApi();

      // 2. Start GPS Tracking
      await startTracking();
    }
    notifyListeners();
  }

  Future<void> _sendFCMTokenToApi() async {
    try {
      String? token = await FirebaseMessaging.instance.getToken();
      if (token != null && _authProvider?.accessToken != null) {
        debugPrint("📲 [FCM] Token Fetched: $token");
        await _apiService.updateFCMToken(_authProvider!.accessToken!, token);
      } else {
        debugPrint("⚠️ [FCM] Failed to get token or missing auth.");
      }
    } catch (e) {
      debugPrint("❌ [FCM] Error getting token: $e");
    }
  }

  Future<void> startTracking() async {
    if (!_isOnline) return;

    _status = "Checking GPS...";
    notifyListeners();

    try {
      // Permission Check (3s Timeout to prevent stuck screen)
      LocationPermission permission = await Geolocator.checkPermission()
          .timeout(const Duration(seconds: 3), onTimeout: () => LocationPermission.denied);

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 3), onTimeout: () => LocationPermission.denied);
      }

      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        _forceDefaultLocation("Permission Denied (Online Mode)");
        return;
      }

      // Get Initial Location
      _status = "Acquiring Signal...";
      notifyListeners();

      _currentPosition = await Geolocator.getCurrentPosition()
          .timeout(const Duration(seconds: 5));

      _status = "Online & Tracking";
      notifyListeners();

      // Start the 5-second Loop
      _startTimer();

    } catch (e) {
      debugPrint("GPS Error: $e");
      _forceDefaultLocation("GPS Signal Weak (Online Mode)");
    }
  }

  void _forceDefaultLocation(String reason) {
    if (!_isOnline) return;
    _currentPosition = _defaultPosition;
    _status = reason;
    notifyListeners();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (_isOnline) {
      // Run once immediately
      _sendLocation();
      // Then every 5 seconds
      _timer = Timer.periodic(const Duration(seconds: 5), (_) => _sendLocation());
    }
  }

  Future<void> _sendLocation() async {
    if (!_isOnline) return;

    try {
      Position realPosition = await Geolocator.getCurrentPosition(
          timeLimit: const Duration(seconds: 2)
      );
      _currentPosition = realPosition;
      _status = "Online & Tracking";
      notifyListeners(); // Updates UI

      // Send to API
      if (_authProvider?.accessToken != null) {
        await _apiService.updateDriverLocation(
          token: _authProvider!.accessToken!,
          latitude: realPosition.latitude,
          longitude: realPosition.longitude,
          speed: realPosition.speed,
          heading: realPosition.heading,
          accuracy: realPosition.accuracy,
        );
      }

    } catch (e) {
      // Use last known position if real GPS fails momentarily
    }
  }

  void stopTracking() {
    _timer?.cancel();
    _timer = null;
    _currentPosition = null;
    notifyListeners();
  }
}