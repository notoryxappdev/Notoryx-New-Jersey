import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:notoryx_new_jersey/connector/meshcore_protocol.dart';

Uint8List _selfInfoFrame() {
  final writer = BufferWriter();
  writer.writeByte(respCodeSelfInfo);
  writer.writeByte(advTypeChat);
  writer.writeByte(20);
  writer.writeByte(22);
  writer.writeBytes(Uint8List.fromList(List<int>.generate(32, (i) => i + 1)));
  writer.writeInt32LE(40220300); // 40.2203
  writer.writeInt32LE(-74259700); // -74.2597
  writer.writeByte(0);
  writer.writeByte(0);
  writer.writeByte(0);
  writer.writeByte(0);
  writer.writeUInt32LE(910525);
  writer.writeUInt32LE(250000);
  writer.writeByte(11);
  writer.writeByte(5);
  writer.writeString('BoardwalkNode');
  return writer.toBytes();
}

Uint8List _contactFrame() {
  final writer = BufferWriter();
  writer.writeByte(respCodeContact);
  writer.writeBytes(Uint8List.fromList(List<int>.generate(32, (i) => 0xA0 + (i % 16))));
  writer.writeByte(advTypeRepeater);
  writer.writeByte(0);
  writer.writeByte(0xFF); // flood
  writer.writeBytes(Uint8List(maxPathSize));
  writer.writeCString('TomsRiverRpt', maxNameSize);
  writer.writeUInt32LE(1700000000);
  writer.writeInt32LE(39953700);
  writer.writeInt32LE(-74197900);
  writer.writeUInt32LE(1700000100);
  return writer.toBytes();
}

void main() {
  test('parses SELF_INFO name, radio, and coordinates', () {
    final info = parseSelfInfo(_selfInfoFrame());
    expect(info, isNotNull);
    expect(info!.name, 'BoardwalkNode');
    expect(info.txPower, 20);
    expect(info.maxTxPower, 22);
    expect(info.spreadingFactor, 11);
    expect(info.freqMhz, closeTo(910.525, 0.0001));
    expect(info.latitude, closeTo(40.2203, 0.0001));
    expect(info.longitude, closeTo(-74.2597, 0.0001));
    expect(info.publicKeyHex.startsWith('0102'), isTrue);
  });

  test('parses a contact advert with location', () {
    final contact = parseContactFrame(_contactFrame());
    expect(contact, isNotNull);
    expect(contact!.name, 'TomsRiverRpt');
    expect(contact.type, advTypeRepeater);
    expect(contact.pathLength, -1);
    expect(contact.hasLocation, isTrue);
    expect(contact.latitude, closeTo(39.9537, 0.0001));
    expect(contact.longitude, closeTo(-74.1979, 0.0001));
  });

  test('parses a direct text message frame', () {
    final writer = BufferWriter();
    writer.writeByte(respCodeContactMsgRecv);
    writer.writeBytes(Uint8List.fromList([1, 2, 3, 4, 5, 6]));
    writer.writeByte(0);
    writer.writeByte(txtTypePlain);
    writer.writeUInt32LE(1700001000);
    writer.writeString('ay you up');
    writer.writeByte(0);
    final parsed = parseContactMessage(writer.toBytes());
    expect(parsed, isNotNull);
    expect(parsed!.text, 'ay you up');
    expect(parsed.prefixHex, '010203040506');
  });

  test('parses a v3 channel message and splits sender', () {
    final writer = BufferWriter();
    writer.writeByte(respCodeChannelMsgRecvV3);
    writer.writeByte(8); // SNR * 4 => 2.0 dB
    writer.writeByte(0); // flags, no path
    writer.writeByte(0);
    writer.writeByte(1); // channel
    writer.writeByte(0); // path byte
    writer.writeByte(txtTypePlain);
    writer.writeUInt32LE(1700002000);
    writer.writeString('Pauly: pork roll egg and cheese');
    writer.writeByte(0);
    final parsed = parseChannelMessage(writer.toBytes());
    expect(parsed, isNotNull);
    expect(parsed!.channelIndex, 1);
    expect(parsed.senderName, 'Pauly');
    expect(parsed.text, 'pork roll egg and cheese');
    expect(parsed.snr, closeTo(2.0, 0.01));
  });

  test('parses channel info and battery frames', () {
    final channel = BufferWriter();
    channel.writeByte(respCodeChannelInfo);
    channel.writeByte(0);
    channel.writeCString('Public', 32);
    channel.writeBytes(hexToBytes(publicChannelPskHex));
    final parsed = parseChannelInfo(channel.toBytes());
    expect(parsed, isNotNull);
    expect(parsed!.name, 'Public');
    expect(parsed.pskHex, publicChannelPskHex);

    final battery = Uint8List.fromList([
      respCodeBattAndStorage,
      0xA0,
      0x0F, // 4000 mV
      10, 0, 0, 0,
      100, 0, 0, 0,
    ]);
    final info = parseBattery(battery);
    expect(info, isNotNull);
    expect(info!.milliVolts, 4000);
    expect(info.usedKb, 10);
    expect(info.totalKb, 100);
  });

  test('builds send frames with the companion layout', () {
    final pubkey = Uint8List.fromList(List<int>.generate(32, (i) => i));
    final dm = buildSendTextMsgFrame(pubkey, 'yo', timestampSeconds: 123);
    expect(dm[0], cmdSendTxtMsg);
    expect(dm[1], txtTypePlain);
    expect(dm.sublist(7, 13), pubkey.sublist(0, 6));

    final ch = buildSendChannelTextMsgFrame(2, 'shore', timestamp: 456);
    expect(ch[0], cmdSendChannelTxtMsg);
    expect(ch[2], 2);

    final start = buildAppStartFrame();
    expect(start[0], cmdAppStart);
  });
}
