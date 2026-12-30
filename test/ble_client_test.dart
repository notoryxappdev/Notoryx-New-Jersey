import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notoryx_new_jersey/connector/ble_scanner.dart';
import 'package:notoryx_new_jersey/connector/meshcore_ble_client.dart';
import 'package:notoryx_new_jersey/connector/meshcore_protocol.dart';
import 'package:notoryx_new_jersey/models/chat_message.dart';
import 'package:notoryx_new_jersey/services/message_store.dart';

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

Uint8List _selfInfo(int seed) => (BufferWriter()
      ..writeByte(respCodeSelfInfo)
      ..writeBytes(Uint8List(3))
      ..writeBytes(Uint8List.fromList(List.filled(pubKeySize, seed)))
      ..writeBytes(Uint8List(22))
      ..writeString('Radio $seed'))
    .toBytes();

Uint8List _channel(int slot, String name, int secret) => (BufferWriter()
      ..writeByte(respCodeChannelInfo)
      ..writeByte(slot)
      ..writeCString(name, 32)
      ..writeBytes(Uint8List.fromList(List.filled(16, secret))))
    .toBytes();

Uint8List _channelMessage(int slot, String text) => (BufferWriter()
      ..writeByte(respCodeChannelMsgRecv)
      ..writeByte(slot)
      ..writeByte(0)
      ..writeByte(txtTypePlain)
      ..writeUInt32LE(1700000000)
      ..writeString(text)
      ..writeByte(0))
    .toBytes();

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
      expect(await result, SendResult.sent);
      expect(client.messagesForChannel(1).single.text, 'down the shore');
    });

    test('a channel message fails when the radio answers with an error', () async {
      final result = client.sendChannel(1, 'nope');
      await pumpEventQueue();
      await radio.reply([respCodeErr, 2]);
      expect(await result, SendResult.rejected);
      expect(client.messagesForChannel(1), isEmpty);
    });

    test('a direct message still waits for SENT', () async {
      final contact = parseContactFrame(_contact(7, 'Pauly'))!;
      final result = client.sendDirect(contact, 'yo');
      await pumpEventQueue();
      await radio.reply(_sent);
      expect(await result, SendResult.sent);
    });
  });

  group('delivery', () {
    final contact = parseContactFrame(_contact(7, 'Pauly'))!;
    const receipt = [pushCodeSendConfirmed, 1, 2, 3, 4, 9, 0, 0, 0];

    Future<ChatMessage> send() async {
      final result = client.sendDirect(contact, 'yo');
      await pumpEventQueue();
      await radio.reply(_sent);
      expect(await result, SendResult.sent);
      return client.directMessages[contact.publicKeyHex]!.last;
    }

    test('a matching receipt marks the message delivered', () async {
      final message = await send();
      expect(message.delivery, Delivery.waiting);
      await radio.reply([pushCodeSendConfirmed, 9, 9, 9, 9, 0, 0, 0, 0]);
      expect(message.delivery, Delivery.waiting);
      await radio.reply(receipt);
      expect(message.delivery, Delivery.delivered);
    });

    testWidgets('no receipt shows as unconfirmed, and a late one still counts', (
      tester,
    ) async {
      // Made here so its futures run on the test's simulated clock.
      final client = MeshCoreBleClient();
      _FakeRadio(client);
      final result = client.sendDirect(contact, 'yo');
      await tester.pump();
      client.receiveForTest(_sent);
      await tester.pump();
      expect(await result, SendResult.sent);
      final message = client.directMessages[contact.publicKeyHex]!.single;
      await tester.pump(const Duration(seconds: 6));
      expect(message.delivery, Delivery.unconfirmed);
      client.receiveForTest(receipt);
      expect(message.delivery, Delivery.delivered);
    });

    testWidgets('a radio that takes 15 seconds to answer is not a failure', (
      tester,
    ) async {
      final client = MeshCoreBleClient();
      _FakeRadio(client);
      final result = client.sendChannel(0, 'traffic');
      await tester.pump(const Duration(seconds: 15));
      client.receiveForTest([respCodeOk]);
      await tester.pump();
      expect(await result, SendResult.sent);
    });

    test('a contact the radio lacks is reported as that', () async {
      final result = client.sendDirect(contact, 'yo');
      await pumpEventQueue();
      await radio.reply([respCodeErr, errCodeNotFound]);
      expect(await result, SendResult.unknownContact);
      expect(client.directMessages, isEmpty);
    });
  });

  test('a clock the radio refuses to set back is reported as ahead', () async {
    final result = client.setDeviceTimeNow();
    await pumpEventQueue();
    await radio.reply([respCodeErr, errCodeIllegalArg]);
    expect(await result, ClockResult.radioIsAhead);
  });

  group('saved messages', () {
    late Directory dir;
    final opened = <MeshCoreBleClient>[];
    setUp(() => dir = Directory.systemTemp.createTempSync('nnj'));
    tearDown(() async {
      // A save still running would put a file back mid-delete.
      for (final client in opened) {
        await client.saved;
      }
      opened.clear();
      dir.deleteSync(recursive: true);
    });

    Future<MeshCoreBleClient> open(int radioSeed) async {
      final client = MeshCoreBleClient(
        store: MessageStore(directory: () async => dir),
      );
      opened.add(client);
      _FakeRadio(client);
      client.receiveForTest(_selfInfo(radioSeed));
      await client.openHistoryForTest();
      return client;
    }

    void hear(MeshCoreBleClient c, int slot, String text) =>
        c.receiveForTest(_channelMessage(slot, text));

    test('come back after a restart, once each', () async {
      final first = await open(1);
      first.receiveForTest(_channel(2, '#shore', 5));
      hear(first, 2, 'Gina: hey');
      await first.saved;

      final second = await open(1);
      second.receiveForTest(_channel(2, '#shore', 5));
      hear(second, 2, 'Gina: hey');
      expect(second.messagesForChannel(2).single.text, 'hey');
      expect(second.messagesForChannel(2).single.senderName, 'Gina');
    });

    test('stay with their channel when it changes slot', () async {
      final first = await open(1);
      hear(first, 2, 'Gina: early');
      first.receiveForTest(_channel(2, '#shore', 5));
      await first.saved;

      final second = await open(1);
      second.receiveForTest(_channel(2, '#other', 6));
      second.receiveForTest(_channel(3, '#shore', 5));
      expect(second.messagesForChannel(2), isEmpty);
      expect(second.messagesForChannel(3).single.text, 'early');
    });

    test('are separate for each radio', () async {
      final c = await open(1);
      hear(c, 0, 'Gina: one');
      c.dropForTest();
      _FakeRadio(c);
      c.receiveForTest(_selfInfo(2));
      await c.openHistoryForTest();
      expect(c.messagesForChannel(0), isEmpty);
      hear(c, 0, 'Vinny: two');
      await c.saved;
      expect((await open(1)).messagesForChannel(0).single.text, 'one');
      expect((await open(2)).messagesForChannel(0).single.text, 'two');
    });

    test('are not taken off the radio before they can be saved', () async {
      final c = MeshCoreBleClient(
        store: MessageStore(directory: () async => dir),
      );
      final fake = _FakeRadio(c);
      await fake.reply([pushCodeMsgWaiting]);
      expect(fake.sent, isEmpty);
    });

    test('that cannot be written raise a warning', () async {
      final c = await open(1);
      await c.saved;
      dir.deleteSync(recursive: true);
      hear(c, 0, 'Gina: hey');
      await c.saved;
      expect(c.saveFailed, isTrue);
      dir.createSync();
      await c.saved;
      expect(c.saveFailed, isFalse);
    });

    test('in a damaged file are set aside, not overwritten', () async {
      final c = await open(1);
      await c.saved;
      final file = dir.listSync().whereType<File>().single;
      file.writeAsStringSync('{"direct": {');
      final again = await open(1);
      await again.saved;
      expect(
        File('${file.path}.unreadable').readAsStringSync(),
        '{"direct": {',
      );
    });
  });

  group('command queue', () {
    test('an advert mid-send does not interrupt the send', () async {
      final result = client.sendChannel(0, 'hello');
      await pumpEventQueue();
      await radio.reply([pushCodeAdvert, ...List.filled(pubKeySize, 7)]);
      expect(radio.sent, [cmdSendChannelTxtMsg]);

      await radio.reply([respCodeOk]);
      expect(await result, SendResult.sent);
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
      expect(await clock, ClockResult.set);
    });

    test('a dropped link fails waiting commands and never sends them later', () async {
      final first = client.sendChannel(0, 'one');
      final second = client.sendChannel(0, 'two');
      await pumpEventQueue();
      client.dropForTest();
      final reconnected = _FakeRadio(client);
      expect(await first, SendResult.noAnswer);
      expect(await second, SendResult.noAnswer);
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
