// Dart imports:
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

// Package imports:
import 'package:path/path.dart' as p;

const kVideoChunkSize = 1024 * 1024;

typedef ByteRange = ({int start, int end});

/// Parses an HTTP Range header against a file of [total] bytes. A missing
/// header means the whole file. Returns null for ranges that can't be served.
ByteRange? parseRangeHeader(String? header, int total) {
  if (total <= 0) return null;
  if (header == null) return (start: 0, end: total - 1);

  final match = RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(header.trim());
  if (match == null) return null;

  final first = match.group(1) ?? '';
  final last = match.group(2) ?? '';

  if (first.isEmpty) {
    final suffix = int.tryParse(last);
    if (suffix == null || suffix == 0) return null;
    return (start: math.max(0, total - suffix), end: total - 1);
  }

  final start = int.tryParse(first);
  if (start == null || start >= total) return null;
  final end = switch (int.tryParse(last)) {
    null => total - 1,
    final e => math.min(e, total - 1),
  };
  if (end < start) return null;

  return (start: start, end: end);
}

/// Pieces of one video kept as separate files next to the video cache, so
/// they count toward its size limit and get evicted with it. Once every piece
/// is present they are joined into the regular cached file.
class VideoChunkStore {
  VideoChunkStore({
    required this.directory,
    required this.key,
    required this.totalSize,
    this.chunkSize = kVideoChunkSize,
  });

  final String directory;
  final String key;
  final int totalSize;
  final int chunkSize;

  int get chunkCount => (totalSize + chunkSize - 1) ~/ chunkSize;
  int chunkStart(int index) => index * chunkSize;
  int chunkEnd(int index) => math.min(totalSize, (index + 1) * chunkSize) - 1;
  int chunkLength(int index) => chunkEnd(index) - chunkStart(index) + 1;
  int chunkOf(int offset) => offset ~/ chunkSize;

  String get completePath => p.join(directory, key);
  File _chunkFile(int index) => File(p.join(directory, '$key.part$index'));

  bool get _hasCompleteFile {
    try {
      return File(completePath).lengthSync() == totalSize;
    } on FileSystemException {
      return false;
    }
  }

  bool has(int index) {
    if (_hasCompleteFile) return true;
    try {
      return _chunkFile(index).lengthSync() == chunkLength(index);
    } on FileSystemException {
      return false;
    }
  }

  /// Bytes of one piece, read from the joined file when it already exists.
  Uint8List? read(int index) {
    try {
      final bytes = _chunkFile(index).readAsBytesSync();
      if (bytes.length == chunkLength(index)) return bytes;
    } on FileSystemException {
      // Not stored as a piece; try the joined file below.
    }

    if (!_hasCompleteFile) return null;
    try {
      final file = File(completePath).openSync();
      try {
        file.setPositionSync(chunkStart(index));
        final bytes = file.readSync(chunkLength(index));
        return bytes.length == chunkLength(index) ? bytes : null;
      } finally {
        file.closeSync();
      }
    } on FileSystemException {
      return null;
    }
  }

  Future<void> write(int index, Uint8List bytes) async {
    final target = _chunkFile(index);
    final tmp = File('${target.path}.${DateTime.now().microsecondsSinceEpoch}');
    await tmp.writeAsBytes(bytes);
    await tmp.rename(target.path);
  }

  /// Last piece of the run of missing pieces that starts at [first], stopping
  /// at [last].
  int missingRunEnd(int first, int last) {
    var end = first;
    while (end < last && !has(end + 1)) {
      end++;
    }
    return end;
  }

  bool get isComplete {
    if (_hasCompleteFile) return true;
    for (var i = 0; i < chunkCount; i++) {
      if (!has(i)) return false;
    }
    return true;
  }

  /// Joins the pieces into the cached file and deletes them. Returns false
  /// when a piece is missing.
  Future<bool> assemble() async {
    if (_hasCompleteFile) return true;

    final tmp = File('$completePath.joining');
    final sink = tmp.openWrite();
    for (var i = 0; i < chunkCount; i++) {
      final bytes = read(i);
      if (bytes == null) {
        await sink.close();
        await tmp.delete();
        return false;
      }
      sink.add(bytes);
    }
    await sink.close();
    await tmp.rename(completePath);

    for (var i = 0; i < chunkCount; i++) {
      try {
        await _chunkFile(i).delete();
      } on FileSystemException {
        // Already evicted.
      }
    }
    return true;
  }
}
