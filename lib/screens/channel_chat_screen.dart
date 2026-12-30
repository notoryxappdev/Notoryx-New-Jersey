import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../connector/meshcore_ble_client.dart';
import '../services/settings_service.dart';
import '../widgets/chat_pane.dart';

class ChannelChatScreen extends StatelessWidget {
  const ChannelChatScreen({super.key, required this.channelIndex});

  final int channelIndex;

  @override
  Widget build(BuildContext context) {
    final copy = context.watch<SettingsService>().copy;
    final client = context.watch<MeshCoreBleClient>();
    final channel = client.channels[channelIndex];
    final messages = client.channelMessages[channelIndex] ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(channel?.name.isNotEmpty == true ? channel!.name : copy.publicChannel),
      ),
      body: ChatPane(
        messages: messages,
        emptyLabel: copy.emptyChat,
        hint: copy.messageHint,
        sendLabel: copy.send,
        onSend: (text) async {
          final ok = await client.sendChannel(channelIndex, text);
          if (!ok && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(copy.sendFailed)),
            );
          }
          return ok;
        },
      ),
    );
  }
}
