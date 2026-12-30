import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app_identity.dart';
import 'connector/meshcore_ble_client.dart';
import 'screens/scanner_screen.dart';
import 'services/message_store.dart';
import 'services/settings_service.dart';
import 'theme/jersey_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = SettingsService();
  await settings.load();
  runApp(NotoryxNjApp(settings: settings));
}

class NotoryxNjApp extends StatelessWidget {
  const NotoryxNjApp({super.key, required this.settings});

  final SettingsService settings;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        ChangeNotifierProvider<MeshCoreBleClient>(
          create: (_) => MeshCoreBleClient(store: MessageStore()),
        ),
      ],
      child: Consumer<SettingsService>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: AppIdentity.displayName,
            debugShowCheckedModeBanner: false,
            theme: jerseyTheme(),
            home: const ScannerScreen(),
          );
        },
      ),
    );
  }
}
