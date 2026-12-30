import 'dart:convert';
import 'dart:typed_data';

import '../app_identity.dart';

/// MeshCore companion protocol helpers.
///
/// Frame layouts follow the public MeshCore companion protocol and the
/// MIT-licensed notoryx-core / MeshCore Open parsers that talk to real radios.
class BufferReader {
  BufferReader(Uint8List data) : _buffer = Uint8List.fromList(data);

  int _pointer = 0;
  final Uint8List _buffer;

  int get remaining => _buffer.length - _pointer;

  int readByte() => readBytes(1)[0];

  Uint8List readBytes(int count) {
    if (_pointer + count > _buffer.length) {
      throw RangeError(
        'Need $count bytes at $_pointer, only $remaining left of ${_buffer.length}',
      );
    }
    final data = _buffer.sublist(_pointer, _pointer + count);
    _pointer += count;
    return data;
  }

  void skipBytes(int count) {
    if (_pointer + count > _buffer.length) {
      throw RangeError('Cannot skip $count bytes at $_pointer');
    }
    _pointer += count;
  }

  String readCString({int maxLength = -1}) {
    final value = <int>[];
    final maxLen = maxLength >= 0 ? maxLength : remaining;
    var counter = 0;
    while (counter < maxLen && remaining > 0) {
      final byte = readByte();
      if (byte == 0) break;
      value.add(byte);
      counter++;
    }
    return utf8.decode(Uint8List.fromList(value), allowMalformed: true);
  }

  String readCStringGreedy(int maxLength) {
    final bytes = readBytes(maxLength);
    final value = <int>[];
    for (final byte in bytes) {
      if (byte == 0) break;
      value.add(byte);
    }
    return utf8.decode(Uint8List.fromList(value), allowMalformed: true);
  }

  int readUInt8() => readBytes(1).buffer.asByteData().getUint8(0);
  int readInt8() => readBytes(1).buffer.asByteData().getInt8(0);
  int readUInt32LE() =>
      readBytes(4).buffer.asByteData().getUint32(0, Endian.little);
  int readInt32LE() =>
      readBytes(4).buffer.asByteData().getInt32(0, Endian.little);
  int readUInt16LE() =>
      readBytes(2).buffer.asByteData().getUint16(0, Endian.little);
}

class BufferWriter {
  final BytesBuilder _builder = BytesBuilder();

  Uint8List toBytes() => _builder.toBytes();

  void writeByte(int byte) => _builder.addByte(byte);
  void writeBytes(Uint8List bytes) => _builder.add(bytes);

  void writeUInt32LE(int num) {
    final bytes = Uint8List(4)
      ..buffer.asByteData().setUint32(0, num, Endian.little);
    writeBytes(bytes);
  }

  void writeInt32LE(int num) {
    final bytes = Uint8List(4)
      ..buffer.asByteData().setInt32(0, num, Endian.little);
    writeBytes(bytes);
  }

  void writeString(String string) =>
      writeBytes(Uint8List.fromList(utf8.encode(string)));

  void writeCString(String string, int maxLength) {
    final bytes = Uint8List(maxLength);
    final encoded = utf8.encode(string);
    for (var i = 0; i < maxLength - 1 && i < encoded.length; i++) {
      bytes[i] = encoded[i];
    }
    writeBytes(bytes);
  }
}

const int cmdAppStart = 1;
const int cmdSendTxtMsg = 2;
const int cmdSendChannelTxtMsg = 3;
const int cmdGetContacts = 4;
const int cmdGetDeviceTime = 5;
const int cmdSetDeviceTime = 6;
const int cmdSendSelfAdvert = 7;
const int cmdSetAdvertName = 8;
const int cmdSyncNextMessage = 10;
const int cmdSetRadioParams = 11;
const int cmdSetRadioTxPower = 12;
const int cmdSetAdvertLatLon = 14;
const int cmdGetBattAndStorage = 20;
const int cmdDeviceQuery = 22;
const int cmdGetChannel = 31;
const int cmdSetChannel = 32;

const int txtTypePlain = 0;
const int txtTypeCliData = 1;
const int txtTypeSigned = 2;

const int respCodeOk = 0;
const int respCodeErr = 1;
const int errCodeNotFound = 2;
const int errCodeIllegalArg = 6;
const int respCodeContactsStart = 2;
const int respCodeContact = 3;
const int respCodeEndOfContacts = 4;
const int respCodeSelfInfo = 5;
const int respCodeSent = 6;
const int respCodeContactMsgRecv = 7;
const int respCodeChannelMsgRecv = 8;
const int respCodeCurrTime = 9;
const int respCodeNoMoreMessages = 10;
const int respCodeBattAndStorage = 12;
const int respCodeDeviceInfo = 13;
const int respCodeContactMsgRecvV3 = 16;
const int respCodeChannelMsgRecvV3 = 17;
const int respCodeChannelInfo = 18;
const int respCodeChannelDataRecv = 27;

const int pushCodeAdvert = 0x80;
const int pushCodePathUpdated = 0x81;
const int pushCodeSendConfirmed = 0x82;
const int pushCodeMsgWaiting = 0x83;
const int pushCodeLogRxData = 0x88;
const int pushCodeNewAdvert = 0x8A;

const int advTypeChat = 1;
const int advTypeRepeater = 2;
const int advTypeRoom = 3;
const int advTypeSensor = 4;

const int pubKeySize = 32;
const int maxPathSize = 64;
const int maxNameSize = 32;
const int maxFrameSize = 172;
const int appProtocolVersion = 4;
const int maxTextPayloadBytes = 160;
const int contactFrameSize = 148;

const String publicChannelPskHex = '8b3387e9c5cdea6ac9e5edbaa115cd72';

String pubKeyToHex(Uint8List pubKey) {
  return pubKey.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

Uint8List hexToBytes(String hex) {
  final cleaned = hex.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
  if (cleaned.length.isOdd) {
    throw const FormatException('Hex string must have even length');
  }
  final out = Uint8List(cleaned.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(cleaned.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

Uint8List buildAppStartFrame({
  String appName = AppIdentity.protocolAppName,
  int appVersion = 1,
}) {
  final writer = BufferWriter();
  writer.writeByte(cmdAppStart);
  writer.writeByte(appVersion);
  writer.writeBytes(Uint8List(6));
  writer.writeString(appName);
  writer.writeByte(0);
  return writer.toBytes();
}

Uint8List buildDeviceQueryFrame({int appVersion = appProtocolVersion}) {
  return Uint8List.fromList([cmdDeviceQuery, appVersion]);
}

Uint8List buildGetContactsFrame({int? since}) {
  final writer = BufferWriter();
  writer.writeByte(cmdGetContacts);
  if (since != null) {
    writer.writeUInt32LE(since);
  }
  return writer.toBytes();
}

Uint8List buildGetChannelFrame(int channelIndex) {
  return Uint8List.fromList([cmdGetChannel, channelIndex]);
}

Uint8List buildSetChannelFrame(int channelIndex, String name, Uint8List psk) {
  final writer = BufferWriter();
  writer.writeByte(cmdSetChannel);
  writer.writeByte(channelIndex);
  writer.writeCString(name, 32);
  final pskPadded = Uint8List(16);
  for (var i = 0; i < 16 && i < psk.length; i++) {
    pskPadded[i] = psk[i];
  }
  writer.writeBytes(pskPadded);
  return writer.toBytes();
}

Uint8List buildSendTextMsgFrame(
  Uint8List recipientPubKey,
  String text, {
  int attempt = 0,
  int? timestampSeconds,
}) {
  if (recipientPubKey.length < 6) {
    throw ArgumentError('Recipient public key must be at least 6 bytes');
  }
  final timestamp =
      timestampSeconds ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
  final writer = BufferWriter();
  writer.writeByte(cmdSendTxtMsg);
  writer.writeByte(txtTypePlain);
  writer.writeByte(attempt.clamp(0, 255));
  writer.writeUInt32LE(timestamp);
  writer.writeBytes(recipientPubKey.sublist(0, 6));
  writer.writeString(text);
  writer.writeByte(0);
  return writer.toBytes();
}

Uint8List buildSendChannelTextMsgFrame(
  int channelIndex,
  String text, {
  int? timestamp,
}) {
  timestamp ??= DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final writer = BufferWriter();
  writer.writeByte(cmdSendChannelTxtMsg);
  writer.writeByte(txtTypePlain);
  writer.writeByte(channelIndex);
  writer.writeUInt32LE(timestamp);
  writer.writeString(text);
  writer.writeByte(0);
  return writer.toBytes();
}

Uint8List buildSyncNextMessageFrame() =>
    Uint8List.fromList([cmdSyncNextMessage]);

Uint8List buildGetDeviceTimeFrame() => Uint8List.fromList([cmdGetDeviceTime]);

Uint8List buildSetDeviceTimeFrame(int timestamp) {
  final writer = BufferWriter();
  writer.writeByte(cmdSetDeviceTime);
  writer.writeUInt32LE(timestamp);
  return writer.toBytes();
}

Uint8List buildSendSelfAdvertFrame({bool flood = false}) {
  return Uint8List.fromList([cmdSendSelfAdvert, flood ? 1 : 0]);
}

Uint8List buildSetAdvertNameFrame(String name) {
  final nameBytes = utf8.encode(name);
  final nameLen = nameBytes.length < maxNameSize
      ? nameBytes.length
      : maxNameSize - 1;
  final writer = BufferWriter();
  writer.writeByte(cmdSetAdvertName);
  writer.writeBytes(Uint8List.fromList(nameBytes.sublist(0, nameLen)));
  return writer.toBytes();
}

Uint8List buildSetAdvertLatLonFrame(double lat, double lon) {
  final writer = BufferWriter();
  writer.writeByte(cmdSetAdvertLatLon);
  writer.writeInt32LE((lat * 1000000).round());
  writer.writeInt32LE((lon * 1000000).round());
  return writer.toBytes();
}

Uint8List buildGetBattAndStorageFrame() =>
    Uint8List.fromList([cmdGetBattAndStorage]);

Uint8List buildSetRadioTxPowerFrame(int powerDbm) {
  return Uint8List.fromList([cmdSetRadioTxPower, powerDbm]);
}

Uint8List buildSetRadioParamsFrame(int freqKhz, int bwHz, int sf, int cr) {
  final writer = BufferWriter();
  writer.writeByte(cmdSetRadioParams);
  writer.writeUInt32LE(freqKhz);
  writer.writeUInt32LE(bwHz);
  writer.writeByte(sf);
  writer.writeByte(cr);
  return writer.toBytes();
}

class SelfInfo {
  const SelfInfo({
    required this.advType,
    required this.txPower,
    required this.maxTxPower,
    required this.publicKey,
    required this.latitude,
    required this.longitude,
    required this.freqKhz,
    required this.bwHz,
    required this.spreadingFactor,
    required this.codingRate,
    required this.name,
  });

  final int advType;
  final int txPower;
  final int maxTxPower;
  final Uint8List publicKey;
  final double latitude;
  final double longitude;
  /// The radio reports frequency in kHz but bandwidth in Hz.
  final int freqKhz;
  final int bwHz;
  final int spreadingFactor;
  final int codingRate;
  final String name;

  String get publicKeyHex => pubKeyToHex(publicKey);

  double get freqMhz => freqKhz / 1000;

  bool get hasLocation =>
      latitude.abs() > 1e-6 || longitude.abs() > 1e-6;
}

SelfInfo? parseSelfInfo(Uint8List frame) {
  if (frame.isEmpty || frame[0] != respCodeSelfInfo || frame.length < 58) {
    return null;
  }
  try {
    final reader = BufferReader(frame);
    reader.skipBytes(1);
    final advType = reader.readByte();
    final txPower = reader.readInt8();
    final maxTxPower = reader.readInt8();
    final publicKey = reader.readBytes(pubKeySize);
    final lat = reader.readInt32LE() / 1000000.0;
    final lon = reader.readInt32LE() / 1000000.0;
    reader.skipBytes(4); // multi acks, loc policy, telemetry, manual add
    final freqKhz = reader.readUInt32LE();
    final bwHz = reader.readUInt32LE();
    final sf = reader.readByte();
    final cr = reader.readByte();
    final name = reader.remaining > 0 ? reader.readCString() : '';
    return SelfInfo(
      advType: advType,
      txPower: txPower,
      maxTxPower: maxTxPower,
      publicKey: publicKey,
      latitude: lat,
      longitude: lon,
      freqKhz: freqKhz,
      bwHz: bwHz,
      spreadingFactor: sf,
      codingRate: cr,
      name: name,
    );
  } catch (_) {
    return null;
  }
}

class DeviceInfo {
  const DeviceInfo({
    required this.firmwareVerCode,
    required this.maxContacts,
    required this.maxChannels,
    this.blePin,
    this.firmwareBuild,
    this.model,
    this.version,
  });

  final int firmwareVerCode;
  final int maxContacts;
  final int maxChannels;
  final int? blePin;
  final String? firmwareBuild;
  final String? model;
  final String? version;
}

DeviceInfo? parseDeviceInfo(Uint8List frame) {
  if (frame.length < 4 || frame[0] != respCodeDeviceInfo) return null;
  String? readFixed(int start, int maxLen) {
    if (frame.length < start + maxLen) return null;
    final bytes = frame.sublist(start, start + maxLen);
    final end = bytes.indexOf(0);
    final s = utf8
        .decode(end >= 0 ? bytes.sublist(0, end) : bytes, allowMalformed: true)
        .trim();
    return s.isEmpty ? null : s;
  }

  final reportedContacts = frame[2];
  final reportedChannels = frame[3];
  int? pin;
  if (frame.length >= 8) {
    pin = ByteData.sublistView(frame, 4, 8).getUint32(0, Endian.little);
  }
  return DeviceInfo(
    firmwareVerCode: frame[1],
    maxContacts: reportedContacts > 0 ? reportedContacts * 2 : 0,
    maxChannels: reportedChannels,
    blePin: pin,
    firmwareBuild: readFixed(8, 12),
    model: readFixed(20, 40),
    version: readFixed(60, 20),
  );
}

class MeshContact {
  MeshContact({
    required this.publicKey,
    required this.name,
    required this.type,
    required this.flags,
    required this.pathLength,
    required this.path,
    required this.lastSeen,
    this.latitude,
    this.longitude,
    this.lastModified,
  });

  final Uint8List publicKey;
  final String name;
  final int type;
  final int flags;
  final int pathLength;
  final Uint8List path;
  final DateTime lastSeen;
  final double? latitude;
  final double? longitude;
  final DateTime? lastModified;

  String get publicKeyHex => pubKeyToHex(publicKey);

  bool get hasLocation {
    final lat = latitude ?? 0;
    final lon = longitude ?? 0;
    return (lat.abs() > 1e-6 || lon.abs() > 1e-6) &&
        lat >= -90 &&
        lat <= 90 &&
        lon >= -180 &&
        lon <= 180;
  }

  String get typeLabel {
    switch (type) {
      case advTypeChat:
        return 'Chat';
      case advTypeRepeater:
        return 'Repeater';
      case advTypeRoom:
        return 'Room';
      case advTypeSensor:
        return 'Sensor';
      default:
        return 'Unknown';
    }
  }
}

MeshContact? parseContactFrame(Uint8List data) {
  if (data.isEmpty) return null;
  final reader = BufferReader(data);
  try {
    final respCode = reader.readByte();
    if (respCode != respCodeContact && respCode != pushCodeNewAdvert) {
      return null;
    }
    final pubKey = reader.readBytes(pubKeySize);
    final zeroCount = pubKey.where((b) => b == 0).length;
    if (zeroCount > pubKeySize ~/ 2) return null;

    final type = reader.readByte();
    final flags = reader.readByte();
    final pathLen = reader.readByte();
    var hopCount = 0;
    var byteLen = 0;
    if (pathLen == 0xFF) {
      hopCount = -1;
    } else {
      final mode = (pathLen & 0xC0) >> 6;
      hopCount = pathLen & 0x3F;
      byteLen = hopCount * (mode + 1);
    }
    final safePathLen = byteLen > 0
        ? (byteLen > maxPathSize ? maxPathSize : byteLen)
        : 0;
    final pathBytes = reader.readBytes(maxPathSize).sublist(0, safePathLen);
    final name = reader.readCStringGreedy(maxNameSize);
    if (name.isNotEmpty &&
        name.codeUnits.every((c) => c < 0x20 || c == 0xFFFD)) {
      return null;
    }
    final lastAdvertTimestamp = reader.readUInt32LE();

    double? lat;
    double? lon;
    DateTime? lastModified;
    if (reader.remaining >= 12) {
      final latRaw = reader.readInt32LE();
      final lonRaw = reader.readInt32LE();
      final lastModRaw = reader.readUInt32LE();
      if (latRaw != 0 || lonRaw != 0) {
        lat = latRaw / 1e6;
        lon = lonRaw / 1e6;
      }
      if (lastModRaw != 0) {
        lastModified = DateTime.fromMillisecondsSinceEpoch(lastModRaw * 1000);
      }
    } else if (reader.remaining >= 8) {
      final latRaw = reader.readInt32LE();
      final lonRaw = reader.readInt32LE();
      if (latRaw != 0 || lonRaw != 0) {
        lat = latRaw / 1e6;
        lon = lonRaw / 1e6;
      }
    }

    return MeshContact(
      publicKey: pubKey,
      name: name.isEmpty ? 'Unknown' : name,
      type: type,
      flags: flags,
      pathLength: hopCount,
      path: pathBytes,
      latitude: lat,
      longitude: lon,
      lastSeen: DateTime.fromMillisecondsSinceEpoch(lastAdvertTimestamp * 1000),
      lastModified: lastModified,
    );
  } catch (_) {
    return null;
  }
}

class MeshChannel {
  const MeshChannel({
    required this.index,
    required this.name,
    required this.psk,
  });

  final int index;
  final String name;
  final Uint8List psk;

  bool get isEmpty => name.isEmpty && psk.every((b) => b == 0);

  String get pskHex => pubKeyToHex(psk);
}

MeshChannel? parseChannelInfo(Uint8List frame) {
  if (frame.length < 50 || frame[0] != respCodeChannelInfo) return null;
  try {
    final reader = BufferReader(frame);
    reader.skipBytes(1);
    final index = reader.readByte();
    final name = reader.readCStringGreedy(32);
    final psk = reader.readBytes(16);
    return MeshChannel(index: index, name: name, psk: psk);
  } catch (_) {
    return null;
  }
}

class ContactTextMessage {
  const ContactTextMessage({
    required this.senderPrefix,
    required this.text,
    required this.timestamp,
    required this.txtType,
    required this.pathLength,
    this.snr,
  });

  final Uint8List senderPrefix;
  final String text;
  final DateTime timestamp;
  final int txtType;
  final int pathLength;
  final double? snr;

  String get prefixHex => pubKeyToHex(senderPrefix);
}

ContactTextMessage? parseContactMessage(Uint8List frame) {
  if (frame.isEmpty) return null;
  try {
    final reader = BufferReader(frame);
    final code = reader.readByte();
    if (code != respCodeContactMsgRecv && code != respCodeContactMsgRecvV3) {
      return null;
    }
    double? snr;
    if (code == respCodeContactMsgRecvV3) {
      snr = reader.readInt8() / 4.0;
      reader.skipBytes(2);
    }
    final senderPrefix = reader.readBytes(6);
    final pathLen = reader.readByte();
    final textType = reader.readByte();
    final timestamp = reader.readUInt32LE();
    final shiftedType = textType >> 2;
    final isSigned = shiftedType == txtTypeSigned || textType == txtTypeSigned;
    if (isSigned) {
      reader.skipBytes(4);
    }
    final text = reader.readCString();
    if (text.isEmpty) return null;
    return ContactTextMessage(
      senderPrefix: senderPrefix,
      text: text,
      timestamp: DateTime.fromMillisecondsSinceEpoch(timestamp * 1000),
      txtType: textType,
      pathLength: pathLen,
      snr: snr,
    );
  } catch (_) {
    return null;
  }
}

class ChannelTextMessage {
  const ChannelTextMessage({
    required this.channelIndex,
    required this.senderName,
    required this.text,
    required this.timestamp,
    required this.pathLength,
    this.snr,
  });

  final int channelIndex;
  final String senderName;
  final String text;
  final DateTime timestamp;
  final int pathLength;
  final double? snr;
}

ChannelTextMessage? parseChannelMessage(Uint8List frame) {
  if (frame.length < 8) return null;
  try {
    final reader = BufferReader(frame);
    final code = reader.readByte();
    if (code != respCodeChannelMsgRecv && code != respCodeChannelMsgRecvV3) {
      return null;
    }

    double? snr;
    int pathLen;
    int txtType;
    int channelIdx;
    if (code == respCodeChannelMsgRecvV3) {
      snr = reader.readInt8() / 4;
      final flags = reader.readByte();
      final hasPath = (flags & 0x01) != 0;
      reader.skipBytes(1);
      channelIdx = reader.readByte();
      final pathByte = reader.readUInt8();
      final hashWidth = ((pathByte & 0xC0) >> 6) + 1;
      final hopCount = pathByte & 0x3F;
      pathLen = hopCount;
      if (hasPath && hopCount > 0) {
        reader.readBytes(hopCount * hashWidth);
      }
      txtType = reader.readByte();
    } else {
      channelIdx = reader.readByte();
      pathLen = reader.readInt8();
      txtType = reader.readByte();
    }
    final timestampRaw = reader.readUInt32LE();
    if (txtType != txtTypePlain) return null;
    final text = reader.readCString();

    var senderName = 'Unknown';
    var actualText = text;
    final colonIndex = text.indexOf(':');
    if (colonIndex > 0 && colonIndex < text.length - 1 && colonIndex < 50) {
      final potentialSender = text.substring(0, colonIndex);
      if (!RegExp(r'[:\[\]]').hasMatch(potentialSender)) {
        senderName = potentialSender;
        final offset =
            (colonIndex + 1 < text.length && text[colonIndex + 1] == ' ')
            ? colonIndex + 2
            : colonIndex + 1;
        actualText = text.substring(offset);
      }
    }

    return ChannelTextMessage(
      channelIndex: channelIdx,
      senderName: senderName,
      text: actualText,
      timestamp: DateTime.fromMillisecondsSinceEpoch(timestampRaw * 1000),
      pathLength: pathLen,
      snr: snr,
    );
  } catch (_) {
    return null;
  }
}

class BatteryInfo {
  const BatteryInfo({
    required this.milliVolts,
    this.usedKb,
    this.totalKb,
  });

  final int milliVolts;
  final int? usedKb;
  final int? totalKb;
}

BatteryInfo? parseBattery(Uint8List frame) {
  if (frame.length < 3 || frame[0] != respCodeBattAndStorage) return null;
  final mv = ByteData.sublistView(frame, 1, 3).getUint16(0, Endian.little);
  int? used;
  int? total;
  if (frame.length >= 11) {
    used = ByteData.sublistView(frame, 3, 7).getUint32(0, Endian.little);
    total = ByteData.sublistView(frame, 7, 11).getUint32(0, Endian.little);
  }
  return BatteryInfo(milliVolts: mv, usedKb: used, totalKb: total);
}

class SentInfo {
  const SentInfo({
    required this.flood,
    required this.ackHash,
    required this.timeoutMs,
  });

  final bool flood;
  final int ackHash;
  final int timeoutMs;
}

SentInfo? parseSent(Uint8List frame) {
  if (frame.length < 10 || frame[0] != respCodeSent) return null;
  final data = ByteData.sublistView(frame);
  return SentInfo(
    flood: frame[1] != 0,
    ackHash: data.getUint32(2, Endian.little),
    timeoutMs: data.getUint32(6, Endian.little),
  );
}

int? parseContactsStartCount(Uint8List frame) {
  if (frame.length < 5 || frame[0] != respCodeContactsStart) return null;
  return ByteData.sublistView(frame, 1, 5).getUint32(0, Endian.little);
}
