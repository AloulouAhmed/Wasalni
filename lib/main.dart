// Wasalni — entry point.
//
// Code map (see docs/ARCHITECTURE.md for the full explanation):
//   lib/config/   parameters.dart — every routing parameter, with its source
//   lib/core/     pure Dart logic: network model, search, route planner
//   lib/data/     loading the bundled data, saving favourites/recents
//   lib/ui/       screens and widgets (French interface, design in style.dart)

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait only: the map-first layout with floating cards is designed for
  // a phone held upright (docs/DECISIONS.md, D17).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const WasalniApp());
}
