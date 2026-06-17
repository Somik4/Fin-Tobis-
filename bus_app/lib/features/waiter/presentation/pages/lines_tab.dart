import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/data/bus_routes.dart';
import '../../../../firebase_options.dart';
import '../../../../common/widgets/system_options_sheet.dart';

class LinesTab extends StatefulWidget {
  const LinesTab({super.key});

  @override
  State<LinesTab> createState() => _LinesTabState();
}

class _LinesTabState extends State<LinesTab> {
  late String _selectedLine;
  late List<String> _lines;
  late final DatabaseReference _dbRef;

  Position? _userPosition;
  Timer? _timer;
  String? _selectedDirection;
  String? _detectedStopName;
  int? _userStopIdx;
  double? _distanceToNearestStop;
  bool _manualStopOverride = false;
  
  final Map<String, Map<String, dynamic>> _previousBusData = {};

  // Dynamic alert from Firebase
  String _alertTitle = AppStrings.linesTransitAlert;
  String _alertText = AppStrings.linesAlertText;
  bool _alertEnabled = true;

  @override
  void initState() {
    super.initState();
    _lines = availableLines;
    _selectedLine = _lines.isNotEmpty ? _lines.first : 'Ligne 3';
    _getUserLocation();
    _dbRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: DefaultFirebaseOptions.currentPlatform.databaseURL,
    ).ref();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        final updated = availableLines;
        if (updated.length != _lines.length) {
          _lines = updated;
          if (!_lines.contains(_selectedLine) && _lines.isNotEmpty) {
            _selectedLine = _lines.first;
          }
        }
        setState(() {});
      }
    });
    _listenToAlerts();
  }

  void _listenToAlerts() {
    _dbRef.child('alerts/current').onValue.listen((event) {
      if (!mounted) return;
      final data = event.snapshot.value;
      if (data is Map) {
        setState(() {
          _alertTitle = data['title']?.toString() ?? AppStrings.linesTransitAlert;
          _alertText = data['message']?.toString() ?? AppStrings.linesAlertText;
          _alertEnabled = data['enabled'] != false;
        });
      }
    });
  }

  Future<void> _getUserLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        Position pos = await Geolocator.getCurrentPosition();
        if (mounted) {
          setState(() {
            _userPosition = pos;
            _updateDetectedStop();
          });
        }
      }
    } catch (e) {
      debugPrint('Error getting user location: $e');
    }
  }

  void _updateDetectedStop() {
    if (_userPosition == null || _manualStopOverride) return;
    final route = amalWayAgadirRoutes[_selectedLine];
    if (route == null) return;
    final nearestStop =
        route.getNearestStop(_userPosition!.latitude, _userPosition!.longitude);
    final dist = route.distanceToNearestStop(
        _userPosition!.latitude, _userPosition!.longitude);
    final idx = route.getNearestStopIndex(
        _userPosition!.latitude, _userPosition!.longitude);
    _detectedStopName = nearestStop.name;
    _userStopIdx = idx;
    _distanceToNearestStop = dist;
  }

  void _showStopPicker(BusRoute route) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 32,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.borderDark,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Text(
              AppStrings.trPickerTitle,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: route.stops.length,
                itemBuilder: (ctx, index) {
                  final stop = route.stops[index];
                  final isSelected = _userStopIdx == index;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.borderDark,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color:
                              isSelected ? Colors.white : AppColors.textMutedDark,
                        ),
                      ),
                    ),
                    title: Text(
                      stop.name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected
                            ? AppColors.primary
                            : Colors.white,
                      ),
                    ),
                    onTap: () {
                      setState(() {
                        _userStopIdx = index;
                        _detectedStopName = stop.name;
                        _manualStopOverride = true;
                      });
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _calculateBusSpeed(Map<String, dynamic> bus) {
    final String busId = bus['id']?.toString() ?? '';
    if (busId.isEmpty) return 6.94;
    final double currentLat = (bus['latitude'] as num).toDouble();
    final double currentLng = (bus['longitude'] as num).toDouble();
    final String currentTime = bus['last_updated']?.toString() ?? '';

    if (_previousBusData.containsKey(busId)) {
      final prev = _previousBusData[busId]!;
      final prevLat = prev['lat'] as double;
      final prevLng = prev['lng'] as double;
      final prevTime = prev['time'] as String;
      final prevDt = DateTime.tryParse(prevTime);
      final curDt = DateTime.tryParse(currentTime);
      if (prevDt != null && curDt != null) {
        final seconds = curDt.difference(prevDt).inSeconds;
        if (seconds > 0) {
          final dist = Geolocator.distanceBetween(
              prevLat, prevLng, currentLat, currentLng);
          final speed = dist / seconds;
          _previousBusData[busId] = {
            'lat': currentLat,
            'lng': currentLng,
            'time': currentTime,
          };
          if (speed > 0.5 && speed < 30) return speed;
        }
      }
    }
    _previousBusData[busId] = {
      'lat': currentLat,
      'lng': currentLng,
      'time': currentTime,
    };
    return 6.94; // fallback 25km/h
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final route = amalWayAgadirRoutes[_selectedLine];
    final directions = route == null ? <String>[] : [route.from, route.to];

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Dropdown header
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceDark,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedLine,
                              dropdownColor: AppColors.surfaceDark,
                              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textMutedDark),
                              isExpanded: true,
                              isDense: true,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                              items: _lines.map((line) {
                                return DropdownMenuItem(
                                  value: line,
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(4),
                                        margin: const EdgeInsets.only(right: 12),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Icon(Icons.directions_bus_rounded, color: AppColors.primary, size: 16),
                                      ),
                                      Text(line),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedLine = val;
                                    _selectedDirection = null;
                                    _manualStopOverride = false;
                                    _updateDetectedStop();
                                  });
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.settings_rounded, color: AppColors.textMutedDark),
                          onPressed: () {
                            SystemOptionsSheet.show(context);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  // Direction pills
                  if (directions.isNotEmpty)
                    Row(
                      children: directions.map((dir) {
                        final isSel = _selectedDirection == dir;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedDirection = isSel ? null : dir),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isSel ? AppColors.primary.withValues(alpha: 0.15) : Colors.transparent,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                border: Border.all(
                                  color: isSel ? AppColors.primary.withValues(alpha: 0.3) : AppColors.borderDark,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                dir,
                                style: TextStyle(
                                  color: isSel ? AppColors.primary : AppColors.textMutedDark,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  
                  // User Stop Card
                  if (route != null && _userPosition != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                              ),
                              child: Icon(
                                _manualStopOverride
                                    ? Icons.edit_location_alt_rounded
                                    : Icons.pin_drop_rounded,
                                size: 20,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _manualStopOverride
                                        ? AppStrings.trStopSelected
                                        : AppStrings.trStopNearest,
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textMutedDark,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _detectedStopName ?? '—',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  if (_distanceToNearestStop != null && _distanceToNearestStop! > 500 && !_manualStopOverride)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 4),
                                      child: Text(
                                        AppStrings.trStopFar,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.warning,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => _showStopPicker(route),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                ),
                                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                              ),
                              child: const Text(
                                AppStrings.trBtnChange,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 32),
                  const Text(
                    AppStrings.linesNearbyTransits,
                    style: TextStyle(
                      color: AppColors.textMutedDark,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            
            // List of buses
            Expanded(
              child: StreamBuilder<DatabaseEvent>(
                stream: _dbRef.child('buses/$_selectedLine').onValue,
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.directions_bus_rounded,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              AppStrings.trEmptyTitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              AppStrings.trEmptyDescNoBuses,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textMutedDark,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final dynamic rawData = snapshot.data!.snapshot.value;
                  List<Map<String, dynamic>> buses = [];

                  if (rawData is Map) {
                    rawData.forEach((key, value) {
                      final bus = Map<String, dynamic>.from(value as Map);
                      bus['id'] = key.toString();
                      buses.add(bus);
                    });
                  } else if (rawData is List) {
                    for (int i = 0; i < rawData.length; i++) {
                      if (rawData[i] != null) {
                        final bus = Map<String, dynamic>.from(rawData[i] as Map);
                        bus['id'] = i.toString();
                        buses.add(bus);
                      }
                    }
                  }

                  final now = DateTime.now().toUtc();
                  List<Map<String, dynamic>> activeBuses = [];
                  List<Map<String, dynamic>> estimatedBuses = [];

                  for (final bus in buses) {
                    final bool isActive = bus['is_active'] == true;
                    final bool isEstimated = bus['is_estimated'] == true;
                    final String? lastUpdatedStr = bus['last_updated']?.toString();
                    DateTime lastUpdated = DateTime.tryParse(lastUpdatedStr ?? '')?.toUtc() ?? DateTime.utc(2000);
                    
                    final minutesOld = now.difference(lastUpdated).inMinutes;
                    final bool hasCoords = bus['latitude'] != null && bus['longitude'] != null;

                    if (!hasCoords) continue;

                    if (isActive) {
                      if (minutesOld < 10) {
                        activeBuses.add(bus);
                      }
                    } else if (isEstimated) {
                      final String? lastActiveTimeStr = bus['last_active_time']?.toString();
                      final DateTime lastActiveTime = DateTime.tryParse(lastActiveTimeStr ?? '')?.toUtc() ?? lastUpdated;
                      final minutesSinceActive = now.difference(lastActiveTime).inMinutes;

                      if (minutesSinceActive < 8) {
                        estimatedBuses.add(bus);
                      }
                    }
                  }

                  List<Map<String, dynamic>> extrapolatedBuses = [];
                  for (final bus in estimatedBuses) {
                    final lastLat = (bus['latitude'] as num).toDouble();
                    final lastLng = (bus['longitude'] as num).toDouble();
                    final String? lastActiveTimeStr = bus['last_active_time']?.toString();
                    final DateTime lastActiveTime = DateTime.tryParse(lastActiveTimeStr ?? '')?.toUtc() ?? now;
                    final elapsedSeconds = now.difference(lastActiveTime).inSeconds;

                    if (route != null) {
                      final lastStopIdx = route.getNearestStopIndex(lastLat, lastLng);
                      final direction = bus['destination']?.toString() ?? route.to;

                      final stopsToMove = elapsedSeconds ~/ 90;
                      final step = (direction == route.to) ? 1 : -1;
                      final int estStopIdx = (lastStopIdx + (stopsToMove * step)).toInt();

                      if (estStopIdx < 0 || estStopIdx >= route.stops.length) {
                        _dbRef.child('buses/$_selectedLine/${bus['id']}/is_estimated').set(false);
                        continue;
                      }

                      final estStop = route.stops[estStopIdx];
                      bus['latitude'] = estStop.lat;
                      bus['longitude'] = estStop.lng;
                      bus['nearest_stop_name'] = estStop.name;
                      bus['nearest_stop_id'] = estStop.id;
                      bus['is_extrapolated_display'] = true;
                      extrapolatedBuses.add(bus);
                    }
                  }

                  List<Map<String, dynamic>> mergedBuses = [...activeBuses];
                  for (final estBus in extrapolatedBuses) {
                    final estLat = estBus['latitude'] as double;
                    final estLng = estBus['longitude'] as double;
                    final estStopIdx = route?.getNearestStopIndex(estLat, estLng) ?? 0;
                    final estDir = estBus['destination']?.toString() ?? '';

                    bool isMerged = false;
                    for (final actBus in activeBuses) {
                      final actLat = (actBus['latitude'] as num).toDouble();
                      final actLng = (actBus['longitude'] as num).toDouble();
                      final actStopIdx = route?.getNearestStopIndex(actLat, actLng) ?? 0;
                      final actDir = actBus['destination']?.toString() ?? '';

                      if (actDir == estDir) {
                        if ((actStopIdx - estStopIdx).abs() <= 2) {
                          isMerged = true;
                          _dbRef.child('buses/$_selectedLine/${estBus['id']}/is_estimated').set(false);
                          break;
                        }
                      }
                    }

                    if (!isMerged) {
                      mergedBuses.add(estBus);
                    }
                  }

                  buses = mergedBuses;

                  final liveIds = buses.map((b) => b['id']?.toString() ?? '').where((s) => s.isNotEmpty).toSet();
                  _previousBusData.removeWhere((id, _) => !liveIds.contains(id));

                  if (_selectedDirection != null && route != null) {
                    buses = buses.where((bus) => bus['destination']?.toString() == _selectedDirection).toList();
                  }

                  if (buses.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppColors.warning.withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.swap_horiz_rounded,
                                color: AppColors.warning,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              AppStrings.trEmptyTitleDirection,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              AppStrings.trEmptyDescDirection,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textMutedDark,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  buses.sort((a, b) {
                    bool aSim = a['is_simulated'] == true;
                    bool bSim = b['is_simulated'] == true;
                    if (aSim != bSim) return aSim ? 1 : -1;
                    DateTime tA = DateTime.tryParse(a['last_updated'] ?? '') ?? DateTime(2000);
                    DateTime tB = DateTime.tryParse(b['last_updated'] ?? '') ?? DateTime(2000);
                    return tB.compareTo(tA);
                  });

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    physics: const BouncingScrollPhysics(),
                    itemCount: buses.length + 1,
                    itemBuilder: (context, index) {
                      if (index == buses.length) {
                        return _buildAlertCard();
                      }
                      final bus = buses[index];
                      return _buildLiveBusCard(bus, route);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertCard() {
    if (!_alertEnabled) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 16, bottom: 40),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.campaign_rounded, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _alertTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _alertText,
                  style: const TextStyle(
                    color: AppColors.textMutedDark,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveBusCard(Map<String, dynamic> bus, BusRoute? route) {
    final lat = (bus['latitude'] as num).toDouble();
    final lng = (bus['longitude'] as num).toDouble();
    final String? lastUpdatedStr = bus['last_updated']?.toString();
    final DateTime lastUpdated = DateTime.tryParse(lastUpdatedStr ?? '')?.toUtc() ?? DateTime.utc(2000);
    final Duration diff = DateTime.now().toUtc().difference(lastUpdated);

    double? distanceInMeters;
    String etaText = '-- ${AppStrings.timeMin}';
    Color etaColor = AppColors.primary;
    final String? destination = bus['destination']?.toString();
    String locationName = bus['nearest_stop_name']?.toString() ?? 'Unknown';
    if ((locationName == 'Unknown' || locationName.isEmpty) && route != null) {
      final busStopIdx = route.getNearestStopIndex(lat, lng);
      locationName = route.stops[busStopIdx].name;
    }

    if (_userPosition != null) {
      distanceInMeters = Geolocator.distanceBetween(_userPosition!.latitude, _userPosition!.longitude, lat, lng);

      if (route != null && _userStopIdx != null) {
        final busStopIdx = route.getNearestStopIndex(lat, lng);
        final busSpeed = _calculateBusSpeed(bus);
        final eta = route.getETAMinutes(busStopIdx, _userStopIdx!, busSpeed);
        final minutes = eta.ceil();

        if (minutes < 1) {
          etaText = AppStrings.timeArriving;
          etaColor = AppColors.etaGood;
        } else if (minutes > 60) {
          etaText = AppStrings.timeOver1h;
          etaColor = AppColors.textMutedDark;
        } else {
          etaText = '$minutes min';
          etaColor = minutes <= 5 ? AppColors.etaGood : minutes <= 15 ? AppColors.etaMedium : AppColors.etaBad;
        }
      } else {
        const double fallbackSpeed = 6.94;
        int minutes = (distanceInMeters / fallbackSpeed / 60).ceil();
        if (minutes < 1) {
          etaText = AppStrings.timeArriving;
          etaColor = AppColors.etaGood;
        } else if (minutes > 60) {
          etaText = AppStrings.timeOver1h;
          etaColor = AppColors.textMutedDark;
        } else {
          etaText = '~$minutes min';
        }
      }
    }

    final bool isLive = diff.inSeconds < 30;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.directions_bus_rounded, color: AppColors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _selectedLine,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (bus['is_extrapolated_display'] == true)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          "ESTIMATED",
                          style: TextStyle(
                            color: AppColors.warning,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    else if (isLive)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          AppStrings.linesLive,
                          style: TextStyle(
                            color: AppColors.success,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded, color: AppColors.textMutedDark, size: 12),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        locationName,
                        style: const TextStyle(
                          color: AppColors.textMutedDark,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (destination != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        const Icon(Icons.arrow_forward_rounded, color: AppColors.textMutedDark, size: 12),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            destination,
                            style: const TextStyle(
                              color: AppColors.textMutedDark,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                etaText,
                style: TextStyle(
                  color: etaColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (distanceInMeters != null)
                Text(
                  distanceInMeters < 1000 
                      ? '${distanceInMeters.toStringAsFixed(0)}m'
                      : '${(distanceInMeters / 1000).toStringAsFixed(1)}km',
                  style: const TextStyle(
                    color: AppColors.textMutedDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
