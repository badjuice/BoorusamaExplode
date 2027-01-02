// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/download_manager/src/types/download_source_filter.dart';

void main() {
  group('source filter', () {
    const filter = DownloadSourceFilter(
      sites: {'realbooru.com'},
      profiles: {2},
    );
    final cases = [
      (site: 'realbooru.com', profile: 2, allowed: true),
      (site: 'realbooru.com', profile: 3, allowed: false),
      (site: 'rule34.xxx', profile: 2, allowed: false),
      (site: null, profile: null, allowed: false),
    ];
    for (final c in cases) {
      test(
        '${c.allowed ? 'lists' : 'hides'} ${c.site} from profile ${c.profile}',
        () {
          expect(filter.allows(site: c.site, profile: c.profile), c.allowed);
        },
      );
    }

    test('lets everything through when nothing is picked', () {
      expect(
        const DownloadSourceFilter().allows(site: null, profile: null),
        isTrue,
      );
    });

    test('picking a site twice drops it again', () {
      final f = const DownloadSourceFilter().toggleSite('a').toggleSite('a');
      expect(f.isActive, isFalse);
    });
  });

  group('site of a download', () {
    final cases = [
      (url: 'https://www.realbooru.com/', site: 'realbooru.com'),
      (url: 'https://rule34.xxx', site: 'rule34.xxx'),
      (url: null, site: null),
      (url: 'not a url', site: null),
    ];
    for (final c in cases) {
      test('${c.url} belongs to ${c.site}', () {
        expect(downloadSiteOf(c.url), c.site);
      });
    }
  });

  group('profile of a download', () {
    const profiles = [
      (id: 1, site: 'realbooru.com'),
      (id: 2, site: 'rule34.xxx'),
      (id: 3, site: 'rule34.xxx'),
    ];
    final cases = [
      (recorded: 9, site: 'realbooru.com', profile: 9),
      (recorded: null, site: 'realbooru.com', profile: 1),
      (recorded: null, site: 'rule34.xxx', profile: null),
      (recorded: null, site: 'other.net', profile: null),
    ];
    for (final c in cases) {
      test('a download from ${c.site} recorded as ${c.recorded} '
          'goes to profile ${c.profile}', () {
        expect(
          downloadProfileOf(
            recorded: c.recorded,
            site: c.site,
            profiles: profiles,
          ),
          c.profile,
        );
      });
    }
  });
}
