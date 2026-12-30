import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notoryx_new_jersey/connector/meshcore_ble_client.dart';
import 'package:notoryx_new_jersey/connector/meshcore_protocol.dart';
import 'package:notoryx_new_jersey/screens/map_screen.dart';
import 'package:notoryx_new_jersey/services/settings_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _OneNodeClient extends MeshCoreBleClient {
  @override
  List<MeshContact> get contactList => [
    MeshContact(
      publicKey: Uint8List(32),
      name: 'Test node',
      type: 1,
      flags: 0,
      pathLength: 0,
      path: Uint8List(0),
      lastSeen: DateTime(2026),
      latitude: 40.0583,
      longitude: -74.4057,
    ),
  ];
}

void main() {
  testWidgets('the map shows the OpenStreetMap credit', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = SettingsService();
    await settings.load();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider<MeshCoreBleClient>(create: (_) => _OneNodeClient()),
        ],
        child: const MaterialApp(home: Scaffold(body: MapScreen())),
      ),
    );
    await tester.pump();

    final credit = find.text(MapCredit.text);
    expect(credit, findsOneWidget);
    final map = tester.getRect(find.byType(FlutterMap));
    final box = tester.getRect(credit);
    expect(map.contains(box.topLeft), isTrue);
    expect(box.right, lessThanOrEqualTo(map.right));
    expect(box.bottom, lessThanOrEqualTo(map.bottom));
  });
}
