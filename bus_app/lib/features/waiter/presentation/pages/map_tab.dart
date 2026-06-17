import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/strings.dart';
import '../../../../common/widgets/system_options_sheet.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/data/bus_routes.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../../../firebase_options.dart';

class MapTab extends StatefulWidget {
  final void Function(int)? onNavigate;
  const MapTab({super.key, this.onNavigate});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  // Center of Agadir
  final LatLng _center = const LatLng(30.4278, -9.5981);
  BusRoute? _searchedLineRoute;
  late final DatabaseReference _dbRef;

  @override
  void initState() {
    super.initState();
    _dbRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: DefaultFirebaseOptions.currentPlatform.databaseURL,
    ).ref();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1522),
      body: Stack(
        children: [
          // Flutter Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 13.0,
            ),
            children: [
              TileLayer(
                // Use a dark map tile provider. For production, consider Mapbox or Stadia dark tiles.
                // Here using OSM standard but we'll apply a color filter to make it dark.
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.agadir.busapp',
                tileBuilder: (context, tileWidget, tile) {
                  return ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      -1,  0,  0, 0, 255,
                       0, -1,  0, 0, 255,
                       0,  0, -1, 0, 255,
                       0,  0,  0, 1,   0,
                    ]),
                    child: tileWidget,
                  );
                },
              ),
              if (_searchedLineRoute != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _searchedLineRoute!.stops.map((s) => LatLng(s.lat, s.lng)).toList(),
                      color: AppColors.primary.withValues(alpha: 0.6),
                      strokeWidth: 5.0,
                    ),
                  ],
                ),
              StreamBuilder<DatabaseEvent>(
                stream: _dbRef.child('buses').onValue,
                builder: (context, snapshot) {
                  List<Marker> markers = [];
                  if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                    final rawData = snapshot.data!.snapshot.value;
                    if (rawData is Map) {
                      final now = DateTime.now().toUtc();
                      rawData.forEach((lineKey, lineData) {
                        // Only show buses for lines that exist in our routes
                        if (!amalWayAgadirRoutes.containsKey(lineKey.toString())) return;
                        if (lineData is Map) {
                          lineData.forEach((busId, busData) {
                            if (busData is Map) {
                              final isActive = busData['is_active'] == true;
                              final isSimulated = busData['is_simulated'] == true;
                              if (!isActive && !isSimulated) return;

                              final lat = busData['latitude'];
                              final lng = busData['longitude'];
                              if (lat == null || lng == null) return;

                              final lastUpdatedStr = busData['last_updated']?.toString();
                              if (lastUpdatedStr != null) {
                                final lastUpdated = DateTime.tryParse(lastUpdatedStr);
                                if (lastUpdated != null) {
                                  if (now.difference(lastUpdated.toUtc()).inMinutes > 5) return;
                                }
                              }

                              String displayLine = lineKey.toString().replaceAll('Ligne ', 'L');
                              markers.add(_buildMapMarker(displayLine, LatLng((lat as num).toDouble(), (lng as num).toDouble())));
                            }
                          });
                        }
                      });
                    }
                  }
                  return MarkerLayer(markers: markers);
                },
              ),
            ],
          ),
          
          SafeArea(
            child: Column(
              children: [
                // Top Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Row(
                    children: [
                      const Text(
                        AppStrings.titleAgadirTransit,
                        style: TextStyle(
                          color: AppColors.primary, // Cyan
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.settings_rounded, color: AppColors.primary),
                        onPressed: () {
                          SystemOptionsSheet.show(context);
                        },
                      ),
                    ],
                  ),
                ),
                
                // Search Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B2333), // dark surface
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: AppShadow.pop,
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                            decoration: const InputDecoration(
                              hintText: AppStrings.mapSearchLine,
                              hintStyle: TextStyle(
                                color: AppColors.textMutedDark,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                            onSubmitted: (value) async {
                              final lineKey = 'Ligne $value';
                              final route = amalWayAgadirRoutes[lineKey];
                              final scaffoldMessenger = ScaffoldMessenger.of(context);
                              if (route != null) {
                                try {
                                  final pos = await Geolocator.getCurrentPosition(
                                    desiredAccuracy: LocationAccuracy.high,
                                  ).timeout(const Duration(seconds: 5));
                                  final nearest = route.getNearestStop(pos.latitude, pos.longitude);
                                  setState(() {
                                    _searchedLineRoute = route;
                                  });
                                  _mapController.move(LatLng(nearest.lat, nearest.lng), 15.0);
                                  scaffoldMessenger.showSnackBar(
                                    SnackBar(content: Text('A9rab ma7ata d $lineKey: ${nearest.name}')),
                                  );
                                } catch (e) {
                                  scaffoldMessenger.showSnackBar(
                                    const SnackBar(content: Text('T2ked bli GPS khdam!')),
                                  );
                                }
                              } else {
                                scaffoldMessenger.showSnackBar(
                                  SnackBar(content: Text('Ligne $value ma kayna ch!')),
                                );
                              }
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () {
                              final value = _searchController.text.trim();
                              if (value.isEmpty) return;
                              final lineKey = 'Ligne $value';
                              final route = amalWayAgadirRoutes[lineKey];
                              final scaffoldMessenger = ScaffoldMessenger.of(context);
                              if (route != null) {
                                Geolocator.getCurrentPosition(
                                  desiredAccuracy: LocationAccuracy.high,
                                ).timeout(const Duration(seconds: 5)).then((pos) {
                                  final nearest = route.getNearestStop(pos.latitude, pos.longitude);
                                  setState(() {
                                    _searchedLineRoute = route;
                                  });
                                  _mapController.move(LatLng(nearest.lat, nearest.lng), 15.0);
                                  scaffoldMessenger.showSnackBar(
                                    SnackBar(content: Text('A9rab ma7ata d $lineKey: ${nearest.name}')),
                                  );
                                }).catchError((_) {
                                  scaffoldMessenger.showSnackBar(
                                    const SnackBar(content: Text('T2ked bli GPS khdam!')),
                                  );
                                });
                              } else {
                                scaffoldMessenger.showSnackBar(
                                  SnackBar(content: Text('Ligne $value ma kayna ch!')),
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.search_rounded, color: AppColors.primary, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // Live traffic
                Padding(
                  padding: const EdgeInsets.only(top: 16, right: 20),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B2333),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            AppStrings.mapLiveTraffic,
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                
                // My location fab
                Padding(
                  padding: const EdgeInsets.only(top: 12, right: 20),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: () {
                        _mapController.move(_center, 14.0);
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1B2333),
                          shape: BoxShape.circle,
                          boxShadow: AppShadow.soft,
                        ),
                        child: const Icon(Icons.my_location_rounded, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ),
                
                const Spacer(),
                
                // Bottom Cards
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    children: [
                      // Katsna Tobis Card
                      GestureDetector(
                        onTap: () => widget.onNavigate?.call(1),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B2333),
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            boxShadow: AppShadow.pop,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.directions_bus_rounded, color: Colors.white),
                              ),
                              const SizedBox(width: 16),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppStrings.mapKatsnaTobis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      AppStrings.mapTrackNearby,
                                      style: TextStyle(
                                        color: AppColors.textMutedDark,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded, color: AppColors.textMutedDark),
                            ],
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 12),
                      
                      // Wach rakb Tobis Card
                      GestureDetector(
                        onTap: () => widget.onNavigate?.call(2),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B2333),
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            boxShadow: AppShadow.pop,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.sensors_rounded, color: AppColors.primary),
                              ),
                              const SizedBox(width: 16),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppStrings.mapWachRakb,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      AppStrings.mapShareRide,
                                      style: TextStyle(
                                        color: AppColors.textMutedDark,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 8),
                              const Icon(Icons.chevron_right_rounded, color: AppColors.textMutedDark),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Marker _buildMapMarker(String line, LatLng point) {
    return Marker(
      point: point,
      width: 44,
      height: 44,
      child: Column(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            child: const Icon(Icons.directions_bus_rounded, color: AppColors.primary, size: 14),
          ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF1B2333),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              line,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
