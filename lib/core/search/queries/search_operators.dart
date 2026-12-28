/// How a site writes "any of these tags".
enum OrSyntax {
  /// Danbooru and most others: `~a ~b`.
  prefix,

  /// Gelbooru 0.2.0 sites like rule34.xxx and realbooru: `( a ~ b )`.
  parentheses,

  /// Gelbooru 0.2.5: `{a ~ b}`.
  braces,
}

const _and = 'AND';
const _or = 'OR';
const _not = 'NOT';

/// Turns the words AND, OR and NOT, typed in capitals so they can't clash
/// with tags, into the site's own syntax. AND is the default between tags,
/// NOT puts a minus on the next tag, and tags joined by OR become one group.
List<String> applySearchOperators(List<String> words, OrSyntax syntax) {
  final terms = <String>[];
  var negateNext = false;
  for (final word in words) {
    switch (word) {
      case _and:
        break;
      case _not:
        negateNext = true;
      case _:
        terms.add(negateNext ? '-$word' : word);
        negateNext = false;
    }
  }

  final groups = <List<String>>[];
  var joinNext = false;
  for (final term in terms) {
    if (term == _or) {
      joinNext = groups.isNotEmpty;
      continue;
    }
    if (joinNext) {
      groups.last.add(term);
    } else {
      groups.add([term]);
    }
    joinNext = false;
  }

  return [
    for (final group in groups)
      if (group case [final single])
        single
      else
        ...switch (syntax) {
          OrSyntax.prefix => [for (final t in group) '~$t'],
          OrSyntax.parentheses => ['( ${group.join(' ~ ')} )'],
          OrSyntax.braces => ['{${group.join(' ~ ')}}'],
        },
  ];
}
