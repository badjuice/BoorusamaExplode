// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';
import 'package:foundation/foundation.dart';

class DownloaderMetadata extends Equatable {
  const DownloaderMetadata({
    required this.thumbnailUrl,
    required this.fileSize,
    required this.siteUrl,
    required this.group,
    this.profileIconUrl,
    this.isVideo = false,
    this.sidecarId,
    this.mediaHostOverridden = false,
    this.postId,
    this.profileId,
    this.tags,
  });

  factory DownloaderMetadata.fromJson(Map<String, dynamic> json) {
    return DownloaderMetadata(
      thumbnailUrl: json['thumbnailUrl'],
      fileSize: json['fileSize'],
      siteUrl: json['siteUrl'],
      group: json['group'],
      profileIconUrl: json['profileIconUrl'],
      isVideo: json['isVideo'] ?? false,
      sidecarId: json['sidecarId'] as String?,
      mediaHostOverridden: json['mediaHostOverridden'] as bool? ?? false,
      postId: switch (json['postId']) {
        final int id => id,
        _ => null,
      },
      profileId: switch (json['profileId']) {
        final int id => id,
        _ => null,
      },
      tags: switch (json['tags']) {
        final String tags when tags.isNotEmpty => tags,
        _ => null,
      },
    );
  }

  /// Parsed once per distinct string: a task keeps the same metadata for
  /// life, and grids and the download manager ask for it on every update.
  factory DownloaderMetadata.fromJsonString(String jsonString) {
    if (_parsed[jsonString] case final cached?) return cached;

    final parsed = tryDecodeJson(jsonString).fold(
      (l) => DownloaderMetadata.empty,
      (r) => DownloaderMetadata.fromJson(r),
    );
    if (_parsed.length >= _kParsedCacheSize) {
      _parsed.remove(_parsed.keys.first);
    }
    return _parsed[jsonString] = parsed;
  }

  static const _kParsedCacheSize = 8192;
  static final _parsed = <String, DownloaderMetadata>{};

  final String? thumbnailUrl;
  final int? fileSize;
  final String? siteUrl;
  final String? group;
  final String? profileIconUrl;
  final bool isVideo;
  final String? sidecarId;
  final bool mediaHostOverridden;
  final int? postId;

  /// The profile that queued the download. Older tasks don't have it.
  final int? profileId;

  /// The post's tags, space separated, so the Downloaded page can search
  /// them. Older tasks don't have them.
  final String? tags;

  static const empty = DownloaderMetadata(
    thumbnailUrl: null,
    fileSize: null,
    siteUrl: null,
    group: null,
  );

  Map<String, dynamic> toJson() {
    return {
      'thumbnailUrl': thumbnailUrl,
      'fileSize': fileSize,
      'siteUrl': siteUrl,
      'group': group,
      'profileIconUrl': profileIconUrl,
      'isVideo': isVideo,
      if (sidecarId != null) 'sidecarId': sidecarId,
      if (mediaHostOverridden) 'mediaHostOverridden': true,
      if (postId != null) 'postId': postId,
      if (profileId != null) 'profileId': profileId,
      if (tags != null) 'tags': tags,
    };
  }

  String toJsonString() {
    return jsonEncode(toJson());
  }

  @override
  List<Object?> get props => [
    thumbnailUrl,
    fileSize,
    siteUrl,
    group,
    profileIconUrl,
    isVideo,
    sidecarId,
    mediaHostOverridden,
    postId,
    profileId,
    tags,
  ];
}
