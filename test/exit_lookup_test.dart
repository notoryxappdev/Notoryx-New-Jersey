import 'package:flutter_test/flutter_test.dart';
import 'package:notoryx_new_jersey/jersey/exit_lookup.dart';
import 'package:notoryx_new_jersey/jersey/nj_exits.dart';
import 'package:notoryx_new_jersey/jersey/regions.dart';

void main() {
  test('Cape May maps to Parkway exit 0', () {
    final nearest = nearestExits(38.9621, -74.9022);
    expect(nearest, isNotNull);
    expect(nearest!.parkway!.exit.number, '0');
    expect(nearest.parkway!.exit.road, gspRoad);
    expect(nearest.parkway!.distanceMiles, lessThan(0.2));
  });

  test('Newark Airport maps to Turnpike 13A', () {
    final nearest = nearestExits(40.6654, -74.1818);
    expect(nearest, isNotNull);
    expect(nearest!.turnpike!.exit.number, '13A');
    expect(nearest.turnpike!.distanceMiles, lessThan(0.2));
  });

  test('Toms River Route 37 is nearest Parkway 82', () {
    final match = nearestExitOnRoad(39.9646, -74.2066, road: gspRoad);
    expect(match, isNotNull);
    expect(match!.exit.number, '82');
  });

  // Town centers, not exit positions, so a wrong number or a misplaced exit
  // fails here even if the list agrees with itself.
  const parkwayTowns = {
    'Stone Harbor': (39.0509, -74.7577, '10'),
    'Absecon': (39.4285, -74.4957, '40'),
    'New Gretna': (39.5926, -74.4510, '50'),
    'Tuckerton': (39.6032, -74.3402, '58'),
    'Manahawkin': (39.6954, -74.2588, '63'),
    'Barnegat': (39.7532, -74.2229, '67'),
    'Waretown': (39.7915, -74.1951, '69'),
    'Forked River': (39.8398, -74.1901, '74'),
    'Beachwood': (39.9390, -74.1929, '80'),
    'Belmar': (40.1784, -74.0218, '98'),
    'Red Bank': (40.3471, -74.0643, '109'),
    'Keyport': (40.4332, -74.1996, '117'),
    'Kenilworth': (40.6765, -74.2907, '138'),
    'Montvale': (41.0468, -74.0229, '172'),
  };
  parkwayTowns.forEach((town, t) {
    test('$town is Parkway exit ${t.$3}', () {
      final match = nearestExitOnRoad(t.$1, t.$2, road: gspRoad);
      expect(match!.exit.number, t.$3);
    });
  });

  const turnpikeTowns = {
    'Swedesboro': (39.7476, -75.3105, '2'),
    'Mount Laurel': (39.9340, -74.8910, '4'),
    'Bordentown': (40.1462, -74.7118, '7'),
    'Hightstown': (40.2696, -74.5232, '8'),
    'New Brunswick': (40.4862, -74.4518, '9'),
    'Carteret': (40.5773, -74.2282, '12'),
    'Bayonne': (40.6687, -74.1143, '14A'),
    'Rutherford': (40.8265, -74.1068, '16W'),
  };
  turnpikeTowns.forEach((town, t) {
    test('$town is Turnpike exit ${t.$3}', () {
      final match = nearestExitOnRoad(t.$1, t.$2, road: turnpikeRoad);
      expect(match!.exit.number, t.$3);
    });
  });

  test('Parkway exits run south to north, spaced like their mile numbers', () {
    final parkway = njExits.where((e) => e.road == gspRoad).toList();
    for (var i = 1; i < parkway.length; i++) {
      final a = parkway[i - 1];
      final b = parkway[i];
      final reason = '${a.label} then ${b.label}';
      expect(b.latitude, greaterThan(a.latitude), reason: reason);
      final numbers = int.parse(b.number) - int.parse(a.number);
      expect(numbers, greaterThan(0), reason: reason);
      // Exit numbers are mileposts, rounded, so allow some slack (91 is at mile 92.6).
      final miles = haversineMiles(a.latitude, a.longitude, b.latitude, b.longitude);
      expect(miles, closeTo(numbers, 1.7), reason: reason);
    }
  });

  test('no road lists an exit twice', () {
    final keys = [for (final e in njExits) '${e.road} ${e.number}'];
    expect(keys.toSet().length, keys.length);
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
