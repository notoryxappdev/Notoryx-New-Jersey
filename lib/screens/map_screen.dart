import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../connector/meshcore_ble_client.dart';
import '../connector/meshcore_protocol.dart';
import '../jersey/exit_lookup.dart';
import '../jersey/map_pins.dart';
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
                    _NodePins(nodes: nodes),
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
                      ],
                    ),
                    const MapCredit(),
                  ],
                ),
        ),
        if (nodes.isNotEmpty)
          SizedBox(
            height: 72,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: nodes.length,
              itemBuilder: (context, index) {
                final n = nodes[index];
                return Padding(
                  padding: const EdgeInsets.all(8),
                  child: Chip(
                    label: Text(
                      '${n.name} · ${jerseyRegionNickname(n.latitude, n.longitude)}',
                    ),
                  ),
                );
              },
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

/// Credit required by the OpenStreetMap license wherever its tiles show.
/// The address is spelled out because the app cannot open links.
class MapCredit extends StatelessWidget {
  const MapCredit({super.key});

  static const String text =
      '© OpenStreetMap contributors · openstreetmap.org/copyright';

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.bottomRight,
      child: ColoredBox(
        color: Color(0xD9FFFFFF),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Text(
            text,
            style: TextStyle(fontSize: 11, color: Colors.black87),
          ),
        ),
      ),
    );
  }
}

/// Node pins. Crowded ones become a numbered circle that opens when tapped.
class _NodePins extends StatelessWidget {
  const _NodePins({required this.nodes});

  final List<MeshContact> nodes;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    // Grouping by whole zoom steps keeps pins steady while the map moves.
    final zoom = camera.zoom.floorToDouble();
    final points = [for (final n in nodes) LatLng(n.latitude!, n.longitude!)];
    final groups = groupPins([
      for (final point in points) camera.projectAtZoom(point, zoom),
    ]);
    return MarkerLayer(
      markers: [
        for (final group in groups)
          Marker(
            point: points[group.members.first],
            width: pinNameSize.width,
            height: 76,
            child: GestureDetector(
              onTap: () => _open(context, group, points),
              child: _Pin(
                count: group.members.length,
                name: group.showName ? nodes[group.members.first].name : null,
              ),
            ),
          ),
      ],
    );
  }

  void _open(BuildContext context, PinGroup group, List<LatLng> points) {
    final camera = MapCamera.of(context);
    final spots = [for (final i in group.members) points[i]];
    final bounds = LatLngBounds.fromPoints(spots);
    final spread = const Distance()(bounds.southWest, bounds.northEast);
    if (spots.length > 1 && spread > 50 && camera.zoom < 16) {
      final fitted = CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(48),
        maxZoom: 17,
      ).fit(camera);
      MapController.of(context).move(
        fitted.center,
        fitted.zoom < camera.zoom + 1 ? camera.zoom + 1 : fitted.zoom,
      );
      return;
    }
    final copy = context.read<SettingsService>().copy;
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            if (spots.length > 1) ListTile(title: Text(copy.nodesHere(spots.length))),
            for (final i in group.members)
              ListTile(
                title: Text(nodes[i].name),
                subtitle: Text(
                  '${nodes[i].typeLabel} · '
                  '${jerseyRegionNickname(nodes[i].latitude, nodes[i].longitude)}',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.count, this.name});

  final int count;
  final String? name;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (count > 1)
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: JerseyColors.parkwayGreenDark,
              shape: BoxShape.circle,
              border: Border.all(color: JerseyColors.signYellow, width: 2),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          )
        else
          const Icon(Icons.location_on, color: JerseyColors.neonPink, size: 28),
        if (name != null)
          Positioned(
            top: 57,
            child: Container(
              constraints: BoxConstraints(maxWidth: pinNameSize.width),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: JerseyColors.asphalt,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                name!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(fontSize: 11, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}
