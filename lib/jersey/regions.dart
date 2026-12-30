/// Outline of New Jersey as (latitude, longitude), clockwise from the Hudson.
/// Follows the rivers to within about a mile; the coast has a little margin.
const List<(double, double)> _newJersey = [
  (40.998, -73.903), // New York line at the Hudson
  (41.357, -74.695), // Port Jervis, then down the Delaware
  (41.322, -74.795),
  (41.220, -74.862),
  (41.090, -74.985),
  (40.970, -75.130), // Delaware Water Gap
  (40.828, -75.085),
  (40.775, -75.175),
  (40.692, -75.205), // Phillipsburg
  (40.594, -75.195),
  (40.567, -75.097),
  (40.421, -75.063),
  (40.405, -74.982),
  (40.365, -74.948), // Lambertville
  (40.295, -74.872),
  (40.208, -74.777), // Trenton
  (40.140, -74.725),
  (40.118, -74.815),
  (40.080, -74.865),
  (40.012, -75.043),
  (39.965, -75.115),
  (39.945, -75.135), // Camden
  (39.890, -75.135),
  (39.875, -75.200),
  (39.830, -75.370),
  (39.800, -75.420),
  (39.690, -75.520), // Delaware Memorial Bridge
  (39.600, -75.565),
  (39.460, -75.560),
  (39.300, -75.400), // Delaware Bay
  (39.150, -75.150),
  (38.910, -74.985), // Cape May
  (38.910, -74.870),
  (39.080, -74.680),
  (39.330, -74.380),
  (39.550, -74.200),
  (39.765, -74.070),
  (40.100, -74.000),
  (40.300, -73.950),
  (40.490, -73.970), // Sandy Hook
  (40.490, -74.200),
  (40.503, -74.255), // Arthur Kill
  (40.555, -74.225),
  (40.635, -74.198),
  (40.646, -74.140),
  (40.650, -74.070),
  (40.700, -74.030), // Hudson River
  (40.750, -74.015),
  (40.820, -73.970),
  (40.900, -73.920),
];

bool isInNewJersey(double latitude, double longitude) {
  var inside = false;
  var (previousLat, previousLon) = _newJersey.last;
  for (final (lat, lon) in _newJersey) {
    if ((lat > latitude) != (previousLat > latitude)) {
      final crossing =
          lon +
          (latitude - lat) / (previousLat - lat) * (previousLon - lon);
      if (longitude < crossing) inside = !inside;
    }
    (previousLat, previousLon) = (lat, lon);
  }
  return inside;
}

/// Regional nicknames from a node's advertised coordinates.
String jerseyRegionNickname(double? latitude, double? longitude) {
  if (latitude == null || longitude == null) {
    return 'somewhere in the weeds';
  }
  if (latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180) {
    return 'somewhere in the weeds';
  }
  if (latitude.abs() < 1e-6 && longitude.abs() < 1e-6) {
    return 'somewhere in the weeds';
  }

  if (!isInNewJersey(latitude, longitude)) {
    // "The city" means NYC.
    final city =
        latitude >= 40.57 &&
        latitude <= 40.92 &&
        longitude >= -74.05 &&
        longitude <= -73.70;
    return city ? 'the city' : 'out of state';
  }

  final shore = longitude >= -74.35 && latitude <= 40.45;
  if (shore) return 'down the shore';

  final pineBarrens =
      latitude >= 39.45 &&
      latitude <= 40.05 &&
      longitude >= -74.85 &&
      longitude <= -74.30;
  if (pineBarrens) return 'Jersey Devil territory';

  if (latitude >= 40.70) return 'North Jersey';
  if (latitude < 40.10) return 'South Jersey';
  return 'Central Jersey, and yes it exists';
}
