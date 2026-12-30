import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../connector/meshcore_ble_client.dart';
import '../services/settings_service.dart';
import 'direct_chat_screen.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final copy = context.watch<SettingsService>().copy;
    final client = context.watch<MeshCoreBleClient>();
    final keys = client.directMessages.keys
        .where((k) => client.directMessages[k]!.isNotEmpty)
        .toList()
      ..sort(
        (a, b) => client.directMessages[b]!.last.timestamp.compareTo(
          client.directMessages[a]!.last.timestamp,
        ),
      );

    if (keys.isEmpty) {
      return Center(child: Text(copy.emptyChats, textAlign: TextAlign.center));
    }

    return ListView.builder(
      itemCount: keys.length,
      itemBuilder: (context, index) {
        final key = keys[index];
        final messages = client.directMessages[key]!;
        final contact = client.contacts[key];
        return ListTile(
          title: Text(contact?.name ?? copy.unknownNode),
          subtitle: Text(
            contact == null ? '${messages.last.text}\n${copy.contactMissing}' : messages.last.text,
          ),
          onTap: contact == null
              ? null
              : () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DirectChatScreen(contact: contact),
                    ),
                  );
                },
        );
      },
    );
  }
}
