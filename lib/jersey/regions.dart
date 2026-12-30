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

  // "The city" means NYC.
  if (latitude >= 40.57 &&
      latitude <= 40.92 &&
      longitude >= -74.05 &&
      longitude <= -73.70) {
    return 'the city';
  }

  final shore =
      longitude >= -74.35 &&
      latitude >= 38.90 &&
      latitude <= 40.45 &&
      longitude <= -73.95;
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
