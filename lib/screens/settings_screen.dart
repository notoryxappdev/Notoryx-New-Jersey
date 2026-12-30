import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../connector/meshcore_ble_client.dart';
import '../l10n/jersey_copy.dart';
import '../services/ble_permissions.dart';
import '../services/settings_service.dart';
import '../theme/jersey_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _name = TextEditingController();
  final _tx = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final self = context.read<MeshCoreBleClient>().selfInfo;
    if (_name.text.isEmpty && self != null) {
      _name.text = self.name;
      _tx.text = '${self.txPower}';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _tx.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final copy = settings.copy;
    final client = context.watch<MeshCoreBleClient>();
    final self = client.selfInfo;
    final info = client.deviceInfo;
    final battery = client.battery;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(copy.deviceInfo, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('${copy.nodeName}: ${self?.name ?? '—'}'),
        Text('Key: ${self?.publicKeyHex ?? '—'}'),
        Text(
          '${copy.radioParams}: ${self == null ? '—' : '${self.freqMhz.toStringAsFixed(3)} MHz  SF${self.spreadingFactor}  BW ${(self.bwHz / 1000).toStringAsFixed(1)}  CR ${self.codingRate}'}',
        ),
        Text('${copy.txPower}: ${self?.txPower ?? '—'} / ${self?.maxTxPower ?? '—'} dBm'),
        Text(
          '${copy.battery}: ${battery == null ? '—' : '${battery.milliVolts} mV'}',
        ),
        Text('Model: ${info?.model ?? '—'}'),
        Text('Firmware: ${info?.version ?? info?.firmwareVerCode ?? '—'}'),
        Text('Clock: ${client.deviceTime ?? '—'}'),
        if ((client.clockLead ?? Duration.zero) > const Duration(minutes: 2))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              copy.clockAhead(client.clockLead!),
              style: const TextStyle(color: JerseyColors.signYellow),
            ),
          ),
        const Divider(height: 32),
        TextField(
          controller: _name,
          decoration: InputDecoration(labelText: copy.nodeName),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _tx,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: copy.txPower),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
              onPressed: () async {
                final ok = await client.setNodeName(_name.text.trim());
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ok ? copy.settingsSaved : copy.sendFailed)),
                );
              },
              child: Text(copy.save),
            ),
            FilledButton(
              onPressed: () async {
                final dbm = int.tryParse(_tx.text.trim());
                if (dbm == null) return;
                final ok = await client.setTxPower(dbm);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ok ? copy.settingsSaved : copy.sendFailed)),
                );
              },
              child: Text(copy.txPower),
            ),
            FilledButton(
              onPressed: () async {
                final result = await client.setDeviceTimeNow();
                await client.readDeviceTime();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(switch (result) {
                      ClockResult.set => copy.timeSet,
                      ClockResult.radioIsAhead => copy.clockAhead(
                        client.clockLead ?? Duration.zero,
                      ),
                      ClockResult.failed => copy.sendFailed,
                    }),
                  ),
                );
              },
              child: Text(copy.setTime),
            ),
            FilledButton(
              onPressed: () async {
                final ok = await client.sendAdvert(flood: false);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ok ? copy.advertSent : copy.sendFailed)),
                );
              },
              child: Text(copy.advertZeroHop),
            ),
            FilledButton(
              onPressed: () => _shareLocation(context),
              child: Text(copy.nearestExit),
            ),
          ],
        ),
        const Divider(height: 32),
        SwitchListTile(
          title: Text(copy.fullJersey),
          subtitle: Text(copy.toneItDown),
          value: settings.volume == CopyVolume.fullJersey,
          onChanged: (value) {
            settings.setVolume(
              value ? CopyVolume.fullJersey : CopyVolume.toneItDown,
            );
          },
        ),
        const SizedBox(height: 8),
        Text(copy.porkRollSetting, style: Theme.of(context).textTheme.titleMedium),
        Text(copy.porkRollHelp),
        RadioGroup<RollWord>(
          groupValue: settings.roll,
          onChanged: (value) {
            if (value != null) settings.setRoll(value);
          },
          child: Column(
            children: [
              RadioListTile<RollWord>(
                title: const Text('Pork Roll'),
                value: RollWord.porkRoll,
              ),
              RadioListTile<RollWord>(
                title: const Text('Taylor Ham'),
                value: RollWord.taylorHam,
              ),
            ],
          ),
        ),
        const Divider(height: 32),
        Text(copy.about),
      ],
    );
  }

  Future<void> _shareLocation(BuildContext context) async {
    final copy = context.read<SettingsService>().copy;
    final client = context.read<MeshCoreBleClient>();
    final allowed = await ensureLocationPermission();
    if (!allowed) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(copy.locationDenied)),
      );
      return;
    }
    final pos = await Geolocator.getCurrentPosition();
    final ok = await client.setAdvertLocation(pos.latitude, pos.longitude);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? copy.settingsSaved : copy.sendFailed)),
    );
  }
}
