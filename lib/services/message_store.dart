import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/chat_message.dart';

typedef Conversations = Map<String, List<ChatMessage>>;

class MessageHistory {
  const MessageHistory({required this.direct, required this.channels});

  final Conversations direct;
  final Conversations channels;
}

/// Keeps each radio's messages in one private file on the phone. The radio
/// hands a message over only once, so this is the only copy.
class MessageStore {
  MessageStore({this._directory = getApplicationSupportDirectory});

  final Future<Directory> Function() _directory;

  Future<File> _file(String radioKey) async {
    final dir = await _directory();
    return File('${dir.path}/messages_${radioKey.substring(0, 16)}.json');
  }

  Future<MessageHistory> load(String radioKey) async {
    final file = await _file(radioKey);
    if (!await file.exists()) {
      return const MessageHistory(direct: {}, channels: {});
    }
    try {
      final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return MessageHistory(
        direct: _decode(json['direct']),
        channels: _decode(json['channels']),
      );
    } catch (_) {
      // Set an unreadable file aside so the next save can't overwrite it.
      await file.rename('${file.path}.unreadable');
      return const MessageHistory(direct: {}, channels: {});
    }
  }

  /// Writes a new file and swaps it in, so a crash can't leave half a file.
  Future<void> save(String radioKey, MessageHistory history) async {
    final json = jsonEncode({
      'direct': _encode(history.direct),
      'channels': _encode(history.channels),
    });
    final file = await _file(radioKey);
    final next = File('${file.path}.new');
    await next.writeAsString(json, flush: true);
    await next.rename(file.path);
  }

  static Map<String, Object?> _encode(Conversations all) => {
    for (final MapEntry(:key, :value) in all.entries)
      key: [for (final message in value) message.toJson()],
  };

  static Conversations _decode(Object? json) => {
    for (final MapEntry(:key, :value) in (json as Map<String, dynamic>).entries)
      key: [
        for (final item in value as List)
          ChatMessage.fromJson(item as Map<String, dynamic>),
      ],
  };
}
