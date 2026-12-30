class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.timestamp,
    required this.outgoing,
    required this.senderName,
    this.snr,
  });

  final String text;
  final DateTime timestamp;
  final bool outgoing;
  final String senderName;
  final double? snr;
}
