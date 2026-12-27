// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/search/search/src/widgets/search_controller.dart';

void main() {
  final cases = [
    (input: 'cat', words: ['cat']),
    (input: 'cat dog', words: ['cat', 'dog']),
    (input: '  cat   -dog  ', words: ['cat', '-dog']),
    (input: 'rating:safe blue_hair', words: ['rating:safe', 'blue_hair']),
    (input: 'source:"a b" cat', words: ['source:"a b"', 'cat']),
    (input: '   ', words: <String>[]),
  ];

  for (final c in cases) {
    test('splits "${c.input}" into ${c.words}', () {
      expect(splitSearchWords(c.input), c.words);
    });
  }
}
