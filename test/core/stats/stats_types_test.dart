// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/downloads/history/types.dart';
import 'package:boorusama/core/stats/types.dart';

DownloadedPost _post({
  String site = 'https://realbooru.com/',
  String? path,
  bool isVideo = false,
  DateTime? at,
}) => DownloadedPost(
  siteUrl: site,
  postId: 1,
  downloadedAt: at ?? DateTime(2027),
  filePath: path,
  isVideo: isVideo,
);

void main() {
  final kindCases = [
    (path: '/d/a.JPG', isVideo: false, kind: MediaKind.image),
    (path: '/d/a.gif', isVideo: false, kind: MediaKind.gif),
    (path: '/d/a.webm', isVideo: false, kind: MediaKind.video),
    (path: null, isVideo: true, kind: MediaKind.video),
    (path: '/d/a.png', isVideo: true, kind: MediaKind.image),
  ];
  for (final c in kindCases) {
    test('a download at ${c.path} flagged video ${c.isVideo} counts as '
        '${c.kind.name}', () {
      expect(mediaKindOf(_post(path: c.path, isVideo: c.isVideo)), c.kind);
    });
  }

  test('downloads are grouped by site, kind and month with missing files '
      'adding no bytes', () {
    final stats = DownloadStats.from(
      [
        _post(path: 'a.jpg', at: DateTime(2026, 12, 31)),
        _post(path: 'b.mp4', at: DateTime(2027)),
        _post(site: 'https://www.rule34.xxx/', path: 'c.jpg'),
      ],
      sizeOf: (p) => p.filePath == 'c.jpg' ? null : 100,
    );

    expect(stats.total, 3);
    expect(stats.totalBytes, 200);
    expect(stats.byKind, {MediaKind.image: 2, MediaKind.video: 1});
    expect(stats.bySite, {'realbooru.com': 2, 'rule34.xxx': 1});
    expect(stats.byMonth, {'2026-12': 1, '2027-01': 2});
  });

  test('the months listed run back across a year boundary', () {
    expect(lastMonths(DateTime(2027, 2, 15), 3), [
      '2026-12',
      '2027-01',
      '2027-02',
    ]);
  });

  test('data usage keeps its tally through saving and loading', () {
    final usage = DataUsage.empty
        .add('2027-01', ConnectionKind.wifi, 10)
        .add('2027-01', ConnectionKind.wifi, 5)
        .add('2027-01', ConnectionKind.mobile, 3);

    final restored = DataUsage.fromJsonString(usage.toJsonString());

    expect(restored, usage);
    expect(restored.totalOf(ConnectionKind.wifi), 15);
  });

  final badJson = ['', 'not json', '[1,2]', '{"2027-01": 5}'];
  for (final json in badJson) {
    test('unreadable saved usage "$json" loads as no usage', () {
      expect(DataUsage.fromJsonString(json).months, isEmpty);
    });
  }
}
