// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/backups/sources/profile_import_merge.dart';
import 'package:boorusama/core/configs/config/types.dart';

BooruConfig _profile(int id, int booruId, String url) => BooruConfig.fromJson({
  'id': id,
  'booruId': booruId,
  'booruIdHint': booruId,
  'url': url,
  'name': url,
});

void main() {
  test('adding skips sites already present and numbers new profiles after the highest id', () {
    final existing = [
      _profile(1, 23, 'https://realbooru.com/'),
      _profile(7, 24, 'https://yande.re/'),
    ];
    final incoming = [
      _profile(1, 23, 'https://www.realbooru.com'),
      _profile(2, 23, 'https://xbooru.com/'),
      _profile(3, 25, 'https://e621.net/'),
      _profile(4, 25, 'https://e621.net/'),
    ];

    final added = profilesToAdd(existing, incoming);

    expect(
      [for (final c in added) (c.id, c.url)],
      [
        (8, 'https://xbooru.com/'),
        (9, 'https://e621.net/'),
      ],
    );
  });
}
