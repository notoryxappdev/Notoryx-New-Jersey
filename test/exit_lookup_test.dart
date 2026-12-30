import 'package:flutter_test/flutter_test.dart';
import 'package:notoryx_new_jersey/jersey/exit_lookup.dart';
import 'package:notoryx_new_jersey/jersey/nj_exits.dart';
import 'package:notoryx_new_jersey/jersey/regions.dart';

void main() {
  test('Cape May maps to Parkway exit 0', () {
    final nearest = nearestExits(38.9486, -74.9218);
    expect(nearest, isNotNull);
    expect(nearest!.parkway!.exit.number, '0');
    expect(nearest.parkway!.exit.road, gspRoad);
    expect(nearest.parkway!.distanceMiles, lessThan(0.2));
  });

  test('Newark Airport maps to Turnpike 13A', () {
    final nearest = nearestExits(40.6894, -74.1742);
    expect(nearest, isNotNull);
    expect(nearest!.turnpike!.exit.number, '13A');
    expect(nearest.turnpike!.distanceMiles, lessThan(0.2));
  });

  test('Toms River Route 37 is nearest Parkway 82', () {
    final match = nearestExitOnRoad(39.9537, -74.1979, road: gspRoad);
    expect(match, isNotNull);
    expect(match!.exit.number, '82');
  });

  test('haversine is zero for the same point', () {
    expect(haversineMiles(40.0, -74.0, 40.0, -74.0), 0);
  });

  test('only New Jersey gets Jersey nicknames', () {
    const inside = {
      'Cape May': (38.9351, -74.9060),
      'Atlantic City': (39.3643, -74.4229),
      'Asbury Park': (40.2204, -74.0121),
      'Camden': (39.9259, -75.1196),
      'Pennsville': (39.6534, -75.5166),
      'Trenton': (40.2171, -74.7429),
      'Lambertville': (40.3659, -74.9429),
      'Phillipsburg': (40.6937, -75.1902),
      'High Point': (41.3209, -74.6616),
      'Mahwah': (41.0887, -74.1438),
      'Fort Lee': (40.8509, -73.9701),
      'Hoboken': (40.7440, -74.0324),
      'Bayonne': (40.6687, -74.1143),
      'Perth Amboy': (40.5068, -74.2654),
    };
    const outside = {
      'Bridgeport CT': (41.1427, -73.2554),
      'Albany area NY': (42.7823, -73.6292),
      'Nyack NY': (41.0907, -73.9179),
      'Warwick NY': (41.2565, -74.3599),
      'Port Jervis NY': (41.3750, -74.6920),
      'Staten Island NY': (40.5800, -74.1500),
      'Washington Heights NY': (40.8500, -73.9350),
      'New Hope PA': (40.3643, -74.9513),
      'Morrisville PA': (40.2115, -74.7880),
      'Philadelphia PA': (39.9526, -75.1652),
      'Wilmington DE': (39.7391, -75.5398),
    };
    inside.forEach((name, p) => expect(isInNewJersey(p.$1, p.$2), isTrue, reason: name));
    outside.forEach((name, p) => expect(isInNewJersey(p.$1, p.$2), isFalse, reason: name));
    expect(jerseyRegionNickname(41.1427, -73.2554), 'out of state');
    expect(jerseyRegionNickname(40.7440, -74.0324), 'North Jersey');
    for (final exit in njExits) {
      expect(isInNewJersey(exit.latitude, exit.longitude), isTrue, reason: exit.label);
    }
  });

  test('regional nicknames cover shore, pines, north, and the city', () {
    expect(jerseyRegionNickname(39.95, -74.08), 'down the shore');
    expect(jerseyRegionNickname(39.70, -74.50), 'Jersey Devil territory');
    expect(jerseyRegionNickname(40.90, -74.15), 'North Jersey');
    expect(jerseyRegionNickname(40.75, -73.98), 'the city');
    expect(jerseyRegionNickname(null, null), 'somewhere in the weeds');
  });
}
