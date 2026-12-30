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
    final keys = client.directMessages.keys.toList();

    if (keys.isEmpty) {
      return Center(child: Text(copy.emptyChats, textAlign: TextAlign.center));
    }

    return ListView.builder(
      itemCount: keys.length,
      itemBuilder: (context, index) {
        final key = keys[index];
        final messages = client.directMessages[key]!;
        final last = messages.isEmpty ? null : messages.last;
        final contact = client.contacts[key];
        return ListTile(
          title: Text(contact?.name ?? key),
          subtitle: Text(last?.text ?? ''),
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
