// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/posts/listing/src/types/blacklist_switches.dart';

void main() {
  final cases = [
    (
      name: 'adds a tag the grid switched off',
      disabled: <String>{},
      filters: {'gore': false, 'scat': true},
      expected: {'gore'},
    ),
    (
      name: 'drops a tag the grid switched back on',
      disabled: {'gore'},
      filters: {'gore': true},
      expected: <String>{},
    ),
    (
      name: 'keeps tags the grid never saw',
      disabled: {'gore', 'furry'},
      filters: {'gore': true},
      expected: {'furry'},
    ),
  ];
  for (final c in cases) {
    test(c.name, () {
      expect(applyBlacklistSwitches(c.disabled, c.filters), c.expected);
    });
  }
}
