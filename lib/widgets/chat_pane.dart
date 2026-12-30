import 'package:material_ui/material_ui.dart';

import '../models/chat_message.dart';
import '../theme/jersey_theme.dart';

class ChatPane extends StatefulWidget {
  const ChatPane({
    super.key,
    required this.messages,
    required this.emptyLabel,
    required this.hint,
    required this.sendLabel,
    required this.onSend,
    this.statusOf,
    this.notice,
  });

  final List<ChatMessage> messages;
  final String emptyLabel;
  final String hint;
  final String sendLabel;
  final Future<bool> Function(String text) onSend;

  /// Small line under a message, or null for none.
  final String? Function(ChatMessage message)? statusOf;

  /// Shown above the text box.
  final String? notice;

  @override
  State<ChatPane> createState() => _ChatPaneState();
}

class _ChatPaneState extends State<ChatPane> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: widget.messages.isEmpty
              ? Center(child: Text(widget.emptyLabel, textAlign: TextAlign.center))
              : ListView.builder(
                  // Opens on the newest message.
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: widget.messages.length,
                  itemBuilder: (context, index) {
                    final message = widget.messages[widget.messages.length - 1 - index];
                    final status = widget.statusOf?.call(message);
                    final align = message.outgoing
                        ? Alignment.centerRight
                        : Alignment.centerLeft;
                    final color = message.outgoing
                        ? JerseyColors.parkwayGreen
                        : JerseyColors.booth;
                    return Align(
                      alignment: align,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(10),
                        constraints: const BoxConstraints(maxWidth: 320),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF2C333C)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.senderName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: JerseyColors.signYellow,
                              ),
                            ),
                            Text(message.text),
                            if (status != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  status,
                                  style: const TextStyle(fontSize: 12, color: JerseyColors.dinerChrome),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (widget.notice != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              widget.notice!,
              style: const TextStyle(color: JerseyColors.signYellow),
            ),
          ),
        if (_sending) const LinearProgressIndicator(),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(hintText: widget.hint),
                    minLines: 1,
                    maxLines: 4,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _sending ? null : _send,
                  child: Text(widget.sendLabel),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    final ok = await widget.onSend(text);
    if (ok) _controller.clear();
    if (mounted) setState(() => _sending = false);
  }
}
