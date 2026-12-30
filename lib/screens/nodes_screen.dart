import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../connector/meshcore_ble_client.dart';
import '../connector/meshcore_protocol.dart';
import '../jersey/regions.dart';
import '../services/settings_service.dart';
import 'direct_chat_screen.dart';

class NodesScreen extends StatelessWidget {
  const NodesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final copy = context.watch<SettingsService>().copy;
    final client = context.watch<MeshCoreBleClient>();
    final nodes = client.contactList;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: client.loadingContacts ? null : client.refreshContacts,
                  child: Text(copy.refresh),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    final ok = await client.sendAdvert(flood: true);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ok ? copy.advertSent : copy.sendFailed)),
                    );
                  },
                  child: Text(copy.advertFlood),
                ),
              ),
            ],
          ),
        ),
        if (client.loadingContacts) LinearProgressIndicator(),
        if (client.loadingContacts)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(copy.loadingContacts),
          ),
        Expanded(
          child: nodes.isEmpty
              ? Center(child: Text(copy.emptyNodes, textAlign: TextAlign.center))
              : ListView.builder(
                  itemCount: nodes.length,
                  itemBuilder: (context, index) {
                    final node = nodes[index];
                    return _NodeTile(node: node);
                  },
                ),
        ),
      ],
    );
  }
}

class _NodeTile extends StatelessWidget {
  const _NodeTile({required this.node});

  final MeshContact node;

  @override
  Widget build(BuildContext context) {
    final region = jerseyRegionNickname(node.latitude, node.longitude);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        title: Text(node.name),
        subtitle: Text(
          '${node.typeLabel} · $region'
          '${node.hasLocation ? ' · ${node.latitude!.toStringAsFixed(4)}, ${node.longitude!.toStringAsFixed(4)}' : ''}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DirectChatScreen(contact: node),
            ),
          );
        },
      ),
    );
  }
}
