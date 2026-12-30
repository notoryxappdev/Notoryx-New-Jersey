import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notoryx_new_jersey/models/chat_message.dart';
import 'package:notoryx_new_jersey/widgets/chat_pane.dart';

void main() {
  testWidgets('a long chat opens on the newest message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatPane(
            messages: [
              for (var i = 1; i <= 100; i++)
                ChatMessage(
                  text: 'message $i',
                  timestamp: DateTime(2026),
                  outgoing: true,
                  senderName: 'Me',
                ),
            ],
            emptyLabel: '',
            hint: '',
            sendLabel: 'Send',
            onSend: (_) async => true,
            statusOf: (m) => m.text == 'message 100' ? 'Delivered' : null,
            notice: 'heads up',
          ),
        ),
      ),
    );
    expect(find.text('message 100'), findsOneWidget);
    expect(find.text('message 1'), findsNothing);
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.text('heads up'), findsOneWidget);
    expect(
      tester.getCenter(find.text('message 99')).dy,
      lessThan(tester.getCenter(find.text('message 100')).dy),
    );
  });
}
