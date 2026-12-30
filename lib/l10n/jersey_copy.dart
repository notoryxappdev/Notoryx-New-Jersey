import '../connector/meshcore_ble_client.dart' show SendResult;
import '../models/chat_message.dart';

/// All user-facing copy lives here. Toggle Full Jersey vs Tone it down,
/// and Pork Roll vs Taylor Ham, without hunting through widgets.
enum CopyVolume { fullJersey, toneItDown }

enum RollWord { porkRoll, taylorHam }

class JerseyCopy {
  const JerseyCopy({
    required this.volume,
    required this.roll,
  });

  final CopyVolume volume;
  final RollWord roll;

  bool get loud => volume == CopyVolume.fullJersey;

  String get rollName =>
      roll == RollWord.porkRoll ? 'pork roll' : 'Taylor ham';

  String get rollNameTitle =>
      roll == RollWord.porkRoll ? 'Pork Roll' : 'Taylor Ham';

  String _pick(String jersey, String mild) => loud ? jersey : mild;

  String get appName => 'Notoryx New Jersey';

  String get tagline => _pick(
    'Mesh radio for people who know what exit.',
    'MeshCore companion for New Jersey.',
  );

  String get scanTitle => _pick('Ay, you connected or what?', 'Scan for a radio');
  String get scanHint => _pick(
    'Turn the companion radio on and quit hiding it in the glovebox.',
    'Power on a MeshCore companion radio and start a scan.',
  );
  String get scanButton => _pick('Find the radio', 'Scan');
  String get scanning => _pick(
    'Circling the lot like it is Saturday at the diner…',
    'Scanning for MeshCore radios…',
  );
  String get noRadios => _pick(
    'Nobody on the boardwalk. Check Bluetooth and try again.',
    'No MeshCore radios found. Check Bluetooth and retry.',
  );
  String get connect => _pick('Yeah, that one', 'Connect');
  String get connecting => _pick(
    'Hold on, I am merging. Nobody lets you in on this parkway.',
    'Connecting to the radio…',
  );
  String get connected => _pick('We are in. Do not make it weird.', 'Connected');
  String get disconnect => _pick('I am out', 'Disconnect');
  String get cancel => _pick('Fuggedaboutit', 'Cancel');
  String get retry => _pick('Again, come on', 'Retry');
  String get save => _pick('Yeah, lock it in', 'Save');
  String get send => _pick('Send it', 'Send');

  String get tabNodes => _pick('The crew', 'Nodes');
  String get tabChats => _pick('Direct', 'Chats');
  String get tabChannels => _pick('The channel', 'Channels');
  String get tabMap => _pick('What exit?', 'Map');
  String get tabSettings => _pick('The office', 'Settings');

  String get emptyNodes => _pick(
    'No nodes yet. Somebody advertise before the $rollName gets cold.',
    'No contacts yet. Wait for adverts or refresh.',
  );
  String get emptyChats => _pick(
    'No DMs. Slide into a node like it is last call at the diner.',
    'No direct messages yet. Open a node to start a chat.',
  );
  String get emptyChannels => _pick(
    'No channels loaded. Public should be sitting there like a jug handle.',
    'No channels loaded from the radio.',
  );
  String get emptyMap => _pick(
    'Nobody dropped a pin. If they will not share a location, they can take the jughandle.',
    'No nodes with positions yet.',
  );
  String get emptyChat => _pick(
    'Quiet as a Tuesday at the shore in March. Say something.',
    'No messages yet.',
  );

  String get loadingContacts => _pick(
    'Pulling the crew off the radio, like tickets at a toll plaza…',
    'Loading contacts…',
  );
  String get loadingChannels => _pick(
    'Checking every channel like it is the boardwalk at night…',
    'Loading channels…',
  );
  String get loadingMessages => _pick(
    'Fishing messages out of the queue. Patience, Bennie.',
    'Syncing queued messages…',
  );

  String get permissionNeeded => _pick(
    'Need Bluetooth, pal. Android 12 wants Scan and Connect. Older phones want location. Do not make me ask twice.',
    'Bluetooth permission is required. Android 12+ needs Scan and Connect; older versions need location.',
  );
  String get bluetoothOff => _pick(
    'Bluetooth is off. Flip it on, we are not yelling across the Turnpike.',
    'Bluetooth is turned off.',
  );
  String get connectFailed => _pick(
    'Radio ghosted us. Happens more than a shore traffic jam.',
    'Could not connect to the radio.',
  );
  String get sendFailed => _pick(
    'Message bounced like a bad jughandle. Try again.',
    'Failed to send the message.',
  );
  String get sendUnanswered => _pick(
    'Radio went quiet on us. It might have gone out, so ask before you yell it twice.',
    'The radio did not answer. The message may still have gone out, so check before sending it again.',
  );
  String get contactMissing => _pick(
    'Your radio does not know this one. Get them on your contact list first.',
    'This node is not in your radio\'s contacts. Add it there first, then refresh.',
  );
  String sendProblem(SendResult result) => switch (result) {
    SendResult.noAnswer => sendUnanswered,
    SendResult.unknownContact => contactMissing,
    SendResult.rejected || SendResult.sent => sendFailed,
  };
  String? deliveryStatus(Delivery delivery) => switch (delivery) {
    Delivery.none => null,
    Delivery.waiting => _pick('On its way…', 'Waiting for confirmation…'),
    Delivery.delivered => _pick('Delivered. They got it.', 'Delivered'),
    Delivery.unconfirmed => _pick('No word back', 'Not confirmed'),
  };
  String get unconfirmedHelp => _pick(
    'Could be out of range, or they do not have you as a contact. It takes two: both radios need each other on the list.',
    'They may be out of range. Both radios also need each other as contacts for direct messages to work.',
  );
  String get saveFailed => _pick(
    'Phone would not save your messages. Check your storage before you close this.',
    'Messages could not be saved on this phone. Check free storage before closing the app.',
  );
  String get locationDenied => _pick(
    'No GPS, no "what exit?" Turn location on if you want the Parkway answer.',
    'Location permission is needed to find the nearest exit.',
  );
  String get notConnected => _pick(
    'You are not connected. What are we doing here?',
    'Not connected to a radio.',
  );

  String get advertFlood => _pick('Yell to the whole shore', 'Send flood advert');
  String get advertZeroHop => _pick('Just tell the neighbors', 'Send local advert');
  String get refresh => _pick('Run it back', 'Refresh');
  String get deviceInfo => _pick('Radio papers', 'Device info');
  String get nodeName => _pick('What they call you', 'Node name');
  String get txPower => _pick('How loud', 'TX power');
  String get battery => _pick('Juice', 'Battery');
  String get radioParams => _pick('The dial', 'Radio');
  String get setTime => _pick('Fix the clock, it is Jersey not UTC-guessing', 'Set device time');
  String get fullJersey => _pick('Full Jersey', 'Full Jersey voice');
  String get toneItDown => _pick('Tone it down a little', 'Tone it down a little');
  String get porkRollSetting => 'Pork Roll vs Taylor Ham';
  String get porkRollHelp => _pick(
    'South says pork roll. North says Taylor ham. Pick a side, the app will talk like you.',
    'Changes breakfast-meat wording across the app.',
  );
  String get nearestExit => _pick('What exit?', 'Nearest exits');
  String get parkway => 'Garden State Parkway';
  String get turnpike => 'NJ Turnpike';
  String milesAway(double miles) =>
      loud ? '${miles.toStringAsFixed(1)} miles, give or take a toll' : '${miles.toStringAsFixed(1)} mi';

  String get messageHint => _pick('Say it, we are listening', 'Message');
  String get publicChannel => 'Public';
  String get unknownNode => _pick('Some guy', 'Unknown');
  String get settingsSaved => _pick('Locked in.', 'Saved.');
  String get timeSet => _pick('Clock is honest now.', 'Device time updated.');
  /// A restarted radio takes its clock from its newest contact, which may have
  /// been saved with the wrong time, so a restart alone may not help.
  String clockAhead(Duration lead) {
    // Rounded up, since this is also how long the radio must stay off.
    final minutes = lead.inMinutes + 1;
    final amount = minutes < 120
        ? '$minutes minutes'
        : minutes < 48 * 60
        ? '${(minutes / 60).ceil()} hours'
        : '${(minutes / (24 * 60)).ceil()} days';
    return _pick(
      'Radio clock is about $amount fast. MeshCore only lets it go forward, so I can\'t pull it back. Try turning the radio off and on. No good? Leave it off for $amount, then connect again.',
      'The radio\'s clock is about $amount ahead. MeshCore does not allow setting it back. Try restarting the radio. If that does not help, leave it off for $amount, then reconnect.',
    );
  }
  String nodesHere(int count) => _pick('$count of them, piled up', '$count nodes here');
  String get advertSent => _pick('Advert went out. Whole diner heard it.', 'Advert sent.');
  String get about => _pick(
    'NOTORYX family MeshCore client. Independent, not official MeshCore.',
    'Independent MeshCore companion app in the NOTORYX family.',
  );
}
