import 'package:booru_clients/src/gelbooru_v2/parsers/r34_parsers.dart';
import 'package:booru_clients/src/gelbooru_v2/parsers/rb_parsers.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';

String _thumb(int id, String hash, String title, {String style = ''}) =>
    '<div class="col thumb" id="s$id"><a id="p$id" href="index.php?page=post&amp;s=view&amp;id=$id">'
    '<img src="https://realbooru.com/thumbnails/${hash.substring(0, 2)}/${hash.substring(2, 4)}/thumbnail_$hash.jpg" '
    'title="$title" alt="Image: $id" style="$style"/></a></div>';

final _html =
    '<div class="items">'
    '${_thumb(1, 'aabb0000000000000000000000000001', 'tagme, webm', style: 'border: 3px solid #0000ff;')}'
    '${_thumb(2, 'aabb0000000000000000000000000002', 'amateur, animated, animated gif, big ass')}'
    '${_thumb(3, 'aabb0000000000000000000000000003', '1girl, female focus, high heels')}'
    '</div>';

void main() {
  final posts = parseRbPostsHtml(
    Response(data: _html, requestOptions: RequestOptions()),
    {},
  ).posts;

  final cases = [
    (id: 1, ext: '.mp4', tags: 'tagme webm'),
    (id: 2, ext: '.gif', tags: 'amateur animated animated_gif big_ass'),
    (id: 3, ext: '.jpg', tags: '1girl female_focus high_heels'),
  ];

  String desktopTag(String type, String tag, String label, int count) =>
      '<li class="tag-type-$type" style="display: block;">&nbsp;'
      '<a href="javascript:;">+</a>'
      '&nbsp;<a href="javascript:;">-</a>&nbsp;'
      '<a href="https://realbooru.com/index.php?page=post&amp;s=list&amp;tags=$tag" >$label</a> $count</li>';

  final sidebars = [
    (
      layout: 'mobile',
      html:
          '<div class="all-tag-container-view">'
          '<li class="tag-type-copyright"><a href="#">twitter</a> 5107</li>'
          '<li class="tag-type-metadata"><a href="#">vertical video</a> 6891</li>'
          '<li class="tag-type-general"><a href="#">redhead</a> 3998</li>'
          '</div>',
    ),
    (
      layout: 'desktop',
      html:
          '<ul id="tag-sidebar">'
          '${desktopTag('copyright', 'twitter', 'twitter', 5107)}'
          '${desktopTag('metadata', 'vertical_video', 'vertical video', 6891)}'
          '${desktopTag('general', 'redhead', 'redhead', 3998)}'
          '</ul>',
    ),
  ];

  for (final s in sidebars) {
    test('reads tag types and counts from the ${s.layout} search sidebar', () {
      final tags = parseRbTagsHtml(
        Response(data: s.html, requestOptions: RequestOptions()),
        {},
      );

      expect(
        tags.map((t) => (t.name, t.type, t.count)),
        [
          ('twitter', 3, 5107),
          ('vertical_video', 5, 6891),
          ('redhead', 0, 3998),
        ],
      );
    });
  }

  test('adds tags the sidebar cut off from the result thumbnail', () {
    final html =
        '<ul id="tag-sidebar">'
        '${desktopTag('metadata', 'webm', 'webm', 900)}'
        '${desktopTag('general', 'redhead', 'redhead', 3998)}'
        '</ul>'
        '${_thumb(7, 'aabb0000000000000000000000000007', 'redhead, saying don&amp;#039;t stop, webm, long hair')}';

    final tags = parseRbTagsHtml(
      Response(data: html, requestOptions: RequestOptions()),
      {},
    );

    expect(
      tags.map((t) => (t.name, t.type, t.count)),
      [
        ('webm', 5, 900),
        ('redhead', 0, 3998),
        ("saying_don't_stop", 0, null),
        ('long_hair', 0, null),
      ],
    );
  });

  for (final c in cases) {
    test('post ${c.id} gets a ${c.ext} file url and underscored tags', () {
      final post = posts.firstWhere((p) => p.id == c.id);
      expect(post.fileUrl, endsWith(c.ext));
      expect(post.fileUrl, contains('/images/aa/bb/'));
      expect(post.tags, c.tags);
    });
  }

  final r34Html = """
<div class="image-list">
<span id="s9001" class="thumb">
  <a id="p9001" href="index.php?page=post&amp;s=view&amp;id=9001" >
    <img src="https://wimg.rule34.xxx/thumbnails/8001/thumbnail_0123456789abcdef0123456789abcdef01234567.jpg?9001" alt=" cat_ears solo " border="0" title=" cat_ears solo  score:12 rating:explicit" class="preview"/>
  </a>
</span>
<span id="s9002" class="thumb">
  <a id="p9002" href="index.php?page=post&amp;s=view&amp;id=9002" >
    <img src="https://wimg.rule34.xxx/thumbnails/8001/thumbnail_76543210fedcba9876543210fedcba9876543210.jpg?9002" border="0" title=" animated sound  score:3 rating:questionable" class="preview" style="border: 3px solid #0000ff;"/>
  </a>
</span>
</div>
<div class="pagination"><b>1</b> <a href="?page=post&amp;s=list&amp;tags=all&amp;pid=42">2</a> <a href="?page=post&amp;s=list&amp;tags=all&amp;pid=420" alt="last page">&raquo;</a></div>
""";

  final r34Posts = parseR34PostsHtml(
    Response(data: r34Html, requestOptions: RequestOptions()),
    {},
  );

  final r34Cases = [
    (
      id: 9001,
      tags: 'cat_ears solo',
      score: 12,
      rating: 'explicit',
      hash: '0123456789abcdef0123456789abcdef01234567',
      ext: '.jpg',
    ),
    (
      id: 9002,
      tags: 'animated sound',
      score: 3,
      rating: 'questionable',
      hash: '76543210fedcba9876543210fedcba9876543210',
      ext: '.mp4',
    ),
  ];

  for (final c in r34Cases) {
    test('reads rule34.xxx post ${c.id} from an indented web page', () {
      final post = r34Posts.posts.firstWhere((p) => p.id == c.id);

      expect(post.tags, c.tags);
      expect(post.score, c.score);
      expect(post.rating, c.rating);
      expect(post.hash, c.hash);
      expect(post.fileUrl, endsWith('${c.hash}${c.ext}'));
      expect(post.previewUrl, contains('?${c.id}'));
    });
  }

  test('estimates the rule34.xxx post count from the last page link', () {
    expect(r34Posts.count, greaterThan(r34Posts.posts.length));
  });

  String pages(List<int> offsets, int last) =>
      '<div class="pagination"><b>1</b>'
      '${offsets.map((o) => '<a href="?page=post&amp;s=list&amp;pid=$o">x</a>').join()}'
      '<a href="?page=post&amp;s=list&amp;pid=$last" alt="last page">&gt;&gt;</a></div>';

  final counts = [
    (pageSize: 21, last: 1596, expected: 1617),
    (pageSize: 42, last: 420, expected: 462),
  ];
  for (final c in counts) {
    test(
      'estimates ${c.expected} posts when pages hold ${c.pageSize} and the '
      'last one starts at ${c.last}',
      () {
        final result = parseRbPostsHtml(
          Response(
            data: _html + pages([c.pageSize, c.pageSize * 2], c.last),
            requestOptions: RequestOptions(),
          ),
          {},
        );

        expect(result.count, c.expected);
      },
    );
  }

  test('counts the posts on the page when there is only one page', () {
    expect(posts.length, 3);
    expect(
      parseRbPostsHtml(
        Response(data: _html, requestOptions: RequestOptions()),
        {},
      ).count,
      3,
    );
  });
}
