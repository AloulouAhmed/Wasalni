// Reusable building blocks of the design system: line badges, map layers
// and markers, floating map buttons, pills, notices, journey bar, empty states.

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/parameters.dart';
import '../../core/geo.dart';
import '../../core/journey.dart';
import '../../core/network.dart';
import '../style.dart';

LatLng toLatLng(GeoPoint p) => LatLng(p.lat, p.lon);
GeoPoint toGeoPoint(LatLng p) => GeoPoint(p.latitude, p.longitude);

/// Centre of Tunis, used when nothing else is known.
const tunisCenter = LatLng(36.8065, 10.1815);

/// Map interactions used everywhere: no rotation (confusing for most users).
const mapInteraction = InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate);

// ------------------------------------------------------------ badges ----

/// Rounded coloured chip with the mode icon and the line number ("M4", "23").
class LineBadge extends StatelessWidget {
  const LineBadge({super.key, this.line, this.mode = TransportMode.walk, this.large = false});
  final TransitLine? line;
  final TransportMode mode;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final m = line?.mode ?? mode;
    final color = modeColor(m);
    final iconSize = large ? 18.0 : 15.0;
    if (line == null) {
      return Container(
        padding: EdgeInsets.all(large ? 6 : 4),
        decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(Radii.s)),
        child: Icon(modeIcon(m), size: iconSize, color: AppColors.inkMuted),
      );
    }
    return Semantics(
      label: '${m.label} ${line!.ref}',
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: large ? 8 : 6, vertical: large ? 5 : 3),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(Radii.s)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(modeIcon(m), size: iconSize, color: Colors.white),
            const SizedBox(width: 3),
            Text(
              line!.ref,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: large ? 14.5 : 13,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small rounded label with optional icon ("Direct", "Fiabilité moyenne"...).
class InfoPill extends StatelessWidget {
  const InfoPill(this.text, {super.key, this.icon, this.color = AppColors.inkMuted, this.background});
  final String text;
  final IconData? icon;
  final Color color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
          Text(
            text,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

/// Pill showing the reliability of an estimate.
class ConfidencePill extends StatelessWidget {
  const ConfidencePill(this.confidence, {super.key});
  final Confidence confidence;

  @override
  Widget build(BuildContext context) {
    final low = confidence == Confidence.low;
    return InfoPill(
      'Fiabilité ${confidence.label}',
      icon: low ? Icons.report_gmailerrorred_rounded : Icons.verified_outlined,
      color: low ? AppColors.warning : AppColors.turquoise,
    );
  }
}

// --------------------------------------------------------------- map ----

/// OpenStreetMap background tiles. They need internet; everything else in
/// the app works offline.
TileLayer osmTiles() => TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'com.aloulouahmed.wasalni',
  maxZoom: 19,
);

/// Mandatory OpenStreetMap attribution (ODbL), drawn in a map corner.
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key, this.alignment = Alignment.bottomRight, this.padding = EdgeInsets.zero});
  final Alignment alignment;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      heightFactor: 1, // never stretch vertically (keeps rows/columns compact)
      child: Padding(
        padding: padding,
        child: Container(
          margin: const EdgeInsets.all(6),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text('© OpenStreetMap', style: TextStyle(fontSize: 10, color: AppColors.inkMuted)),
        ),
      ),
    );
  }
}

/// Departure (green "A") or arrival (red "B") marker, pin-shaped.
Marker letterMarker(GeoPoint p, {required bool isOrigin}) => Marker(
  point: toLatLng(p),
  width: 40,
  height: 48,
  alignment: Alignment.topCenter, // the tip of the pin is the point
  child: _LetterPin(isOrigin: isOrigin),
);

class _LetterPin extends StatelessWidget {
  const _LetterPin({required this.isOrigin});
  final bool isOrigin;

  @override
  Widget build(BuildContext context) {
    final color = isOrigin ? AppColors.origin : AppColors.alert;
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: floatingShadow,
          ),
          alignment: Alignment.center,
          child: Text(
            isOrigin ? 'A' : 'B',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
          ),
        ),
        Container(width: 3, height: 10, color: color),
      ],
    );
  }
}

/// Small white dot with a coloured ring, for a stop on a journey.
Marker stopMarker(GeoPoint p, Color color, {double size = 14}) => Marker(
  point: toLatLng(p),
  width: size,
  height: size,
  child: Container(
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: Border.all(color: color, width: 3.5),
    ),
  ),
);

/// Round white floating button used over maps (back, recentre…).
class MapCircleButton extends StatelessWidget {
  const MapCircleButton({super.key, required this.icon, required this.onPressed, required this.tooltip});
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: floatingShadow),
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: tooltip,
          icon: Icon(icon, color: AppColors.ink),
          onPressed: onPressed,
        ),
      ),
    );
  }
}

/// White rounded panel with a soft shadow, floating over the map.
class FloatingPanel extends StatelessWidget {
  const FloatingPanel({super.key, required this.child, this.padding = const EdgeInsets.all(Space.l)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.xl),
        boxShadow: floatingShadow,
      ),
      padding: padding,
      child: child,
    );
  }
}

// ----------------------------------------------------------- content ----

/// Tonal message box used for honesty warnings and errors.
class NoticeBox extends StatelessWidget {
  const NoticeBox(this.text, {super.key, this.icon = Icons.info_outline_rounded, this.color = AppColors.warning});
  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Space.m),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(Radii.m)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.ink)),
          ),
        ],
      ),
    );
  }
}

/// Small grey upper-case title above a group of content.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, Space.xs, Space.s),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: AppColors.inkFaint,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Icon in a soft tinted circle (list leading, empty states).
class TintedIcon extends StatelessWidget {
  const TintedIcon(this.icon, {super.key, this.color = AppColors.nightBlue, this.size = 40});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), shape: BoxShape.circle),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// Centered illustration + text when a list is empty.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.xxl, vertical: Space.xl),
      child: Column(
        children: [
          TintedIcon(icon, size: 64, color: AppColors.turquoise),
          const SizedBox(height: Space.m),
          Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: Space.xs),
          Text(message, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// Departure → arrival with the classic "dot – dotted line – pin" connector.
class RouteEndpoints extends StatelessWidget {
  const RouteEndpoints({super.key, required this.origin, required this.destination, this.style});
  final String origin;
  final String destination;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final s = style ?? Theme.of(context).textTheme.titleSmall;
    return Row(
      children: [
        const RouteConnector(height: 22),
        const SizedBox(width: Space.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(origin, style: s, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 10),
              Text(destination, style: s, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }
}

/// Vertical "green ring · dotted line · red dot" between two fields.
class RouteConnector extends StatelessWidget {
  const RouteConnector({super.key, this.height = 36});
  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.origin, width: 3),
          ),
        ),
        for (var i = 0; i < (height / 6).floor(); i++)
          Container(
            width: 2,
            height: 3,
            margin: const EdgeInsets.symmetric(vertical: 1.5),
            color: AppColors.inkFaint.withValues(alpha: 0.6),
          ),
        Container(
          width: 12,
          height: 12,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.alert),
        ),
      ],
    );
  }
}

/// Horizontal bar where each leg's width is proportional to its estimated
/// duration (walk = grey, wait = light, ride = mode colour).
class JourneyBar extends StatelessWidget {
  const JourneyBar({super.key, required this.journey, this.height = 8});
  final Journey journey;
  final double height;

  @override
  Widget build(BuildContext context) {
    final parts = <(double, Color)>[];
    for (final leg in journey.legs) {
      if (leg.isWalk) {
        if (leg.minutes >= 0.5) parts.add((leg.minutes, modeColor(TransportMode.walk).withValues(alpha: 0.45)));
      } else {
        if (leg.waitMinutes > 0) parts.add((leg.waitMinutes, modeColor(leg.mode).withValues(alpha: 0.22)));
        parts.add((leg.minutes, modeColor(leg.mode)));
      }
    }
    if (parts.isEmpty) return SizedBox(height: height);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              for (final (i, (minutes, color)) in parts.indexed)
                Expanded(
                  flex: (minutes * 10).round().clamp(1, 100000),
                  child: Container(
                    margin: EdgeInsets.only(left: i == 0 ? 0 : 2),
                    color: color,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
