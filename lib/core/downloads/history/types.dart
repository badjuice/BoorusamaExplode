// Package imports:
import 'package:equatable/equatable.dart';

typedef DownloadedPostKey = ({String siteUrl, int postId});

enum PostDownloadStatus { none, pending, downloaded }

class DownloadedPost extends Equatable {
  const DownloadedPost({
    required this.siteUrl,
    required this.postId,
    required this.downloadedAt,
    this.filePath,
    this.thumbnailUrl,
    this.isVideo = false,
    this.tags,
  });

  final String siteUrl;
  final int postId;
  final DateTime downloadedAt;
  final String? filePath;
  final String? thumbnailUrl;
  final bool isVideo;

  /// Space separated; null for posts saved before tags were kept.
  final String? tags;

  DownloadedPostKey get key => (siteUrl: siteUrl, postId: postId);

  @override
  List<Object?> get props => [
    siteUrl,
    postId,
    downloadedAt,
    filePath,
    thumbnailUrl,
    isVideo,
    tags,
  ];
}

abstract interface class DownloadedPostRepository {
  Future<Set<DownloadedPostKey>> getAllKeys();

  /// Newest first.
  Future<List<DownloadedPost>> getAll();
  Future<DownloadedPost?> get(DownloadedPostKey key);
  Future<void> add(DownloadedPost post);
  Future<void> remove(DownloadedPostKey key);

  /// Sets a saved post's tags; an empty string marks it as looked up with
  /// nothing found.
  Future<void> setTags(DownloadedPostKey key, String tags);
}

class InMemoryDownloadedPostRepository implements DownloadedPostRepository {
  final _posts = <DownloadedPostKey, DownloadedPost>{};

  @override
  Future<Set<DownloadedPostKey>> getAllKeys() async => _posts.keys.toSet();

  @override
  Future<List<DownloadedPost>> getAll() async =>
      _posts.values.toList()
        ..sort((a, b) => b.downloadedAt.compareTo(a.downloadedAt));

  @override
  Future<DownloadedPost?> get(DownloadedPostKey key) async => _posts[key];

  @override
  Future<void> add(DownloadedPost post) async => _posts[post.key] = post;

  @override
  Future<void> remove(DownloadedPostKey key) async => _posts.remove(key);

  @override
  Future<void> setTags(DownloadedPostKey key, String tags) async {
    if (_posts[key] case final p?) {
      _posts[key] = DownloadedPost(
        siteUrl: p.siteUrl,
        postId: p.postId,
        downloadedAt: p.downloadedAt,
        filePath: p.filePath,
        thumbnailUrl: p.thumbnailUrl,
        isVideo: p.isVideo,
        tags: tags,
      );
    }
  }
}

class DownloadHistoryState extends Equatable {
  const DownloadHistoryState({
    required this.downloaded,
    required this.pending,
  });

  static const empty = DownloadHistoryState(downloaded: {}, pending: {});

  final Set<DownloadedPostKey> downloaded;
  final Set<DownloadedPostKey> pending;

  PostDownloadStatus statusOf(DownloadedPostKey key) => switch (key) {
    _ when downloaded.contains(key) => PostDownloadStatus.downloaded,
    _ when pending.contains(key) => PostDownloadStatus.pending,
    _ => PostDownloadStatus.none,
  };

  DownloadHistoryState copyWith({
    Set<DownloadedPostKey>? downloaded,
    Set<DownloadedPostKey>? pending,
  }) => DownloadHistoryState(
    downloaded: downloaded ?? this.downloaded,
    pending: pending ?? this.pending,
  );

  @override
  List<Object?> get props => [downloaded, pending];
}
