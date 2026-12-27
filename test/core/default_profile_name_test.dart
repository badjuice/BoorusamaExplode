// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/configs/config/types.dart';

void main() {
  final cases = [
    (url: 'https://realbooru.com/', name: 'realbooru.com'),
    (url: 'https://www.example.org', name: 'example.org'),
    (url: 'https://rule34.xxx/index.php', name: 'rule34.xxx'),
    (url: '', name: 'new profile'),
  ];

  for (final c in cases) {
    test('a new profile for "${c.url}" is named ${c.name}', () {
      expect(defaultProfileName(c.url), c.name);
    });
  }
}
