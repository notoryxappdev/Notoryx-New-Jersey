import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notoryx_new_jersey/connector/ble_scanner.dart';
import 'package:notoryx_new_jersey/connector/meshcore_ble_client.dart';
import 'package:notoryx_new_jersey/connector/meshcore_protocol.dart';

Uint8List _contact(int seed, String name) {
  final writer = BufferWriter()
    ..writeByte(respCodeContact)
    ..writeBytes(Uint8List.fromList(List.filled(pubKeySize, seed)))
    ..writeByte(advTypeChat)
    ..writeByte(0)
    ..writeByte(0xFF)
    ..writeBytes(Uint8List(maxPathSize))
    ..writeCString(name, maxNameSize)
    ..writeUInt32LE(1700000000)
    ..writeInt32LE(0)
    ..writeInt32LE(0)
    ..writeUInt32LE(1700000000);
  return writer.toBytes();
}

const _endOfContacts = [respCodeEndOfContacts, 0, 0, 0, 0];
const _sent = [respCodeSent, 0, 1, 2, 3, 4, 0, 0, 0, 0];

/// Records commands. The test decides when and what the radio answers.
class _FakeRadio {
  _FakeRadio(this.client) {
    client.attachForTest((frame) async => sent.add(frame[0]));
  }

  final MeshCoreBleClient client;
  final List<int> sent = [];

  Future<void> reply(List<int> frame) async {
    client.receiveForTest(frame);
    await pumpEventQueue();
  }
}

class _FakeScanner extends BleScanner {
  final _scanning = StreamController<bool>.broadcast();
  bool _current = false;

  void _set(bool value) {
    _current = value;
    _scanning.add(value);
  }

  @override
  Future<bool> isBluetoothOn() async => true;

  @override
  Stream<List<ScanResult>> get results => const Stream.empty();

  @override
  Stream<bool> get isScanning async* {
    yield _current;
    yield* _scanning.stream;
  }

  @override
  Future<void> start(Duration duration) async => _set(true);

  @override
  Future<void> stop() async => _set(false);
}

void main() {
  late MeshCoreBleClient client;
  late _FakeRadio radio;

  setUp(() {
    client = MeshCoreBleClient();
    radio = _FakeRadio(client);
  });

  group('sending', () {
    test('a channel message succeeds when the radio answers OK', () async {
      final result = client.sendChannel(1, 'down the shore');
      await pumpEventQueue();
      await radio.reply([respCodeOk]);
      expect(await result, isTrue);
      expect(client.channelMessages[1]!.single.text, 'down the shore');
    });

    test('a channel message fails when the radio answers with an error', () async {
      final result = client.sendChannel(1, 'nope');
      await pumpEventQueue();
      await radio.reply([respCodeErr, 2]);
      expect(await result, isFalse);
      expect(client.channelMessages[1], isNull);
    });

    test('a direct message still waits for SENT', () async {
      final contact = parseContactFrame(_contact(7, 'Pauly'))!;
      final result = client.sendDirect(contact, 'yo');
      await pumpEventQueue();
      await radio.reply(_sent);
      expect(await result, isTrue);
    });
  });

  group('command queue', () {
    test('an advert mid-send does not interrupt the send', () async {
      final result = client.sendChannel(0, 'hello');
      await pumpEventQueue();
      await radio.reply([pushCodeAdvert, ...List.filled(pubKeySize, 7)]);
      expect(radio.sent, [cmdSendChannelTxtMsg]);

      await radio.reply([respCodeOk]);
      expect(await result, isTrue);
      expect(radio.sent, [cmdSendChannelTxtMsg, cmdGetContacts]);
      await radio.reply(_endOfContacts);
    });

    test('commands made together go out one at a time, in order', () async {
      final advert = client.sendAdvert(flood: true);
      final clock = client.setDeviceTimeNow();
      await pumpEventQueue();
      expect(radio.sent, [cmdSendSelfAdvert]);
      await radio.reply([respCodeErr, 1]);
      expect(radio.sent, [cmdSendSelfAdvert, cmdSetDeviceTime]);
      await radio.reply([respCodeOk]);
      expect(await advert, isFalse);
      expect(await clock, isTrue);
    });

    test('a dropped link fails waiting commands and never sends them later', () async {
      final first = client.sendChannel(0, 'one');
      final second = client.sendChannel(0, 'two');
      await pumpEventQueue();
      client.dropForTest();
      final reconnected = _FakeRadio(client);
      expect(await first, isFalse);
      expect(await second, isFalse);
      expect(reconnected.sent, isEmpty);
    });
  });

  group('contacts', () {
    Future<void> load(List<Uint8List> frames) async {
      final done = client.refreshContacts();
      await pumpEventQueue();
      for (final frame in frames) {
        await radio.reply(frame);
      }
      await radio.reply(_endOfContacts);
      await done;
    }

    List<String> names() => [for (final c in client.contactList) c.name];

    test('stay visible during a reload, then removed ones go away', () async {
      await load([_contact(1, 'Gina'), _contact(2, 'Vinny')]);
      expect(names(), ['Gina', 'Vinny']);

      final reload = client.refreshContacts();
      await pumpEventQueue();
      expect(names(), ['Gina', 'Vinny']);
      await radio.reply(_contact(1, 'Gina'));
      await radio.reply(_endOfContacts);
      await reload;
      expect(names(), ['Gina']);
    });

    test('are kept when a reload fails', () async {
      await load([_contact(1, 'Gina')]);
      final reload = client.refreshContacts();
      await pumpEventQueue();
      await radio.reply([respCodeErr, 4]);
      await reload;
      expect(names(), ['Gina']);
      expect(client.loadingContacts, isFalse);
    });

    test('a burst of adverts during a load causes one more load', () async {
      final loading = client.refreshContacts();
      await pumpEventQueue();
      for (var i = 0; i < 5; i++) {
        await radio.reply([pushCodeAdvert, ...List.filled(pubKeySize, i)]);
      }
      await radio.reply(_endOfContacts);
      await loading;
      await pumpEventQueue();
      await radio.reply(_endOfContacts);
      expect(radio.sent, [cmdGetContacts, cmdGetContacts]);
    });
  });

  test('message sync carries on past channel data packets', () async {
    final sync = client.syncMessages();
    await pumpEventQueue();
    await radio.reply([respCodeChannelDataRecv, 0, 0, 0]);
    expect(radio.sent, [cmdSyncNextMessage, cmdSyncNextMessage]);
    await radio.reply([respCodeNoMoreMessages]);
    await sync;
  });

  test('scanning state lasts until the scan ends', () async {
    final scanner = _FakeScanner();
    final scanClient = MeshCoreBleClient(scanner: scanner);
    final scan = scanClient.startScan();
    await pumpEventQueue();
    expect(scanClient.linkState, LinkState.scanning);
    await scanner.stop();
    await scan;
    expect(scanClient.linkState, LinkState.disconnected);
  });
}
