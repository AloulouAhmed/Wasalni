// Small reusable widgets: line badge, OSM map base layers, map markers.

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/parameters.dart';
import '../../core/geo.dart';
import '../../core/network.dart';
import '../style.dart';

LatLng toLatLng(GeoPoint p) => LatLng(p.lat, p.lon);
GeoPoint toGeoPoint(LatLng p) => GeoPoint(p.latitude, p.longitude);

/// Centre of Tunis, used when nothing else is known.
const tunisCenter = LatLng(36.8065, 10.1815);

/// Coloured chip "🚌 23" / "🚋 M4" for a line (or the walking icon).
class LineBadge extends StatelessWidget {
  const LineBadge({super.key, this.line, this.mode = TransportMode.walk});
  final TransitLine? line;
  final TransportMode mode;

  @override
  Widget build(BuildContext context) {
    final m = line?.mode ?? mode;
    final color = modeColor(m);
    if (line == null) return Icon(modeIcon(m), size: 20, color: color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(modeIcon(m), size: 16, color: Colors.white),
          const SizedBox(width: 3),
          Text(line!.ref, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}

/// OpenStreetMap background tiles. They need internet; everything else in
/// the app works offline.
TileLayer osmTiles() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.aloulouahmed.wasalni',
      maxZoom: 19,
    );

/// Mandatory OpenStreetMap attribution (ODbL), drawn in the map corner.
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: Container(
        color: Colors.white.withValues(alpha: 0.8),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: const Text('© contributeurs OpenStreetMap', style: TextStyle(fontSize: 10)),
      ),
    );
  }
}

/// Round "A" (green, departure) or "B" (red, arrival) marker.
Marker letterMarker(GeoPoint p, {required bool isOrigin}) => Marker(
      point: toLatLng(p),
      width: 34,
      height: 34,
      child: Container(
        decoration: BoxDecoration(
          color: isOrigin ? AppColors.origin : AppColors.alert,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black38)],
        ),
        alignment: Alignment.center,
        child: Text(isOrigin ? 'A' : 'B',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );

/// Small white dot with a coloured ring, for a stop on a journey.
Marker stopMarker(GeoPoint p, Color color, {double size = 12}) => Marker(
      point: toLatLng(p),
      width: size,
      height: size,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 3),
        ),
      ),
    );

/// Yellow notice box used for honesty warnings.
class NoticeBox extends StatelessWidget {
  const NoticeBox(this.text, {super.key, this.icon = Icons.info_outline, this.color = AppColors.warning});
  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
