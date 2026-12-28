// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/search/queries/search_operators.dart';

void main() {
  final cases = [
    (
      words: ['cat', 'AND', 'dog'],
      syntax: OrSyntax.prefix,
      result: ['cat', 'dog'],
    ),
    (
      words: ['cat', 'NOT', 'dog'],
      syntax: OrSyntax.prefix,
      result: ['cat', '-dog'],
    ),
    (
      words: ['cat', 'OR', 'dog', 'solo'],
      syntax: OrSyntax.prefix,
      result: ['~cat', '~dog', 'solo'],
    ),
    (
      words: ['cat', 'OR', 'dog', 'OR', 'fox'],
      syntax: OrSyntax.parentheses,
      result: ['( cat ~ dog ~ fox )'],
    ),
    (
      words: ['solo', 'cat', 'OR', 'NOT', 'dog'],
      syntax: OrSyntax.braces,
      result: ['solo', '{cat ~ -dog}'],
    ),
    (
      words: ['OR', 'cat', 'NOT'],
      syntax: OrSyntax.prefix,
      result: ['cat'],
    ),
    (
      words: ['cat', 'or', 'not', 'and'],
      syntax: OrSyntax.prefix,
      result: ['cat', 'or', 'not', 'and'],
    ),
  ];

  for (final c in cases) {
    test('turns ${c.words.join(' ')} into ${c.result} for ${c.syntax.name} '
        'sites', () {
      expect(applySearchOperators(c.words, c.syntax), c.result);
    });
  }
}
