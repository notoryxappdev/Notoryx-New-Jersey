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

  String get label => '$road Exit $number: $name';
}

const String gspRoad = 'Garden State Parkway';
const String turnpikeRoad = 'NJ Turnpike';

const List<NjExit> njExits = [
  // Garden State Parkway, south to north. Every exit a driver can take is here,
  // because a missing one makes its neighbor look nearest. Lettered ramps such
  // as 100A, 100B and 100C share one entry under the plain number. Exit 12 is
  // left out: it is an entrance only.
  //
  // Numbers and mileposts: NJDOT straight line diagram 00000444__, checked
  // against Wikipedia for exits renumbered since (8 is now 9, 88 is now 89).
  // Coordinates: NJDOT milepost points at each interchange. Checked against
  // OpenStreetMap ramps in December 2026.
  NjExit(road: gspRoad, number: '0', name: 'Cape May / Route 109', latitude: 38.9621, longitude: -74.9022),
  NjExit(road: gspRoad, number: '4', name: 'Wildwood / Rio Grande / Route 47', latitude: 39.0092, longitude: -74.8655),
  NjExit(road: gspRoad, number: '6', name: 'North Wildwood / Route 147', latitude: 39.0440, longitude: -74.8456),
  NjExit(road: gspRoad, number: '9', name: 'Shell Bay Avenue / US 9', latitude: 39.0674, longitude: -74.8291),
  NjExit(road: gspRoad, number: '10', name: 'Stone Harbor / Cape May Court House', latitude: 39.0858, longitude: -74.8145),
  NjExit(road: gspRoad, number: '11', name: 'Crest Haven Road / Cape May County Zoo', latitude: 39.1006, longitude: -74.8050),
  NjExit(road: gspRoad, number: '13', name: 'Avalon / Swainton', latitude: 39.1265, longitude: -74.7715),
  NjExit(road: gspRoad, number: '17', name: 'Sea Isle City / Dennis Township', latitude: 39.1720, longitude: -74.7293),
  NjExit(road: gspRoad, number: '20', name: 'Upper Township / Route 50', latitude: 39.2037, longitude: -74.6985),
  NjExit(road: gspRoad, number: '25', name: 'Ocean City / US 9', latitude: 39.2625, longitude: -74.6422),
  NjExit(road: gspRoad, number: '29', name: 'Somers Point / US 9', latitude: 39.3092, longitude: -74.6185),
  NjExit(road: gspRoad, number: '30', name: 'Somers Point / Ocean City', latitude: 39.3243, longitude: -74.6165),
  NjExit(road: gspRoad, number: '36', name: 'Northfield / Pleasantville / US 40', latitude: 39.3979, longitude: -74.5610),
  NjExit(road: gspRoad, number: '37', name: 'Pleasantville / Washington Avenue', latitude: 39.4056, longitude: -74.5568),
  NjExit(road: gspRoad, number: '38', name: 'Atlantic City Expressway', latitude: 39.4144, longitude: -74.5524),
  NjExit(road: gspRoad, number: '40', name: 'Absecon / Atlantic City / US 30', latitude: 39.4522, longitude: -74.5360),
  NjExit(road: gspRoad, number: '41', name: 'Galloway / Pomona / Route 561', latitude: 39.4753, longitude: -74.5264),
  NjExit(road: gspRoad, number: '44', name: 'Pomona / Smithville / Route 575', latitude: 39.5067, longitude: -74.5188),
  NjExit(road: gspRoad, number: '48', name: 'Port Republic / Smithville / US 9', latitude: 39.5478, longitude: -74.4663),
  NjExit(road: gspRoad, number: '50', name: 'New Gretna / Tuckerton / US 9', latitude: 39.5808, longitude: -74.4567),
  NjExit(road: gspRoad, number: '52', name: 'New Gretna / Route 654', latitude: 39.6035, longitude: -74.4348),
  NjExit(road: gspRoad, number: '58', name: 'Little Egg Harbor / Tuckerton / Route 539', latitude: 39.6534, longitude: -74.3430),
  NjExit(road: gspRoad, number: '63', name: 'Manahawkin / Long Beach Island / Route 72', latitude: 39.7118, longitude: -74.2785),
  NjExit(road: gspRoad, number: '67', name: 'Barnegat / Route 554', latitude: 39.7598, longitude: -74.2495),
  NjExit(road: gspRoad, number: '69', name: 'Waretown / Route 532', latitude: 39.7961, longitude: -74.2349),
  NjExit(road: gspRoad, number: '74', name: 'Forked River / Lacey Road', latitude: 39.8643, longitude: -74.2190),
  NjExit(road: gspRoad, number: '77', name: 'Berkeley / Pinewald Keswick Road', latitude: 39.8933, longitude: -74.2119),
  NjExit(road: gspRoad, number: '80', name: 'Beachwood / South Toms River / US 9', latitude: 39.9432, longitude: -74.2085),
  NjExit(road: gspRoad, number: '81', name: 'Toms River / Lakehurst Road', latitude: 39.9572, longitude: -74.2061),
  NjExit(road: gspRoad, number: '82', name: 'Toms River / Seaside Heights / Route 37', latitude: 39.9646, longitude: -74.2066),
  NjExit(road: gspRoad, number: '83', name: 'Toms River / Lakewood / US 9', latitude: 39.9890, longitude: -74.2104),
  NjExit(road: gspRoad, number: '89', name: 'Brick / Lakewood / Route 70', latitude: 40.0597, longitude: -74.1647),
  NjExit(road: gspRoad, number: '90', name: 'Brick / Route 549', latitude: 40.0784, longitude: -74.1553),
  NjExit(road: gspRoad, number: '91', name: 'Brick / Herbertsville / Route 549', latitude: 40.0980, longitude: -74.1419),
  NjExit(road: gspRoad, number: '98', name: 'Belmar / Wall / I-195 / Route 34', latitude: 40.1690, longitude: -74.0998),
  NjExit(road: gspRoad, number: '100', name: 'Asbury Park / Freehold / Route 33 / Route 66', latitude: 40.2179, longitude: -74.0975),
  NjExit(road: gspRoad, number: '102', name: 'Neptune / Asbury Park', latitude: 40.2402, longitude: -74.0864),
  NjExit(road: gspRoad, number: '105', name: 'Eatontown / Long Branch / Route 18 / Route 36', latitude: 40.2814, longitude: -74.0837),
  NjExit(road: gspRoad, number: '109', name: 'Red Bank / Lincroft / Route 520', latitude: 40.3375, longitude: -74.0999),
  NjExit(road: gspRoad, number: '114', name: 'Holmdel / Middletown / Red Hill Road', latitude: 40.3755, longitude: -74.1470),
  NjExit(road: gspRoad, number: '116', name: 'PNC Bank Arts Center', latitude: 40.3900, longitude: -74.1790),
  NjExit(road: gspRoad, number: '117', name: 'Hazlet / Keyport / Route 35 / Route 36', latitude: 40.4201, longitude: -74.2078),
  NjExit(road: gspRoad, number: '118', name: 'Aberdeen / Lloyd Road', latitude: 40.4215, longitude: -74.2130),
  NjExit(road: gspRoad, number: '120', name: 'Laurence Harbor / Matawan', latitude: 40.4357, longitude: -74.2518),
  NjExit(road: gspRoad, number: '123', name: 'Sayreville / Old Bridge / US 9', latitude: 40.4727, longitude: -74.2958),
  NjExit(road: gspRoad, number: '124', name: 'Sayreville / Main Street', latitude: 40.4771, longitude: -74.2992),
  NjExit(road: gspRoad, number: '125', name: 'Sayreville / South Amboy / Chevalier Avenue', latitude: 40.4962, longitude: -74.3000),
  NjExit(road: gspRoad, number: '127', name: 'Woodbridge / Staten Island / Route 440', latitude: 40.5233, longitude: -74.2997),
  NjExit(road: gspRoad, number: '129', name: 'NJ Turnpike / Woodbridge / Perth Amboy', latitude: 40.5405, longitude: -74.3078),
  NjExit(road: gspRoad, number: '130', name: 'Woodbridge / US 1', latitude: 40.5535, longitude: -74.3174),
  NjExit(road: gspRoad, number: '131', name: 'Metropark / Wood Avenue South', latitude: 40.5650, longitude: -74.3238),
  NjExit(road: gspRoad, number: '132', name: 'Iselin / Metuchen / Route 27', latitude: 40.5708, longitude: -74.3280),
  NjExit(road: gspRoad, number: '135', name: 'Clark / Westfield', latitude: 40.6270, longitude: -74.3040),
  NjExit(road: gspRoad, number: '136', name: 'Linden / Roselle / Centennial Avenue', latitude: 40.6425, longitude: -74.2885),
  NjExit(road: gspRoad, number: '137', name: 'Cranford / Roselle Park / Route 28', latitude: 40.6592, longitude: -74.2870),
  NjExit(road: gspRoad, number: '138', name: 'Kenilworth / Galloping Hill Road', latitude: 40.6807, longitude: -74.2776),
  NjExit(road: gspRoad, number: '139', name: 'Roselle Park / Union', latitude: 40.6904, longitude: -74.2689),
  NjExit(road: gspRoad, number: '140', name: 'Union / Hillside / US 22 / Route 82', latitude: 40.6958, longitude: -74.2593),
  NjExit(road: gspRoad, number: '141', name: 'Union / Vauxhall Road', latitude: 40.6983, longitude: -74.2544),
  NjExit(road: gspRoad, number: '142', name: 'Hillside / Union / I-78', latitude: 40.7084, longitude: -74.2449),
  NjExit(road: gspRoad, number: '143', name: 'Irvington / Hillside / Maplewood', latitude: 40.7238, longitude: -74.2295),
  NjExit(road: gspRoad, number: '144', name: 'Irvington / South Orange Avenue', latitude: 40.7455, longitude: -74.2133),
  NjExit(road: gspRoad, number: '145', name: 'Newark / The Oranges / I-280', latitude: 40.7573, longitude: -74.2094),
  NjExit(road: gspRoad, number: '147', name: 'East Orange', latitude: 40.7772, longitude: -74.2013),
  NjExit(road: gspRoad, number: '148', name: 'Bloomfield / Glen Ridge', latitude: 40.7894, longitude: -74.1953),
  NjExit(road: gspRoad, number: '149', name: 'Bloomfield / Belleville / Route 506', latitude: 40.7997, longitude: -74.1883),
  NjExit(road: gspRoad, number: '150', name: 'Bloomfield / Hoover Avenue', latitude: 40.8107, longitude: -74.1803),
  NjExit(road: gspRoad, number: '151', name: 'Montclair / Nutley / Watchung Avenue', latitude: 40.8294, longitude: -74.1768),
  NjExit(road: gspRoad, number: '153', name: 'Clifton / Route 3', latitude: 40.8518, longitude: -74.1752),
  NjExit(road: gspRoad, number: '154', name: 'Clifton / US 46', latitude: 40.8769, longitude: -74.1660),
  NjExit(road: gspRoad, number: '155', name: 'Clifton / Passaic / Paterson / Route 19', latitude: 40.8850, longitude: -74.1586),
  NjExit(road: gspRoad, number: '156', name: 'Elmwood Park / Route 20', latitude: 40.8896, longitude: -74.1302),
  NjExit(road: gspRoad, number: '157', name: 'Garfield / Elmwood Park / US 46', latitude: 40.8938, longitude: -74.1193),
  NjExit(road: gspRoad, number: '159', name: 'Saddle Brook / I-80', latitude: 40.9048, longitude: -74.1060),
  NjExit(road: gspRoad, number: '160', name: 'Paramus / Fair Lawn / Hackensack', latitude: 40.9205, longitude: -74.0848),
  NjExit(road: gspRoad, number: '161', name: 'Paramus / Route 4', latitude: 40.9230, longitude: -74.0790),
  NjExit(road: gspRoad, number: '163', name: 'Paramus / Route 17', latitude: 40.9387, longitude: -74.0713),
  NjExit(road: gspRoad, number: '165', name: 'Paramus / Ridgewood / Oradell', latitude: 40.9643, longitude: -74.0648),
  NjExit(road: gspRoad, number: '166', name: 'Washington Township / Westwood / Linwood Avenue', latitude: 40.9776, longitude: -74.0705),
  NjExit(road: gspRoad, number: '168', name: 'Washington Township / Westwood / Route 502', latitude: 40.9995, longitude: -74.0707),
  NjExit(road: gspRoad, number: '171', name: 'Woodcliff Lake / Saddle River', latitude: 41.0375, longitude: -74.0715),
  NjExit(road: gspRoad, number: '172', name: 'Montvale / Park Ridge', latitude: 41.0560, longitude: -74.0652),

  // New Jersey Turnpike, with its extensions and both spurs. Numbers and
  // coordinates: the NJ Turnpike Authority toll calculator (njta.gov), checked
  // against Wikipedia and NJDOT diagrams 00000700__ and 00000095__. 18E and
  // 18W are toll plazas on the two spurs, not ramps.
  NjExit(road: turnpikeRoad, number: '1', name: 'Delaware Memorial Bridge', latitude: 39.6856, longitude: -75.4480),
  NjExit(road: turnpikeRoad, number: '2', name: 'Swedesboro / US 322', latitude: 39.7554, longitude: -75.2770),
  NjExit(road: turnpikeRoad, number: '3', name: 'Woodbury / Camden / Route 168', latitude: 39.8616, longitude: -75.0748),
  NjExit(road: turnpikeRoad, number: '4', name: 'Mount Laurel / Camden / Route 73', latitude: 39.9311, longitude: -74.9556),
  NjExit(road: turnpikeRoad, number: '5', name: 'Burlington / Mount Holly', latitude: 40.0249, longitude: -74.8231),
  NjExit(road: turnpikeRoad, number: '6', name: 'Pennsylvania Turnpike', latitude: 40.0961, longitude: -74.7307),
  NjExit(road: turnpikeRoad, number: '6A', name: 'Florence / US 130', latitude: 40.1022, longitude: -74.7888),
  NjExit(road: turnpikeRoad, number: '7', name: 'Bordentown / Trenton / US 206', latitude: 40.1266, longitude: -74.6974),
  NjExit(road: turnpikeRoad, number: '7A', name: 'Trenton / Hamilton / I-195', latitude: 40.1934, longitude: -74.6020),
  NjExit(road: turnpikeRoad, number: '8', name: 'Hightstown / Freehold / Route 33', latitude: 40.2647, longitude: -74.5109),
  NjExit(road: turnpikeRoad, number: '8A', name: 'Cranbury / Jamesburg / Route 32', latitude: 40.3484, longitude: -74.4739),
  NjExit(road: turnpikeRoad, number: '9', name: 'East Brunswick / New Brunswick / Route 18', latitude: 40.4767, longitude: -74.4061),
  NjExit(road: turnpikeRoad, number: '10', name: 'Edison / Metuchen / I-287', latitude: 40.5256, longitude: -74.3423),
  NjExit(road: turnpikeRoad, number: '11', name: 'Woodbridge / Garden State Parkway', latitude: 40.5420, longitude: -74.3012),
  NjExit(road: turnpikeRoad, number: '12', name: 'Carteret / Rahway', latitude: 40.5945, longitude: -74.2346),
  NjExit(road: turnpikeRoad, number: '13', name: 'Elizabeth / Staten Island / I-278', latitude: 40.6415, longitude: -74.2057),
  NjExit(road: turnpikeRoad, number: '13A', name: 'Newark Airport / Elizabeth Seaport', latitude: 40.6654, longitude: -74.1818),
  NjExit(road: turnpikeRoad, number: '14', name: 'Newark Airport / I-78 / US 1&9', latitude: 40.7083, longitude: -74.1564),
  NjExit(road: turnpikeRoad, number: '14A', name: 'Bayonne / Route 440', latitude: 40.6861, longitude: -74.0965),
  NjExit(road: turnpikeRoad, number: '14B', name: 'Jersey City / Liberty State Park', latitude: 40.7010, longitude: -74.0687),
  NjExit(road: turnpikeRoad, number: '14C', name: 'Jersey City / Holland Tunnel', latitude: 40.7297, longitude: -74.0360),
  NjExit(road: turnpikeRoad, number: '15E', name: 'Newark / Jersey City / US 1&9', latitude: 40.7287, longitude: -74.1287),
  NjExit(road: turnpikeRoad, number: '15W', name: 'Newark / Kearny / I-280', latitude: 40.7551, longitude: -74.1178),
  NjExit(road: turnpikeRoad, number: '15X', name: 'Secaucus / Secaucus Junction', latitude: 40.7616, longitude: -74.0770),
  NjExit(road: turnpikeRoad, number: '16E', name: 'Secaucus / Lincoln Tunnel / Route 495', latitude: 40.7764, longitude: -74.0578),
  NjExit(road: turnpikeRoad, number: '16W', name: 'East Rutherford / Secaucus / Route 3', latitude: 40.8007, longitude: -74.0746),
  NjExit(road: turnpikeRoad, number: '17', name: 'Secaucus / Lincoln Tunnel / Route 3', latitude: 40.7823, longitude: -74.0526),
  NjExit(road: turnpikeRoad, number: '18E', name: 'George Washington Bridge / US 46 / I-80 (Eastern Spur)', latitude: 40.7782, longitude: -74.0576),
  NjExit(road: turnpikeRoad, number: '18W', name: 'George Washington Bridge / US 46 / I-80 (Western Spur)', latitude: 40.8115, longitude: -74.0600),
  NjExit(road: turnpikeRoad, number: '19W', name: 'American Dream / Meadowlands Complex', latitude: 40.8139, longitude: -74.0593),
];
