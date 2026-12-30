/// Whether the other person's radio confirmed a direct message. Channel and
/// incoming messages stay at [none], since nothing confirms those.
enum Delivery { none, waiting, delivered, unconfirmed }

class ChatMessage {
  ChatMessage({
    required this.text,
    required this.timestamp,
    required this.outgoing,
    required this.senderName,
    this.snr,
    this.delivery = Delivery.none,
  });

  final String text;
  final DateTime timestamp;
  final bool outgoing;
  final String senderName;
  final double? snr;
  Delivery delivery;

  Map<String, Object?> toJson() => {
    't': text,
    'ts': timestamp.millisecondsSinceEpoch,
    'o': outgoing,
    'n': senderName,
    if (snr != null) 's': snr,
    if (delivery != Delivery.none) 'd': delivery.name,
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    var delivery = Delivery.values.asNameMap()[json['d']] ?? Delivery.none;
    // The app closed before an answer came, and can't match one up any more.
    if (delivery == Delivery.waiting) delivery = Delivery.unconfirmed;
    return ChatMessage(
      text: json['t'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['ts'] as int),
      outgoing: json['o'] as bool,
      senderName: json['n'] as String,
      snr: (json['s'] as num?)?.toDouble(),
      delivery: delivery,
    );
  }
}
