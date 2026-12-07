// Loads the data bundled in the APK (assets/) once at start-up and builds the
// search engine and the route planner from it. Works fully offline.

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../core/network.dart';
import '../core/place_search.dart';
import '../core/planner.dart';

class AppData {
  AppData._(this.network, this.search, this.planner);

  final Network network;
  final PlaceSearch search;
  final FrequencyPlanner planner;

  static Future<AppData> load() async {
    final networkJson = await rootBundle.loadString('assets/network.json');
    final placesJson = await rootBundle.loadString('assets/places.json');
    final network = Network.fromJson(jsonDecode(networkJson) as Map<String, dynamic>);
    final places = [for (final p in jsonDecode(placesJson) as List) Place.fromJson(p as Map<String, dynamic>)];
    return AppData._(network, PlaceSearch(places), FrequencyPlanner(network));
  }
}
