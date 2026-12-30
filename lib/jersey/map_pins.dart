import 'dart:ui';

/// A pin on the map: one node, or several too close together to tell apart.
class PinGroup {
  PinGroup(this.position, int first) : members = [first];

  /// Where the group's first node is, in map pixels.
  final Offset position;

  /// Indexes into the positions passed to [groupPins].
  final List<int> members;

  /// True when there is room to write the node's name under the pin.
  bool showName = false;
}

const double pinGroupDistance = 48;
const Size pinNameSize = Size(120, 18);

/// Joins positions closer than [pinGroupDistance], then names the single pins
/// whose label would not cover another label or pin.
List<PinGroup> groupPins(List<Offset> positions) {
  final groups = <PinGroup>[];
  for (var i = 0; i < positions.length; i++) {
    final near = groups
        .where((g) => (g.position - positions[i]).distance < pinGroupDistance)
        .firstOrNull;
    if (near == null) {
      groups.add(PinGroup(positions[i], i));
    } else {
      near.members.add(i);
    }
  }

  final pins = [
    for (final group in groups)
      Rect.fromCircle(center: group.position, radius: 18),
  ];
  final names = <Rect>[];
  for (var i = 0; i < groups.length; i++) {
    if (groups[i].members.length > 1) continue;
    final name = Rect.fromCenter(
      center: groups[i].position + const Offset(0, 28),
      width: pinNameSize.width,
      height: pinNameSize.height,
    );
    final blocked =
        names.any(name.overlaps) ||
        pins.indexed.any((p) => p.$1 != i && name.overlaps(p.$2));
    if (blocked) continue;
    names.add(name);
    groups[i].showName = true;
  }
  return groups;
}
