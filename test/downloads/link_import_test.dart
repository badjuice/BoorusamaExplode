// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/download_manager/src/data/link_import.dart';

void main() {
  final cases = [
    (
      name: 'reads gelbooru-style links separated by commas and spaces',
      text:
          'https://realbooru.com/index.php?page=post&s=view&id=1003947, '
          'https://rule34.xxx/index.php?page=post&s=view&id=10061905',
      expected: [
        (host: 'realbooru.com', postId: 1003947),
        (host: 'rule34.xxx', postId: 10061905),
      ],
    ),
    (
      name: 'reads danbooru-style links on separate lines',
      text:
          'https://danbooru.donmai.us/posts/123\nhttps://yande.re/post/show/9',
      expected: [
        (host: 'danbooru.donmai.us', postId: 123),
        (host: 'yande.re', postId: 9),
      ],
    ),
    (
      name: 'skips export headers, plain words and file links',
      text:
          '# Failed (2)\nhttps://realbooru.com//images/44/0a/abc.mp4\n'
          'hello https://realbooru.com/index.php?page=post&s=view&id=5',
      expected: [(host: 'realbooru.com', postId: 5)],
    ),
    (
      name: 'keeps one entry for a link listed twice',
      text:
          'https://realbooru.com/index.php?page=post&s=view&id=5\n'
          'https://REALBOORU.com/index.php?page=post&s=view&id=5',
      expected: [(host: 'realbooru.com', postId: 5)],
    ),
  ];

  for (final c in cases) {
    test(c.name, () {
      expect(parsePostLinks(c.text), c.expected);
    });
  }

  test('treats www and bare hosts as the same site', () {
    expect(
      parsePostLinks(
        'https://www.realbooru.com/index.php?page=post&s=view&id=5 '
        'https://realbooru.com/index.php?page=post&s=view&id=5',
      ),
      [(host: 'realbooru.com', postId: 5)],
    );
  });

  test('leaves out links to posts already known', () {
    final links = [
      (host: 'realbooru.com', postId: 1),
      (host: 'realbooru.com', postId: 2),
      (host: 'rule34.xxx', postId: 1),
    ];

    expect(unknownLinks(links, {(host: 'realbooru.com', postId: 1)}), [
      (host: 'realbooru.com', postId: 2),
      (host: 'rule34.xxx', postId: 1),
    ]);
  });
}
