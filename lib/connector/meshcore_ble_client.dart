import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../models/chat_message.dart';
import 'ble_scanner.dart';
import 'meshcore_protocol.dart';
import 'meshcore_uuids.dart';

enum LinkState { disconnected, scanning, connecting, connected }

class DiscoveredRadio {
  const DiscoveredRadio({
    required this.device,
    required this.name,
    required this.rssi,
  });

  final BluetoothDevice device;
  final String name;
  final int rssi;
}

class MeshCoreBleClient extends ChangeNotifier {
  MeshCoreBleClient({this._scanner = const BleScanner()});

  /// First-time pairing waits here while the user types the radio's PIN.
  static const int _pairingTimeoutSeconds = 60;

  final BleScanner _scanner;
  LinkState linkState = LinkState.disconnected;
  String? lastError;
  final List<DiscoveredRadio> discovered = [];
  SelfInfo? selfInfo;
  DeviceInfo? deviceInfo;
  BatteryInfo? battery;
  DateTime? deviceTime;
  final Map<String, MeshContact> contacts = {};
  final Map<int, MeshChannel> channels = {};
  final Map<String, List<ChatMessage>> directMessages = {};
  final Map<int, List<ChatMessage>> channelMessages = {};
  bool loadingContacts = false;
  bool loadingChannels = false;
  int maxChannels = 8;

  BluetoothDevice? _device;
  Future<void> Function(Uint8List frame)? _writeFrame;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<List<int>>? _notifySub;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  Completer<Uint8List?>? _pending;
  bool Function(Uint8List frame)? _pendingMatch;

  /// Tail of the command queue. The radio answers one command at a time and
  /// replies carry no request id, so commands must never overlap.
  Future<void> _queue = Future<void>.value();

  /// Bumped whenever the link goes up or down, so commands queued for an old
  /// connection are dropped instead of being sent on the next one.
  int _session = 0;
  bool _syncing = false;
  Future<void>? _contactsRefresh;
  bool _contactsStale = false;

  /// Keys seen during the contact load in progress, or null when idle.
  Set<String>? _loadedContactKeys;

  bool get isConnected => linkState == LinkState.connected;

  List<MeshContact> get contactList {
    final list = contacts.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  List<MeshChannel> get channelList {
    final list = channels.values.where((c) => !c.isEmpty).toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    return list;
  }

  Future<void> startScan() async {
    lastError = null;
    discovered.clear();
    linkState = LinkState.scanning;
    notifyListeners();

    if (!await _scanner.isBluetoothOn()) {
      lastError = 'Bluetooth is off';
      linkState = LinkState.disconnected;
      notifyListeners();
      return;
    }

    await _scanSub?.cancel();
    _scanSub = _scanner.results.listen((results) {
      final seen = <String>{};
      discovered
        ..clear()
        ..addAll(
          results.where((r) {
            final id = r.device.remoteId.str;
            if (!seen.add(id)) return false;
            final name = r.advertisementData.advName.isNotEmpty
                ? r.advertisementData.advName
                : r.device.platformName;
            final hasService = r.advertisementData.serviceUuids.any(
              (u) => u.str.toLowerCase() == MeshCoreUuids.service,
            );
            return hasService || MeshCoreUuids.looksLikeCompanion(name);
          }).map((r) {
            final name = r.advertisementData.advName.isNotEmpty
                ? r.advertisementData.advName
                : (r.device.platformName.isNotEmpty
                      ? r.device.platformName
                      : r.device.remoteId.str);
            return DiscoveredRadio(device: r.device, name: name, rssi: r.rssi);
          }),
        );
      notifyListeners();
    });

    try {
      await _scanner.start(const Duration(seconds: 8));
      await _scanner.isScanning.firstWhere((scanning) => !scanning);
    } catch (e) {
      lastError = e.toString();
    }
    if (linkState == LinkState.scanning) {
      linkState = LinkState.disconnected;
      notifyListeners();
    }
  }

  Future<void> stopScan() async {
    await _scanner.stop();
    if (linkState == LinkState.scanning) {
      linkState = LinkState.disconnected;
      notifyListeners();
    }
  }

  Future<void> connect(BluetoothDevice device) async {
    lastError = null;
    linkState = LinkState.connecting;
    notifyListeners();
    await stopScan();

    try {
      await device.connect(
        timeout: const Duration(seconds: 15),
        license: License.nonprofit,
      );
      try {
        await device.requestMtu(185);
      } catch (_) {}

      final services = await device.discoverServices();
      BluetoothCharacteristic? rx;
      BluetoothCharacteristic? tx;
      for (final service in services) {
        if (service.uuid.str.toLowerCase() != MeshCoreUuids.service) continue;
        for (final c in service.characteristics) {
          final id = c.uuid.str.toLowerCase();
          if (id == MeshCoreUuids.rxCharacteristic) rx = c;
          if (id == MeshCoreUuids.txCharacteristic) tx = c;
        }
      }
      if (rx == null || tx == null) {
        throw StateError('Nordic UART characteristics not found');
      }

      _device = device;
      await tx.setNotifyValue(true, timeout: _pairingTimeoutSeconds);
      await _notifySub?.cancel();
      _notifySub = tx.onValueReceived.listen(_onNotify);
      await _connSub?.cancel();
      _connSub = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _handleDrop();
        }
      });

      final writeTo = rx;
      _openLink((frame) => writeTo.write(frame, withoutResponse: false));
      await _handshake();
    } catch (e) {
      lastError = e.toString();
      await disconnect();
    }
  }

  Future<void> disconnect() async {
    await _notifySub?.cancel();
    await _connSub?.cancel();
    _notifySub = null;
    _connSub = null;
    try {
      await _device?.disconnect();
    } catch (_) {}
    _device = null;
    _closeLink();
    linkState = LinkState.disconnected;
    notifyListeners();
  }

  /// Reloads the contact list. Calls made while a load is running share it.
  Future<void> refreshContacts() {
    return _contactsRefresh ??= _loadContacts().whenComplete(() {
      _contactsRefresh = null;
      if (_contactsStale) {
        _contactsStale = false;
        if (isConnected) unawaited(refreshContacts());
      }
    });
  }

  /// Existing contacts stay visible while loading. Ones the radio no longer
  /// has are removed only after it has sent the complete list.
  Future<void> _loadContacts() async {
    final session = _session;
    loadingContacts = true;
    notifyListeners();
    final frame = await sendAndWait(
      buildGetContactsFrame(),
      isDone: (f) => f[0] == respCodeEndOfContacts || f[0] == respCodeErr,
      onStart: () => _loadedContactKeys = {},
      timeout: const Duration(seconds: 12),
    );
    final loaded = _loadedContactKeys;
    _loadedContactKeys = null;
    if (session == _session &&
        loaded != null &&
        frame != null &&
        frame[0] == respCodeEndOfContacts) {
      contacts.removeWhere((key, _) => !loaded.contains(key));
    }
    loadingContacts = false;
    notifyListeners();
  }

  void _onAdvertPush() {
    if (_contactsRefresh != null) {
      _contactsStale = true;
    } else {
      unawaited(refreshContacts());
    }
  }

  Future<void> refreshChannels() async {
    final session = _session;
    loadingChannels = true;
    notifyListeners();
    final count = deviceInfo?.maxChannels ?? maxChannels;
    maxChannels = count > 0 ? count : 8;
    for (var i = 0; i < maxChannels && session == _session; i++) {
      final frame = await sendAndWait(
        buildGetChannelFrame(i),
        isDone: (f) =>
            f.isNotEmpty &&
            (f[0] == respCodeChannelInfo || f[0] == respCodeErr),
      );
      final channel = frame == null ? null : parseChannelInfo(frame);
      if (channel != null) {
        channels[channel.index] = channel;
      }
    }
    loadingChannels = false;
    notifyListeners();
  }

  Future<void> syncMessages() async {
    if (_syncing || !isConnected) return;
    _syncing = true;
    notifyListeners();
    try {
      for (var i = 0; i < 64; i++) {
        final frame = await sendAndWait(
          buildSyncNextMessageFrame(),
          isDone: (f) {
            if (f.isEmpty) return false;
            final code = f[0];
            return code == respCodeNoMoreMessages ||
                code == respCodeContactMsgRecv ||
                code == respCodeContactMsgRecvV3 ||
                code == respCodeChannelMsgRecv ||
                code == respCodeChannelMsgRecvV3 ||
                code == respCodeChannelDataRecv ||
                code == respCodeErr;
          },
        );
        if (frame == null || frame[0] == respCodeNoMoreMessages) break;
        if (frame[0] == respCodeErr) break;
      }
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<bool> sendDirect(MeshContact contact, String text) async {
    final frame = await sendAndWait(
      buildSendTextMsgFrame(contact.publicKey, text),
      isDone: (f) =>
          f.isNotEmpty && (f[0] == respCodeSent || f[0] == respCodeErr),
    );
    if (frame == null || frame[0] != respCodeSent) return false;
    _addDirect(
      contact.publicKeyHex,
      ChatMessage(
        text: text,
        timestamp: DateTime.now(),
        outgoing: true,
        senderName: selfInfo?.name ?? 'Me',
      ),
    );
    return true;
  }

  Future<bool> sendChannel(int channelIndex, String text) async {
    final frame = await sendAndWait(
      buildSendChannelTextMsgFrame(channelIndex, text),
      // Channel messages have no single recipient to acknowledge them, so the
      // radio answers OK here. SENT is only for direct messages.
      isDone: (f) =>
          f.isNotEmpty && (f[0] == respCodeOk || f[0] == respCodeErr),
    );
    if (frame == null || frame[0] != respCodeOk) return false;
    _addChannel(
      channelIndex,
      ChatMessage(
        text: text,
        timestamp: DateTime.now(),
        outgoing: true,
        senderName: selfInfo?.name ?? 'Me',
      ),
    );
    return true;
  }

  Future<bool> sendAdvert({required bool flood}) async {
    final frame = await sendAndWait(
      buildSendSelfAdvertFrame(flood: flood),
      isDone: (f) =>
          f.isNotEmpty && (f[0] == respCodeOk || f[0] == respCodeErr),
    );
    return frame != null && frame[0] == respCodeOk;
  }

  Future<bool> setNodeName(String name) async {
    final frame = await sendAndWait(
      buildSetAdvertNameFrame(name),
      isDone: (f) =>
          f.isNotEmpty && (f[0] == respCodeOk || f[0] == respCodeErr),
    );
    if (frame != null && frame[0] == respCodeOk) {
      await sendAndWait(
        buildAppStartFrame(),
        isDone: (f) => f.isNotEmpty && f[0] == respCodeSelfInfo,
      );
      return true;
    }
    return false;
  }

  Future<bool> setTxPower(int dbm) async {
    final frame = await sendAndWait(
      buildSetRadioTxPowerFrame(dbm),
      isDone: (f) =>
          f.isNotEmpty && (f[0] == respCodeOk || f[0] == respCodeErr),
    );
    return frame != null && frame[0] == respCodeOk;
  }

  Future<bool> setDeviceTimeNow() async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final frame = await sendAndWait(
      buildSetDeviceTimeFrame(now),
      isDone: (f) =>
          f.isNotEmpty && (f[0] == respCodeOk || f[0] == respCodeErr),
    );
    return frame != null && frame[0] == respCodeOk;
  }

  Future<bool> setAdvertLocation(double lat, double lon) async {
    final frame = await sendAndWait(
      buildSetAdvertLatLonFrame(lat, lon),
      isDone: (f) =>
          f.isNotEmpty && (f[0] == respCodeOk || f[0] == respCodeErr),
    );
    return frame != null && frame[0] == respCodeOk;
  }

  /// Queues [command] and completes with the first reply [isDone] accepts, or
  /// null if it times out or the link drops. The timeout starts when the
  /// command is sent, not while it waits its turn.
  Future<Uint8List?> sendAndWait(
    Uint8List command, {
    required bool Function(Uint8List frame) isDone,
    void Function()? onStart,
    Duration timeout = const Duration(seconds: 6),
  }) {
    final session = _session;
    final result = _queue.then<Uint8List?>((_) async {
      final write = _writeFrame;
      if (write == null || session != _session) return null;
      onStart?.call();
      return _exchange(write, command, isDone, timeout);
    });
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<Uint8List?> _exchange(
    Future<void> Function(Uint8List frame) write,
    Uint8List command,
    bool Function(Uint8List frame) isDone,
    Duration timeout,
  ) async {
    final completer = Completer<Uint8List?>();
    _pending = completer;
    _pendingMatch = isDone;
    try {
      await write(command);
      return await completer.future.timeout(timeout);
    } catch (e) {
      lastError = e.toString();
      return null;
    } finally {
      if (identical(_pending, completer)) {
        _pending = null;
        _pendingMatch = null;
      }
    }
  }

  void _openLink(Future<void> Function(Uint8List frame) write) {
    _closeLink();
    _writeFrame = write;
    linkState = LinkState.connected;
    notifyListeners();
  }

  void _closeLink() {
    _session++;
    _writeFrame = null;
    _contactsStale = false;
    final pending = _pending;
    if (pending != null && !pending.isCompleted) pending.complete(null);
  }

  /// Connects to a stand-in radio instead of a Bluetooth device.
  @visibleForTesting
  void attachForTest(Future<void> Function(Uint8List frame) write) =>
      _openLink(write);

  @visibleForTesting
  void receiveForTest(List<int> frame) => _onNotify(frame);

  @visibleForTesting
  void dropForTest() => _handleDrop();

  Future<void> _handshake() async {
    final session = _session;
    final steps = <Future<void> Function()>[
      () => sendAndWait(
        buildAppStartFrame(),
        isDone: (f) => f.isNotEmpty && f[0] == respCodeSelfInfo,
      ),
      () => sendAndWait(
        buildDeviceQueryFrame(),
        isDone: (f) => f.isNotEmpty && f[0] == respCodeDeviceInfo,
      ),
      setDeviceTimeNow,
      () => sendAndWait(
        buildGetBattAndStorageFrame(),
        isDone: (f) => f.isNotEmpty && f[0] == respCodeBattAndStorage,
      ),
      () => sendAndWait(
        buildGetDeviceTimeFrame(),
        isDone: (f) => f.isNotEmpty && f[0] == respCodeCurrTime,
      ),
      refreshContacts,
      refreshChannels,
      syncMessages,
    ];
    for (final step in steps) {
      if (session != _session) return;
      await step();
    }
  }

  void _onNotify(List<int> data) {
    if (data.isEmpty) return;
    final frame = Uint8List.fromList(data);
    _handleFrame(frame);
    final pending = _pending;
    final match = _pendingMatch;
    if (pending != null && match != null && match(frame) && !pending.isCompleted) {
      pending.complete(frame);
    }
  }

  void _handleFrame(Uint8List frame) {
    final code = frame[0];
    switch (code) {
      case respCodeSelfInfo:
        selfInfo = parseSelfInfo(frame) ?? selfInfo;
        notifyListeners();
        break;
      case respCodeDeviceInfo:
        deviceInfo = parseDeviceInfo(frame) ?? deviceInfo;
        if ((deviceInfo?.maxChannels ?? 0) > 0) {
          maxChannels = deviceInfo!.maxChannels;
        }
        notifyListeners();
        break;
      case respCodeBattAndStorage:
        battery = parseBattery(frame) ?? battery;
        notifyListeners();
        break;
      case respCodeCurrTime:
        if (frame.length >= 5) {
          final secs = ByteData.sublistView(frame, 1, 5).getUint32(0, Endian.little);
          deviceTime = DateTime.fromMillisecondsSinceEpoch(secs * 1000);
          notifyListeners();
        }
        break;
      case respCodeContactsStart:
        loadingContacts = true;
        notifyListeners();
        break;
      case respCodeContact:
      case pushCodeNewAdvert:
        final contact = parseContactFrame(frame);
        if (contact != null) {
          contacts[contact.publicKeyHex] = contact;
          _loadedContactKeys?.add(contact.publicKeyHex);
          notifyListeners();
        }
        break;
      case respCodeChannelInfo:
        final channel = parseChannelInfo(frame);
        if (channel != null) {
          channels[channel.index] = channel;
          notifyListeners();
        }
        break;
      case respCodeContactMsgRecv:
      case respCodeContactMsgRecvV3:
        _ingestDirect(frame);
        break;
      case respCodeChannelMsgRecv:
      case respCodeChannelMsgRecvV3:
        _ingestChannel(frame);
        break;
      case pushCodeMsgWaiting:
        unawaited(syncMessages());
        break;
      case pushCodeAdvert:
        _onAdvertPush();
        break;
      default:
        break;
    }
  }

  void _ingestDirect(Uint8List frame) {
    final parsed = parseContactMessage(frame);
    if (parsed == null) return;
    MeshContact? match;
    for (final contact in contacts.values) {
      if (contact.publicKey.length >= 6 &&
          pubKeyToHex(contact.publicKey.sublist(0, 6)) == parsed.prefixHex) {
        match = contact;
        break;
      }
    }
    final key = match?.publicKeyHex ?? parsed.prefixHex;
    _addDirect(
      key,
      ChatMessage(
        text: parsed.text,
        timestamp: parsed.timestamp,
        outgoing: false,
        senderName: match?.name ?? parsed.prefixHex,
        snr: parsed.snr,
      ),
    );
  }

  void _ingestChannel(Uint8List frame) {
    final parsed = parseChannelMessage(frame);
    if (parsed == null) return;
    _addChannel(
      parsed.channelIndex,
      ChatMessage(
        text: parsed.text,
        timestamp: parsed.timestamp,
        outgoing: false,
        senderName: parsed.senderName,
        snr: parsed.snr,
      ),
    );
  }

  void _addDirect(String key, ChatMessage message) {
    final list = directMessages.putIfAbsent(key, () => []);
    if (_isDuplicate(list, message)) return;
    list.add(message);
    notifyListeners();
  }

  void _addChannel(int index, ChatMessage message) {
    final list = channelMessages.putIfAbsent(index, () => []);
    if (_isDuplicate(list, message)) return;
    list.add(message);
    notifyListeners();
  }

  bool _isDuplicate(List<ChatMessage> list, ChatMessage message) {
    return list.any(
      (m) =>
          m.text == message.text &&
          m.senderName == message.senderName &&
          m.timestamp.millisecondsSinceEpoch ==
              message.timestamp.millisecondsSinceEpoch &&
          m.outgoing == message.outgoing,
    );
  }

  void _handleDrop() {
    if (linkState == LinkState.disconnected) return;
    _closeLink();
    linkState = LinkState.disconnected;
    lastError = 'Radio disconnected';
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_scanSub?.cancel());
    unawaited(_notifySub?.cancel());
    unawaited(_connSub?.cancel());
    unawaited(_device?.disconnect());
    super.dispose();
  }
}
