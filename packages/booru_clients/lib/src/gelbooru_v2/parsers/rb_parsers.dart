import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' show parse;

import '../../common/feature.dart';
import '../../gelbooru/types/types.dart';
import '../types.dart';

List<TagDto> parseRbTagsHtml(Response response, Map<String, dynamic> context) {
  final html = response.data;
  if (html is! String) return [];

  final document = parse(html);

  // A search for id:<post> lists that post's tags in the sidebar, each with
  // its global post count; the post page itself has no counts. Browser user
  // agents get the mobile layout, anything else the desktop one.
  final sidebarTags = document.querySelectorAll(
    '#tag-sidebar li[class^="tag-type-"], '
    '.all-tag-container-view li[class^="tag-type-"]',
  );
  if (sidebarTags.isNotEmpty) {
    final tags = [
      for (final li in sidebarTags) ?_parseRbSidebarTag(li),
    ];

    // The sidebar stops after about 60 tags. The result thumbnail's title
    // still has all of them, without types or counts.
    final listed = {for (final t in tags) t.name};
    final title = document
        .querySelector('a[id^="p"] img[title]')
        ?.attributes['title'];
    for (final name in rbTitleTags(title)) {
      if (name.startsWith('score:') || name.startsWith('rating:')) continue;
      if (!listed.add(name)) continue;
      tags.add(
        TagDto(id: null, name: name, count: null, type: 0, ambiguous: null),
      );
    }
    return tags;
  }

  final tagLink = document.getElementById('tagLink');

  if (tagLink == null) return [];

  final tags = <TagDto>[];

  // Extract different tag types
  final metaTags = tagLink.querySelectorAll('a.metadata');
  final generalTags = tagLink.querySelectorAll('a.tag-type-general');
  final modelTags = tagLink.querySelectorAll('a.model');
  final artistTags = tagLink.querySelectorAll('a.tag-type-artist');
  final copyrightTags = tagLink.querySelectorAll('a.tag-type-copyright');
  final characterTags = tagLink.querySelectorAll('a.tag-type-character');

  // Parse each tag type
  tags.addAll(_parseRbTagElements(artistTags, 1));
  tags.addAll(_parseRbTagElements(copyrightTags, 3));
  tags.addAll(_parseRbTagElements(characterTags, 4));
  tags.addAll(_parseRbTagElements(generalTags, 0));
  tags.addAll(_parseRbTagElements(metaTags, 5));
  tags.addAll(_parseRbTagElements(modelTags, 1)); // Treat models as artists

  return tags;
}

TagDto? _parseRbSidebarTag(Element li) {
  // The desktop layout puts "+" and "-" search links before the tag link.
  final link =
      li.querySelectorAll('a[href*="tags="]').lastOrNull ??
      li.querySelectorAll('a').lastOrNull;
  final href = link?.attributes['href'];
  final fromHref = href != null
      ? Uri.tryParse(href.replaceAll('&amp;', '&'))?.queryParameters['tags']
      : null;
  final name = switch (fromHref) {
    final t? when t.isNotEmpty => t,
    _ => link?.text.trim().replaceAll(' ', '_'),
  };
  if (name == null || name.isEmpty) return null;

  final type = switch (li.className.replaceFirst('tag-type-', '')) {
    'artist' || 'model' => 1,
    'copyright' => 3,
    'character' => 4,
    'metadata' => 5,
    _ => 0,
  };
  final count = int.tryParse(
    RegExp(r'(\d+)\s*$').firstMatch(li.text.trim())?.group(1) ?? '',
  );

  return TagDto(
    id: null,
    name: name,
    count: count,
    type: type,
    ambiguous: null,
  );
}

List<TagDto> _parseRbTagElements(List<Element> elements, int type) {
  return elements.map((element) {
    final name = element.text.trim().replaceAll(' ', '_');
    final href = element.attributes['href'] ?? '';

    // Try to extract count from URL if available (usually not present in post view)
    final countMatch = RegExp(r'count=(\d+)').firstMatch(href);
    final count = countMatch != null
        ? int.tryParse(countMatch.group(1) ?? '')
        : null;

    return TagDto(
      id: null, // Not available in HTML
      name: name,
      count: count,
      type: type,
      ambiguous: null, // Not available
    );
  }).toList();
}

CommentPageDto parseRbCommentsHtml(
  Response response,
  Map<String, dynamic> context,
) {
  final html = response.data;
  if (html is! String) return const CommentPageDto(comments: []);

  final document = parse(html);
  final postId = context[P.postId]?.toString();

  final comments = document
      .querySelectorAll('div.userComment')
      .map((e) {
        final id = RegExp(r'^c(\d+)$').firstMatch(e.id)?.group(1);
        final children = e.children;
        final creator = e.querySelector('a[href*="s=profile"]')?.text.trim();
        final meta = children.length > 1 ? children[1].text : '';
        final createdAt = RegExp(
          r'Posted\s+on\s+(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})',
        ).firstMatch(meta)?.group(1);
        final score = int.tryParse(
          e.querySelector('#sc$id')?.text.trim() ?? '',
        );
        final body = children.length > 2
            ? _extractRbCommentBody(children[2])
            : '';

        return CommentDto(
          id: id,
          postId: postId,
          creator: creator?.isNotEmpty == true ? creator : null,
          createdAt: createdAt,
          body: body,
          score: score,
        );
      })
      .where((c) => c.id != null);

  return CommentPageDto(comments: comments.toList());
}

String _extractRbCommentBody(Element element) {
  final buffer = StringBuffer();

  void visit(Node node) {
    switch (node) {
      case Text(:final data):
        buffer.write(data);
      case Element(localName: 'br'):
        buffer.write('\n');
      default:
        node.nodes.forEach(visit);
    }
  }

  visit(element);
  return buffer.toString().trim();
}

PostV2Dto? parseRbPostHtml(
  Response response,
  Map<String, dynamic> context,
) {
  final html = response.data;
  if (html is! String) return null;
  final baseUrl = context['baseUrl'] as String? ?? '';
  final document = parse(html);

  final postId = _extractPostId(document);
  if (postId == null) return null;

  // Try to get file URL from video or image
  String? fileUrl;

  // Check for video first
  final videoSource = document.querySelector('#gelcomVideoPlayer source');
  if (videoSource != null) {
    fileUrl = videoSource.attributes['src'];
  } else {
    // Check for image
    final imageElement = document.querySelector('#image');
    fileUrl = imageElement?.attributes['src'];
  }

  if (fileUrl == null) return null;

  // Extract hash and directory
  final hashMatch = RegExp(r'/([a-f0-9]{32})\.').firstMatch(fileUrl);
  final hash = hashMatch?.group(1);

  final directoryMatch = RegExp(
    r'/images/([a-f0-9]{2})/([a-f0-9]{2})/',
  ).firstMatch(fileUrl);
  final directory = directoryMatch != null
      ? '${directoryMatch.group(1)}/${directoryMatch.group(2)}'
      : null;

  // Extract filename for image field
  final filenameMatch = RegExp(r'/([^/]+)$').firstMatch(fileUrl);
  final image = filenameMatch?.group(1);

  // Extract other data
  final scoreElement = document.querySelector('#psc$postId');
  final score = int.tryParse(scoreElement?.text ?? '');

  final sourceInput = document.querySelector('input[name="source"]');
  final source = sourceInput?.attributes['value'] ?? '';

  // Extract owner/uploader information
  final owner = _extractOwner(document);

  // Extract change/upload timestamp
  final change = _extractChangeTimestamp(document);

  final tags = _extractTags(document);

  // Build preview URL
  final previewUrl = hash != null && directory != null
      ? '$baseUrl/thumbnails/$directory/thumbnail_$hash.jpg'
      : '';

  return PostV2Dto(
    id: postId,
    fileUrl: fileUrl,
    sampleUrl: fileUrl,
    previewUrl: previewUrl,
    directory: directory,
    hash: hash,
    image: image,
    tags: tags,
    score: score,
    source: source,
    owner: owner,
    change: change,
  );
}

int? _extractPostId(Document document) {
  // Try multiple methods to extract post ID
  final hiddenInput = document.querySelector('input[name="id"]');
  if (hiddenInput != null) {
    return int.tryParse(hiddenInput.attributes['value'] ?? '');
  }

  // Fallback: extract from script or other elements
  final scriptText = document.querySelector('script')?.text ?? '';
  final match = RegExp(r"post_vote\('(\d+)'").firstMatch(scriptText);
  return match != null ? int.tryParse(match.group(1) ?? '') : null;
}

String _extractTags(Document document) {
  // Get tags from textarea if available (more complete)
  final tagsTextarea = document.querySelector('textarea[name="tags"]');
  if (tagsTextarea != null && tagsTextarea.text.isNotEmpty) {
    return tagsTextarea.text.trim();
  }

  // Fallback to extracting from links
  final tagElements = document.querySelectorAll(
    'a[class*="tag-"], a.metadata, a.copyright, a.model',
  );
  final tags = tagElements
      .map((e) => e.text.trim().replaceAll(' ', '_'))
      .where((tag) => tag.isNotEmpty)
      .toSet() // Remove duplicates
      .join(' ');

  return tags;
}

String? _extractOwner(Document document) {
  // Look for uploader in the post info section
  final uploaderLink = document.querySelector('a[href*="profile&id="]');
  return uploaderLink?.text.trim();
}

int? _extractChangeTimestamp(Document document) {
  // Look for posted date text
  final postInfo = document.querySelector('#tagLink')?.text ?? '';
  final dateMatch = RegExp(r'Posted at ([^by]+) by').firstMatch(postInfo);

  if (dateMatch != null) {
    final dateString = dateMatch.group(1)?.trim();
    if (dateString != null) {
      // Try to parse date - this is a simple implementation
      // Format appears to be "Sep, 13 2025"
      try {
        final parts = dateString.split(' ');
        if (parts.length >= 3) {
          final month = _monthNameToNumber(parts[0].replaceAll(',', ''));
          final day = int.tryParse(parts[1]);
          final year = int.tryParse(parts[2]);

          if (month != null && day != null && year != null) {
            final dateTime = DateTime(year, month, day);
            return dateTime.millisecondsSinceEpoch ~/ 1000; // Unix timestamp
          }
        }
      } catch (e) {
        // Ignore parsing errors
      }
    }
  }

  return null;
}

const _months = {
  'Jan': 1,
  'Feb': 2,
  'Mar': 3,
  'Apr': 4,
  'May': 5,
  'Jun': 6,
  'Jul': 7,
  'Aug': 8,
  'Sep': 9,
  'Oct': 10,
  'Nov': 11,
  'Dec': 12,
};

int? _monthNameToNumber(String monthName) {
  return _months[monthName];
}

GelbooruV2Posts parseRbPostsHtml(
  Response response,
  Map<String, dynamic> context,
) {
  final document = parse(response.data);
  final data = document.getElementsByClassName('thumb');

  final posts = data
      .map((element) {
        final linkElement = element.querySelector('a');
        final imageElement = linkElement?.querySelector('img');
        final linkId = linkElement?.attributes['id'];
        final src = imageElement?.attributes['src'];
        if (linkElement == null ||
            imageElement == null ||
            linkId == null ||
            src == null) {
          return null;
        }

        final id = int.tryParse(linkId.replaceFirst(RegExp(r'^p'), ''));
        var thumbUrl = src;

        // Fix protocol if needed
        if (!thumbUrl.startsWith('https') && thumbUrl.startsWith('//')) {
          thumbUrl = 'https:$thumbUrl';
        }

        final tags = imageElement.attributes['title'];
        // rule34.xxx appends "?<id>" to thumbnail urls.
        final thumbPath = thumbUrl.split('?').first;
        final md5 = thumbPath.substring(
          thumbPath.lastIndexOf('_') + 1,
          thumbPath.lastIndexOf('.'),
        );

        final tagList = rbTitleTags(tags);

        // The real extension is only on the post page. Pick one that matches the
        // media type so the grid can tell videos and gifs apart; downloads
        // resolve the real url separately.
        final style = imageElement.attributes['style'] ?? '';
        final extension = switch (tagList) {
          _ when style.contains('#0000ff') => 'mp4',
          final t when t.any(_rbVideoTags.contains) => 'mp4',
          final t when t.any(_rbGifTags.contains) => 'gif',
          _ => 'jpg',
        };

        final fileUrl = thumbPath
            .replaceFirst('thumbs', 'img')
            .replaceFirst('thumbnails', 'images')
            .replaceFirst('thumbnail_', '')
            .replaceFirst(RegExp(r'\.[a-zA-Z0-9]+$'), '.$extension');
        int? score;
        String? rating;

        for (final tag in tagList) {
          if (tag.startsWith('score:')) {
            score = int.tryParse(tag.replaceAll('score:', ''));
          } else if (tag.startsWith('rating:')) {
            rating = tag.replaceAll('rating:', '');
          }
        }

        final cleanTags = tagList
            .where((e) => e.isNotEmpty)
            .where((e) => !e.startsWith('rating:'))
            .where((e) => !e.startsWith('score:'))
            .join(' ');

        return PostV2Dto(
          id: id,
          fileUrl: fileUrl,
          sampleUrl: fileUrl,
          previewUrl: thumbUrl,
          tags: cleanTags,
          hash: md5,
          rating: rating,
          score: score,
        );
      })
      .nonNulls
      .toList();

  return GelbooruV2Posts(
    posts: posts,
    count: estimateRbPostCount(document, pageLength: posts.length),
  );
}

/// Tags from a thumbnail title. Titles are "tag one, tag two"; older pages
/// used space separated tags. Quotes arrive as entities such as `&#039;`.
List<String> rbTitleTags(String? title) {
  final text = switch (title) {
    null => '',
    final t =>
      t
          .replaceAllMapped(
            RegExp(r'&#(\d+);'),
            (m) => String.fromCharCode(int.parse(m.group(1)!)),
          )
          .replaceAll('&quot;', '"')
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&amp;', '&'),
  };

  return text.contains(',')
      ? text
            .split(',')
            .map((e) => e.trim().replaceAll(' ', '_'))
            .where((e) => e.isNotEmpty)
            .toList()
      : text.split(' ').where((e) => e.isNotEmpty).toList();
}

const _rbVideoTags = {'webm', 'mp4', 'video', 'sound', 'has_audio'};
const _rbGifTags = {'animated_gif', 'gif'};

/// Pagination links carry `pid`, the offset of the page's first post, so the
/// last page's offset plus one page is the most posts the search can have.
int estimateRbPostCount(Document document, {required int pageLength}) {
  final offsets = {
    for (final link in document.querySelectorAll('.pagination a[href]'))
      if (RegExp(r'pid=(\d+)').firstMatch(link.attributes['href'] ?? '')
          case final m?)
        int.parse(m.group(1)!),
  }.toList()..sort();
  final last = switch (_parseLastPagePid(document)) {
    final pid? => int.tryParse(pid),
    null => null,
  };
  if (last == null || offsets.isEmpty) return pageLength;

  final gaps = [
    for (var i = 1; i < offsets.length; i++) offsets[i] - offsets[i - 1],
    offsets.first,
  ].where((g) => g > 0);
  final pageSize = gaps.isEmpty ? pageLength : gaps.reduce(math.min);
  return last + math.max(pageSize, pageLength);
}

String? _parseLastPagePid(Document document) {
  final lastPageLink = document.querySelector('a[alt="last page"]');

  if (lastPageLink != null) {
    final href = lastPageLink.attributes['href'];
    if (href != null) {
      final pidRegex = RegExp(r'pid=(\d+)');
      final match = pidRegex.firstMatch(href);
      return match?.group(1);
    }
  }

  return null;
}
