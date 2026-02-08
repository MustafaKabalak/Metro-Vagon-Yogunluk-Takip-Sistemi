import 'package:firebase_database/firebase_database.dart';

/// Service class to handle all Firebase Realtime Database operations
class FirebaseService {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  /// Fetches the occupancy rate for a specific station
  /// Returns a value between 0-100 representing the density percentage
  ///
  /// Firebase structure: stations/{station_id}/density
  /// Example: stations/station_1/density -> 45
  Future<Map<String, dynamic>> getStationData(String stationId) async {
    try {
      // Reference to the specific station
      final snapshot = await _database
          .child('stations')
          .child(stationId)
          .get();

      if (snapshot.exists) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);

        return {
          'density': (data['density'] ?? 0) as int,
          'kisi_sayisi': (data['kisi_sayisi'] ?? 0) as int,
          'son_guncelleme': (data['son_guncelleme'] ?? 0) as int,
        };
      } else {
        // Veri yoksa 0 döndür
        return {
          'density': 0,
          'kisi_sayisi': 0,
          'son_guncelleme': 0,
        };
      }
    } catch (e) {
      print('Error fetching data for $stationId: $e');
      return {
        'density': 0,
        'kisi_sayisi': 0,
        'son_guncelleme': 0,
      };
    }
  }

  /// Listens to real-time changes in station density
  /// Useful for live updates without manual refresh
  Stream<Map<String, dynamic>> listenToStationData(String stationId) {
    return _database
        .child('stations')
        .child(stationId)
        .onValue
        .map((event) {
      if (event.snapshot.exists) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);

        return {
          'density': (data['density'] ?? 0) as int,
          'kisi_sayisi': (data['kisi_sayisi'] ?? 0) as int,
          'son_guncelleme': (data['son_guncelleme'] ?? 0) as int,
        };
      }
      return {
        'density': 0,
        'kisi_sayisi': 0,
        'son_guncelleme': 0,
      };
    });
  }
}