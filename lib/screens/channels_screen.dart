import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../connector/meshcore_ble_client.dart';
import '../services/settings_service.dart';
import 'channel_chat_screen.dart';

class ChannelsScreen extends StatelessWidget {
  const ChannelsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final copy = context.watch<SettingsService>().copy;
    final client = context.watch<MeshCoreBleClient>();
    final channels = client.channelList;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: client.loadingChannels ? null : client.refreshChannels,
            child: Text(copy.refresh),
          ),
        ),
        if (client.loadingChannels) ...[
          const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(copy.loadingChannels),
          ),
        ],
        Expanded(
          child: channels.isEmpty
              ? Center(child: Text(copy.emptyChannels, textAlign: TextAlign.center))
              : ListView.builder(
                  itemCount: channels.length,
                  itemBuilder: (context, index) {
                    final channel = channels[index];
                    final preview = client.channelMessages[channel.index];
                    return ListTile(
                      title: Text(
                        channel.name.isEmpty ? copy.publicChannel : channel.name,
                      ),
                      subtitle: Text(
                        preview == null || preview.isEmpty
                            ? 'Slot ${channel.index}'
                            : preview.last.text,
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ChannelChatScreen(channelIndex: channel.index),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
