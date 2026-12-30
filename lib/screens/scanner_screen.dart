import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_identity.dart';
import '../connector/meshcore_ble_client.dart';
import '../services/ble_permissions.dart';
import '../services/settings_service.dart';
import '../theme/jersey_theme.dart';
import 'home_shell.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  @override
  Widget build(BuildContext context) {
    final copy = context.watch<SettingsService>().copy;
    final client = context.watch<MeshCoreBleClient>();

    if (client.isConnected) {
      return const HomeShell();
    }

    return Scaffold(
      appBar: AppBar(title: Text(AppIdentity.displayName)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              copy.scanTitle,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: JerseyColors.signYellow,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(copy.scanHint),
            const SizedBox(height: 8),
            Text(copy.tagline, style: const TextStyle(color: JerseyColors.neonCyan)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: client.linkState == LinkState.scanning
                  ? null
                  : () => _scan(context),
              child: Text(
                client.linkState == LinkState.scanning
                    ? copy.scanning
                    : copy.scanButton,
              ),
            ),
            if (client.linkState == LinkState.connecting) ...[
              const SizedBox(height: 12),
              Text(copy.connecting),
              const LinearProgressIndicator(),
            ],
            if (client.lastError != null) ...[
              const SizedBox(height: 12),
              Text(
                client.lastError!,
                style: const TextStyle(color: JerseyColors.tomato),
              ),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: client.discovered.isEmpty
                  ? Center(child: Text(copy.noRadios, textAlign: TextAlign.center))
                  : ListView.builder(
                      itemCount: client.discovered.length,
                      itemBuilder: (context, index) {
                        final radio = client.discovered[index];
                        return Card(
                          child: ListTile(
                            title: Text(radio.name),
                            subtitle: Text('${radio.rssi} dBm  ${radio.device.remoteId.str}'),
                            trailing: FilledButton(
                              onPressed: client.linkState == LinkState.connecting
                                  ? null
                                  : () => client.connect(radio.device),
                              child: Text(copy.connect),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _scan(BuildContext context) async {
    final copy = context.read<SettingsService>().copy;
    final permission = await ensureBlePermissions();
    if (!permission.granted) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(copy.permissionNeeded)),
      );
      return;
    }
    if (!context.mounted) return;
    await context.read<MeshCoreBleClient>().startScan();
  }
}
