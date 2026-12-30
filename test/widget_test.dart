import 'package:flutter_test/flutter_test.dart';
import 'package:notoryx_new_jersey/app_identity.dart';
import 'package:notoryx_new_jersey/l10n/jersey_copy.dart';
import 'package:notoryx_new_jersey/main.dart';
import 'package:notoryx_new_jersey/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('scanner shows the Jersey connect prompt', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsService();
    await settings.load();
    await tester.pumpWidget(NotoryxNjApp(settings: settings));
    await tester.pump();
    expect(find.text(AppIdentity.displayName), findsWidgets);
    expect(find.text('Ay, you connected or what?'), findsOneWidget);
  });

  test('tone-it-down copy is milder and roll wording switches', () {
    const loud = JerseyCopy(
      volume: CopyVolume.fullJersey,
      roll: RollWord.porkRoll,
    );
    const mild = JerseyCopy(
      volume: CopyVolume.toneItDown,
      roll: RollWord.taylorHam,
    );
    expect(loud.cancel, 'Fuggedaboutit');
    expect(mild.cancel, 'Cancel');
    expect(loud.emptyNodes.contains('pork roll'), isTrue);
    expect(mild.rollName, 'Taylor ham');
  });

  test('clock advice rounds up, so the radio stays off long enough', () {
    const copy = JerseyCopy(
      volume: CopyVolume.toneItDown,
      roll: RollWord.porkRoll,
    );
    expect(
      copy.clockAhead(const Duration(days: 4, hours: 16)),
      contains('leave it off for 5 days'),
    );
    expect(copy.clockAhead(const Duration(minutes: 5)), contains('6 minutes'));
  });
}
