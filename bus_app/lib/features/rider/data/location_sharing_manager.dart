import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../../firebase_options.dart';
import 'package:uuid/uuid.dart';
import '../../../core/data/bus_routes.dart';
import '../../../core/constants/strings.dart';

/// Singleton that manages location sharing across the entire app lifecycle.
/// Sharing continues even when the user navigates away from the sharing page.
class LocationSharingManager with WidgetsBindingObserver {
  // Singleton
  static final LocationSharingManager _instance = LocationSharingManager._();
  static LocationSharingManager get instance => _instance;
  LocationSharingManager._() {
    WidgetsBinding.instance.addObserver(this);
  }

  late final DatabaseReference _dbRef = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: DefaultFirebaseOptions.currentPlatform.databaseURL,
  ).ref();

  String _busId = const Uuid().v4();
  String get busId => _busId;

  bool _isSharing = false;
  bool get isSharing => _isSharing;

  String _selectedLine = 'Ligne 3';
  String get selectedLine => _selectedLine;
  set selectedLine(String val) {
    if (!_isSharing) _selectedLine = val;
  }

  Position? _lastPosition;
  Position? get lastPosition => _lastPosition;

  Position? _startPosition;
  DateTime? _startTime;
  StreamSubscription<Position>? _positionStream;

  // ── Stationary / idle detection ─────────────────────────────────────────
  /// If the bus stays within this radius of the last "significant" point we
  /// treat it as stationary (parked, traffic light, terminus dwell, GPS jitter).
  static const double _kStationaryRadiusMeters = 80;

  /// After this much time without any meaningful displacement we auto-stop
  /// sharing so we don't keep writing to Firebase for nothing.
  static const Duration _kAutoStopAfter = Duration(minutes: 10);

  /// Throttle Firebase writes to at most one every N seconds while stationary.
  static const Duration _kStationaryWriteInterval = Duration(seconds: 60);

  /// Minimum interval between Firebase writes while moving.
  static const Duration _kMovingWriteInterval = Duration(seconds: 3);

  Position? _lastSignificantPosition;
  DateTime? _lastSignificantTime;

  String? _nearestStopName;
  String? get nearestStopName => _nearestStopName;

  String? _direction;
  String? get direction => _direction;

  int? _previousStopIdx;
  DateTime? _lastFirebaseUpdateTime;
  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _sessionResolved = false;

  // Stream to notify UI of state changes
  final StreamController<void> _updateStream =
      StreamController<void>.broadcast();
  Stream<void> get updates => _updateStream.stream;

  void _notifyListeners() {
    if (!_updateStream.isClosed) _updateStream.add(null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isSharing) return;

    if (state == AppLifecycleState.paused) {
      debugPrint(
          'App going to background. True foreground service keeps tracking active.');
      if (_lastPosition != null) {
        _updateLocation(_lastPosition!, true); // Final holding update
      }
    } else if (state == AppLifecycleState.resumed) {
      debugPrint('App resumed.');
    }
  }

  /// Look for an active bus on the same line within ~150m of [position].
  Future<String?> _findExistingBusSession(Position position) async {
    try {
      final snapshot = await _dbRef.child('buses/$_selectedLine').get();
      if (!snapshot.exists || snapshot.value == null) return null;

      final dynamic rawData = snapshot.value;
      if (rawData is! Map) return null;

      final now = DateTime.now().toUtc();

      for (final entry in rawData.entries) {
        final value = entry.value;
        if (value is! Map) continue;
        final bus = Map<String, dynamic>.from(value);

        if (bus['is_active'] != true) continue;
        if (bus['is_simulated'] == true) continue;

        final String? lastUpdatedStr = bus['last_updated']?.toString();
        if (lastUpdatedStr == null) continue;
        final DateTime? lastUpdated = DateTime.tryParse(lastUpdatedStr);
        if (lastUpdated == null) continue;
        if (now.difference(lastUpdated).inMinutes > 5) continue;

        if (bus['latitude'] == null || bus['longitude'] == null) continue;

        final double busLat = (bus['latitude'] as num).toDouble();
        final double busLng = (bus['longitude'] as num).toDouble();
        final double dist = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          busLat,
          busLng,
        );

        if (dist < 150) {
          debugPrint(
              'Joining existing bus session: ${entry.key} (${dist.toStringAsFixed(0)}m away)');
          return entry.key.toString();
        }
      }
    } catch (e) {
      debugPrint('Error finding existing bus session: $e');
    }
    return null;
  }

  Future<void> start(String line) async {
    if (_isSharing) return;

    _errorMessage = null;
    _selectedLine = line;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _errorMessage = permission == LocationPermission.deniedForever
          ? AppStrings.shErrPermPerm
          : AppStrings.shErrPerm;
      _notifyListeners();
      return;
    }

    await _positionStream?.cancel();
    _busId = const Uuid().v4();
    _sessionResolved = false;
    _isSharing = true;
    _startPosition = null;
    _startTime = null;
    _nearestStopName = null;
    _direction = null;
    _previousStopIdx = null;
    _lastSignificantPosition = null;
    _lastSignificantTime = null;
    _lastFirebaseUpdateTime = null;
    _notifyListeners();

    late LocationSettings locationSettings;
    if (defaultTargetPlatform == TargetPlatform.android) {
      locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        intervalDuration: const Duration(seconds: 5),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationText: "Sharing bus location in background",
          notificationTitle: "Bus App actively sharing",
          enableWakeLock: true,
        ),
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      locationSettings = AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.automotiveNavigation,
        distanceFilter: 10,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    } else {
      locationSettings = const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      );
    }

    _positionStream = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) async {
        if (!_sessionResolved) {
          _sessionResolved = true;
          try {
            final existingId = await _findExistingBusSession(position);
            if (existingId != null) {
              _busId = existingId;
              debugPrint('Joined existing bus session: $_busId');
            } else {
              debugPrint('Created new bus session: $_busId');
            }
          } catch (e) {
            debugPrint('Session lookup failed, using new ID: $e');
          }
        }
        _updateLocation(position, true);
      },
      onError: (e) {
        debugPrint('Location Error: $e');
        _isSharing = false;
        _errorMessage = AppStrings.shErrGps;
        stop(); // fire-and-forget; notify synchronously below
        _notifyListeners();
      },
    );

    // Also try to get a quick initial position
    try {
      Position current = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 5));
      if (!_sessionResolved) {
        _sessionResolved = true;
        final existingId = await _findExistingBusSession(current);
        if (existingId != null) _busId = existingId;
      }
      _updateLocation(current, true);
    } catch (e) {
      debugPrint('Initial position unavailable (will use stream): $e');
    }
  }

  Future<void> stop() async {
    await _positionStream?.cancel();
    _positionStream = null;
    _isSharing = false;

    try {
      final double distanceMoved =
          (_startPosition != null && _lastPosition != null)
              ? Geolocator.distanceBetween(
                  _startPosition!.latitude,
                  _startPosition!.longitude,
                  _lastPosition!.latitude,
                  _lastPosition!.longitude)
              : 0.0;

      if (distanceMoved > 200) {
        // The bus moved along the trajectory, mark it as estimated instead of completely dead
        await _dbRef.child('buses/$_selectedLine/$_busId').update({
          'is_active': false,
          'is_estimated': true,
          'last_active_time': DateTime.now().toUtc().toIso8601String(),
        });
      } else {
        // Barely moved (or stopped immediately), set as not active and not estimated
        await _dbRef.child('buses/$_selectedLine/$_busId').update({
          'is_active': false,
          'is_estimated': false,
        });
      }
    } catch (e) {
      debugPrint('Error updating bus status: $e');
    }

    _notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    _notifyListeners();
  }

  void _updateLocation(Position position, bool isActive) {
    _startPosition ??= position;
    _startTime ??= DateTime.now();
    _lastSignificantPosition ??= position;
    _lastSignificantTime ??= DateTime.now();

    final now = DateTime.now();

    // Enforce minimum movement requirement: if sharing for > 45 seconds
    // and moved less than 15 meters, abort as invalid sharing.
    final double distFromStart = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      _startPosition!.latitude,
      _startPosition!.longitude,
    );
    if (isActive &&
        now.difference(_startTime!).inSeconds > 45 &&
        distFromStart < 15) {
      debugPrint(
          'LocationSharingManager: no movement detected after 45s. Stopping sharing.');
      _isSharing = false;
      _errorMessage = AppStrings.shAutoStopIdle;
      stop();
      _notifyListeners();
      return;
    }

    // Stationary detection: how far have we drifted from the last
    // "significant" anchor point?
    final double driftFromAnchor = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      _lastSignificantPosition!.latitude,
      _lastSignificantPosition!.longitude,
    );
    final bool movedSignificantly = driftFromAnchor > _kStationaryRadiusMeters;

    if (movedSignificantly) {
      _lastSignificantPosition = position;
      _lastSignificantTime = now;
    } else if (isActive &&
        now.difference(_lastSignificantTime!) > _kAutoStopAfter) {
      // Bus has been stationary too long → auto-stop and surface a message.
      debugPrint(
          'LocationSharingManager: stationary for >${_kAutoStopAfter.inMinutes}min, auto-stopping.');
      // Flip flags + set message synchronously so the UI sees the stopped
      // state and the explanation in a single rebuild. stop() fires the
      // Firebase write in the background.
      _isSharing = false;
      _errorMessage = AppStrings.shAutoStopIdle;
      stop();
      _notifyListeners();
      return;
    }

    // Throttle Firebase writes: tighter while moving, much looser while parked.
    final Duration minInterval =
        movedSignificantly ? _kMovingWriteInterval : _kStationaryWriteInterval;
    final bool shouldUpdate = _lastFirebaseUpdateTime == null ||
        now.difference(_lastFirebaseUpdateTime!) >= minInterval;
    if (!shouldUpdate && isActive) return;
    _lastFirebaseUpdateTime = now;

    final route = amalWayAgadirRoutes[_selectedLine];
    String? nearestStopName;
    int? nearestStopId;
    String? detectedDirection;

    if (route != null) {
      final nearestStop =
          route.getNearestStop(position.latitude, position.longitude);
      nearestStopName = nearestStop.name;
      nearestStopId = nearestStop.id;

      final currentIdx =
          route.getNearestStopIndex(position.latitude, position.longitude);
      detectedDirection =
          route.getDirectionFromMotion(_previousStopIdx, currentIdx);
      if (_previousStopIdx == null || _previousStopIdx != currentIdx) {
        _previousStopIdx = currentIdx;
      }

      // Auto-stop at terminus
      final distFromStart = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        _startPosition!.latitude,
        _startPosition!.longitude,
      );

      if (distFromStart > 500 &&
          (currentIdx == 0 || currentIdx == route.stops.length - 1)) {
        final termDist = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          route.stops[currentIdx].lat,
          route.stops[currentIdx].lng,
        );
        if (termDist < 150) {
          stop();
          return;
        }
      }
    }

    _lastPosition = position;
    _nearestStopName = nearestStopName;
    _direction = detectedDirection;
    _notifyListeners();

    _dbRef.child('buses/$_selectedLine/$_busId').set({
      'latitude': position.latitude,
      'longitude': position.longitude,
      'timestamp': ServerValue.timestamp,
      'last_updated': DateTime.now().toUtc().toIso8601String(),
      'is_active': isActive,
      'destination': detectedDirection,
      'nearest_stop_name': nearestStopName,
      'nearest_stop_id': nearestStopId,
    }).then((_) {
      debugPrint('Broadcasting success to: buses/$_selectedLine/$_busId');
    }).catchError((e) {
      debugPrint('BROADCAST ERROR: $e');
    });
  }
}
