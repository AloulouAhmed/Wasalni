// Favourite and recent trips, stored on the phone (shared_preferences).
// Only the two places of each trip are saved, never a journey: the journey is
// recomputed when the trip is reopened.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/geo.dart';
import '../core/place_search.dart';

class SavedTrip {
  const SavedTrip(this.origin, this.destination);
  final Place origin;
  final Place destination;

  String get key => '${origin.name}|${origin.point}|${destination.name}|${destination.point}';

  Map<String, dynamic> toJson() => {'o': origin.toJson(), 'd': destination.toJson()};

  static Place _place(Map<String, dynamic> j) => Place(
        name: j['n'] as String,
        type: PlaceType.parse(j['t'] as String),
        subtitle: j['sub'] as String? ?? '',
        point: GeoPoint((j['la'] as num).toDouble(), (j['lo'] as num).toDouble()),
      );

  factory SavedTrip.fromJson(Map<String, dynamic> j) =>
      SavedTrip(_place(j['o'] as Map<String, dynamic>), _place(j['d'] as Map<String, dynamic>));
}

class SavedTripsStore {
  static const _favKey = 'favourites_v1';
  static const _recentKey = 'recents_v1';
  static const _maxRecents = 10;

  Future<List<SavedTrip>> _read(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return [];
      return [for (final t in jsonDecode(raw) as List) SavedTrip.fromJson(t as Map<String, dynamic>)];
    } catch (_) {
      return []; // corrupted or unavailable storage: start empty
    }
  }

  Future<void> _write(String key, List<SavedTrip> trips) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode([for (final t in trips) t.toJson()]));
  }

  Future<List<SavedTrip>> favourites() => _read(_favKey);
  Future<List<SavedTrip>> recents() => _read(_recentKey);

  Future<bool> isFavourite(SavedTrip trip) async => (await favourites()).any((t) => t.key == trip.key);

  Future<void> toggleFavourite(SavedTrip trip) async {
    final list = await favourites();
    if (list.any((t) => t.key == trip.key)) {
      list.removeWhere((t) => t.key == trip.key);
    } else {
      list.insert(0, trip);
    }
    await _write(_favKey, list);
  }

  Future<void> addRecent(SavedTrip trip) async {
    final list = await recents();
    list.removeWhere((t) => t.key == trip.key);
    list.insert(0, trip);
    await _write(_recentKey, list.take(_maxRecents).toList());
  }

  Future<void> clearRecents() => _write(_recentKey, []);
}
