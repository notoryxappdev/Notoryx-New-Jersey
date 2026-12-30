import 'package:flutter_test/flutter_test.dart';
import 'package:notoryx_new_jersey/jersey/map_pins.dart';

void main() {
  test('close nodes share a pin and every node is in exactly one', () {
    final groups = groupPins(const [
      Offset(0, 0),
      Offset(10, 10),
      Offset(300, 0),
    ]);
    expect([for (final g in groups) g.members], [
      [0, 1],
      [2],
    ]);
    expect([for (final g in groups) g.showName], [false, true]);
  });

  test('names never cover another name', () {
    final groups = groupPins(const [Offset(0, 0), Offset(60, 0), Offset(200, 0)]);
    expect([for (final g in groups) g.showName], [true, false, true]);
  });
}
