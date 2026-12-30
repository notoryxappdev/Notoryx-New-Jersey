import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../connector/meshcore_ble_client.dart';
import '../jersey/exit_lookup.dart';
import '../jersey/regions.dart';
import '../services/ble_permissions.dart';
import '../services/settings_service.dart';
import '../theme/jersey_theme.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  LatLng? _here;
  String? _exitLine;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
  }

  @override
  Widget build(BuildContext context) {
    final copy = context.watch<SettingsService>().copy;
    final client = context.watch<MeshCoreBleClient>();
    final nodes = client.contactList.where((n) => n.hasLocation).toList();
    final self = client.selfInfo;
    final center = _here ??
        (self != null && self.hasLocation
            ? LatLng(self.latitude, self.longitude)
            : const LatLng(40.0583, -74.4057));

    return Column(
      children: [
        Material(
          color: JerseyColors.parkwayGreenDark,
          child: ListTile(
            title: Text(copy.nearestExit, style: const TextStyle(color: JerseyColors.signYellow)),
            subtitle: Text(
              _locationError ?? _exitLine ?? copy.loadingMessages,
              style: const TextStyle(color: Colors.white),
            ),
            trailing: IconButton(
              onPressed: _locate,
              icon: const Icon(Icons.my_location, color: Colors.white),
            ),
          ),
        ),
        Expanded(
          child: nodes.isEmpty && _here == null
              ? Center(child: Text(copy.emptyMap, textAlign: TextAlign.center))
              : FlutterMap(
                  options: MapOptions(initialCenter: center, initialZoom: 9),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'app.notoryx.notoryx_new_jersey',
                    ),
                    MarkerLayer(
                      markers: [
                        if (_here != null)
                          Marker(
                            point: _here!,
                            width: 40,
                            height: 40,
                            child: const Icon(Icons.person_pin_circle, color: JerseyColors.neonCyan, size: 36),
                          ),
                        if (self != null && self.hasLocation)
                          Marker(
                            point: LatLng(self.latitude, self.longitude),
                            width: 40,
                            height: 40,
                            child: const Icon(Icons.radio, color: JerseyColors.signYellow, size: 32),
                          ),
                        ...nodes.map(
                          (node) => Marker(
                            point: LatLng(node.latitude!, node.longitude!),
                            width: 120,
                            height: 54,
                            child: Column(
                              children: [
                                const Icon(Icons.location_on, color: JerseyColors.neonPink),
                                Text(
                                  node.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        if (nodes.isNotEmpty)
          SizedBox(
            height: 72,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: nodes
                  .map(
                    (n) => Padding(
                      padding: const EdgeInsets.all(8),
                      child: Chip(
                        label: Text(
                          '${n.name} · ${jerseyRegionNickname(n.latitude, n.longitude)}',
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }

  Future<void> _locate() async {
    final copy = context.read<SettingsService>().copy;
    final allowed = await ensureLocationPermission();
    if (!allowed) {
      setState(() {
        _locationError = copy.locationDenied;
      });
      return;
    }
    try {
      final pos = await Geolocator.getCurrentPosition();
      final nearest = nearestExits(pos.latitude, pos.longitude);
      setState(() {
        _here = LatLng(pos.latitude, pos.longitude);
        _locationError = null;
        if (nearest == null) {
          _exitLine = copy.emptyMap;
        } else {
          final parkway = nearest.parkway;
          final turnpike = nearest.turnpike;
          _exitLine = [
            if (parkway != null)
              '${copy.parkway} ${parkway.exit.number}: ${parkway.exit.name} (${copy.milesAway(parkway.distanceMiles)})',
            if (turnpike != null)
              '${copy.turnpike} ${turnpike.exit.number}: ${turnpike.exit.name} (${copy.milesAway(turnpike.distanceMiles)})',
          ].join('\n');
        }
      });
    } catch (e) {
      setState(() => _locationError = e.toString());
    }
  }
}
