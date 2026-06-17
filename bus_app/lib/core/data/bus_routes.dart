import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';

import '../../../firebase_options.dart';

class BusStop {
  final int id;
  final String name;
  final double lat;
  final double lng;

  const BusStop({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
  });
}

class BusRoute {
  final String lineName;
  final String from;
  final String to;
  final List<BusStop> stops;

  const BusRoute({
    required this.lineName,
    required this.from,
    required this.to,
    required this.stops,
  });

  BusStop get firstStop => stops.first;
  BusStop get lastStop => stops.last;

  /// Find the nearest stop to a given lat/lng
  BusStop getNearestStop(double lat, double lng) {
    BusStop nearest = stops.first;
    double minDist = double.infinity;
    for (final stop in stops) {
      final d = Geolocator.distanceBetween(lat, lng, stop.lat, stop.lng);
      if (d < minDist) {
        minDist = d;
        nearest = stop;
      }
    }
    return nearest;
  }

  /// Get the index of the nearest stop
  int getNearestStopIndex(double lat, double lng) {
    int idx = 0;
    double minDist = double.infinity;
    for (int i = 0; i < stops.length; i++) {
      final d =
          Geolocator.distanceBetween(lat, lng, stops[i].lat, stops[i].lng);
      if (d < minDist) {
        minDist = d;
        idx = i;
      }
    }
    return idx;
  }

  /// Get the distance (meters) from a position to the nearest stop
  double distanceToNearestStop(double lat, double lng) {
    double minDist = double.infinity;
    for (final stop in stops) {
      final d = Geolocator.distanceBetween(lat, lng, stop.lat, stop.lng);
      if (d < minDist) minDist = d;
    }
    return minDist;
  }

  /// Determine direction using motion tracking.
  /// Compare previous and current stop indices. If index is increasing → heading toward last stop.
  /// Falls back to proximity-based guess if no previous index is available.
  String getDirectionFromMotion(int? previousStopIdx, int currentStopIdx) {
    if (previousStopIdx == null || previousStopIdx == currentStopIdx) {
      // Not enough data — fallback to index-based guess
      return currentStopIdx < stops.length / 2 ? to : from;
    }
    return currentStopIdx > previousStopIdx ? to : from;
  }

  /// Check if a bus at busStopIdx heading in busDirection will reach targetStopIdx
  bool isBusHeadingToward(
      int busStopIdx, String busDirection, int targetStopIdx) {
    if (busDirection == to) {
      // Bus heading forward (index increasing)
      return targetStopIdx > busStopIdx;
    } else {
      // Bus heading backward (index decreasing)
      return targetStopIdx < busStopIdx;
    }
  }

  /// Calculate ETA in minutes between two stop indices given speed in m/s
  double getETAMinutes(int fromIdx, int toIdx, double speedMps) {
    if (speedMps < 1.0) speedMps = 6.94; // ~25 km/h fallback
    double totalDist = 0;
    final start = fromIdx < toIdx ? fromIdx : toIdx;
    final end = fromIdx < toIdx ? toIdx : fromIdx;
    for (int i = start; i < end; i++) {
      totalDist += Geolocator.distanceBetween(
        stops[i].lat,
        stops[i].lng,
        stops[i + 1].lat,
        stops[i + 1].lng,
      );
    }
    return (totalDist / speedMps) / 60.0;
  }

  /// Total distance of the route in meters
  double get totalDistanceMeters {
    double total = 0;
    for (int i = 0; i < stops.length - 1; i++) {
      total += Geolocator.distanceBetween(
        stops[i].lat,
        stops[i].lng,
        stops[i + 1].lat,
        stops[i + 1].lng,
      );
    }
    return total;
  }
}

Map<String, BusRoute> amalWayAgadirRoutes = {
  // ── Ligne 3: Wilaya - Vallée des Oiseaux → El Houda Terminus ──
  // Goes from the coast area southeast through Talborjt, along Avenue 29 Février,
  // through Dakhla & Lagouira neighborhoods to El Houda
  "Ligne 3": BusRoute(
    lineName: "Ligne 3",
    from: "Wilaya - Vallée des Oiseaux",
    to: "El Houda Terminus",
    stops: const [
      BusStop(
          id: 1,
          name: "Wilaya - Vallée des Oiseaux",
          lat: 30.4196,
          lng: -9.6022),
      BusStop(id: 2, name: "Talborjt Artisanat", lat: 30.4237, lng: -9.5906),
      BusStop(id: 3, name: "Ennahda Mosquée", lat: 30.4218, lng: -9.5852),
      BusStop(id: 4, name: "L'Wafa - L'Qods", lat: 30.4192, lng: -9.5808),
      BusStop(id: 5, name: "Place Hay Assalam", lat: 30.4170, lng: -9.5770),
      BusStop(id: 6, name: "Entrée Hay Assalam", lat: 30.4152, lng: -9.5735),
      BusStop(id: 7, name: "Les Amicales", lat: 30.4138, lng: -9.5696),
      BusStop(id: 8, name: "Les Amicales Mosquée", lat: 30.4120, lng: -9.5660),
      BusStop(
          id: 9,
          name: "Av. 29 Février - Centre de Santé",
          lat: 30.4105,
          lng: -9.5618),
      BusStop(id: 10, name: "La Poste Principale", lat: 30.4088, lng: -9.5580),
      BusStop(id: 11, name: "11 Janvier - Dakhla", lat: 30.4108, lng: -9.5495),
      BusStop(
          id: 12,
          name: "Dakhla Mosquée Abou Baker",
          lat: 30.4095,
          lng: -9.5445),
      BusStop(id: 13, name: "Dakhla L'Fath", lat: 30.4078, lng: -9.5398),
      BusStop(id: 14, name: "Lagouira", lat: 30.4060, lng: -9.5352),
      BusStop(id: 15, name: "Lagouira 2", lat: 30.4042, lng: -9.5310),
      BusStop(id: 16, name: "Lagouira Najah", lat: 30.4025, lng: -9.5268),
      BusStop(id: 17, name: "Anouar Souss", lat: 30.4010, lng: -9.5228),
      BusStop(id: 18, name: "Marin Pêcheur", lat: 30.3998, lng: -9.5188),
      BusStop(
          id: 19, name: "Mansour Eddahbi - Nakhli", lat: 30.3985, lng: -9.5148),
      BusStop(
          id: 20, name: "Iman Boukhari - Tafoukt", lat: 30.3972, lng: -9.5108),
      BusStop(id: 21, name: "Iman Boukhari - ERAC", lat: 30.3958, lng: -9.5070),
      BusStop(id: 22, name: "Lagouira Farha", lat: 30.3945, lng: -9.5035),
      BusStop(id: 23, name: "Complexe Jamal Dorra", lat: 30.3932, lng: -9.4998),
      BusStop(id: 24, name: "ERAC 20 Août", lat: 30.3918, lng: -9.4960),
      BusStop(id: 25, name: "El Houda Banques", lat: 30.3905, lng: -9.4920),
      BusStop(id: 26, name: "Houda Annexe Omrane", lat: 30.3995, lng: -9.5380),
      BusStop(id: 27, name: "El Houda Terminus", lat: 30.3992, lng: -9.5375),
    ],
  ),

  // ── Ligne 20: Place Inezgane → Complexe Commercial Ain Kolea ──
  // Goes from Inezgane center through Hay Nahda, Ait Melloul to Ain Kolea
  "Ligne 20": BusRoute(
    lineName: "Ligne 20",
    from: "Place Inezgane",
    to: "Complexe Commercial Ain Kolea",
    stops: const [
      BusStop(id: 1, name: "Place Inezgane", lat: 30.3553, lng: -9.5363),
      BusStop(
          id: 2, name: "Inezgane Gare Routière", lat: 30.3575, lng: -9.5398),
      BusStop(id: 3, name: "Hay Nahda Inezgane", lat: 30.3610, lng: -9.5432),
      BusStop(id: 4, name: "Hay Salam Inezgane", lat: 30.3580, lng: -9.5480),
      BusStop(id: 5, name: "Route Biougra", lat: 30.3545, lng: -9.5530),
      BusStop(id: 6, name: "Aït Melloul Centre", lat: 30.3340, lng: -9.4997),
      BusStop(id: 7, name: "Aït Melloul Mosquée", lat: 30.3322, lng: -9.4960),
      BusStop(
          id: 8, name: "Hay Mohammadi Aït Melloul", lat: 30.3305, lng: -9.4918),
      BusStop(
          id: 9, name: "Rond-Point Aït Melloul", lat: 30.3288, lng: -9.4880),
      BusStop(
          id: 10,
          name: "Zone Industrielle Aït Melloul",
          lat: 30.3270,
          lng: -9.4842),
      BusStop(id: 11, name: "Quartier Al Massira", lat: 30.3252, lng: -9.4800),
      BusStop(
          id: 12, name: "Hay Ennahda Aït Melloul", lat: 30.3235, lng: -9.4758),
      BusStop(
          id: 13, name: "Souk Tlata Aït Melloul", lat: 30.3218, lng: -9.4715),
      BusStop(id: 14, name: "Ain Kolea Entrée", lat: 30.3200, lng: -9.4672),
      BusStop(
          id: 15,
          name: "Complexe Commercial Ain Kolea",
          lat: 30.3185,
          lng: -9.4630),
    ],
  ),

  // ── Ligne 16: Vallée des Oiseaux → Adrar ──
  // Goes north from coast along the corniche toward Anza and Adrar
  "Ligne 16": BusRoute(
    lineName: "Ligne 16",
    from: "Vallée des Oiseaux",
    to: "Adrar",
    stops: const [
      BusStop(id: 1, name: "Vallée des Oiseaux", lat: 30.4206, lng: -9.5962),
      BusStop(id: 2, name: "Talborjt Artisanat", lat: 30.4179, lng: -9.5928),
      BusStop(id: 3, name: "Talborjt Marché", lat: 30.4161, lng: -9.5904),
      BusStop(id: 4, name: "Avenue Hassan II", lat: 30.4152, lng: -9.5891),
      BusStop(id: 5, name: "Souk El Had", lat: 30.4065, lng: -9.5856),
      BusStop(id: 6, name: "Dakhla L'Fath", lat: 30.3982, lng: -9.5698),
      BusStop(id: 7, name: "Aswak Assalam Dakhla", lat: 30.3925, lng: -9.5604),
      BusStop(id: 8, name: "Tilila Centre", lat: 30.4047, lng: -9.5538),
      BusStop(id: 9, name: "Tilila L'Khawarizmi", lat: 30.4096, lng: -9.5496),
      BusStop(id: 10, name: "Universiapolis", lat: 30.4443, lng: -9.5757),
      BusStop(id: 11, name: "Faculté des Lettres", lat: 30.4467, lng: -9.5750),
      BusStop(id: 12, name: "Faculté des Sciences", lat: 30.4485, lng: -9.5729),
      BusStop(id: 13, name: "Cité Universitaire", lat: 30.4437, lng: -9.5795),
      BusStop(id: 14, name: "Adrar Entrée", lat: 30.4595, lng: -9.5640),
      BusStop(id: 15, name: "Adrar Centre", lat: 30.4615, lng: -9.5626),
      BusStop(id: 16, name: "Adrar Terminus", lat: 30.4632, lng: -9.5615),
    ],
  ),

  // ── Ligne 97: Inezgane Souk → Vallée des Oiseaux ──
  // Goes from Inezgane northwest to Agadir center
  "Ligne 97": BusRoute(
    lineName: "Ligne 97",
    from: "Inezgane Souk",
    to: "Vallée des Oiseaux",
    stops: const [
      BusStop(id: 1, name: "Inezgane Souk", lat: 30.3553, lng: -9.5363),
      BusStop(
          id: 2, name: "Inezgane Gare Routière", lat: 30.3575, lng: -9.5398),
      BusStop(id: 3, name: "Hay Nahda Inezgane", lat: 30.3610, lng: -9.5432),
      BusStop(id: 4, name: "Route Nationale", lat: 30.3650, lng: -9.5468),
      BusStop(id: 5, name: "Aït Melloul Entrée", lat: 30.3695, lng: -9.5510),
      BusStop(id: 6, name: "Cité El Wifaq", lat: 30.3738, lng: -9.5555),
      BusStop(id: 7, name: "Rond-Point Biougra", lat: 30.3780, lng: -9.5598),
      BusStop(id: 8, name: "Tassila", lat: 30.3822, lng: -9.5640),
      BusStop(id: 9, name: "Hay Azrou", lat: 30.3865, lng: -9.5682),
      BusStop(id: 10, name: "Complexe Al Amal", lat: 30.3908, lng: -9.5722),
      BusStop(id: 11, name: "Avenue des FAR", lat: 30.3950, lng: -9.5762),
      BusStop(id: 12, name: "Boulevard Zerktouni", lat: 30.3992, lng: -9.5800),
      BusStop(id: 13, name: "Nouveau Talborjt", lat: 30.4032, lng: -9.5838),
      BusStop(id: 14, name: "Mosquée Hassan II", lat: 30.4068, lng: -9.5870),
      BusStop(id: 15, name: "Centre Ville Agadir", lat: 30.4102, lng: -9.5900),
      BusStop(id: 16, name: "La Poste Agadir", lat: 30.4135, lng: -9.5930),
      BusStop(id: 17, name: "Place Salam", lat: 30.4165, lng: -9.5960),
      BusStop(id: 18, name: "Vallée des Oiseaux", lat: 30.4196, lng: -9.6022),
    ],
  ),

  // ── Ligne 33: Mouquaouama → Tamri Centre ──
  // Goes north along the coastal road to Taghazout and Tamri
  "Ligne 33": BusRoute(
    lineName: "Ligne 33",
    from: "Mouquaouama",
    to: "Tamri Centre",
    stops: const [
      BusStop(id: 1, name: "Mouquaouama", lat: 30.4130, lng: -9.5800),
      BusStop(id: 2, name: "Quartier Industriel", lat: 30.4200, lng: -9.5870),
      BusStop(id: 3, name: "Anza Plage", lat: 30.4340, lng: -9.5910),
      BusStop(id: 4, name: "Cap Ghir Route", lat: 30.4520, lng: -9.6050),
      BusStop(id: 5, name: "Aourir", lat: 30.4910, lng: -9.6560),
      BusStop(id: 6, name: "Taghazout Entrée", lat: 30.5410, lng: -9.7100),
      BusStop(id: 7, name: "Taghazout Centre", lat: 30.5445, lng: -9.7138),
      BusStop(id: 8, name: "Imourane", lat: 30.5650, lng: -9.7340),
      BusStop(id: 9, name: "Km 17", lat: 30.5920, lng: -9.7560),
      BusStop(id: 10, name: "Pointe Ancre", lat: 30.6220, lng: -9.7810),
      BusStop(id: 11, name: "Tamri Entrée", lat: 30.6620, lng: -9.8060),
      BusStop(id: 12, name: "Tamri Centre", lat: 30.6960, lng: -9.8297),
    ],
  ),

  // ── Ligne 34: Wilaya → Bensergao ──
  // Goes south from Wilaya through city center to Bensergao
  "Ligne 34": BusRoute(
    lineName: "Ligne 34",
    from: "Wilaya",
    to: "Bensergao",
    stops: const [
      BusStop(id: 1, name: "Wilaya", lat: 30.4225, lng: -9.5950),
      BusStop(id: 2, name: "Avenue Mohammed V", lat: 30.4210, lng: -9.5918),
      BusStop(id: 3, name: "Place Salam", lat: 30.4188, lng: -9.5888),
      BusStop(id: 4, name: "Hay Dakhla", lat: 30.4160, lng: -9.5855),
      BusStop(id: 5, name: "Rond-Point Qualité", lat: 30.4132, lng: -9.5828),
      BusStop(id: 6, name: "Cité Suisse", lat: 30.4102, lng: -9.5805),
      BusStop(id: 7, name: "Hay Salam", lat: 30.4070, lng: -9.5788),
      BusStop(id: 8, name: "Avenue Moktar Soussi", lat: 30.4038, lng: -9.5775),
      BusStop(id: 9, name: "Complexe Jamal Dorra", lat: 30.4005, lng: -9.5762),
      BusStop(id: 10, name: "Hay El Mohammadi", lat: 30.3972, lng: -9.5752),
      BusStop(id: 11, name: "Bensergao Centre", lat: 30.3938, lng: -9.5745),
      BusStop(id: 12, name: "Bensergao", lat: 30.3900, lng: -9.5738),
    ],
  ),
};

/// Get list of all available line names
List<String> get availableLines =>
    List<String>.unmodifiable(amalWayAgadirRoutes.keys);

/// Loads routes from Firebase RTDB `/routes/` node.
/// Falls back to hardcoded routes if Firebase read fails or returns empty.
Future<void> loadRoutesFromFirebase() async {
  try {
    final app = Firebase.app();
    final dbUrl = DefaultFirebaseOptions.currentPlatform.databaseURL;
    if (dbUrl == null) return;
    final db = FirebaseDatabase.instanceFor(app: app, databaseURL: dbUrl);
    final snapshot = await db.ref('routes').get();
    if (!snapshot.exists || snapshot.value == null) return;

    final loaded = _parseRoutes(snapshot.value);
    if (loaded.isNotEmpty) {
      amalWayAgadirRoutes = loaded;
      print('[RouteLoader] Loaded ${loaded.length} routes from Firebase (replaced hardcoded).');
    } else {
      print('[RouteLoader] No routes found in Firebase, using hardcoded defaults');
    }
  } catch (e) {
    print('[RouteLoader] Failed to load routes from Firebase: $e');
  }
}

/// Starts a real-time listener on `/routes/` so new routes added via
/// admin panel appear in the app without restart.
void listenToRouteChanges() {
  try {
    final app = Firebase.app();
    final dbUrl = DefaultFirebaseOptions.currentPlatform.databaseURL;
    if (dbUrl == null) return;
    final db = FirebaseDatabase.instanceFor(app: app, databaseURL: dbUrl);
    db.ref('routes').onValue.listen((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) return;
      final loaded = _parseRoutes(event.snapshot.value);
      if (loaded.isNotEmpty) {
        amalWayAgadirRoutes = loaded;
        print('[RouteLoader] Live update: ${loaded.length} routes from Firebase.');
      }
    });
  } catch (e) {
    print('[RouteLoader] Failed to listen for route changes: $e');
  }
}

/// Parse Firebase routes snapshot value into Map<String, BusRoute>
Map<String, BusRoute> _parseRoutes(Object? value) {
  if (value == null) return {};
  final data = Map<String, dynamic>.from(value as Map);
  final Map<String, BusRoute> loaded = {};

  for (final entry in data.entries) {
    final lineName = entry.key;
    final routeData = Map<String, dynamic>.from(entry.value as Map);
    final stopsRaw = routeData['stops'];
    if (stopsRaw == null) continue;

    final List stopsList;
    if (stopsRaw is List) {
      stopsList = stopsRaw;
    } else if (stopsRaw is Map) {
      final sorted = Map<String, dynamic>.from(stopsRaw)
          .entries
          .toList()
        ..sort((a, b) => int.parse(a.key).compareTo(int.parse(b.key)));
      stopsList = sorted.map((e) => e.value).toList();
    } else {
      continue;
    }

    final stops = <BusStop>[];
    for (int i = 0; i < stopsList.length; i++) {
      if (stopsList[i] == null) continue;
      final s = Map<String, dynamic>.from(stopsList[i] as Map);
      stops.add(BusStop(
        id: (s['id'] as num?)?.toInt() ?? (i + 1),
        name: (s['name'] as String?) ?? 'Stop ${i + 1}',
        lat: (s['lat'] as num?)?.toDouble() ?? 0.0,
        lng: (s['lng'] as num?)?.toDouble() ?? 0.0,
      ));
    }

    if (stops.isNotEmpty) {
      loaded[lineName] = BusRoute(
        lineName: lineName,
        from: (routeData['from'] as String?) ?? stops.first.name,
        to: (routeData['to'] as String?) ?? stops.last.name,
        stops: stops,
      );
    }
  }
  return loaded;
}
