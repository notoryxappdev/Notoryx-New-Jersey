/// Static Garden State Parkway and NJ Turnpike exits with coordinates.
/// Bundled so the app never needs a paid maps API for "what exit?"
class NjExit {
  const NjExit({
    required this.road,
    required this.number,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final String road;
  final String number;
  final String name;
  final double latitude;
  final double longitude;

  String get label => '$road Exit $number — $name';
}

const String gspRoad = 'Garden State Parkway';
const String turnpikeRoad = 'NJ Turnpike';

const List<NjExit> njExits = [
  // Garden State Parkway, south to north. Coordinates are interchange
  // approximations suitable for nearest-exit lookup, not survey data.
  NjExit(road: gspRoad, number: '0', name: 'Cape May / Route 109', latitude: 38.9486, longitude: -74.9218),
  NjExit(road: gspRoad, number: '4', name: 'Wildwood / Route 47', latitude: 38.9912, longitude: -74.8784),
  NjExit(road: gspRoad, number: '6', name: 'North Wildwood / Route 147', latitude: 39.0125, longitude: -74.8591),
  NjExit(road: gspRoad, number: '10', name: 'Stone Harbor / Route 657', latitude: 39.0548, longitude: -74.8126),
  NjExit(road: gspRoad, number: '13', name: 'Avalon / Sea Isle', latitude: 39.1074, longitude: -74.7772),
  NjExit(road: gspRoad, number: '17', name: 'Sea Isle City / Route 625', latitude: 39.1539, longitude: -74.7215),
  NjExit(road: gspRoad, number: '20', name: 'Ocean View / Route 631', latitude: 39.1968, longitude: -74.6894),
  NjExit(road: gspRoad, number: '25', name: 'Ocean City / Route 623', latitude: 39.2681, longitude: -74.6218),
  NjExit(road: gspRoad, number: '29', name: 'Somers Point / Route 52', latitude: 39.3176, longitude: -74.5947),
  NjExit(road: gspRoad, number: '36', name: 'Pleasantville / Route 646', latitude: 39.3902, longitude: -74.5241),
  NjExit(road: gspRoad, number: '38', name: 'Atlantic City / Route 30', latitude: 39.3768, longitude: -74.4549),
  NjExit(road: gspRoad, number: '40', name: 'Atlantic City Expressway', latitude: 39.4069, longitude: -74.4978),
  NjExit(road: gspRoad, number: '44', name: 'Smithville / Route 561A', latitude: 39.4938, longitude: -74.4792),
  NjExit(road: gspRoad, number: '48', name: 'Port Republic / Route 575', latitude: 39.5367, longitude: -74.4648),
  NjExit(road: gspRoad, number: '50', name: 'Tuckerton / Route 539', latitude: 39.6031, longitude: -74.3402),
  NjExit(road: gspRoad, number: '52', name: 'New Gretna / Route 654', latitude: 39.5918, longitude: -74.4426),
  NjExit(road: gspRoad, number: '58', name: 'Waretown / Route 532', latitude: 39.7914, longitude: -74.1963),
  NjExit(road: gspRoad, number: '63', name: 'Forked River / Lacey Road', latitude: 39.8267, longitude: -74.1859),
  NjExit(road: gspRoad, number: '67', name: 'Barnegat / West Bay Ave', latitude: 39.7532, longitude: -74.2228),
  NjExit(road: gspRoad, number: '69', name: 'West Creek / Route 554', latitude: 39.6584, longitude: -74.2971),
  NjExit(road: gspRoad, number: '74', name: 'Manahawkin / Route 72', latitude: 39.6954, longitude: -74.2583),
  NjExit(road: gspRoad, number: '80', name: 'Manahawkin / Route 9', latitude: 39.7118, longitude: -74.2476),
  NjExit(road: gspRoad, number: '82', name: 'Toms River / Route 37', latitude: 39.9537, longitude: -74.1979),
  NjExit(road: gspRoad, number: '88', name: 'Lakehurst / Route 70', latitude: 40.0146, longitude: -74.2294),
  NjExit(road: gspRoad, number: '91', name: 'Lakewood / Route 549', latitude: 40.0812, longitude: -74.2176),
  NjExit(road: gspRoad, number: '98', name: 'I-195 / Route 34', latitude: 40.1478, longitude: -74.1782),
  NjExit(road: gspRoad, number: '100', name: 'Belmar / Route 33', latitude: 40.1784, longitude: -74.0921),
  NjExit(road: gspRoad, number: '102', name: 'Neptune / Route 66', latitude: 40.2116, longitude: -74.0684),
  NjExit(road: gspRoad, number: '105', name: 'Eatontown / Route 36', latitude: 40.2912, longitude: -74.0558),
  NjExit(road: gspRoad, number: '109', name: 'Red Bank / Route 520', latitude: 40.3471, longitude: -74.0856),
  NjExit(road: gspRoad, number: '114', name: 'Holmdel / Red Hill Road', latitude: 40.3768, longitude: -74.1472),
  NjExit(road: gspRoad, number: '117', name: 'Hazlet / Route 35', latitude: 40.4264, longitude: -74.1718),
  NjExit(road: gspRoad, number: '120', name: 'Laurence Harbor / Chevalier Ave', latitude: 40.4561, longitude: -74.2416),
  NjExit(road: gspRoad, number: '127', name: 'Woodbridge / Route 9', latitude: 40.5576, longitude: -74.2847),
  NjExit(road: gspRoad, number: '129', name: 'Woodbridge / Route 27', latitude: 40.5689, longitude: -74.2912),
  NjExit(road: gspRoad, number: '130', name: 'Woodbridge / Route 514', latitude: 40.5894, longitude: -74.3018),
  NjExit(road: gspRoad, number: '135', name: 'Clark / Central Ave', latitude: 40.6278, longitude: -74.3134),
  NjExit(road: gspRoad, number: '136', name: 'Clark / Route 28', latitude: 40.6372, longitude: -74.3186),
  NjExit(road: gspRoad, number: '140', name: 'Vauxhall / Route 22', latitude: 40.7086, longitude: -74.2831),
  NjExit(road: gspRoad, number: '142', name: 'Union / Route 82', latitude: 40.6974, longitude: -74.2698),
  NjExit(road: gspRoad, number: '144', name: 'Irvington / Springfield Ave', latitude: 40.7248, longitude: -74.2316),
  NjExit(road: gspRoad, number: '145', name: 'East Orange / Central Ave', latitude: 40.7652, longitude: -74.2114),
  NjExit(road: gspRoad, number: '148', name: 'Bloomfield / Route 506', latitude: 40.8068, longitude: -74.1852),
  NjExit(road: gspRoad, number: '151', name: 'Clifton / Route 3', latitude: 40.8416, longitude: -74.1487),
  NjExit(road: gspRoad, number: '153', name: 'Passaic / Route 3', latitude: 40.8564, longitude: -74.1286),
  NjExit(road: gspRoad, number: '154', name: 'Passaic / Route 46', latitude: 40.8682, longitude: -74.1214),
  NjExit(road: gspRoad, number: '156', name: 'Clifton / Route 46', latitude: 40.8718, longitude: -74.1542),
  NjExit(road: gspRoad, number: '159', name: 'Saddle Brook / I-80', latitude: 40.8986, longitude: -74.0928),
  NjExit(road: gspRoad, number: '160', name: 'Saddle Brook / Midland Ave', latitude: 40.9034, longitude: -74.0912),
  NjExit(road: gspRoad, number: '163', name: 'Paramus / Route 17', latitude: 40.9446, longitude: -74.0754),
  NjExit(road: gspRoad, number: '165', name: 'Paramus / Route 4', latitude: 40.9441, longitude: -74.0708),
  NjExit(road: gspRoad, number: '168', name: 'Washington Township / Washington Ave', latitude: 40.9892, longitude: -74.0636),
  NjExit(road: gspRoad, number: '171', name: 'Woodcliff Lake / Glen Road', latitude: 41.0234, longitude: -74.0578),
  NjExit(road: gspRoad, number: '172', name: 'Montvale / NY Thruway', latitude: 41.0468, longitude: -74.0426),

  // New Jersey Turnpike mainline and well-known spurs.
  NjExit(road: turnpikeRoad, number: '1', name: 'Delaware Memorial Bridge', latitude: 39.6884, longitude: -75.5078),
  NjExit(road: turnpikeRoad, number: '2', name: 'Swedesboro / Route 322', latitude: 39.7476, longitude: -75.3104),
  NjExit(road: turnpikeRoad, number: '3', name: 'Woodbury / Route 168', latitude: 39.8382, longitude: -75.1526),
  NjExit(road: turnpikeRoad, number: '4', name: 'Mount Laurel / Route 73', latitude: 39.9348, longitude: -74.8912),
  NjExit(road: turnpikeRoad, number: '5', name: 'Burlington / Mount Holly', latitude: 40.0716, longitude: -74.8648),
  NjExit(road: turnpikeRoad, number: '6', name: 'Pennsylvania Turnpike', latitude: 40.0842, longitude: -74.7376),
  NjExit(road: turnpikeRoad, number: '7', name: 'Bordentown / Route 206', latitude: 40.1462, longitude: -74.7118),
  NjExit(road: turnpikeRoad, number: '7A', name: 'I-195 / Trenton', latitude: 40.1964, longitude: -74.5548),
  NjExit(road: turnpikeRoad, number: '8', name: 'Hightstown / Route 33', latitude: 40.2698, longitude: -74.5236),
  NjExit(road: turnpikeRoad, number: '8A', name: 'Cranbury / Route 32', latitude: 40.3156, longitude: -74.5134),
  NjExit(road: turnpikeRoad, number: '9', name: 'New Brunswick / Route 18', latitude: 40.4862, longitude: -74.4298),
  NjExit(road: turnpikeRoad, number: '10', name: 'Edison / Route 514', latitude: 40.5184, longitude: -74.3752),
  NjExit(road: turnpikeRoad, number: '11', name: 'Woodbridge / Garden State Parkway', latitude: 40.5571, longitude: -74.2968),
  NjExit(road: turnpikeRoad, number: '12', name: 'Carteret / Rahway', latitude: 40.5826, longitude: -74.2284),
  NjExit(road: turnpikeRoad, number: '13', name: 'Elizabeth / Goethals Bridge', latitude: 40.6648, longitude: -74.1916),
  NjExit(road: turnpikeRoad, number: '13A', name: 'Newark Airport', latitude: 40.6894, longitude: -74.1742),
  NjExit(road: turnpikeRoad, number: '14', name: 'Newark / I-78', latitude: 40.7356, longitude: -74.1648),
  NjExit(road: turnpikeRoad, number: '15E', name: 'Newark / Route 1&9', latitude: 40.7482, longitude: -74.1196),
  NjExit(road: turnpikeRoad, number: '15W', name: 'Newark / Route 1&9 Truck', latitude: 40.7578, longitude: -74.1548),
  NjExit(road: turnpikeRoad, number: '16E', name: 'Secaucus / Route 3', latitude: 40.7896, longitude: -74.0748),
  NjExit(road: turnpikeRoad, number: '16W', name: 'East Rutherford / Route 3', latitude: 40.8048, longitude: -74.0946),
  NjExit(road: turnpikeRoad, number: '17', name: 'Secaucus / Route 495', latitude: 40.7892, longitude: -74.0564),
  NjExit(road: turnpikeRoad, number: '18E', name: 'George Washington Bridge / I-95', latitude: 40.8514, longitude: -73.9708),
  NjExit(road: turnpikeRoad, number: '18W', name: 'George Washington Bridge / Route 46', latitude: 40.8526, longitude: -74.0348),
];
