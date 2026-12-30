import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_identity.dart';
import '../connector/meshcore_ble_client.dart';
import '../services/settings_service.dart';
import '../theme/jersey_theme.dart';
import 'channels_screen.dart';
import 'chats_screen.dart';
import 'map_screen.dart';
import 'nodes_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final copy = context.watch<SettingsService>().copy;
    final client = context.watch<MeshCoreBleClient>();
    if (!client.isConnected) {
      return const SizedBox.shrink();
    }

    final pages = const [
      NodesScreen(),
      ChatsScreen(),
      ChannelsScreen(),
      MapScreen(),
      SettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(AppIdentity.displayName),
        actions: [
          IconButton(
            tooltip: copy.disconnect,
            onPressed: () => client.disconnect(),
            icon: const Icon(Icons.link_off),
          ),
        ],
      ),
      body: Column(
        children: [
          if (client.saveFailed)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                copy.saveFailed,
                style: const TextStyle(color: JerseyColors.signYellow),
              ),
            ),
          Expanded(child: pages[_index]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.groups), label: copy.tabNodes),
          NavigationDestination(icon: const Icon(Icons.chat), label: copy.tabChats),
          NavigationDestination(icon: const Icon(Icons.campaign), label: copy.tabChannels),
          NavigationDestination(icon: const Icon(Icons.map), label: copy.tabMap),
          NavigationDestination(icon: const Icon(Icons.settings), label: copy.tabSettings),
        ],
      ),
    );
  }
}
