import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../connector/meshcore_ble_client.dart';
import '../connector/meshcore_protocol.dart';
import '../jersey/regions.dart';
import '../models/chat_message.dart';
import '../services/settings_service.dart';
import '../widgets/chat_pane.dart';

class DirectChatScreen extends StatelessWidget {
  const DirectChatScreen({super.key, required this.contact});

  final MeshContact contact;

  @override
  Widget build(BuildContext context) {
    final copy = context.watch<SettingsService>().copy;
    final client = context.watch<MeshCoreBleClient>();
    final messages = client.directMessages[contact.publicKeyHex] ?? const [];
    final region = jerseyRegionNickname(contact.latitude, contact.longitude);

    return Scaffold(
      appBar: AppBar(
        title: Text(contact.name),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(region),
          ),
        ),
      ),
      body: ChatPane(
        messages: messages,
        emptyLabel: copy.emptyChat,
        hint: copy.messageHint,
        sendLabel: copy.send,
        statusOf: (message) => copy.deliveryStatus(message.delivery),
        notice: messages.isNotEmpty && messages.last.delivery == Delivery.unconfirmed
            ? copy.unconfirmedHelp
            : null,
        onSend: (text) async {
          final result = await client.sendDirect(contact, text);
          final ok = result == SendResult.sent;
          if (!ok && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(copy.sendProblem(result))),
            );
          }
          return ok;
        },
      ),
    );
  }
}
