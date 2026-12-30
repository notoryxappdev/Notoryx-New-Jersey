import 'dart:math' as math;

import 'nj_exits.dart';

class ExitMatch {
  const ExitMatch({required this.exit, required this.distanceMiles});

  final NjExit exit;
  final double distanceMiles;
}

class NearestExits {
  const NearestExits({
    required this.overall,
    this.parkway,
    this.turnpike,
  });

  final ExitMatch overall;
  final ExitMatch? parkway;
  final ExitMatch? turnpike;
}

double haversineMiles(
  double lat1,
  double lon1,
  double lat2,
  double lon2,
) {
  const earthRadiusMiles = 3958.8;
  final dLat = _rad(lat2 - lat1);
  final dLon = _rad(lon2 - lon1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_rad(lat1)) *
          math.cos(_rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusMiles * c;
}

double _rad(double deg) => deg * math.pi / 180.0;

ExitMatch? nearestExitOnRoad(
  double latitude,
  double longitude, {
  required String road,
  List<NjExit> exits = njExits,
}) {
  ExitMatch? best;
  for (final exit in exits) {
    if (exit.road != road) continue;
    final miles = haversineMiles(
      latitude,
      longitude,
      exit.latitude,
      exit.longitude,
    );
    if (best == null || miles < best.distanceMiles) {
      best = ExitMatch(exit: exit, distanceMiles: miles);
    }
  }
  return best;
}

NearestExits? nearestExits(
  double latitude,
  double longitude, {
  List<NjExit> exits = njExits,
}) {
  if (exits.isEmpty) return null;
  ExitMatch? overall;
  for (final exit in exits) {
    final miles = haversineMiles(
      latitude,
      longitude,
      exit.latitude,
      exit.longitude,
    );
    if (overall == null || miles < overall.distanceMiles) {
      overall = ExitMatch(exit: exit, distanceMiles: miles);
    }
  }
  if (overall == null) return null;
  return NearestExits(
    overall: overall,
    parkway: nearestExitOnRoad(
      latitude,
      longitude,
      road: gspRoad,
      exits: exits,
    ),
    turnpike: nearestExitOnRoad(
      latitude,
      longitude,
      road: turnpikeRoad,
      exits: exits,
    ),
  );
}
