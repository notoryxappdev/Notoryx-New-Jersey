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

  test('regional nicknames cover shore, pines, north, and the city', () {
    expect(jerseyRegionNickname(39.95, -74.08), 'down the shore');
    expect(jerseyRegionNickname(39.70, -74.50), 'Jersey Devil territory');
    expect(jerseyRegionNickname(40.90, -74.15), 'North Jersey');
    expect(jerseyRegionNickname(40.75, -73.98), 'the city');
    expect(jerseyRegionNickname(null, null), 'somewhere in the weeds');
  });
}
