import 'dart:async';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../models/chat_message.dart';
import '../services/message_store.dart';
import 'ble_scanner.dart';
import 'meshcore_protocol.dart';
import 'meshcore_uuids.dart';

enum LinkState { disconnected, scanning, connecting, connected }

/// [noAnswer] means the radio went quiet, so the message may still have gone.
enum SendResult { sent, unknownContact, rejected, noAnswer }

enum ClockResult { set, radioIsAhead, failed }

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
  MeshCoreBleClient({this._scanner = const BleScanner(), this._store});

  /// First-time pairing waits here while the user types the radio's PIN.
  static const int _pairingTimeoutSeconds = 60;

  /// A busy radio has taken over 5 seconds to accept a message.
  static const Duration _sendTimeout = Duration(seconds: 20);

  static const int _maxMessagesPerChat = 500;

  final BleScanner _scanner;

  /// Null keeps messages in memory only.
  final MessageStore? _store;
  LinkState linkState = LinkState.disconnected;
  String? lastError;
  final List<DiscoveredRadio> discovered = [];
  SelfInfo? selfInfo;
  DeviceInfo? deviceInfo;
  BatteryInfo? battery;
  DateTime? deviceTime;

  /// How far the radio's clock was ahead of the phone's when last read.
  Duration? clockLead;

  /// True when the last attempt to save messages on the phone failed.
  bool saveFailed = false;
  final Map<String, MeshContact> contacts = {};
  final Map<int, MeshChannel> channels = {};
  final Conversations directMessages = {};

  /// Keyed by the channel's secret, hashed, so a chat stays with its channel
  /// if the channel moves slot or the slot is reused.
  final Conversations _channelMessages = {};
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

  /// The radio whose messages are in memory, once its saved ones are loaded.
  String? _historyRadio;
  bool _unsaved = false;
  Future<void>? _saving;

  /// Direct messages waiting for confirmation, by the radio's receipt number.
  final Map<int, ChatMessage> _awaitingReceipt = {};
  final Set<Timer> _receiptTimers = {};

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

  List<ChatMessage> messagesForChannel(int index) =>
      _channelMessages[_channelKey(index)] ?? const [];

  String _channelKey(int index) {
    final channel = channels[index];
    if (channel == null) return _slotKey(index);
    return sha256.convert(channel.psk).toString().substring(0, 16);
  }

  String _slotKey(int index) => 'slot:$index';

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
    // Reading a message removes it from the radio, so be ready to save first.
    if (_store != null && _historyRadio == null) return;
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
        await _saveMessages();
      }
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<SendResult> sendDirect(MeshContact contact, String text) async {
    final frame = await sendAndWait(
      buildSendTextMsgFrame(contact.publicKey, text),
      isDone: (f) =>
          f.isNotEmpty && (f[0] == respCodeSent || f[0] == respCodeErr),
      timeout: _sendTimeout,
    );
    final failure = _sendFailure(frame);
    if (failure != null) return failure;
    final message = ChatMessage(
      text: text,
      timestamp: DateTime.now(),
      outgoing: true,
      senderName: selfInfo?.name ?? 'Me',
    );
    final receipt = parseSent(frame!);
    if (receipt != null && receipt.ackHash != 0) {
      message.delivery = Delivery.waiting;
      _awaitingReceipt[receipt.ackHash] = message;
      _expectReceipt(message, Duration(milliseconds: receipt.timeoutMs));
    }
    _addDirect(contact.publicKeyHex, message);
    return SendResult.sent;
  }

  SendResult? _sendFailure(Uint8List? frame) {
    if (frame == null) return SendResult.noAnswer;
    if (frame[0] != respCodeErr) return null;
    return _errorCode(frame) == errCodeNotFound
        ? SendResult.unknownContact
        : SendResult.rejected;
  }

  int? _errorCode(Uint8List? frame) =>
      frame != null && frame.length > 1 && frame[0] == respCodeErr
      ? frame[1]
      : null;

  /// Stops showing "waiting" after the radio's own estimate plus some slack.
  /// A receipt that arrives later still marks the message delivered.
  void _expectReceipt(ChatMessage message, Duration estimate) {
    late final Timer timer;
    timer = Timer(estimate + const Duration(seconds: 5), () {
      _receiptTimers.remove(timer);
      if (message.delivery != Delivery.waiting) return;
      message.delivery = Delivery.unconfirmed;
      _messagesChanged();
    });
    _receiptTimers.add(timer);
  }

  void _onReceipt(Uint8List frame) {
    if (frame.length < 5) return;
    final receipt = ByteData.sublistView(frame).getUint32(1, Endian.little);
    final message = _awaitingReceipt.remove(receipt);
    if (message == null) return;
    message.delivery = Delivery.delivered;
    _messagesChanged();
  }

  Future<SendResult> sendChannel(int channelIndex, String text) async {
    final frame = await sendAndWait(
      buildSendChannelTextMsgFrame(channelIndex, text),
      // Channel messages have no single recipient to acknowledge them, so the
      // radio answers OK here. SENT is only for direct messages.
      isDone: (f) =>
          f.isNotEmpty && (f[0] == respCodeOk || f[0] == respCodeErr),
      timeout: _sendTimeout,
    );
    if (frame == null) return SendResult.noAnswer;
    if (frame[0] != respCodeOk) return SendResult.rejected;
    _addChannel(
      channelIndex,
      ChatMessage(
        text: text,
        timestamp: DateTime.now(),
        outgoing: true,
        senderName: selfInfo?.name ?? 'Me',
      ),
    );
    return SendResult.sent;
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

  /// MeshCore refuses to move a radio's clock backwards.
  Future<ClockResult> setDeviceTimeNow() async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final frame = await sendAndWait(
      buildSetDeviceTimeFrame(now),
      isDone: (f) =>
          f.isNotEmpty && (f[0] == respCodeOk || f[0] == respCodeErr),
    );
    if (_errorCode(frame) == errCodeIllegalArg) return ClockResult.radioIsAhead;
    return frame != null && frame[0] == respCodeOk
        ? ClockResult.set
        : ClockResult.failed;
  }

  Future<void> readDeviceTime() => sendAndWait(
    buildGetDeviceTimeFrame(),
    isDone: (f) => f.isNotEmpty && f[0] == respCodeCurrTime,
  );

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
    selfInfo = null;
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

  @visibleForTesting
  Future<void> openHistoryForTest() => _openHistory();

  @visibleForTesting
  Future<void> get saved => _saveMessages();

  Future<void> _handshake() async {
    final session = _session;
    for (var tries = 0; tries < 2 && selfInfo == null; tries++) {
      await sendAndWait(
        buildAppStartFrame(),
        isDone: (f) => f.isNotEmpty && f[0] == respCodeSelfInfo,
      );
      if (session != _session) return;
    }
    if (selfInfo == null) throw StateError('The radio did not say who it is');
    await _openHistory();

    final steps = <Future<void> Function()>[
      () => sendAndWait(
        buildDeviceQueryFrame(),
        isDone: (f) => f.isNotEmpty && f[0] == respCodeDeviceInfo,
      ),
      setDeviceTimeNow,
      () => sendAndWait(
        buildGetBattAndStorageFrame(),
        isDone: (f) => f.isNotEmpty && f[0] == respCodeBattAndStorage,
      ),
      readDeviceTime,
      refreshContacts,
      refreshChannels,
      syncMessages,
    ];
    for (final step in steps) {
      if (session != _session) return;
      await step();
    }
  }

  /// Loads what this phone saved for the connected radio. Another radio's
  /// contacts, channels and messages are cleared from memory first.
  Future<void> _openHistory() async {
    final store = _store;
    final radio = selfInfo?.publicKeyHex;
    if (store == null || radio == null || radio == _historyRadio) return;
    if (_historyRadio != null) {
      await _saveMessages();
      contacts.clear();
      channels.clear();
      directMessages.clear();
      _channelMessages.clear();
      _awaitingReceipt.clear();
    }
    _historyRadio = null;
    final history = await store.load(radio);
    history.direct.forEach((key, list) => _merge(directMessages, key, list));
    history.channels.forEach((key, list) => _merge(_channelMessages, key, list));
    _historyRadio = radio;
    _messagesChanged();
  }

  void _messagesChanged() {
    notifyListeners();
    unawaited(_saveMessages());
  }

  /// Completes once every change so far is on disk. Calls made during a save
  /// share it, and it writes again if anything changed meanwhile.
  Future<void> _saveMessages() {
    if (_store == null || _historyRadio == null) return Future<void>.value();
    _unsaved = true;
    return _saving ??= _writeMessages(_store, _historyRadio!);
  }

  Future<void> _writeMessages(MessageStore store, String radio) async {
    var failed = false;
    try {
      while (_unsaved) {
        _unsaved = false;
        await store.save(
          radio,
          MessageHistory(direct: directMessages, channels: _channelMessages),
        );
      }
    } catch (e) {
      failed = true;
      debugPrint('Could not save messages: $e');
    }
    _saving = null;
    if (failed != saveFailed) {
      saveFailed = failed;
      notifyListeners();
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
          clockLead = deviceTime!.difference(DateTime.now());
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
          // Messages that came before the contact were filed by key prefix.
          _moveChat(
            directMessages,
            contact.publicKeyHex.substring(0, 12),
            contact.publicKeyHex,
          );
          _loadedContactKeys?.add(contact.publicKeyHex);
          notifyListeners();
        }
        break;
      case respCodeChannelInfo:
        final channel = parseChannelInfo(frame);
        if (channel != null) {
          channels[channel.index] = channel;
          _moveChat(
            _channelMessages,
            _slotKey(channel.index),
            _channelKey(channel.index),
          );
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
      case pushCodeSendConfirmed:
        _onReceipt(frame);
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

  void _addDirect(String key, ChatMessage message) =>
      _add(directMessages, key, message);

  void _addChannel(int index, ChatMessage message) =>
      _add(_channelMessages, _channelKey(index), message);

  void _add(Conversations chats, String key, ChatMessage message) {
    final list = chats.putIfAbsent(key, () => []);
    if (_isDuplicate(list, message)) return;
    list.add(message);
    if (list.length > _maxMessagesPerChat) list.removeAt(0);
    _messagesChanged();
  }

  void _moveChat(Conversations chats, String from, String to) {
    final list = chats.remove(from);
    if (list == null) return;
    // These are newer than anything already filed under the real key.
    final existing = chats.putIfAbsent(to, () => []);
    existing.addAll(list.where((m) => !_isDuplicate(existing, m)).toList());
    _messagesChanged();
  }

  /// Puts saved messages ahead of any that arrived while they were loading.
  void _merge(Conversations chats, String key, List<ChatMessage> older) {
    final newer = chats[key] ?? const <ChatMessage>[];
    chats[key] = [...older, ...newer.where((m) => !_isDuplicate(older, m))];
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
    for (final timer in _receiptTimers) {
      timer.cancel();
    }
    unawaited(_scanSub?.cancel());
    unawaited(_notifySub?.cancel());
    unawaited(_connSub?.cancel());
    unawaited(_device?.disconnect());
    super.dispose();
  }
}
